import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:city_courierapp/models/wallet/wallet_models.dart';
import 'package:city_courierapp/screens/wallet/customer_wallet_dashboard_screen.dart';
import 'package:city_courierapp/screens/wallet/wallet_transaction_detail_screen.dart';
import 'package:city_courierapp/screens/wallet/wallet_transactions_screen.dart';
import 'package:city_courierapp/services/wallet/customer_wallet_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, dynamic> _walletSummaryPayload({int available = 150000}) => {
      'wallet_id': 11,
      'wallet_type': 'customer',
      'currency': 'IDR',
      'status': 'active',
      'is_frozen': false,
      'available_balance': available,
      'pending_balance': 0,
      'reserved_balance': 0,
      'total_balance': available,
      'total_withdrawn': 25000,
      'total_credited': 200000,
      'total_debited': 50000,
      'mode': 'sandbox',
      'is_sandbox_or_demo': true,
      'active_payment_provider': 'xendit',
      'topup_provider_enabled': true,
      'withdrawal_policy': {
        'enabled': true,
        'provider_enabled': true,
        'min_amount_idr': 10000,
        'max_amount_idr': 5000000,
        'fee_idr': 0,
      },
      'topup_policy': {'min_amount_idr': 10000, 'max_amount_idr': 10000000},
      'security': {'has_transaction_pin': false, 'biometric_enabled': false},
    };

Map<String, dynamic> _txJson({
  required int id,
  required String type,
  required String direction,
  required int amount,
  String status = 'completed',
  String? referenceId,
  String? description,
}) =>
    {
      'id': id,
      'type': type,
      'direction': direction,
      'amount': amount,
      'signed_amount': direction == 'debit' ? -amount : amount,
      'balance_after': 150000,
      'status': status,
      'reference_id': referenceId ?? 'REF-$id',
      'description': description ?? 'Transaksi #$id',
      'mode': 'sandbox',
      'metadata': {'channel': 'DANA'},
      'created_at': '2026-12-06T12:00:00Z',
    };

