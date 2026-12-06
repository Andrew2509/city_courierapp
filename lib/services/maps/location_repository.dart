import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../data/models/address_model.dart';
import '../../core/config/map_config.dart';
import '../provider_availability_service.dart';
import 'address_query_normalizer.dart';
import 'geocoding_service.dart';
import 'backend_geocoding_service.dart';
import 'nominatim_geocoding_service.dart';
import 'photon_geocoding_service.dart';

/// Location repository implementing the multi-provider OpenStreetMap strategy:
///
///   Flutter → AddressQueryNormalizer
///          → Photon (primary autocomplete, proximity-biased)
///          → Backend API (cached multi-provider proxy)
///          → Nominatim (street/gang/house fallback, rate-limited & cached)
class LocationRepository {
  final GeocodingService _backend;
  final GeocodingService _nominatim;
  final GeocodingService _photon;

  final Map<String, _CacheEntry<_SearchCacheResult>> _searchCache = {};
  final Map<String, _CacheEntry<Address?>> _reverseCache = {};
  DateTime? _lastDirectNominatimCallAt;
  Timer? _rateLimitTimer;
  Completer<void>? _rateLimitCompleter;
  bool _disposed = false;

  bool lastSearchHadNetworkError = false;
  bool lastReverseHadNetworkError = false;
  List<Address> lastApproximateSuggestions = const [];

  LocationRepository({
    GeocodingService? backend,
    GeocodingService? nominatim,
    GeocodingService? photon,
  }) : _backend = backend ?? BackendGeocodingService(),
       _nominatim = nominatim ?? NominatimGeocodingService(),
       _photon = photon ?? PhotonGeocodingService();

