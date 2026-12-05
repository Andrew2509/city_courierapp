import 'dart:math' as math;
import '../../data/models/address_model.dart';

/// Normalizer query alamat Indonesia, generator variasi query fallback,
/// deduplikator lintas provider, dan penilai relevansi hasil pencarian.
class AddressQueryNormalizer {
  static const Set<String> _stopwords = {
    'indonesia',
    'jawa',
    'kota',
    'kabupaten',
    'kecamatan',
    'kelurahan',
    'desa',
    'no',
    'nomor',
    'rt',
    'rw',
    'blok',
    'block',
    'jalan',
    'gang',
    'perumahan',
    'kompleks',
    'dusun',
    'kampung',
  };

  /// Normalisasi input pencarian: rapikan spasi, perluas singkatan Indonesia
  /// (Jl., Gg., Perum., Kec., Kel., Kab., dll.), dan pertahankan angka jalan,
  /// nomor rumah, nomor gang, serta angka Romawi (I, II, III, IV, dst.).
  static String normalize(String raw) {
    var text = raw.trim();
    if (text.isEmpty) return '';

    text = text.replaceAll(RegExp(r'\s*,\s*'), ', ');
    text = text.replaceAll(RegExp(r'\s+'), ' ');

    final replacements = <MapEntry<RegExp, String>>[
      MapEntry(RegExp(r'\bjl\.?(?=\s|$)', caseSensitive: false), 'Jalan'),
      MapEntry(RegExp(r'\bjln\.?(?=\s|$)', caseSensitive: false), 'Jalan'),
      MapEntry(RegExp(r'\bgg\.?(?=\s|$)', caseSensitive: false), 'Gang'),
      MapEntry(RegExp(r'\bperum\.?(?=\s|$)', caseSensitive: false), 'Perumahan'),
      MapEntry(RegExp(r'\bkomp\.?(?=\s|$)', caseSensitive: false), 'Kompleks'),
      MapEntry(RegExp(r'\bkomplek\b', caseSensitive: false), 'Kompleks'),
      MapEntry(RegExp(r'\bkel\.?(?=\s|$)', caseSensitive: false), 'Kelurahan'),
      MapEntry(RegExp(r'\bkec\.?(?=\s|$)', caseSensitive: false), 'Kecamatan'),
      MapEntry(RegExp(r'\bkab\.?(?=\s|$)', caseSensitive: false), 'Kabupaten'),
      MapEntry(RegExp(r'\bkp\.?(?=\s|$)', caseSensitive: false), 'Kampung'),
      MapEntry(RegExp(r'\bds\.?(?=\s|$)', caseSensitive: false), 'Desa'),
      MapEntry(RegExp(r'\bdsn\.?(?=\s|$)', caseSensitive: false), 'Dusun'),
      MapEntry(RegExp(r'\bbl\.?(?=\s+\w)', caseSensitive: false), 'Blok'),
      MapEntry(RegExp(r'\bno\.(?=\s*\d)', caseSensitive: false), 'No.'),
    ];

    for (final entry in replacements) {
      text = text.replaceAll(entry.key, entry.value);
    }

    text = text.replaceAll(RegExp(r'\s+,'), ',');
    text = text.replaceAll(RegExp(r',{2,}'), ',');
    text = text.replaceAll(RegExp(r'\s+'), ' ');
    return text.replaceAll(RegExp(r'^[,\s]+|[,\s]+$'), '');
  }

  /// Buat maksimal 3 variasi query bertahap dari paling spesifik ke fallback.
  static List<String> buildSearchVariants(String raw) {
    final normalized = normalize(raw);
    if (normalized.isEmpty) return const [];

    final variants = <String>[normalized];

    // Hapus nomor rumah agar pencarian jalan kecil tetap cocok bila nomor rumah belum terindeks
    final withoutHouseNo = _cleanPunctuation(
      normalized.replaceAll(
        RegExp(
          r'\b(?:No\.?|Nomor)\s*\d+[A-Za-z]?(?:-\d+[A-Za-z]?)?\b',
          caseSensitive: false,
        ),
        '',
      ),
    );
    if (withoutHouseNo.isNotEmpty &&
        withoutHouseNo.toLowerCase() != normalized.toLowerCase()) {
      variants.add(withoutHouseNo);
    }

    // Hilangkan prefix administratif ("Kelurahan", "Kecamatan", "Kota", "Kabupaten")
    final parts = withoutHouseNo
        .split(',')
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.length >= 2) {
      final cleanedParts = parts
          .map(
            (part) => part
                .replaceAll(
                  RegExp(
                    r'\b(?:Kelurahan|Kecamatan|Kabupaten|Kota|Desa|Dusun)\s+',
                    caseSensitive: false,
                  ),
                  '',
                )
                .trim(),
          )
          .where((p) => p.isNotEmpty)
          .toList();

      if (cleanedParts.isNotEmpty) {
        final adminClean = cleanedParts.join(', ');
        if (!variants.any((v) => v.toLowerCase() == adminClean.toLowerCase())) {
          variants.add(adminClean);
        }
      }

      if (cleanedParts.length >= 3) {
        final compact = '${cleanedParts.first}, ${cleanedParts.last}';
        if (!variants.any((v) => v.toLowerCase() == compact.toLowerCase())) {
          variants.add(compact);
        }
      }
    }