void main() {
  group('CustomerWalletService.getTransactions & Parsing', () {
    test('rejects missing/empty token cleanly with UNAUTHENTICATED 401 before HTTP', () async {
      int httpCalls = 0;
      final client = MockClient((_) async {
        httpCalls++;
        return http.Response('{}', 200);
      });
      final svc = CustomerWalletService(
        client: client,
        baseUrl: 'https://example.test/api',
        tokenReader: () async => '',
      );

      await expectLater(
        svc.getTransactions(),
        throwsA(
          isA<WalletApiException>()
              .having((e) => e.statusCode, 'statusCode', 401)
              .having((e) => e.errorCode, 'errorCode', 'UNAUTHENTICATED'),
        ),
      );
      expect(httpCalls, 0);
    });

    test('parses standard, empty, missing-data, string-pagination, and list-data responses safely', () async {
      final svc1 = CustomerWalletService(
        client: MockClient((req) async {
          expect(req.headers['Authorization'], 'Bearer tok-123');
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'items': [
                  _txJson(
                    id: 1,
                    type: 'topup',
                    direction: 'credit',
                    amount: 100000,
                    description: 'Top-up QRIS',
                  ),
                ],
                'pagination': {'current_page': '2', 'last_page': '5'},
              },
            }),
            200,
          );
        }),
        baseUrl: 'https://example.test/api',
        tokenReader: () async => 'tok-123',
      );
      final r1 = await svc1.getTransactions(page: 2);
      expect(r1.items.length, 1);
      expect(r1.items.first.description, 'Top-up QRIS');
      expect(r1.currentPage, 2);
      expect(r1.lastPage, 5);

      // Missing data field & list-in-data compatibility
      final svc2 = CustomerWalletService(
        client: MockClient((_) async => http.Response(jsonEncode({'success': true}), 200)),
        baseUrl: 'https://example.test/api',
        tokenReader: () async => 'tok-123',
      );
      final r2 = await svc2.getTransactions();
      expect(r2.items, isEmpty);
      expect(r2.currentPage, 1);

      final svc3 = CustomerWalletService(
        client: MockClient((_) async {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [
                {
                  'id': '9',
                  'type': 'withdrawal',
                  'direction': null,
                  'amount': '-50000',
                  'metadata': '{"channel":"ID_DANA"}',
                },
              ],
            }),
            200,
          );
        }),
        baseUrl: 'https://example.test/api',
        tokenReader: () async => 'tok-123',
      );
      final r3 = await svc3.getTransactions();
      expect(r3.items.length, 1);
      expect(r3.items.first.id, 9);
      expect(r3.items.first.amount, 50000);
      expect(r3.items.first.metadata['channel'], 'ID_DANA');
    });

    test('maps HTTP 401, 403, 404, 422, 500, invalid JSON, timeout, and offline errors explicitly', () async {
      for (final scenario in [
        (code: 401, body: '{"message":"Unauthenticated."}', errCode: 'UNAUTHENTICATED'),
        (
          code: 403,
          body: '{"success":false,"error_code":"CUSTOMER_ROLE_REQUIRED","message":"Khusus customer"}',
          errCode: 'CUSTOMER_ROLE_REQUIRED'
        ),
        (code: 404, body: '{"message":"Not found"}', errCode: 'NOT_FOUND'),
        (code: 422, body: '{"message":"Filter tidak valid"}', errCode: 'VALIDATION_ERROR'),
        (code: 500, body: 'Internal Server Error', errCode: 'SERVER_ERROR'),
        (code: 200, body: '<html>Bad Gateway</html>', errCode: 'PARSE_ERROR'),
      ]) {
        final svc = CustomerWalletService(
          client: MockClient((_) async => http.Response(scenario.body, scenario.code)),
          baseUrl: 'https://example.test/api',
          tokenReader: () async => 'tok',
        );
        await expectLater(
          svc.getTransactions(),
          throwsA(
            isA<WalletApiException>()
                .having((e) => e.errorCode, 'errorCode', scenario.errCode)
                .having((e) => e.statusCode, 'statusCode', scenario.code),
          ),
        );
      }

      final offlineSvc = CustomerWalletService(
        client: MockClient((_) async => throw const SocketException('No internet')),
        baseUrl: 'https://example.test/api',
        tokenReader: () async => 'tok',
      );
      await expectLater(
        offlineSvc.getTransactions(),
        throwsA(isA<WalletApiException>().having((e) => e.errorCode, 'errorCode', 'NETWORK_ERROR')),
      );

      final timeoutSvc = CustomerWalletService(
        client: MockClient((_) async => throw TimeoutException('timeout')),
        baseUrl: 'https://example.test/api',
        tokenReader: () async => 'tok',
      );
      await expectLater(
        timeoutSvc.getTransactions(),
        throwsA(isA<WalletApiException>().having((e) => e.errorCode, 'errorCode', 'PROVIDER_TIMEOUT')),
      );
    });
  });

  group('WalletTransactionsScreen & Dashboard UI States', () {
    testWidgets('WalletTransactionsScreen shows data, pagination, detail screen, empty state, and error retry', (tester) async {
      bool failNext = false;
      final client = MockClient((req) async {
        if (failNext) {
          return http.Response(jsonEncode({'message': 'Server gangguan'}), 500);
        }
        final page = int.tryParse(req.url.queryParameters['page'] ?? '1') ?? 1;
        final type = req.url.queryParameters['type'] ?? 'all';
        if (type == 'refund') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'items': [],
                'pagination': {'current_page': 1, 'last_page': 1},
              },
            }),
            200,
          );
        }
        if (page == 1) {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'items': [
                  _txJson(id: 101, type: 'topup', direction: 'credit', amount: 100000, description: 'Top-up DANA'),
                  _txJson(id: 102, type: 'withdrawal', direction: 'debit', amount: 40000, description: 'Penarikan BCA'),
                ],
                'pagination': {'current_page': 1, 'last_page': 2},
              },
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'items': [
                _txJson(id: 103, type: 'order_payment', direction: 'debit', amount: 15000, description: 'Bayar Ongkir'),
              ],
              'pagination': {'current_page': 2, 'last_page': 2},
            },
          }),
          200,
        );
      });

      final svc = CustomerWalletService(
        client: client,
        baseUrl: 'https://example.test/api',
        tokenReader: () async => 'tok',
      );

      await tester.pumpWidget(MaterialApp(home: WalletTransactionsScreen(service: svc)));
      await tester.pumpAndSettle();

      expect(find.text('Top-up DANA'), findsOneWidget);
      expect(find.text('Penarikan BCA'), findsOneWidget);

      // Load page 2
      await tester.tap(find.text('Muat Lebih Banyak'));
      await tester.pumpAndSettle();
      expect(find.text('Bayar Ongkir'), findsOneWidget);

      // Navigate to detail
      await tester.tap(find.text('Top-up DANA'));
      await tester.pumpAndSettle();
      expect(find.byType(WalletTransactionDetailScreen), findsOneWidget);
      expect(find.text('REF-101'), findsOneWidget);
      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();

      // Empty state via filter
      await tester.tap(find.text('Refund'));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada transaksi wallet'), findsOneWidget);

      // Error state + retry via refresh
      failNext = true;
      await tester.tap(find.byTooltip('Muat ulang'));
      await tester.pumpAndSettle();
      expect(find.text('Coba Lagi'), findsOneWidget);

      failNext = false;
      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada transaksi wallet'), findsOneWidget);
    });

    testWidgets('CustomerWalletDashboardScreen catches parallel getWallet & getTransactions failures without Unhandled Exception', (tester) async {
      // Skenario 1: getWallet gagal terlebih dahulu sementara getTransactions gagal belakangan -> tidak boleh ada unhandled async crash
      bool failTxOnly = false;
      final client = MockClient((req) async {
        if (req.url.path.endsWith('/transactions')) {
          await Future.delayed(const Duration(milliseconds: 50));
          return http.Response(
            jsonEncode({'success': false, 'message': 'Riwayat transaksi gagal dimuat'}),
            500,
          );
        }
        if (!failTxOnly) {
          return http.Response(
            jsonEncode({'success': false, 'message': 'Sesi login Anda telah berakhir.'}),
            401,
          );
        }
        return http.Response(
          jsonEncode({'success': true, 'data': _walletSummaryPayload()}),
          200,
        );
      });

      final svc = CustomerWalletService(
        client: client,
        baseUrl: 'https://example.test/api',
        tokenReader: () async => 'tok',
      );

      await tester.pumpWidget(MaterialApp(home: CustomerWalletDashboardScreen(service: svc)));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Sesi login Anda telah berakhir.'), findsOneWidget);

      // Skenario 2: getWallet berhasil namun getTransactions gagal -> saldo tetap tampil + error riwayat & tombol Coba Lagi
      failTxOnly = true;
      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Rp 150.000'), findsOneWidget);
      expect(find.text('Riwayat transaksi gagal dimuat'), findsOneWidget);
      expect(find.text('Coba Lagi'), findsOneWidget);
    });
  });
}