  /// Search address with Indonesian query normalization, multi-provider merging,
  /// deduplication, and relevance/proximity ranking (never locking out other cities).
  Future<List<Address>> searchAddress(
    String query, {
    double? latitude,
    double? longitude,
    int limit = 6,
    int minResults = 1,
  }) async {
    lastSearchHadNetworkError = false;
    lastApproximateSuggestions = const [];
    final normalized = AddressQueryNormalizer.normalize(query);
    if (normalized.isEmpty) return [];

    if (!await ProviderAvailabilityService.isProviderEnabled('map')) {
      debugPrint('[LocationRepo] Map & Geocoding disabled by Admin.');
      return [];
    }

    final variants = AddressQueryNormalizer.buildSearchVariants(query);
    final prefersNearby = AddressQueryNormalizer.prefersNearby(query);
    final categoryIntent = AddressQueryNormalizer.detectCategoryIntent(query);
    final isGenericCategory = categoryIntent?.isGenericQuery ?? false;
    final biasScale = (prefersNearby || isGenericCategory) ? '0.6' : '0.15';
    // Hanya kirim osm_tag ke Photon saat pengguna mencari kategori generik ("universitas terdekat").
    // Untuk nama tempat spesifik ("Universitas Indonesia", "Bandara Juanda"), jangan batasi single osm_tag.
    final primaryOsmTag =
        (isGenericCategory &&
            categoryIntent != null &&
            categoryIntent.osmTags.isNotEmpty)
            ? categoryIntent.osmTags.first
            : null;
    final cacheKey =
        '${normalized.toLowerCase()}_${latitude != null ? latitude.toStringAsFixed(3) : ""}_${longitude != null ? longitude.toStringAsFixed(3) : ""}_$limit';

    final cached = _searchCache[cacheKey];
    if (cached != null && !cached.isExpired) {
      debugPrint('[LocationRepo] Cache hit for: $normalized');
      lastApproximateSuggestions = cached.data.alternatives;
      return cached.data.results;
    }

    final fetchLimit = limit < 8 ? 10 : limit;
    final candidates = <Address>[];
    bool anyProviderSucceeded = false;
    bool anyProviderFailed = false;

    // 1️⃣ Primary: Photon (autocomplete-friendly, tanpa lang=id)
    for (final variant in variants.take(3)) {
      try {
        final photonResults = _photon is PhotonGeocodingService
            ? await _photon.searchAddressWithOptions(
                variant,
                latitude: latitude,
                longitude: longitude,
                limit: fetchLimit,
                biasScale: biasScale,
                osmTag: primaryOsmTag,
              )
            : await _photon.searchAddress(
                variant,
                latitude: latitude,
                longitude: longitude,
                limit: fetchLimit,
              );
        final failed = _didProviderFail(_photon);
        if (failed) {
          anyProviderFailed = true;
          break;
        }
        anyProviderSucceeded = true;
        if (photonResults.isNotEmpty) {
          candidates.addAll(photonResults);
          final interimRanked = AddressQueryNormalizer.filterAndRank(
            AddressQueryNormalizer.deduplicateAndEnrich(candidates),
            query,
            biasLat: latitude,
            biasLng: longitude,
            limit: limit,
          );
          if (AddressQueryNormalizer.hasHighConfidenceMatch(
            interimRanked,
            query,
          )) {
            break;
          }
        }
      } catch (e) {
        anyProviderFailed = true;
        debugPrint('[LocationRepo] Photon failed: $e');
        break;
      }
    }

    // Category synonym fallback on Photon HANYA untuk query kategori generik
    if (candidates.isEmpty &&
        isGenericCategory &&
        categoryIntent != null &&
        _photon is PhotonGeocodingService &&
        categoryIntent.synonymQueries.isNotEmpty) {
      try {
        final synonymResults = await _photon.searchAddressWithOptions(
          categoryIntent.synonymQueries.first,
          latitude: latitude,
          longitude: longitude,
          limit: fetchLimit,
          biasScale: biasScale,
          osmTag: primaryOsmTag,
        );
        if (!_didProviderFail(_photon)) {
          anyProviderSucceeded = true;
          candidates.addAll(synonymResults);
        }
      } catch (_) {}
    }

    var ranked = AddressQueryNormalizer.filterAndRankWithAlternatives(
      AddressQueryNormalizer.deduplicateAndEnrich(candidates),
      query,
      biasLat: latitude,
      biasLng: longitude,
      limit: limit,
    );

    var hasHighConfidence = AddressQueryNormalizer.hasHighConfidenceMatch(
      ranked.results,
      query,
    );

    // Jika bias lokal belum menghasilkan kecocokan POI spesifik (mis. mencari UI Depok dari Surabaya),
    // coba Photon tanpa location bias sebelum memanggil Backend/Nominatim.
    if (!hasHighConfidence &&
        latitude != null &&
        longitude != null &&
        !prefersNearby &&
        !isGenericCategory &&
        !(anyProviderFailed && !anyProviderSucceeded) &&
        _photon is PhotonGeocodingService) {
      try {
        final unbiasedPhoton = await _photon.searchAddressWithOptions(
          variants.first,
          latitude: null,
          longitude: null,
          limit: fetchLimit,
        );
        if (!_didProviderFail(_photon)) {
          anyProviderSucceeded = true;
          if (unbiasedPhoton.isNotEmpty) {
            candidates.addAll(unbiasedPhoton);
            ranked = AddressQueryNormalizer.filterAndRankWithAlternatives(
              AddressQueryNormalizer.deduplicateAndEnrich(candidates),
              query,
              biasLat: latitude,
              biasLng: longitude,
              limit: limit,
            );
            hasHighConfidence = AddressQueryNormalizer.hasHighConfidenceMatch(
              ranked.results,
              query,
            );
          }
        }
      } catch (_) {}
    }

    final wantsStreet = AddressQueryNormalizer.isStreetOrDetailedQuery(query);
    final hasStreetMatch = ranked.results.any((a) => a.hasStreetName);
    final needsMore =
        ranked.results.length < minResults ||
        !hasHighConfidence ||
        (wantsStreet && !hasStreetMatch);

    if (!needsMore && ranked.results.isNotEmpty) {
      lastApproximateSuggestions = ranked.alternatives;
      _searchCache[cacheKey] = _CacheEntry(
        _SearchCacheResult(ranked.results, ranked.alternatives),
      );
      return ranked.results;
    }

    // 2️⃣ Secondary: Backend Laravel Geocoding Proxy
    try {
      final backendResults = _backend is BackendGeocodingService
          ? await _backend.autocompleteAddress(
              variants.first,
              latitude: latitude,
              longitude: longitude,
              limit: fetchLimit,
            )
          : await _backend.searchAddress(
              variants.first,
              latitude: latitude,
              longitude: longitude,
              limit: fetchLimit,
            );

      if (_didProviderFail(_backend)) {
        anyProviderFailed = true;
      } else {
        anyProviderSucceeded = true;
        candidates.addAll(backendResults);
        if (_backend is BackendGeocodingService &&
            _backend.lastAlternatives.isNotEmpty) {
          candidates.addAll(_backend.lastAlternatives);
        }
      }
    } catch (e) {
      anyProviderFailed = true;
      debugPrint('[LocationRepo] Backend failed: $e');
    }

    ranked = AddressQueryNormalizer.filterAndRankWithAlternatives(
      AddressQueryNormalizer.deduplicateAndEnrich(candidates),
      query,
      biasLat: latitude,
      biasLng: longitude,
      limit: limit,
    );

    hasHighConfidence = AddressQueryNormalizer.hasHighConfidenceMatch(
      ranked.results,
      query,
    );
    final hasStreetAfterBackend = ranked.results.any((a) => a.hasStreetName);
    final stillNeedsNominatim =
        ranked.results.length < minResults ||
        !hasHighConfidence ||
        (wantsStreet && !hasStreetAfterBackend);

    // 3️⃣ Fallback / Enrichment: Direct Nominatim (throttled per OSM usage policy)
    if (stillNeedsNominatim && !_disposed) {
      final onlySingleOfflineTry = anyProviderFailed && !anyProviderSucceeded;
      final nominatimVariants = <String>[
        ...(!hasHighConfidence && !onlySingleOfflineTry
            ? variants.take(2)
            : [variants.first]),
        if (ranked.results.isEmpty &&
            !onlySingleOfflineTry &&
            isGenericCategory &&
            categoryIntent != null &&
            categoryIntent.synonymQueries.isNotEmpty)
          categoryIntent.synonymQueries.first,
      ];
      for (final variant in nominatimVariants) {
        if (_disposed) break;
        await _respectNominatimRateLimit();
        if (_disposed) break;
        try {
          final nominatimResults = await _nominatim.searchAddress(
            variant,
            latitude: latitude,
            longitude: longitude,
            limit: fetchLimit,
          );
          if (_didProviderFail(_nominatim)) {
            anyProviderFailed = true;
            break;
          }
          anyProviderSucceeded = true;
          if (nominatimResults.isNotEmpty) {
            candidates.addAll(nominatimResults);
            final nomCheck = AddressQueryNormalizer.filterAndRank(
              AddressQueryNormalizer.deduplicateAndEnrich(candidates),
              query,
              biasLat: latitude,
              biasLng: longitude,
              limit: limit,
            );
            if (AddressQueryNormalizer.hasHighConfidenceMatch(nomCheck, query)) {
              break;
            }
          }
        } catch (e) {
          anyProviderFailed = true;
          debugPrint('[LocationRepo] Nominatim fallback failed: $e');
          break;
        }
      }

      ranked = AddressQueryNormalizer.filterAndRankWithAlternatives(
        AddressQueryNormalizer.deduplicateAndEnrich(candidates),
        query,
        biasLat: latitude,
        biasLng: longitude,
        limit: limit,
      );
    }

    lastApproximateSuggestions = ranked.alternatives;

    if (ranked.results.isNotEmpty) {
      _searchCache[cacheKey] = _CacheEntry(
        _SearchCacheResult(ranked.results, ranked.alternatives),
      );
      return ranked.results;
    }

    if (!anyProviderSucceeded && anyProviderFailed) {
      lastSearchHadNetworkError = true;
    }
    return const [];
  }