    return variants.take(3).toList();
  }

  static bool isStreetOrDetailedQuery(String raw) {
    final lower = normalize(raw).toLowerCase();
    return RegExp(
      r'\b(jalan|gang|perumahan|kompleks|dusun|kampung|blok|kavling|no\.?|nomor|[ivx]{2,4})\b|\d+',
      caseSensitive: false,
    ).hasMatch(lower);
  }

  static List<String> extractMeaningfulTokens(String raw) {
    final normalized = normalize(raw).toLowerCase();
    final rawTokens = normalized
        .split(RegExp(r'[\s,.\-\/]+'))
        .where((t) => t.isNotEmpty);

    final tokens = <String>[];
    final seen = <String>{};
    for (final token in rawTokens) {
      final isDigit = RegExp(r'^\d+[a-z]?$').hasMatch(token);
      if (token.length < 2 && !isDigit) continue;
      if (_stopwords.contains(token)) continue;
      if (seen.add(token)) {
        tokens.add(token);
      }
    }
    return tokens;
  }

  /// Gabungkan duplikat berdasarkan OSM identity atau kedekatan koordinat & nama,
  /// sambil mengisi field wilayah yang kosong dari duplikat lain.
  static List<Address> deduplicateAndEnrich(List<Address> candidates) {
    final result = <Address>[];

    for (final candidate in candidates) {
      if (candidate.latitude == 0.0 && candidate.longitude == 0.0) {
        continue;
      }

      final candidateOsmKey =
          (candidate.osmType != null &&
              candidate.osmType!.isNotEmpty &&
              candidate.osmId != null &&
              candidate.osmId!.isNotEmpty)
          ? '${candidate.osmType!.toLowerCase()}:${candidate.osmId}'
          : null;

      final candidateName = (candidate.streetName ?? candidate.poiName ?? '')
          .trim()
          .toLowerCase();

      int matchedIdx = -1;
      for (int i = 0; i < result.length; i++) {
        final existing = result[i];
        final existingOsmKey =
            (existing.osmType != null &&
                existing.osmType!.isNotEmpty &&
                existing.osmId != null &&
                existing.osmId!.isNotEmpty)
            ? '${existing.osmType!.toLowerCase()}:${existing.osmId}'
            : null;

        if (candidateOsmKey != null &&
            existingOsmKey != null &&
            candidateOsmKey == existingOsmKey) {
          matchedIdx = i;
          break;
        }

        final distKm = haversineKm(
          candidate.latitude,
          candidate.longitude,
          existing.latitude,
          existing.longitude,
        );
        if (distKm < 0.035) {
          final existingName = (existing.streetName ?? existing.poiName ?? '')
              .trim()
              .toLowerCase();
          if (existingName.isEmpty ||
              candidateName.isEmpty ||
              existingName == candidateName) {
            matchedIdx = i;
            break;
          }
        }
      }

      if (matchedIdx == -1) {
        result.add(candidate);
      } else {
        result[matchedIdx] = _mergeAddress(result[matchedIdx], candidate);
      }
    }

    return result;
  }

  /// Filter hasil yang tidak relevan dan urutkan berdasarkan kecocokan kata kunci,
  /// kelengkapan alamat, dan kedekatan lokasi tanpa membatasi kota lain.
  static List<Address> filterAndRank(
    List<Address> candidates,
    String rawQuery, {
    double? biasLat,
    double? biasLng,
    int limit = 6,
  }) {
    final normalizedQuery = normalize(rawQuery).toLowerCase();
    final tokens = extractMeaningfulTokens(rawQuery);
    final wantsStreet = isStreetOrDetailedQuery(rawQuery);

    final scored = <_ScoredAddress>[];
    for (final candidate in candidates) {
      final score = _scoreCandidate(
        candidate,
        normalizedQuery: normalizedQuery,
        tokens: tokens,
        wantsStreet: wantsStreet,
        biasLat: biasLat,
        biasLng: biasLng,
      );
      if (score != null) {
        scored.add(_ScoredAddress(candidate, score));
      }
    }

    scored.sort((a, b) => b.score.compareTo(a.score));
    return scored.take(limit).map((e) => e.address).toList();
  }

  static double? _scoreCandidate(
    Address address, {
    required String normalizedQuery,
    required List<String> tokens,
    required bool wantsStreet,
    double? biasLat,
    double? biasLng,
  }) {
    final street = (address.streetName ?? '').toLowerCase();
    final poi = (address.poiName ?? '').toLowerCase();
    final house = (address.houseNumber ?? '').toLowerCase();
    final neighbourhood = (address.neighbourhood ?? '').toLowerCase();
    final village = (address.village ?? '').toLowerCase();
    final district = (address.district ?? '').toLowerCase();
    final city = (address.city ?? '').toLowerCase();
    final province = (address.province ?? '').toLowerCase();
    final postal = (address.postalCode ?? '').toLowerCase();
    final formatted = address.formattedAddress.toLowerCase();

    final haystack = [
      street,
      poi,
      house,
      neighbourhood,
      village,
      district,
      city,
      province,
      postal,
      formatted,
    ].where((e) => e.isNotEmpty).join(' ');

    if (haystack.isEmpty) return null;

    double score = 0;

    if (tokens.isNotEmpty) {
      int matchedTokens = 0;
      int streetOrPoiMatches = 0;
      for (final token in tokens) {
        if (haystack.contains(token)) {
          matchedTokens++;
        }
        if (street.contains(token) ||
            poi.contains(token) ||
            neighbourhood.contains(token)) {
          streetOrPoiMatches++;
        }
      }

      if (matchedTokens == 0) {
        return null;
      }

      score += (matchedTokens / tokens.length) * 60.0;
      score += streetOrPoiMatches * 18.0;

      if (wantsStreet && street.isNotEmpty) {
        score += 20.0;
      }
      if (house.isNotEmpty && tokens.contains(house)) {
        score += 15.0;
      }
    }

    final primary = street.isNotEmpty ? street : poi;
    if (primary.isNotEmpty && normalizedQuery.isNotEmpty) {
      if (primary == normalizedQuery) {
        score += 35.0;
      } else if (primary.startsWith(normalizedQuery) ||
          normalizedQuery.contains(primary)) {
        score += 20.0;
      }
    }

    if (street.isNotEmpty) score += 2.5;
    if (village.isNotEmpty) score += 2.5;
    if (district.isNotEmpty) score += 2.5;
    if (city.isNotEmpty) score += 2.5;
    if (province.isNotEmpty) score += 2.5;
    if (postal.isNotEmpty) score += 2.5;

    final country = (address.country ?? '').toLowerCase();
    if (country.isEmpty || country.contains('indonesia')) {
      score += 10.0;
    } else {
      score -= 25.0;
    }

    if (biasLat != null && biasLng != null) {
      final distKm = haversineKm(
        biasLat,
        biasLng,
        address.latitude,
        address.longitude,
      );
      score += 15.0 / (1.0 + (distKm / 15.0));
    }

    return score;
  }

  static Address _mergeAddress(Address base, Address incoming) {
    final chosenFormatted =
        incoming.formattedAddress.length > base.formattedAddress.length
        ? incoming.formattedAddress
        : base.formattedAddress;

    return base.copyWith(
      placeId: _firstNonEmpty(base.placeId, incoming.placeId),
      osmType: _firstNonEmpty(base.osmType, incoming.osmType),
      osmId: _firstNonEmpty(base.osmId, incoming.osmId),
      formattedAddress: chosenFormatted,
      houseNumber: _firstNonEmpty(base.houseNumber, incoming.houseNumber),
      streetName: _firstNonEmpty(base.streetName, incoming.streetName),
      neighbourhood: _firstNonEmpty(base.neighbourhood, incoming.neighbourhood),
      village: _firstNonEmpty(base.village, incoming.village),
      district: _firstNonEmpty(base.district, incoming.district),
      city: _firstNonEmpty(base.city, incoming.city),
      province: _firstNonEmpty(base.province, incoming.province),
      postalCode: _firstNonEmpty(base.postalCode, incoming.postalCode),
      country: _firstNonEmpty(base.country, incoming.country),
      poiName: _firstNonEmpty(base.poiName, incoming.poiName),
      category: _firstNonEmpty(base.category, incoming.category),
    );
  }

  static String? _firstNonEmpty(String? a, String? b) {
    if (a != null && a.trim().isNotEmpty) return a;
    if (b != null && b.trim().isNotEmpty) return b;
    return null;
  }

  static String _cleanPunctuation(String value) {
    return value
        .replaceAll(RegExp(r'\s*,\s*'), ', ')
        .replaceAll(RegExp(r',{2,}'), ',')
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'^[,\s]+|[,\s]+$'), '');
  }

  static double haversineKm(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const earthRadiusKm = 6371.0;
    final dLat = _degToRad(lat2 - lat1);
    final dLng = _degToRad(lng2 - lng1);
    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_degToRad(lat1)) *
            math.cos(_degToRad(lat2)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    return 2 * earthRadiusKm * math.asin(math.min(1.0, math.sqrt(a)));
  }

  static double _degToRad(double deg) => deg * (math.pi / 180.0);
}

class _ScoredAddress {
  final Address address;
  final double score;
  _ScoredAddress(this.address, this.score);
}
