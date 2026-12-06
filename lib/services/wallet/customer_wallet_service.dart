import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:city_courierapp/models/wallet/wallet_models.dart';
import 'package:city_courierapp/services/api_service.dart';
import 'package:city_courierapp/services/token_store.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class CustomerWalletService {
  final http.Client _client;
  final String _baseUrl;
  final Future<String?> Function() _tokenReader;
  final Duration _timeout;

  CustomerWalletService({
    http.Client? client,
    String? baseUrl,
    Future<String?> Function()? tokenReader,
    Duration timeout = const Duration(seconds: 20),
  })  : _client = client ?? http.Client(),
        _baseUrl = baseUrl ?? ApiService.baseUrl,
        _tokenReader = tokenReader ?? TokenStore.read,
        _timeout = timeout;

  static final CustomerWalletService instance = CustomerWalletService();

  static String newIdempotencyKey([String prefix = 'cc']) {
    final rand = Random.secure().nextInt(999999);
    return '$prefix-${DateTime.now().microsecondsSinceEpoch}-$rand';
  }

  Future<Map<String, String>> _headers({
    String? idempotencyKey,
    bool requireToken = true,
  }) async {
    String? token;
    try {
      token = await _tokenReader();
    } catch (e) {
      _logSafeError('TOKEN_READ', '/auth', null, 'TOKEN_READ_ERROR', e.toString());
      throw const WalletApiException(
        'Gagal membaca sesi login Anda. Silakan masuk kembali.',
        errorCode: 'UNAUTHENTICATED',
        statusCode: 401,
      );
    }

    final trimmed = token?.trim() ?? '';
    if (requireToken && trimmed.isEmpty) {
      throw const WalletApiException(
        'Sesi login Anda tidak ditemukan atau telah berakhir. Silakan masuk kembali.',
        errorCode: 'UNAUTHENTICATED',
        statusCode: 401,
      );
    }

    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (trimmed.isNotEmpty) 'Authorization': 'Bearer $trimmed',
      if (idempotencyKey != null && idempotencyKey.isNotEmpty)
        'Idempotency-Key': idempotencyKey,
    };
  }

  Uri _v1(String path, [Map<String, String>? query]) {
    return Uri.parse('$_baseUrl/v1/customer/wallet$path').replace(queryParameters: query);
  }

  void _logSafeError(
    String method,
    String path,
    int? statusCode,
    String? errorCode,
    String message,
  ) {
    if (kDebugMode) {
      debugPrint(
        '[CustomerWalletService] $method $path failed '
        '(status=${statusCode ?? '-'}, code=${errorCode ?? '-'}): $message',
      );
    }
  }

  Future<http.Response> _sendRequest(
    String method,
    Uri uri,
    Future<http.Response> Function() executor,
  ) async {
    try {
      return await executor().timeout(_timeout);
    } on WalletApiException {
      rethrow;
    } on TimeoutException {
      _logSafeError(method, uri.path, 504, 'PROVIDER_TIMEOUT', 'Request timeout');
      throw const WalletApiException(
        'Koneksi ke server habis waktu. Periksa jaringan Anda lalu coba lagi.',
        errorCode: 'PROVIDER_TIMEOUT',
        statusCode: 504,
      );
    } on SocketException {
      _logSafeError(method, uri.path, null, 'NETWORK_ERROR', 'No internet connection');
      throw const WalletApiException(
        'Tidak dapat terhubung ke server. Periksa koneksi internet Anda lalu coba lagi.',
        errorCode: 'NETWORK_ERROR',
      );
    } on HandshakeException {
      _logSafeError(method, uri.path, null, 'NETWORK_ERROR', 'TLS handshake failed');
      throw const WalletApiException(
        'Koneksi aman ke server gagal dibuat. Periksa jaringan Anda lalu coba lagi.',
        errorCode: 'NETWORK_ERROR',
      );
    } on http.ClientException {
      _logSafeError(method, uri.path, null, 'NETWORK_ERROR', 'HTTP client connection error');
      throw const WalletApiException(
        'Koneksi jaringan terputus saat menghubungi server. Silakan coba lagi.',
        errorCode: 'NETWORK_ERROR',
      );
    } catch (e) {
      _logSafeError(method, uri.path, null, 'NETWORK_ERROR', e.runtimeType.toString());
      throw const WalletApiException(
        'Terjadi gangguan saat menghubungi layanan City Wallet. Silakan coba lagi.',
        errorCode: 'NETWORK_ERROR',
      );
    }
  }

  int _parseInt(dynamic value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) {
      final parsed = int.tryParse(value.trim());
      if (parsed != null) return parsed;
      final asDouble = double.tryParse(value.trim());
      if (asDouble != null) return asDouble.toInt();
    }
    return fallback;
  }

  Map<String, dynamic> _decodeData(
    http.Response response, {
    String path = '/v1/customer/wallet',
  }) {
    Map<String, dynamic> decoded = {};
    List<dynamic>? rootList;
    bool parseFailed = false;

    if (response.body.isNotEmpty) {
      try {
        final raw = jsonDecode(response.body);
        if (raw is Map<String, dynamic>) {
          decoded = raw;
        } else if (raw is Map) {
          decoded = Map<String, dynamic>.from(raw);
        } else if (raw is List) {
          rootList = raw;
        } else {
          parseFailed = true;
        }
      } catch (_) {
        parseFailed = true;
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (parseFailed) {
        _logSafeError('HTTP', path, response.statusCode, 'PARSE_ERROR', 'Invalid JSON body');
        throw WalletApiException(
          'Format respons dari server tidak valid.',
          errorCode: 'PARSE_ERROR',
          statusCode: response.statusCode,
        );
      }

      if (rootList != null) {
        return {'items': rootList};
      }

      if (decoded['success'] == false) {
        final code = decoded['error_code']?.toString() ?? 'REQUEST_FAILED';
        final msg = (decoded['message'] ?? 'Permintaan ke City Wallet gagal.').toString();
        _logSafeError('HTTP', path, response.statusCode, code, msg);
        throw WalletApiException(
          msg,
          errorCode: code,
          statusCode: response.statusCode,
        );
      }

      final data = decoded['data'];
      if (data is Map<String, dynamic>) return data;
      if (data is Map) return Map<String, dynamic>.from(data);
      if (data is List) return {'items': data};
      if (decoded['items'] is List) return decoded;
      return {};
    }

    final backendCode = decoded['error_code']?.toString();
    final backendMsg = decoded['message']?.toString().trim() ?? '';
    final String errorCode;
    final String message;

    switch (response.statusCode) {
      case 401:
        errorCode = backendCode ?? 'UNAUTHENTICATED';
        message = (backendMsg.isEmpty || backendMsg == 'Unauthenticated.')
            ? 'Sesi login Anda telah berakhir. Silakan masuk kembali.'
            : backendMsg;
      case 403:
        errorCode = backendCode ?? 'FORBIDDEN';
        message = backendMsg.isNotEmpty
            ? backendMsg
            : 'Anda tidak memiliki akses ke fitur Customer Wallet.';
      case 404:
        errorCode = backendCode ?? 'NOT_FOUND';
        message = backendMsg.isNotEmpty
            ? backendMsg
            : 'Data atau endpoint Customer Wallet tidak ditemukan.';
      case 422:
        errorCode = backendCode ?? 'VALIDATION_ERROR';
        message = backendMsg.isNotEmpty
            ? backendMsg
            : 'Parameter permintaan tidak valid.';
      case 429:
        errorCode = backendCode ?? 'RATE_LIMITED';
        message = backendMsg.isNotEmpty
            ? backendMsg
            : 'Terlalu banyak permintaan. Tunggu sebentar lalu coba lagi.';
      default:
        errorCode = backendCode ??
            (response.statusCode >= 500 ? 'SERVER_ERROR' : 'HTTP_ERROR');
        message = backendMsg.isNotEmpty
            ? backendMsg
            : (response.statusCode >= 500
                ? 'Server sedang mengalami gangguan (HTTP ${response.statusCode}). Silakan coba lagi nanti.'
                : 'Permintaan gagal (HTTP ${response.statusCode}).');
    }

    _logSafeError('HTTP', path, response.statusCode, errorCode, message);
    throw WalletApiException(
      message,
      errorCode: errorCode,
      statusCode: response.statusCode,
    );
  }

  Future<CustomerWalletSummary> getWallet() async {
    final uri = _v1('');
    final headers = await _headers();
    final res = await _sendRequest(
      'GET',
      uri,
      () => _client.get(uri, headers: headers),
    );
    return CustomerWalletSummary.fromJson(_decodeData(res, path: uri.path));
  }

  Future<({List<WalletTransactionV1> items, int currentPage, int lastPage})> getTransactions({
    int page = 1,
    int perPage = 15,
    String type = 'all',
    String status = 'all',
  }) async {
    final safePage = page < 1 ? 1 : page;
    final safePerPage = perPage.clamp(1, 50);
    final uri = _v1('/transactions', {
      'page': '$safePage',
      'per_page': '$safePerPage',
      if (type != 'all' && type.trim().isNotEmpty) 'type': type.trim(),
      if (status != 'all' && status.trim().isNotEmpty) 'status': status.trim(),
    });
    final headers = await _headers();
    final res = await _sendRequest(
      'GET',
      uri,
      () => _client.get(uri, headers: headers),
    );
    final data = _decodeData(res, path: uri.path);
    final dynamic rawList = data['items'] ?? data['data'] ?? data['transactions'];
    final List<WalletTransactionV1> items = [];
    if (rawList is List) {
      for (final entry in rawList) {
        if (entry is Map) {
          try {
            items.add(
              WalletTransactionV1.fromJson(Map<String, dynamic>.from(entry)),
            );
          } catch (e) {
            _logSafeError(
              'PARSE',
              uri.path,
              res.statusCode,
              'TX_ITEM_PARSE_SKIPPED',
              e.runtimeType.toString(),
            );
          }
        }
      }
    }

    final dynamic rawPagination = data['pagination'];
    final Map<String, dynamic> pagination = rawPagination is Map
        ? Map<String, dynamic>.from(rawPagination)
        : data;
    final currentPage = _parseInt(pagination['current_page'], fallback: safePage);
    final lastPage = _parseInt(pagination['last_page'], fallback: currentPage);
    return (
      items: items,
      currentPage: currentPage < 1 ? 1 : currentPage,
      lastPage: lastPage < 1 ? 1 : lastPage,
    );
  }

  Future<WalletTransactionV1> getTransactionDetail(int id) async {
    final uri = _v1('/transactions/$id');
    final headers = await _headers();
    final res = await _sendRequest(
      'GET',
      uri,
      () => _client.get(uri, headers: headers),
    );
    return WalletTransactionV1.fromJson(_decodeData(res, path: uri.path));
  }

  Future<TopupMethodsBundle> getTopupMethods() async {
    final res = await _client.get(_v1('/topups/methods'), headers: await _headers());
    return TopupMethodsBundle.fromJson(_decodeData(res));
  }

  Future<TopupTransactionV1> createTopup({
    required int amount,
    required String paymentType,
    required String channelCode,
    String? idempotencyKey,
  }) async {
    final key = idempotencyKey ?? newIdempotencyKey('topup');
    final res = await _client.post(
      _v1('/topups'),
      headers: await _headers(idempotencyKey: key),
      body: jsonEncode({
        'amount': amount,
        'payment_type': paymentType,
        'channel_code': channelCode,
        'idempotency_key': key,
      }),
    );
    return TopupTransactionV1.fromJson(_decodeData(res));
  }

  Future<TopupTransactionV1> getTopupDetail(int id) async {
    final res = await _client.get(_v1('/topups/$id'), headers: await _headers());
    return TopupTransactionV1.fromJson(_decodeData(res));
  }

  Future<TopupTransactionV1> simulateTopupPaid(int id) async {
    final res = await _client.post(_v1('/topups/$id/simulate-paid'), headers: await _headers());
    return TopupTransactionV1.fromJson(_decodeData(res));
  }

  Future<Map<String, dynamic>> payOrderWithWallet({
    int? shipmentId,
    int? orderId,
    String? idempotencyKey,
    String? transactionPin,
  }) async {
    final key = idempotencyKey ?? newIdempotencyKey('walpay');
    final res = await _client.post(
      _v1('/payments'),
      headers: await _headers(idempotencyKey: key),
      body: jsonEncode({
        'shipment_id': ?shipmentId,
        'order_id': ?orderId,
        if (transactionPin != null && transactionPin.isNotEmpty)
          'transaction_pin': transactionPin,
        'idempotency_key': key,
      }),
    );
    return _decodeData(res);
  }

  Future<PayoutDestinationsBundle> getDestinationsBundle() async {
    final res = await _client.get(_v1('/destinations'), headers: await _headers());
    return PayoutDestinationsBundle.fromJson(_decodeData(res));
  }

  Future<List<PayoutDestinationV1>> getDestinations() async {
    return (await getDestinationsBundle()).items;
  }

  Future<DestinationInquiryResult> inquireDestination({
    required String destinationType,
    required String channelCode,
    required String accountNumber,
  }) async {
    final res = await _client.post(
      _v1('/destinations/inquiry'),
      headers: await _headers(),
      body: jsonEncode({
        'destination_type': destinationType,
        'channel_code': channelCode,
        'account_number': accountNumber,
      }),
    );
    return DestinationInquiryResult.fromJson(_decodeData(res));
  }

  Future<PayoutDestinationV1> addDestination({
    required String destinationType,
    required String channelCode,
    required String accountNumber,
    required String accountHolderName,
    bool isDefault = true,
    String? otpCode,
  }) async {
    final res = await _client.post(
      _v1('/destinations'),
      headers: await _headers(),
      body: jsonEncode({
        'destination_type': destinationType,
        'channel_code': channelCode,
        'account_number': accountNumber,
        'account_holder_name': accountHolderName,
        'is_default': isDefault,
        if (otpCode != null && otpCode.isNotEmpty) 'otp_code': otpCode,
      }),
    );
    return PayoutDestinationV1.fromJson(_decodeData(res));
  }

  Future<String> requestDestinationOtp() async {
    final uri = _v1('/destinations/request-otp');
    final headers = await _headers();
    final res = await _sendRequest(
      'POST',
      uri,
      () => _client.post(uri, headers: headers),
    );
    Map<String, dynamic> decoded = {};
    if (res.body.isNotEmpty) {
      try {
        final raw = jsonDecode(res.body);
        if (raw is Map) decoded = Map<String, dynamic>.from(raw);
      } catch (_) {}
    }
    if (res.statusCode >= 200 && res.statusCode < 300 && decoded['success'] == true) {
      return (decoded['message'] ?? 'Kode OTP telah dikirim.').toString();
    }
    throw WalletApiException(
      (decoded['message'] ?? 'Gagal mengirim kode OTP.').toString(),
      errorCode: decoded['error_code']?.toString(),
      statusCode: res.statusCode,
    );
  }

  Future<PayoutDestinationV1> setDefaultDestination(int id, {String? otpCode}) async {
    final res = await _client.patch(
      _v1('/destinations/$id'),
      headers: await _headers(),
      body: jsonEncode({
        'is_default': true,
        if (otpCode != null && otpCode.isNotEmpty) 'otp_code': otpCode,
      }),
    );
    return PayoutDestinationV1.fromJson(_decodeData(res));
  }

  Future<List<PayoutTransactionV1>> getWithdrawals() async {
    final res = await _client.get(_v1('/withdrawals'), headers: await _headers());
    final data = _decodeData(res);
    return (data['items'] as List? ?? [])
        .whereType<Map>()
        .map((e) => PayoutTransactionV1.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<PayoutTransactionV1> getWithdrawalDetail(int id) async {
    final res = await _client.get(
      _v1('/withdrawals/$id'),
      headers: await _headers(),
    );
    return PayoutTransactionV1.fromJson(_decodeData(res));
  }

  Future<List<CustomerWalletNotificationItem>> getNotifications() async {
    final res = await _client.get(
      _v1('/notifications'),
      headers: await _headers(),
    );
    final data = _decodeData(res);
    return (data['items'] as List? ?? [])
        .whereType<Map>()
        .map((e) => CustomerWalletNotificationItem.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<PayoutTransactionV1> requestWithdrawal({
    required int amount,
    required int destinationId,
    String? idempotencyKey,
    String? transactionPin,
  }) async {
    final key = idempotencyKey ?? newIdempotencyKey('wd');
    final res = await _client.post(
      _v1('/withdrawals'),
      headers: await _headers(idempotencyKey: key),
      body: jsonEncode({
        'amount': amount,
        'destination_id': destinationId,
        if (transactionPin != null && transactionPin.isNotEmpty)
          'transaction_pin': transactionPin,
        'idempotency_key': key,
      }),
    );
    return PayoutTransactionV1.fromJson(_decodeData(res));
  }

  Future<({List<RefundTransactionV1> items, List<EligibleRefundShipment> eligibleShipments})> getRefunds() async {
    final res = await _client.get(_v1('/refunds'), headers: await _headers());
    final data = _decodeData(res);
    final items = (data['items'] as List? ?? [])
        .whereType<Map>()
        .map((e) => RefundTransactionV1.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final eligible = (data['eligible_shipments'] as List? ?? [])
        .whereType<Map>()
        .map((e) => EligibleRefundShipment.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    return (items: items, eligibleShipments: eligible);
  }

  Future<RefundTransactionV1> requestRefund({
    required int shipmentId,
    required String reason,
    int? amount,
    String? idempotencyKey,
  }) async {
    final key = idempotencyKey ?? newIdempotencyKey('refund');
    final res = await _client.post(
      _v1('/refunds'),
      headers: await _headers(idempotencyKey: key),
      body: jsonEncode({
        'shipment_id': shipmentId,
        'reason': reason,
        'amount': ?amount,
        'idempotency_key': key,
      }),
    );
    return RefundTransactionV1.fromJson(_decodeData(res));
  }
}
