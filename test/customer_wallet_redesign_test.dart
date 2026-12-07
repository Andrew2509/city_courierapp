import 'dart:convert';

import 'package:city_courierapp/screens/wallet/customer_refund_screen.dart';
import 'package:city_courierapp/screens/wallet/customer_wallet_dashboard_screen.dart';
import 'package:city_courierapp/screens/wallet/topup_amount_screen.dart';
import 'package:city_courierapp/screens/wallet/topup_instruction_screen.dart';
import 'package:city_courierapp/screens/wallet/topup_status_screen.dart';
import 'package:city_courierapp/screens/wallet/wallet_payment_confirmation_screen.dart';
import 'package:city_courierapp/screens/wallet/wallet_transaction_detail_screen.dart';
import 'package:city_courierapp/screens/wallet/wallet_transactions_screen.dart';
import 'package:city_courierapp/services/wallet/customer_wallet_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'CustomerWalletDashboardScreen navigates to redesigned Riwayat & Detail Transaksi with filtering',
    (tester) async {
      String? lastTypeFilter;
      final allTxs = [
        {
          'id': 101,
          'type': 'topup',
          'direction': 'credit',
          'amount': 150000,
          'signed_amount': 150000,
          'balance_before': 100000,
          'balance_after': 250000,
          'status': 'completed',
          'reference_id': 'TOPUP-101',
          'description': 'Top-up Saldo QRIS',
          'mode': 'sandbox',
        },
        {
          'id': 102,
          'type': 'payment',
          'direction': 'debit',
          'amount': 35000,
          'signed_amount': -35000,
          'balance_before': 250000,
          'balance_after': 215000,
          'status': 'completed',
          'reference_id': 'PAY-102',
          'description': 'Pembayaran Order CC-01',
          'mode': 'sandbox',
        },
      ];

      final client = MockClient((req) async {
        final path = req.url.path;
        if (path.endsWith('/v1/customer/wallet') && req.method == 'GET') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'wallet_id': 1,
                'wallet_type': 'customer',
                'currency': 'IDR',
                'status': 'active',
                'is_frozen': false,
                'available_balance': 215000,
                'pending_balance': 0,
                'reserved_balance': 0,
                'total_credited': 250000,
                'total_debited': 35000,
                'mode': 'sandbox',
                'is_sandbox_or_demo': true,
                'active_payment_provider': 'mock',
                'topup_provider_enabled': true,
                'withdrawal_policy': {
                  'enabled': true,
                  'provider_enabled': true,
                  'min_amount_idr': 10000,
                  'max_amount_idr': 5000000,
                },
                'topup_policy': {
                  'min_amount_idr': 10000,
                  'max_amount_idr': 10000000,
                },
              },
            }),
            200,
          );
        }

        if (path.endsWith('/v1/customer/wallet/transactions') &&
            req.method == 'GET') {
          final type = req.url.queryParameters['type'];
          lastTypeFilter = type;
          final filtered = type == null
              ? allTxs
              : allTxs.where((e) => e['type'] == type).toList();
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'items': filtered,
                'pagination': {
                  'current_page': 1,
                  'last_page': 1,
                  'per_page': 15,
                  'total': filtered.length,
                },
              },
            }),
            200,
          );
        }

        if (path.endsWith('/v1/customer/wallet/transactions/101') &&
            req.method == 'GET') {
          return http.Response(
            jsonEncode({'success': true, 'data': allTxs.first}),
            200,
          );
        }

        return http.Response('{}', 404);
      });

      final service = CustomerWalletService(
        client: client,
        baseUrl: 'https://example.test/api',
        tokenReader: () async => 'cust-token',
      );

      await tester.pumpWidget(
        MaterialApp(home: CustomerWalletDashboardScreen(service: service)),
      );
      await tester.pumpAndSettle();

      expect(find.text('City Wallet Saya'), findsOneWidget);
      expect(find.text('Saldo Tersedia'), findsOneWidget);
      expect(find.text('Rp 215.000'), findsOneWidget);
      expect(find.text('Riwayat Transaksi'), findsOneWidget);
      expect(find.text('Lihat Semua'), findsOneWidget);
      expect(find.text('Riwayat'), findsOneWidget);
      expect(find.text('Rekening'), findsNothing);
      expect(find.text('Tarik Dana'), findsOneWidget);
      expect(find.text('Refund'), findsOneWidget);

      // Uji toggle sembunyikan saldo di City Wallet Saya pelanggan
      await tester.tap(find.byIcon(Icons.visibility_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Rp ••••••'), findsNWidgets(3));
      await tester.tap(find.byIcon(Icons.visibility_off_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Rp 215.000'), findsOneWidget);

      await tester.tap(find.text('Riwayat'));
      await tester.pumpAndSettle();

      expect(find.byType(WalletTransactionsScreen), findsOneWidget);
      expect(find.text('Riwayat Transaksi'), findsOneWidget);
      expect(find.text('Top-up Saldo QRIS'), findsOneWidget);
      expect(find.text('Pembayaran Order CC-01'), findsOneWidget);

      // Filter by Top-Up
      await tester.tap(find.widgetWithText(ChoiceChip, 'Top-Up'));
      await tester.pumpAndSettle();
      expect(lastTypeFilter, 'topup');
      expect(find.text('Top-up Saldo QRIS'), findsOneWidget);
      expect(find.text('Pembayaran Order CC-01'), findsNothing);

      // Open transaction detail
      await tester.tap(find.text('Top-up Saldo QRIS'));
      await tester.pumpAndSettle();

      expect(find.byType(WalletTransactionDetailScreen), findsOneWidget);
      expect(find.text('Detail Transaksi'), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
      expect(find.text('Bukti Transaksi'), findsOneWidget);
      expect(find.text('Transaksi Berhasil'), findsOneWidget);
      expect(find.text('Top-Up Saldo'), findsNWidgets(2));
      expect(find.text('Rincian Transaksi'), findsOneWidget);
      expect(find.text('TOPUP-101'), findsOneWidget);
      expect(find.text('Informasi'), findsOneWidget);
      expect(find.text('Bagikan'), findsOneWidget);
      expect(find.text('Selesai'), findsOneWidget);

      await tester.tap(find.text('Bagikan'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(
        find.text('Rincian transaksi disalin, siap dibagikan.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'CustomerRefundScreen submits refund request with redesigned sticky CTA and refreshes list',
    (tester) async {
      final refunds = <Map<String, dynamic>>[];

      final client = MockClient((req) async {
        final path = req.url.path;
        if (path.endsWith('/v1/customer/wallet/refunds') &&
            req.method == 'GET') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'items': refunds,
                'eligible_shipments': [
                  {
                    'id': 77,
                    'shipment_number': 'SHP-CUST-77',
                    'status': 'paid',
                    'total_cost': 45000,
                  },
                ],
              },
            }),
            200,
          );
        }

        if (path.endsWith('/v1/customer/wallet/refunds') &&
            req.method == 'POST') {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          final created = {
            'id': 501,
            'reference': 'REF-CUST-501',
            'shipment_id': body['shipment_id'],
            'order_id': 900,
            'amount': 45000,
            'status': 'completed',
            'destination': 'wallet',
            'reason': body['reason'],
            'mode': 'sandbox',
            'is_simulated': true,
          };
          refunds.insert(0, created);
          return http.Response(
            jsonEncode({'success': true, 'data': created}),
            201,
          );
        }

        return http.Response('{}', 404);
      });

      final service = CustomerWalletService(
        client: client,
        baseUrl: 'https://example.test/api',
        tokenReader: () async => 'cust-token',
      );

      await tester.pumpWidget(
        MaterialApp(home: CustomerRefundScreen(service: service)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pengajuan Refund'), findsOneWidget);
      expect(find.textContaining('SHP-CUST-77'), findsOneWidget);

      await tester.enterText(
        find.byType(TextField),
        'Kurir batal menjemput paket sesuai jadwal',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Kirim Pengajuan Refund'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.textContaining('REF-CUST-501'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining('REF-CUST-501'), findsOneWidget);
    },
  );

  testWidgets(
    'Redesigned Customer Top-Up flow works end-to-end from TopupAmountScreen to TopupStatusScreen',
    (tester) async {
      final topupPayload = {
        'id': 33,
        'reference': 'TOPUP-REDESIGN-33',
        'provider': 'mock',
        'mode': 'sandbox',
        'is_simulated': true,
        'payment_type': 'va',
        'channel_code': 'BCA_VIRTUAL_ACCOUNT',
        'amount': 100000,
        'fee': 0,
        'net_amount': 100000,
        'status': 'pending',
        'va_number': '88001234999',
        'instructions': ['Buka m-BCA dan masukkan nomor VA.'],
      };

      final client = MockClient((req) async {
        final path = req.url.path;
        if (path.endsWith('/v1/customer/wallet/topups/methods') &&
            req.method == 'GET') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'mode': 'sandbox',
                'is_simulated': true,
                'active_provider': 'mock',
                'provider_enabled': true,
                'methods': [
                  {
                    'channel_code': 'BCA_VIRTUAL_ACCOUNT',
                    'label': 'BCA Virtual Account',
                    'payment_type': 'va',
                    'fee_idr': 0,
                    'provider': 'mock',
                  },
                  {
                    'channel_code': 'QRIS',
                    'label': 'QRIS Instan',
                    'payment_type': 'qris',
                    'fee_idr': 0,
                    'provider': 'mock',
                  },
                ],
              },
            }),
            200,
          );
        }

        if (path.endsWith('/v1/customer/wallet/topups') &&
            req.method == 'POST') {
          return http.Response(
            jsonEncode({'success': true, 'data': topupPayload}),
            201,
          );
        }

        if (path.endsWith('/v1/customer/wallet/topups/33/simulate-paid') &&
            req.method == 'POST') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {...topupPayload, 'status': 'settled'},
            }),
            200,
          );
        }

        return http.Response('{}', 404);
      });

      final service = CustomerWalletService(
        client: client,
        baseUrl: 'https://example.test/api',
        tokenReader: () async => 'cust-token',
      );

      await tester.pumpWidget(
        MaterialApp(home: TopupAmountScreen(service: service)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Top-Up City Wallet'), findsOneWidget);
      expect(find.text('Saldo City Wallet'), findsOneWidget);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Rp 100.000'));
      await tester.pumpAndSettle();

      // Pilih Metode Pembayaran langsung di halaman yang sama
      await tester.ensureVisible(find.text('QRIS Instan').first);
      await tester.pumpAndSettle();
      expect(find.text('Pilih Metode Pembayaran'), findsOneWidget);
      expect(find.text('Konfirmasi Top-Up'), findsOneWidget);
      await tester.tap(find.text('QRIS Instan').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('BCA Virtual Account').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Buat Instruksi Pembayaran'));
      await tester.pumpAndSettle();

      expect(find.byType(TopupInstructionScreen), findsOneWidget);
      expect(find.text('Instruksi Top-Up'), findsOneWidget);
      expect(find.text('88001234999'), findsOneWidget);

      expect(find.text('Simulasikan Pembayaran Berhasil (Sandbox)'), findsNothing);
      await tester.tap(find.text('Simulasikan Pembayaran Berhasil'));
      await tester.pumpAndSettle();

      expect(find.byType(TopupStatusScreen), findsOneWidget);
      expect(find.text('Top-Up Berhasil!'), findsOneWidget);
      expect(find.text('TOPUP-REDESIGN-33'), findsOneWidget);
      expect(find.text('Kembali ke Wallet'), findsOneWidget);
    },
  );

  testWidgets(
    'Redesigned WalletPaymentConfirmationScreen renders clean receipt details, remaining balance, and side-by-side actions without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(360, 760);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const MaterialApp(
          home: WalletPaymentConfirmationScreen(
            reference: 'WALPAY-140',
            amount: 15800,
            remainingBalance: 84200,
            mode: 'sandbox',
            trackingNumber: 'CC-RESI-140',
            senderCity: 'Surabaya',
            receiverCity: 'Sidoarjo',
            vehicle: 'motor',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pembayaran City Wallet'), findsOneWidget);
      expect(find.text('Pembayaran Berhasil'), findsOneWidget);
      expect(find.text('Rp 15.800'), findsOneWidget);
      expect(find.text('City Wallet'), findsOneWidget);
      expect(find.text('Lunas'), findsOneWidget);
      expect(find.text('WALPAY-140'), findsOneWidget);
      expect(find.text('CC-RESI-140'), findsOneWidget);
      expect(find.text('Surabaya → Sidoarjo'), findsOneWidget);
      expect(find.text('Motor'), findsOneWidget);
      expect(find.text('Sandbox'), findsNothing);
      expect(find.text('Sisa Saldo'), findsOneWidget);
      expect(find.text('Rp 84.200'), findsOneWidget);
      expect(find.text('Lacak Pesanan'), findsOneWidget);
      expect(find.text('Kembali ke Beranda'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
