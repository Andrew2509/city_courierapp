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

  final Map<String, _CacheEntry<List<Address>>> _searchCache = {};
  final Map<String, _CacheEntry<Address?>> _reverseCache = {};
  DateTime? _lastDirectNominatimCallAt;

  bool lastSearchHadNetworkError = false;
  bool lastReverseHadNetworkError = false;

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
    final normalized = AddressQueryNormalizer.normalize(query);
    if (normalized.isEmpty) return [];

    if (!await ProviderAvailabilityService.isProviderEnabled('map')) {
      debugPrint('[LocationRepo] Map & Geocoding disabled by Admin.');
      return [];
    }

    final variants = AddressQueryNormalizer.buildSearchVariants(query);
    final cacheKey =
        '${normalized.toLowerCase()}_${latitude != null ? latitude.toStringAsFixed(3) : ""}_${longitude != null ? longitude.toStringAsFixed(3) : ""}_$limit';

    final cached = _searchCache[cacheKey];
    if (cached != null && !cached.isExpired) {
      debugPrint('[LocationRepo] Cache hit for: $normalized');
      return cached.data;
    }

    final fetchLimit = limit < 8 ? 10 : limit;
    final candidates = <Address>[];
    bool anyProviderSucceeded = false;
    bool anyProviderFailed = false;

    // 1️⃣ Primary: Photon (autocomplete-friendly, tanpa lang=id)
    for (final variant in variants.take(2)) {
      try {
        final photonResults = await _photon.searchAddress(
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
          break;
        }
      } catch (e) {
        anyProviderFailed = true;
        debugPrint('[LocationRepo] Photon failed: $e');
        break;
      }
    }

    var ranked = AddressQueryNormalizer.filterAndRank(
      AddressQueryNormalizer.deduplicateAndEnrich(candidates),
      query,
      biasLat: latitude,
      biasLng: longitude,
      limit: limit,
    );

    final wantsStreet = AddressQueryNormalizer.isStreetOrDetailedQuery(query);
    final hasStreetMatch = ranked.any((a) => a.hasStreetName);
    final needsMore =
        ranked.length < minResults || (wantsStreet && !hasStreetMatch);

    if (!needsMore && ranked.isNotEmpty) {
      _searchCache[cacheKey] = _CacheEntry(ranked);
      return ranked;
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
      }
    } catch (e) {
      anyProviderFailed = true;
      debugPrint('[LocationRepo] Backend failed: $e');
    }

    ranked = AddressQueryNormalizer.filterAndRank(
      AddressQueryNormalizer.deduplicateAndEnrich(candidates),
      query,
      biasLat: latitude,
      biasLng: longitude,
      limit: limit,
    );

    final hasStreetAfterBackend = ranked.any((a) => a.hasStreetName);
    final stillNeedsNominatim =
        ranked.length < minResults || (wantsStreet && !hasStreetAfterBackend);

    // 3️⃣ Fallback: Direct Nominatim (throttled per OSM usage policy)
    if (stillNeedsNominatim) {
      final nominatimVariants = ranked.isEmpty ? variants : [variants.first];
      for (final variant in nominatimVariants) {
        await _respectNominatimRateLimit();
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
            break;
          }
        } catch (e) {
          anyProviderFailed = true;
          debugPrint('[LocationRepo] Nominatim fallback failed: $e');
          break;
        }
      }

      ranked = AddressQueryNormalizer.filterAndRank(
        AddressQueryNormalizer.deduplicateAndEnrich(candidates),
        query,
        biasLat: latitude,
        biasLng: longitude,
        limit: limit,
      );
    }

    if (ranked.isNotEmpty) {
      _searchCache[cacheKey] = _CacheEntry(ranked);
      return ranked;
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
    if (_nominatim is! NominatimGeocodingService) return;
    final last = _lastDirectNominatimCallAt;
    if (last != null) {
      final elapsed = DateTime.now().difference(last);
      if (elapsed < MapConfig.nominatimMinInterval) {
        await Future.delayed(MapConfig.nominatimMinInterval - elapsed);
      }
    }
    _lastDirectNominatimCallAt = DateTime.now();
  }

  void cleanCache() {
    _searchCache.removeWhere((_, entry) => entry.isExpired);
    _reverseCache.removeWhere((_, entry) => entry.isExpired);
  }

  void dispose() {
    _searchCache.clear();
    _reverseCache.clear();
  }
}

class _CacheEntry<T> {
  final T data;
  final DateTime createdAt;

  _CacheEntry(this.data) : createdAt = DateTime.now();

  bool get isExpired =>
      DateTime.now().difference(createdAt) > MapConfig.searchCacheTTL;
}
