import 'dart:convert';
import 'package:city_courierapp/models/review/courier_review_model.dart';
import 'package:city_courierapp/services/api_service.dart';
import 'package:city_courierapp/services/token_store.dart';
import 'package:http/http.dart' as http;

class ReviewService {
  final http.Client _client;
  final String _baseUrl;
  final Future<String?> Function() _tokenReader;

  ReviewService({
    http.Client? client,
    String? baseUrl,
    Future<String?> Function()? tokenReader,
  })  : _client = client ?? http.Client(),
        _baseUrl = baseUrl ?? ApiService.baseUrl,
        _tokenReader = tokenReader ?? TokenStore.read;

  static final ReviewService instance = ReviewService();

  Future<Map<String, String>> _headers() async {
    final token = await _tokenReader();
    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  /// Customer mengirim ulasan & rating 1–5 untuk pesanan yang telah selesai.
  Future<Map<String, dynamic>> submitShipmentReview({
    required int shipmentId,
    required int rating,
    String? comment,
  }) async {
    try {
      final response = await _client.post(
        Uri.parse('$_baseUrl/shipments/$shipmentId/review'),
        headers: await _headers(),
        body: jsonEncode({
          'rating': rating,
          if (comment != null && comment.trim().isNotEmpty)
            'comment': comment.trim(),
        }),
      );

      final decoded = _decodeJson(response.body);
      if (response.statusCode >= 200 &&
          response.statusCode < 300 &&
          decoded['success'] == true) {
        final data = decoded['data'] is Map
            ? Map<String, dynamic>.from(decoded['data'] as Map)
            : <String, dynamic>{};
        return {
          'success': true,
          'message':
              decoded['message']?.toString() ?? 'Ulasan berhasil disimpan.',
          'review': data['review'] is Map
              ? CourierReviewModel.fromJson(
                  Map<String, dynamic>.from(data['review'] as Map),
                )
              : null,
          'courier_rating': data['courier_rating'],
        };
      }

      return {
        'success': false,
        'status_code': response.statusCode,
        'error_code': decoded['error_code']?.toString(),
        'message': decoded['message']?.toString() ??
            'Gagal mengirim ulasan (HTTP ${response.statusCode}).',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Gagal terhubung ke server: $e',
      };
    }
  }

  /// Customer membaca status & isi ulasan pada pesanan tertentu.
  Future<Map<String, dynamic>> getShipmentReview(int shipmentId) async {
    try {
      final response = await _client.get(
        Uri.parse('$_baseUrl/shipments/$shipmentId/review'),
        headers: await _headers(),
      );

      final decoded = _decodeJson(response.body);
      if (response.statusCode == 200 && decoded['success'] == true) {
        final data = decoded['data'] is Map
            ? Map<String, dynamic>.from(decoded['data'] as Map)
            : <String, dynamic>{};
        return {
          'success': true,
          'has_reviewed': data['has_reviewed'] == true,
          'can_review': data['can_review'] == true,
          'review': data['review'] is Map
              ? CourierReviewModel.fromJson(
                  Map<String, dynamic>.from(data['review'] as Map),
                )
              : null,
          'courier': data['courier'],
        };
      }

      return {
        'success': false,
        'message': decoded['message']?.toString() ?? 'Gagal memuat ulasan.',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Gagal memuat ulasan: $e',
      };
    }
  }

  /// Courier membaca ringkasan rating & daftar ulasan yang diterimanya.
  Future<Map<String, dynamic>> getCourierReviews({
    int page = 1,
    int perPage = 15,
    int? ratingFilter,
  }) async {
    try {
      final query = <String, String>{
        'page': '$page',
        'per_page': '$perPage',
        if (ratingFilter != null && ratingFilter >= 1 && ratingFilter <= 5)
          'rating': '$ratingFilter',
      };
      final uri = Uri.parse('$_baseUrl/courier/reviews')
          .replace(queryParameters: query);

      final response = await _client.get(uri, headers: await _headers());
      final decoded = _decodeJson(response.body);

      if (response.statusCode == 200 && decoded['success'] == true) {
        final data = decoded['data'] is Map
            ? Map<String, dynamic>.from(decoded['data'] as Map)
            : <String, dynamic>{};
        return {
          'success': true,
          'data': CourierReviewSummaryModel.fromJson(data),
        };
      }

      return {
        'success': false,
        'status_code': response.statusCode,
        'message': decoded['message']?.toString() ??
            'Gagal memuat data ulasan kurir.',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Gagal memuat data ulasan: $e',
      };
    }
  }

  Map<String, dynamic> _decodeJson(String body) {
    try {
      final raw = jsonDecode(body);
      if (raw is Map<String, dynamic>) return raw;
    } catch (_) {}
    return <String, dynamic>{};
  }
}
