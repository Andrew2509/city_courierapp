import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:city_courierapp/services/api_service.dart';
import 'package:city_courierapp/services/token_store.dart';
import 'package:city_courierapp/models/shipping/shipment_model.dart';

class ShipmentService {
  static String get baseUrl => ApiService.baseUrl;

  static Future<String?> _getToken() async => TokenStore.read();

  static Future<Map<String, String>> _getHeaders() async {
    final token = await _getToken();
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  /// Fetch user shipments with backend status filter (comma-separated supported),
  /// optional search query, and pagination metadata.
  static Future<Map<String, dynamic>> getUserShipments({
    String? status,
    String? search,
    int page = 1,
    int perPage = 20,
  }) async {
    return await _fetchShipmentsForStatus(
      status,
      search: search,
      page: page,
      perPage: perPage,
    );
  }

  /// Internal: fetch shipments from GET /api/shipments with pagination.
  static Future<Map<String, dynamic>> _fetchShipmentsForStatus(
    String? status, {
    String? search,
    int page = 1,
    int perPage = 20,
  }) async {
    try {
      final queryParams = <String, String>{
        'page': page.toString(),
        'per_page': perPage.toString(),
      };
      if (status != null && status.trim().isNotEmpty && status.trim() != 'all') {
        queryParams['status'] = status.trim();
      }
      if (search != null && search.trim().isNotEmpty) {
        queryParams['search'] = search.trim();
      }

      final queryString = Uri(queryParameters: queryParams).query;
      final uri = Uri.parse('$baseUrl/shipments?$queryString');

      final response = await http.get(
        uri,
        headers: await _getHeaders(),
      );

      final dynamic responseData = json.decode(response.body);

      if (response.statusCode == 200 && responseData is Map && responseData['success'] == true) {
        final List<ShipmentModel> shipmentsList = [];
        final data = responseData['data'];
        
        // Laravel Pagination returns data in data['data']
        final List shipmentsData = (data is Map && data.containsKey('data')) 
            ? (data['data'] as List? ?? [])
            : (data is List ? data : []);
        
        final seenIds = <int>{};
        for (var item in shipmentsData) {
          if (item is Map<String, dynamic>) {
            final model = ShipmentModel.fromJson(item);
            if (model.id == 0 || seenIds.add(model.id)) {
              shipmentsList.add(model);
            }
          }
        }

        final int currentPage = (data is Map && data['current_page'] is num)
            ? (data['current_page'] as num).toInt()
            : page;
        final int lastPage = (data is Map && data['last_page'] is num)
            ? (data['last_page'] as num).toInt()
            : 1;
        final int total = (data is Map && data['total'] is num)
            ? (data['total'] as num).toInt()
            : shipmentsList.length;

        return {
          'success': true,
          'data': shipmentsList,
          'current_page': currentPage,
          'last_page': lastPage,
          'total': total,
          'has_more': currentPage < lastPage,
        };
      }
      
      String message = 'Gagal mengambil data';
      if (responseData is Map && responseData.containsKey('message')) {
        message = responseData['message'];
      } else if (responseData is String) {
        message = responseData;
      }
      
      return {'success': false, 'message': message, 'data': <ShipmentModel>[]};
    } catch (e) {
      return {'success': false, 'message': 'Terjadi kesalahan sistem: $e', 'data': <ShipmentModel>[]};
    }
  }

  static Future<Map<String, dynamic>> getShipment(int id) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/shipments/$id'),
        headers: await _getHeaders(),
      );

