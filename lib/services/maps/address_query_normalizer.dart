import 'dart:math' as math;
import '../../data/models/address_model.dart';

/// Intent kategori pencarian beserta tag OSM dan kata kunci sinonimnya.
class CategorySearchIntent {
  final String categoryLabel;
  final List<String> osmTags;
  final List<String> synonymQueries;

  const CategorySearchIntent({
    required this.categoryLabel,
    required this.osmTags,
    required this.synonymQueries,
  });
}

/// Normalizer query alamat & POI Indonesia (singkatan jalan, kampus, instansi,
/// fasilitas umum, kategori, koreksi typo fuzzy), deduplikator lintas provider,
/// dan penilai relevansi hasil pencarian.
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
    'terdekat',
    'sekitar',
    'dekat',
    'sini',
    'di',
    'ke',
    'dan',
    'atau',
    'yang',
  };

  static final List<MapEntry<RegExp, String>> _roadReplacements = [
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

  static final List<MapEntry<RegExp, String>> _institutionReplacements = [
    MapEntry(
      RegExp(r'\buntag\b', caseSensitive: false),
      'Universitas 17 Agustus 1945',
    ),
    MapEntry(
      RegExp(r'\bits\b', caseSensitive: false),
      'Institut Teknologi Sepuluh Nopember',
    ),
    MapEntry(
      RegExp(r'\bunair\b', caseSensitive: false),
      'Universitas Airlangga',
    ),
    MapEntry(
      RegExp(r'\bunesa\b', caseSensitive: false),
      'Universitas Negeri Surabaya',
    ),
    MapEntry(
      RegExp(r'\bupn\b', caseSensitive: false),
      'Universitas Pembangunan Nasional Veteran',
    ),
    MapEntry(
      RegExp(r'\bugm\b', caseSensitive: false),
      'Universitas Gadjah Mada',
    ),
    MapEntry(
      RegExp(r'\bitb\b', caseSensitive: false),
      'Institut Teknologi Bandung',
    ),
    MapEntry(RegExp(r'\bunej\b', caseSensitive: false), 'Universitas Jember'),
    MapEntry(
      RegExp(r'\bumm\b', caseSensitive: false),
      'Universitas Muhammadiyah Malang',
    ),
    MapEntry(
      RegExp(r'\bpens\b', caseSensitive: false),
      'Politeknik Elektronika Negeri Surabaya',
    ),
    MapEntry(
      RegExp(r'\bppns\b', caseSensitive: false),
      'Politeknik Perkapalan Negeri Surabaya',
    ),
    MapEntry(
      RegExp(r'\buniv\.?(?=\s|$)', caseSensitive: false),
      'Universitas',
    ),
    MapEntry(
      RegExp(r'\bpoltek\.?(?=\s|$)', caseSensitive: false),
      'Politeknik',
    ),
    MapEntry(RegExp(r'\bsman\b', caseSensitive: false), 'SMA Negeri'),
    MapEntry(RegExp(r'\bsmkn\b', caseSensitive: false), 'SMK Negeri'),
    MapEntry(RegExp(r'\bsmpn\b', caseSensitive: false), 'SMP Negeri'),
    MapEntry(RegExp(r'\bsdn\b', caseSensitive: false), 'SD Negeri'),
    MapEntry(RegExp(r'\brsu\b', caseSensitive: false), 'Rumah Sakit Umum'),
    MapEntry(
      RegExp(r'\brs\.?(?=\s+[a-z])', caseSensitive: false),
      'Rumah Sakit',
    ),
    MapEntry(RegExp(r'\bpkm\b', caseSensitive: false), 'Puskesmas'),
    MapEntry(
      RegExp(r'\bkantor\s+camat\b', caseSensitive: false),
      'Kantor Kecamatan',
    ),
    MapEntry(
      RegExp(r'\bkantor\s+lurah\b', caseSensitive: false),
      'Kantor Kelurahan',
    ),
    MapEntry(RegExp(r'\bbalai\s+desa\b', caseSensitive: false), 'Kantor Desa'),
    MapEntry(
      RegExp(r'\bpom\s+bensin\b', caseSensitive: false),
      'SPBU Pertamina',
    ),
  ];

  /// Normalisasi input pencarian: rapikan spasi, hapus kata maksud jarak ("terdekat"),
  /// perluas singkatan jalan & instansi Indonesia, dan pertahankan angka jalan,
  /// nomor rumah, nomor gang, serta angka Romawi.
  static String normalize(String raw) {
    var text = raw.trim();
    if (text.isEmpty) return '';

    text = text.replaceAll(RegExp(r'\s*,\s*'), ', ');
    text = text.replaceAll(RegExp(r'\s+'), ' ');
    text = text.replaceAll(
      RegExp(
        r'\b(?:terdekat|dekat\s+sini|di\s+sekitar|sekitar)\b',
        caseSensitive: false,
      ),
      '',
    );

    for (final entry in _roadReplacements) {
      text = text.replaceAll(entry.key, entry.value);
    }
    for (final entry in _institutionReplacements) {
      text = text.replaceAll(entry.key, entry.value);
    }

    return _cleanPunctuation(text);
  }

  static bool prefersNearby(String raw) {
    return RegExp(
      r'\b(?:terdekat|dekat\s+sini|di\s+sekitar|sekitar)\b',
      caseSensitive: false,
    ).hasMatch(raw);
  }

  /// Deteksi kategori tempat yang dicari user untuk mengaktifkan bias tag OSM.
  static CategorySearchIntent? detectCategoryIntent(String raw) {
    final lower = normalize(raw).toLowerCase();

    if (RegExp(
      r'\b(universitas|kampus|institut|politeknik)\b',
      caseSensitive: false,
    ).hasMatch(lower)) {
      return const CategorySearchIntent(
        categoryLabel: 'KAMPUS / PENDIDIKAN',
        osmTags: ['amenity:university', 'amenity:college'],
        synonymQueries: ['Universitas', 'Kampus'],
      );
    }
    if (RegExp(
      r'\b(sekolah|sma negeri|smk negeri|smp negeri|sd negeri)\b',
      caseSensitive: false,
    ).hasMatch(lower)) {
      return const CategorySearchIntent(
        categoryLabel: 'KAMPUS / PENDIDIKAN',
        osmTags: ['amenity:school'],
        synonymQueries: ['Sekolah'],
      );
    }
    if (RegExp(
      r'\b(rumah sakit|rsud|klinik|puskesmas|apotek)\b',
      caseSensitive: false,
    ).hasMatch(lower)) {
      return const CategorySearchIntent(
        categoryLabel: 'KESEHATAN',
        osmTags: ['amenity:hospital', 'amenity:clinic', 'amenity:pharmacy'],
        synonymQueries: ['Rumah Sakit', 'Puskesmas', 'Klinik'],
      );
    }
    if (RegExp(
      r'\b(kantor pemerintahan|kantor kecamatan|kantor kelurahan|kantor desa|balai kota|pemkot|pemkab|kantor pos|polsek|polres)\b',
      caseSensitive: false,
    ).hasMatch(lower)) {
      return const CategorySearchIntent(
        categoryLabel: 'PEMERINTAHAN & PUBLIK',
        osmTags: [
          'office:government',
          'amenity:townhall',
          'amenity:post_office',
          'amenity:police',
        ],
        synonymQueries: ['Kantor Kecamatan', 'Kantor Kelurahan'],
      );
    }
    if (RegExp(r'\batm\b', caseSensitive: false).hasMatch(lower)) {
      return const CategorySearchIntent(
        categoryLabel: 'PERKANTORAN & BISNIS',
        osmTags: ['amenity:atm', 'amenity:bank'],
        synonymQueries: ['ATM', 'Bank'],
      );
    }
    if (RegExp(
      r'\b(minimarket|supermarket|pasar|toko)\b',
      caseSensitive: false,
    ).hasMatch(lower)) {
      return const CategorySearchIntent(
        categoryLabel: 'PERBELANJAAN & RETAIL',
        osmTags: ['shop:convenience', 'shop:supermarket', 'amenity:marketplace'],
        synonymQueries: ['Alfamart', 'Indomaret', 'Supermarket', 'Pasar'],
      );
    }
    if (RegExp(
      r'\b(restoran|rumah makan|warung|cafe|kafe)\b',
      caseSensitive: false,
    ).hasMatch(lower)) {
      return const CategorySearchIntent(
        categoryLabel: 'KULINER',
        osmTags: ['amenity:restaurant', 'amenity:fast_food', 'amenity:cafe'],
        synonymQueries: ['Restoran', 'Rumah Makan'],
      );
    }
    if (RegExp(
      r'\b(terminal|stasiun|bandara|bandar udara|pelabuhan|halte)\b',
      caseSensitive: false,
    ).hasMatch(lower)) {
      return const CategorySearchIntent(
        categoryLabel: 'TRANSPORTASI',
        osmTags: [
          'amenity:bus_station',
          'railway:station',
          'aeroway:aerodrome',
          'amenity:ferry_terminal',
        ],
        synonymQueries: ['Terminal', 'Stasiun', 'Bandara'],
      );
    }
    if (RegExp(
      r'\b(gudang|warehouse|kawasan industri|pabrik|ekspedisi)\b',
      caseSensitive: false,
    ).hasMatch(lower)) {
      return const CategorySearchIntent(
        categoryLabel: 'INDUSTRI & GUDANG',
        osmTags: ['building:warehouse', 'landuse:industrial'],
        synonymQueries: ['Gudang', 'Kawasan Industri'],
      );
    }
    return null;
  }

  /// Klasifikasi kategori tempat dari tag OSM dan nama tempat.
  static String? detectCategory(String? poiName, String hint) {
    final catHint = '$hint ${poiName ?? ''}'.trim().toLowerCase();
    if (catHint.isEmpty) return null;

    if (RegExp(
      r'universitas|kampus|institut|sekolah|politeknik|untag|university|college|school|\bsman?\b|\bsmkn?\b|\bsmpn?\b|\bsdn?\b',
    ).hasMatch(catHint)) {
      return 'KAMPUS / PENDIDIKAN';
    }
    if (RegExp(
      r'hospital|rumah sakit|rsud|klinik|puskesmas|apotek|clinic|pharmacy|doctors',
    ).hasMatch(catHint)) {
      return 'KESEHATAN';
    }
    if (RegExp(
      r'government|townhall|courthouse|post_office|police|kantor kecamatan|kantor kelurahan|kantor desa|balai desa|kantor pos|polsek|polres|balaikota|pemkot|pemkab|kecamatan|kelurahan',
    ).hasMatch(catHint)) {
      return 'PEMERINTAHAN & PUBLIK';
    }
    if (RegExp(
      r'bus_station|station|aerodrome|ferry_terminal|bus_stop|terminal|stasiun|bandara|bandar udara|pelabuhan|halte',
    ).hasMatch(catHint)) {
      return 'TRANSPORTASI';
    }
    if (RegExp(
      r'warehouse|industrial|gudang|kawasan industri|pabrik|ekspedisi|logistik',
    ).hasMatch(catHint)) {
      return 'INDUSTRI & GUDANG';
    }
    if (RegExp(
      r'mall|plaza|supermarket|convenience|market|pasar|alfamart|indomaret|minimarket|toko|shop',
    ).hasMatch(catHint)) {
      return 'PERBELANJAAN & RETAIL';
    }
    if (RegExp(
      r'restaurant|fast_food|cafe|restoran|rumah makan|warung|kafe',
    ).hasMatch(catHint)) {
      return 'KULINER';
    }
    if (RegExp(
      r'office|commercial|gedung|kantor|menara|\bbank\b|\batm\b',
    ).hasMatch(catHint)) {
      return 'PERKANTORAN & BISNIS';
    }
    if (RegExp(
      r'mosque|church|place_of_worship|masjid|gereja|pura|vihara',
    ).hasMatch(catHint)) {
      return 'TEMPAT IBADAH';
    }
    if (RegExp(
      r'hotel|apartemen|apartments|residence|wisma|perumahan|kompleks|residential',
    ).hasMatch(catHint)) {
      return 'HUNIAN / PERUMAHAN';
    }
    return poiName != null && poiName.trim().isNotEmpty ? 'TEMPAT / POI' : null;
  }

  /// Buat maksimal 3 variasi query bertahap dari paling spesifik ke fallback.
  static List<String> buildSearchVariants(String raw) {
    final normalized = normalize(raw);
    if (normalized.isEmpty) return const [];

    final variants = <String>[normalized];

    if (RegExp(r'\brsud\b', caseSensitive: false).hasMatch(normalized)) {
      final expandedRsud = normalized
          .replaceAll(
            RegExp(r'\brsud\b', caseSensitive: false),
            'Rumah Sakit Umum Daerah',
          )
          .trim();
      if (expandedRsud.isNotEmpty &&
          !_containsIgnoreCase(variants, expandedRsud)) {
        variants.add(expandedRsud);
      }
    }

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
        !_containsIgnoreCase(variants, withoutHouseNo)) {
      variants.add(withoutHouseNo);
    }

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
        if (!_containsIgnoreCase(variants, adminClean)) {
          variants.add(adminClean);
        }
      }

      if (cleanedParts.length >= 3) {
        final compact = '${cleanedParts.first}, ${cleanedParts.last}';
        if (!_containsIgnoreCase(variants, compact)) {
          variants.add(compact);
        }
      }
    }

    final trimmedRaw = _cleanPunctuation(
      raw.replaceAll(
        RegExp(
          r'\b(?:terdekat|dekat\s+sini|di\s+sekitar|sekitar)\b',
          caseSensitive: false,
        ),
        '',
      ),
    );
    if (trimmedRaw.isNotEmpty && !_containsIgnoreCase(variants, trimmedRaw)) {
      variants.add(trimmedRaw);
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

  static bool hasValidCoordinates(double lat, double lng) {
    if (!lat.isFinite || !lng.isFinite) return false;
    if (lat == 0.0 && lng == 0.0) return false;
    return lat >= -90.0 && lat <= 90.0 && lng >= -180.0 && lng <= 180.0;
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
      if (!hasValidCoordinates(candidate.latitude, candidate.longitude)) {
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

  /// Filter hasil yang relevan (termasuk toleransi typo) dan urutkan berdasarkan skor.
  static List<Address> filterAndRank(
    List<Address> candidates,
    String rawQuery, {
    double? biasLat,
    double? biasLng,
    int limit = 6,
  }) {
    return filterAndRankWithAlternatives(
      candidates,
      rawQuery,
      biasLat: biasLat,
      biasLng: biasLng,
      limit: limit,
    ).results;
  }

  /// Kembalikan hasil utama dan daftar alternatif terdekat bila hasil tepat kosong.
  static ({List<Address> results, List<Address> alternatives})
  filterAndRankWithAlternatives(
    List<Address> candidates,
    String rawQuery, {
    double? biasLat,
    double? biasLng,
    int limit = 6,
  }) {
    final normalizedQuery = normalize(rawQuery).toLowerCase();
    final tokens = extractMeaningfulTokens(rawQuery);
    final wantsStreet = isStreetOrDetailedQuery(rawQuery);
    final categoryIntent = detectCategoryIntent(rawQuery);

    final strong = <_ScoredAddress>[];
    final relaxed = <_ScoredAddress>[];

    for (final candidate in candidates) {
      final evaluated = _evaluateCandidate(
        candidate,
        normalizedQuery: normalizedQuery,
        tokens: tokens,
        wantsStreet: wantsStreet,
        categoryIntent: categoryIntent,
        biasLat: biasLat,
        biasLng: biasLng,
      );
      if (evaluated == null) continue;
      if (evaluated.isStrong) {
        strong.add(_ScoredAddress(candidate, evaluated.score));
      } else {
        relaxed.add(_ScoredAddress(candidate, evaluated.score));
      }
    }

    strong.sort((a, b) => b.score.compareTo(a.score));
    relaxed.sort((a, b) => b.score.compareTo(a.score));

    final results = strong.take(limit).map((e) => e.address).toList();
    final alternatives = results.isEmpty
        ? relaxed.take(limit).map((e) => e.address).toList()
        : const <Address>[];

    return (results: results, alternatives: alternatives);
  }

  static ({double score, bool isStrong})? _evaluateCandidate(
    Address address, {
    required String normalizedQuery,
    required List<String> tokens,
    required bool wantsStreet,
    required CategorySearchIntent? categoryIntent,
    double? biasLat,
    double? biasLng,
  }) {
    if (!hasValidCoordinates(address.latitude, address.longitude)) {
      return null;
    }

    final street = (address.streetName ?? '').toLowerCase();
    final poi = (address.poiName ?? '').toLowerCase();
    final house = (address.houseNumber ?? '').toLowerCase();
    final neighbourhood = (address.neighbourhood ?? '').toLowerCase();
    final village = (address.village ?? '').toLowerCase();
    final district = (address.district ?? '').toLowerCase();
    final city = (address.city ?? '').toLowerCase();
    final province = (address.province ?? '').toLowerCase();
    final postal = (address.postalCode ?? '').toLowerCase();
    final category = (address.category ?? '').toLowerCase();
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
      category,
      formatted,
    ].where((e) => e.isNotEmpty).join(' ');

    if (haystack.isEmpty) return null;

    final haystackWords = haystack
        .split(RegExp(r'[\s,.\-\/()]+'))
        .where((w) => w.isNotEmpty)
        .toList();

    double score = 0;
    int exactMatches = 0;
    int fuzzyMatches = 0;
    final categoryMatched =
        categoryIntent != null &&
        category.isNotEmpty &&
        category == categoryIntent.categoryLabel.toLowerCase();

    if (tokens.isNotEmpty) {
      double weightedMatched = 0;
      int primaryMatches = 0;

      for (final token in tokens) {
        double weight = 0;
        if (haystack.contains(token)) {
          weight = 1.0;
          exactMatches++;
        } else {
          weight = _bestFuzzyWordMatch(token, haystackWords);
          if (weight > 0) {
            fuzzyMatches++;
          }
        }

        weightedMatched += weight;

        if (weight > 0 &&
            (_containsOrFuzzy(street, token) ||
                _containsOrFuzzy(poi, token) ||
                _containsOrFuzzy(neighbourhood, token))) {
          primaryMatches++;
        }
      }

      if (weightedMatched <= 0) {
        if (categoryMatched) {
          score += 45.0;
        } else if (categoryIntent != null && category.isNotEmpty) {
          score += 20.0;
        } else {
          return null;
        }
      } else if (categoryMatched) {
        score += 25.0;
      }

      score += (weightedMatched / tokens.length) * 60.0;
      score += primaryMatches * 18.0;

      if (wantsStreet && street.isNotEmpty) {
        score += 20.0;
      }
      if (house.isNotEmpty && tokens.contains(house)) {
        score += 15.0;
      }
    }

    final primary = poi.isNotEmpty ? poi : street;
    if (primary.isNotEmpty && normalizedQuery.isNotEmpty) {
      if (primary == normalizedQuery) {
        score += 35.0;
      } else if (primary.startsWith(normalizedQuery) ||
          normalizedQuery.contains(primary)) {
        score += 20.0;
      }
    }

    if (street.isNotEmpty) score += 2.2;
    if (poi.isNotEmpty) score += 2.2;
    if (village.isNotEmpty) score += 2.2;
    if (district.isNotEmpty) score += 2.2;
    if (city.isNotEmpty) score += 2.2;
    if (province.isNotEmpty) score += 2.2;
    if (postal.isNotEmpty) score += 2.2;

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

    final isStrong =
        categoryMatched ||
        exactMatches > 0 ||
        (fuzzyMatches > 0 && tokens.length <= 2) ||
        (fuzzyMatches / math.max(1, tokens.length) >= 0.5);

    return (score: score, isStrong: isStrong);
  }

  static double _bestFuzzyWordMatch(String token, List<String> words) {
    final len = token.length;
    if (len < 3) return 0.0;

    final maxDist = len >= 7 ? 2 : (len >= 4 ? 1 : 0);
    double best = 0.0;

    for (final word in words) {
      if (word.isEmpty) continue;
      if (word.startsWith(token) || token.startsWith(word)) {
        best = math.max(best, 0.85);
        continue;
      }
      if (maxDist > 0 && (word.length - len).abs() <= maxDist) {
        final dist = _levenshtein(token, word);
        if (dist <= maxDist) {
          best = math.max(best, dist == 1 ? 0.75 : 0.65);
        }
      }
    }
    return best;
  }

  static bool _containsOrFuzzy(String field, String token) {
    if (field.isEmpty) return false;
    if (field.contains(token)) return true;
    final words = field
        .split(RegExp(r'[\s,.\-\/()]+'))
        .where((w) => w.isNotEmpty)
        .toList();
    return _bestFuzzyWordMatch(token, words) > 0;
  }

  static int _levenshtein(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;

    var prev = List<int>.generate(b.length + 1, (i) => i);
    var curr = List<int>.filled(b.length + 1, 0);

    for (int i = 0; i < a.length; i++) {
      curr[0] = i + 1;
      for (int j = 0; j < b.length; j++) {
        final cost = a.codeUnitAt(i) == b.codeUnitAt(j) ? 0 : 1;
        curr[j + 1] = math.min(
          math.min(curr[j] + 1, prev[j + 1] + 1),
          prev[j] + cost,
        );
      }
      final tmp = prev;
      prev = curr;
      curr = tmp;
    }

    return prev[b.length];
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

  static bool _containsIgnoreCase(List<String> list, String target) {
    final lower = target.toLowerCase();
    return list.any((item) => item.toLowerCase() == lower);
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