  /// Reverse geocode: lat/lng → address.
  ///
  /// Tries backend first, then Nominatim (zoom=18), then Photon.
  Future<Address?> reverseGeocode(double lat, double lng) async {
    lastReverseHadNetworkError = false;
    if (!AddressQueryNormalizer.hasValidCoordinates(lat, lng)) {
      return null;
    }

    if (!await ProviderAvailabilityService.isProviderEnabled('map')) {
      debugPrint('[LocationRepo] Map & Geocoding disabled by Admin.');
      return null;
    }

    final key = '${lat.toStringAsFixed(5)},${lng.toStringAsFixed(5)}';
    final cached = _reverseCache[key];
    if (cached != null && !cached.isExpired) {
      return cached.data;
    }

    bool anySucceeded = false;
    bool anyFailed = false;
    Address? result;

    // 1️⃣ Try backend API
    try {
      result = await _backend.reverseGeocode(lat, lng);
      if (_didProviderFail(_backend)) {
        anyFailed = true;
      } else {
        anySucceeded = true;
      }
    } catch (_) {
      anyFailed = true;
    }

    if (result != null) {
      _reverseCache[key] = _CacheEntry(result);
      return result;
    }

    // 2️⃣ Fallback: Direct Nominatim reverse (zoom=18)
    await _respectNominatimRateLimit();
    try {
      result = await _nominatim.reverseGeocode(lat, lng);
      if (_didProviderFail(_nominatim)) {
        anyFailed = true;
      } else {
        anySucceeded = true;
      }
    } catch (_) {
      anyFailed = true;
    }

    if (result != null) {
      _reverseCache[key] = _CacheEntry(result);
      return result;
    }

    // 3️⃣ Fallback: Direct Photon reverse
    try {
      result = await _photon.reverseGeocode(lat, lng);
      if (_didProviderFail(_photon)) {
        anyFailed = true;
      } else {
        anySucceeded = true;
      }
    } catch (_) {
      anyFailed = true;
    }

    if (result != null) {
      _reverseCache[key] = _CacheEntry(result);
      return result;
    }

    if (!anySucceeded && anyFailed) {
      lastReverseHadNetworkError = true;
    }
    return null;
  }

