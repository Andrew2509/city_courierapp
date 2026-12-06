import '../../data/models/address_model.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../api_service.dart';
import 'geocoding_service.dart';

/// Geocoding service that proxies through the Laravel backend.
///
/// Backend handles Nominatim → Photon fallback + caching.
/// Flutter just calls the API and receives pre-processed results.
///
/// Architecture:
///   Flutter → Backend API (www.neonflux.my.id/api/geocoding/*)
///            → Nominatim → Photon → merged results
class BackendGeocodingService implements GeocodingService {
  final http.Client client;
  bool lastRequestFailed = false;
  List<Address> lastAlternatives = const [];

  // Backend base URL (same as ApiService)
  static String get _baseUrl => ApiService.baseUrl;

  BackendGeocodingService({http.Client? client})
      : client = client ?? http.Client();

  // ── Search / Forward Geocoding ─────────────────────────────────────
  @override
  Future<List<Address>> searchAddress(
    String query, {
    double? latitude,
    double? longitude,
    int limit = 5,
  }) async {
    return _queryEndpoint(
      '/geocoding/search',
      query,
      latitude: latitude,
      longitude: longitude,
      limit: limit,
    );
  }

  Future<List<Address>> autocompleteAddress(
    String query, {
    double? latitude,
    double? longitude,
    int limit = 6,
  }) async {
    return _queryEndpoint(
      '/geocoding/autocomplete',
      query,
      latitude: latitude,
      longitude: longitude,
      limit: limit,
    );
  }

  Future<List<Address>> _queryEndpoint(
    String path,
    String query, {
    double? latitude,
    double? longitude,
    int limit = 5,
  }) async {
    lastRequestFailed = false;
    lastAlternatives = const [];
    try {
      final queryParams = <String, String>{
        'q': query,
        'limit': limit.toString(),
      };
      if (latitude != null && longitude != null) {
        queryParams['lat'] = latitude.toString();
        queryParams['lng'] = longitude.toString();
      }

      final uri = Uri.parse('$_baseUrl$path').replace(
        queryParameters: queryParams,
      );

      final response = await client
          .get(uri, headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          })
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['data'] != null) {
          final List<dynamic> items = data['data'];
          final List<dynamic> altItems =
              data['alternatives'] is List ? data['alternatives'] : const [];
          lastAlternatives =
              altItems.map((item) => _mapToAddress(item)).toList();
          return items.map((item) => _mapToAddress(item)).toList();
        }
      } else if (response.statusCode >= 500) {
        lastRequestFailed = true;
      }
    } catch (e) {
      lastRequestFailed = true;
    }
    return [];
  }

  // ── Reverse Geocoding ──────────────────────────────────────────────
  @override
  Future<Address?> reverseGeocode(double lat, double lng) async {
    lastRequestFailed = false;
    lastAlternatives = const [];
    try {
      final uri = Uri.parse('$_baseUrl/geocoding/reverse').replace(
        queryParameters: {
          'lat': lat.toString(),
          'lng': lng.toString(),
        },
      );

      final response = await client
          .get(uri, headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          })
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['data'] != null) {
          return _mapToAddress(data['data']);
        }
      } else if (response.statusCode >= 500) {
        lastRequestFailed = true;
      }
    } catch (e) {
      lastRequestFailed = true;
    }
    return null;
  }

  // ── Place Details (not implemented via backend) ─────────────────────
  @override
  Future<Address?> getPlaceDetails(String placeId) async {
    return null;
  }

  // ── Map backend JSON to Address model ──────────────────────────────
  Address _mapToAddress(Map<String, dynamic> data) {
    return Address(
      placeId: data['place_id']?.toString(),
      osmType: data['osm_type']?.toString(),
      osmId: data['osm_id']?.toString(),
      formattedAddress: data['formatted_address']?.toString() ?? '',
      houseNumber: data['house_number']?.toString(),
      streetName: data['street_name']?.toString(),
      neighbourhood: data['neighbourhood']?.toString(),
      village: data['village']?.toString(),
      district: data['district']?.toString(),
      city: data['city']?.toString(),
      province: data['province']?.toString(),
      postalCode: data['postal_code']?.toString(),
      country: data['country']?.toString(),
      latitude: (data['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (data['longitude'] as num?)?.toDouble() ?? 0.0,
      accuracy: (data['accuracy'] as num?)?.toDouble(),
      locationSource: data['location_source']?.toString() ?? 'provider',
      addressDetail: data['address_detail']?.toString(),
      poiName: data['poi_name']?.toString(),
      category: data['category']?.toString(),
    );
  }
}
