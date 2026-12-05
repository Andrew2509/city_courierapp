import '../../data/models/address_model.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../core/config/map_config.dart';
import 'geocoding_service.dart';

/// Primary geocoding provider using Nominatim (PRD §4).
///
/// Handles forward geocoding (search) and reverse geocoding.
class NominatimGeocodingService implements GeocodingService {
  final http.Client client;
  bool lastRequestFailed = false;

  NominatimGeocodingService({http.Client? client}) : client = client ?? http.Client();

  @override
  Future<List<Address>> searchAddress(
    String query, {
    double? latitude,
    double? longitude,
    int limit = 5,
  }) async {
    lastRequestFailed = false;
    final queryParams = <String, String>{
      'q': query,
      'format': 'json',
      'addressdetails': '1',
      'namedetails': '1',
      'dedupe': '1',
      'limit': limit.toString(),
      'countrycodes': 'id',
    };

    if (latitude != null && longitude != null) {
      // Define a bounding box around the coordinates (~30km) to bias results without locking out other cities
      const delta = 0.30;
      queryParams['viewbox'] =
          '${longitude - delta},${latitude + delta},${longitude + delta},${latitude - delta}';
      queryParams['bounded'] = '0';
    }

    final url = Uri.parse('${MapConfig.nominatimBaseUrl}/search').replace(
      queryParameters: queryParams,
    );

    try {
      final response = await client.get(url, headers: {
        'User-Agent': 'CityCourierApp/1.0 (contact: developer@citycourier.com)',
        'Accept': 'application/json',
        'Accept-Language': 'id,en',
      }).timeout(MapConfig.networkTimeout);

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(utf8.decode(response.bodyBytes));
        return data.map((item) => _mapNominatimToAddress(item)).toList();
      }
      if (response.statusCode >= 500 || response.statusCode == 429) {
        lastRequestFailed = true;
      }
    } catch (e) {
      lastRequestFailed = true;
    }
    return [];
  }

  @override
  Future<Address?> reverseGeocode(double lat, double lng) async {
    lastRequestFailed = false;
    final url = Uri.parse('${MapConfig.nominatimBaseUrl}/reverse').replace(queryParameters: {
      'lat': lat.toString(),
      'lon': lng.toString(),
      'format': 'json',
      'addressdetails': '1',
      'namedetails': '1',
      'zoom': '18',
    });

    try {
      final response = await client.get(url, headers: {
        'User-Agent': 'CityCourierApp/1.0 (contact: developer@citycourier.com)',
        'Accept': 'application/json',
        'Accept-Language': 'id,en',
      }).timeout(MapConfig.networkTimeout);

      if (response.statusCode == 200) {
        final data = json.decode(utf8.decode(response.bodyBytes));
        if (data['error'] != null) return null;
        return _mapNominatimToAddress(data);
      }
      if (response.statusCode >= 500 || response.statusCode == 429) {
        lastRequestFailed = true;
      }
    } catch (e) {
      lastRequestFailed = true;
    }
    return null;
  }

  @override
  Future<Address?> getPlaceDetails(String placeId) async {
    return null;
  }

  Address _mapNominatimToAddress(Map<String, dynamic> data) {
    final addressDetails = data['address'] as Map<String, dynamic>? ?? {};

    // Accurate Indonesian administrative hierarchy mapping:
    // Province = state / province
    // City / Kabupaten = county (Kabupaten) or city / town (Kota)
    // District / Kecamatan = municipality / city_district / district / suburb
    // Village / Kelurahan = village / suburb / quarter / neighbourhood
    final province = addressDetails['state'] ?? addressDetails['province'];
    final county = addressDetails['county'];
    var city = addressDetails['city'] ?? addressDetails['town'] ?? county;
    final district = addressDetails['municipality'] ??
        addressDetails['city_district'] ??
        addressDetails['district'] ??
        addressDetails['subdistrict'] ??
        addressDetails['suburb'];

    // In Indonesian OSM, county is often Kabupaten (e.g. Sidoarjo), while municipality is Kecamatan (e.g. Waru).
    // If city was mapped to district (e.g. Waru) and county exists (Sidoarjo), use county as City.
    if (county != null && district != null && city != null && city.toString().toLowerCase() == district.toString().toLowerCase()) {
      city = county;
    }
    if (city == null && county != null) {
      city = county;
    }

    final village = addressDetails['village'] ??
        addressDetails['suburb'] ??
        addressDetails['quarter'] ??
        addressDetails['hamlet'] ??
        addressDetails['neighbourhood'];

    final rawName = data['name'] ??
        addressDetails['university'] ??
        addressDetails['amenity'] ??
        addressDetails['building'] ??
        addressDetails['shop'] ??
        addressDetails['office'];
    final road = addressDetails['road'] ??
        addressDetails['pedestrian'] ??
        addressDetails['living_street'] ??
        addressDetails['footway'] ??
        addressDetails['path'] ??
        addressDetails['alley'] ??
        addressDetails['residential'];

    String? poiName;
    if (rawName != null && rawName.toString().trim().isNotEmpty) {
      if (road == null || rawName.toString().toLowerCase().trim() != road.toString().toLowerCase().trim()) {
        poiName = rawName.toString().trim();
      }
    }

    String? category;
    final catHint = '${data['type'] ?? ''} ${poiName ?? ''}'.toLowerCase();
    if (catHint.contains('universitas') ||
        catHint.contains('kampus') ||
        catHint.contains('institut') ||
        catHint.contains('sekolah') ||
        catHint.contains('untag') ||
        catHint.contains('university') ||
        catHint.contains('college') ||
        catHint.contains('school')) {
      category = 'KAMPUS / INSTANSI';
    } else if (catHint.contains('hospital') ||
        catHint.contains('rumah sakit') ||
        catHint.contains('klinik') ||
        catHint.contains('puskesmas') ||
        catHint.contains('clinic')) {
      category = 'KESEHATAN';
    } else if (catHint.contains('mall') ||
        catHint.contains('plaza') ||
        catHint.contains('supermarket')) {
      category = 'PUSAT BELANJA';
    } else if (catHint.contains('office') ||
        catHint.contains('gedung') ||
        catHint.contains('kantor') ||
        catHint.contains('bank')) {
      category = 'KANTOR / BISNIS';
    } else if (catHint.contains('mosque') ||
        catHint.contains('church') ||
        catHint.contains('masjid') ||
        catHint.contains('gereja')) {
      category = 'TEMPAT IBADAH';
    } else if (catHint.contains('hotel') ||
        catHint.contains('apartemen') ||
        catHint.contains('residence')) {
      category = 'HUNIAN / PROPERTI';
    } else if (poiName != null) {
      category = 'TEMPAT / POI';
    }

    return Address(
      placeId: data['place_id']?.toString(),
      osmType: data['osm_type'],
      osmId: data['osm_id']?.toString(),
      formattedAddress: data['display_name'] ?? '',
      houseNumber: addressDetails['house_number']?.toString(),
      streetName: road?.toString(),
      neighbourhood: (addressDetails['neighbourhood'] ?? addressDetails['residential'] ?? addressDetails['suburb'])?.toString(),
      village: village,
      district: district,
      city: city,
      province: province,
      postalCode: addressDetails['postcode'],
      country: addressDetails['country'],
      latitude: double.tryParse(data['lat']?.toString() ?? '0') ?? 0.0,
      longitude: double.tryParse(data['lon']?.toString() ?? '0') ?? 0.0,
      locationSource: 'provider',
      poiName: poiName,
      category: category,
    );
  }
}