      final responseData = json.decode(response.body);
      if (response.statusCode == 200 && responseData['success'] == true) {
        return {
          'success': true,
          'data': ShipmentModel.fromJson(responseData['data']),
        };
      }
      return {'success': false, 'message': responseData['message'] ?? 'Gagal mengambil data'};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> getShipmentStats() async {
    try {
      final headers = await _getHeaders();
      
      // Try the dedicated stats endpoint first
      final response = await http.get(
        Uri.parse('$baseUrl/shipments/stats'),
        headers: headers,
      );

      final dynamic responseData = json.decode(response.body);
      if (response.statusCode == 200 && responseData is Map && responseData['success'] == true) {
        return {
          'success': true,
          'data': responseData['data'],
        };
      }
      
      // Fallback: if stats endpoint is not available, compute from shipments list
      if (response.statusCode == 404 || (responseData is Map && responseData['success'] != true)) {
        return await _computeStatsFromShipments(headers);
      }
      
      String message = 'Gagal mengambil statistik';
      if (responseData is Map && responseData.containsKey('message')) {
        message = responseData['message'];
      } else if (responseData is String) {
        message = responseData;
      }
      
      return {'success': false, 'message': message};
    } catch (e) {
      return {'success': false, 'message': 'Terjadi kesalahan statistik: $e'};
    }
  }

  /// Fallback: compute stats by fetching all shipments and counting by status.
  static Future<Map<String, dynamic>> _computeStatsFromShipments(
    Map<String, String> headers,
  ) async {
    try {
      final uri = Uri.parse('$baseUrl/shipments?per_page=200');
      final response = await http.get(uri, headers: headers);
      final dynamic responseData = json.decode(response.body);

      if (response.statusCode != 200 || responseData is! Map) {
        return {'success': false, 'message': 'Gagal mengambil data shipment'};
      }

      final data = responseData['data'];
      final List shipmentsData = (data is Map && data.containsKey('data'))
          ? data['data']
          : (data is List ? data : []);

      final stats = <String, int>{
        'pending': 0,
        'confirmed': 0,
        'assigned': 0,
        'picking_up': 0,
        'picked_up': 0,
        'delivering': 0,
        'in_transit': 0,
        'delivered': 0,
        'cancelled': 0,
      };

      for (var item in shipmentsData) {
        if (item is Map<String, dynamic>) {
          final status = (item['status'] ?? '').toString();
          if (stats.containsKey(status)) {
            stats[status] = stats[status]! + 1;
          }
        }
      }

      return {'success': true, 'data': stats};
    } catch (e) {
      return {'success': false, 'message': 'Gagal menghitung statistik: $e'};
    }
  }

  /// Cancel an active shipment.
  /// Calls POST /api/shipments/{identifier}/cancel directly on the website backend.
  static Future<Map<String, dynamic>> cancelShipment(
    String identifier, {
    String? reason,
  }) async {
    try {
      final headers = await _getHeaders();
      final uri = Uri.parse('$baseUrl/shipments/$identifier/cancel');
      final response = await http
          .post(
            uri,
            headers: headers,
            body: json.encode({
              if (reason != null && reason.trim().isNotEmpty)
                'reason': reason.trim(),
            }),
          )
          // Pembatalan menanyakan status ke Xendit lebih dulu, jadi butuh waktu
          // lebih dari sekadar update database.
          .timeout(const Duration(seconds: 30));

      final dynamic responseData = json.decode(response.body);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return {
          'success': true,
          'message': responseData is Map && responseData['message'] != null
              ? responseData['message'].toString()
              : 'Pesanan berhasil dibatalkan.',
          // Ringkasan transaksi Xendit (status, referensi, hasil pembatalan)
          // supaya layar bisa membedakan pembatalan biasa dari kasus refund.
          'payment': responseData is Map ? responseData['payment'] : null,
          'data': responseData is Map ? responseData['data'] : null,
        };
      }

      return {
        'success': false,
        'status_code': response.statusCode,
        'error_code': responseData is Map ? responseData['error_code']?.toString() : null,
        'minutes_until_pickup': responseData is Map ? responseData['minutes_until_pickup'] : null,
        'payment': responseData is Map ? responseData['payment'] : null,
        'message': responseData is Map && responseData['message'] != null
            ? responseData['message'].toString()
            : 'Gagal membatalkan pesanan (HTTP ${response.statusCode})',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Gagal membatalkan pesanan: $e',
      };
    }
  }
}