  bool _didProviderFail(GeocodingService service) {
    if (service is PhotonGeocodingService) return service.lastRequestFailed;
    if (service is NominatimGeocodingService) return service.lastRequestFailed;
    if (service is BackendGeocodingService) return service.lastRequestFailed;
    return false;
  }

  Future<void> _respectNominatimRateLimit() async {
    if (_nominatim is! NominatimGeocodingService || _disposed) return;
    final last = _lastDirectNominatimCallAt;
    if (last != null) {
      final elapsed = DateTime.now().difference(last);
      if (elapsed < MapConfig.nominatimMinInterval) {
        final remaining = MapConfig.nominatimMinInterval - elapsed;
        final completer = Completer<void>();
        _rateLimitCompleter = completer;
        _rateLimitTimer?.cancel();
        _rateLimitTimer = Timer(remaining, () {
          if (!completer.isCompleted) completer.complete();
        });
        await completer.future;
      }
    }
    if (!_disposed) {
      _lastDirectNominatimCallAt = DateTime.now();
    }
  }

  void cleanCache() {
    _searchCache.removeWhere((_, entry) => entry.isExpired);
    _reverseCache.removeWhere((_, entry) => entry.isExpired);
  }

  void dispose() {
    _disposed = true;
    _rateLimitTimer?.cancel();
    _rateLimitTimer = null;
    if (_rateLimitCompleter != null && !_rateLimitCompleter!.isCompleted) {
      _rateLimitCompleter!.complete();
    }
    _rateLimitCompleter = null;
    _searchCache.clear();
    _reverseCache.clear();
  }
}

class _SearchCacheResult {
  final List<Address> results;
  final List<Address> alternatives;

  const _SearchCacheResult(this.results, this.alternatives);
}

class _CacheEntry<T> {
  final T data;
  final DateTime createdAt;

  _CacheEntry(this.data) : createdAt = DateTime.now();

  bool get isExpired =>
      DateTime.now().difference(createdAt) > MapConfig.searchCacheTTL;
}
