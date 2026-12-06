import 'dart:convert';

import 'package:city_courierapp/models/wallet/wallet_models.dart';
import 'package:city_courierapp/screens/wallet/customer_withdrawal_screen.dart';
import 'package:city_courierapp/screens/wallet/customer_withdrawal_status_screen.dart';
import 'package:city_courierapp/services/wallet/customer_wallet_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('CustomerWalletSummary parses total_balance, total_withdrawn, and fee_idr', () {
    final summary = CustomerWalletSummary.fromJson({
      'wallet_id': 10,
      'wallet_type': 'customer',
      'currency': 'IDR',
      'status': 'active',
      'is_frozen': false,
      'available_balance': 100000,
      'pending_balance': 0,
      'reserved_balance': 25000,
      'total_balance': 125000,
      'total_withdrawn': 75000,
      'total_credited': 200000,
      'total_debited': 75000,
      'mode': 'sandbox',
      'is_sandbox_or_demo': true,
      'active_payment_provider': 'xendit',
      'withdrawal_policy': {
        'enabled': true,
        'provider_enabled': true,
        'min_amount_idr': 10000,
        'max_amount_idr': 5000000,
        'fee_idr': 2500,
      },
      'topup_policy': {'min_amount_idr': 10000, 'max_amount_idr': 10000000},
      'security': {
        'has_transaction_pin': true,
        'requires_otp_for_destination_change': true,
      },
    });

    expect(summary.effectiveTotalBalance, 125000);
    expect(summary.totalWithdrawn, 75000);
    expect(summary.withdrawalFeeIdr, 2500);
    expect(summary.requiresOtpForDestinationChange, true);
  });

  testWidgets('CustomerWithdrawalScreen computes Biaya Transaksi & Dana Diterima from backend policy', (tester) async {
    final client = MockClient((req) async {
      if (req.url.path.endsWith('/destinations')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'items': [
                {
                  'id': 5,
                  'owner_type': 'customer',
                  'destination_type': 'ewallet',
                  'channel_code': 'ID_DANA',
                  'channel_name': 'DANA',
                  'account_number_masked': '0812****7890',
                  'account_holder_name': 'Budi Santoso',
                  'is_verified': false,
                  'verification_status': 'unverified',
                  'is_default': true,
                  'is_active': true,
                },
              ],
              'supported_channels': {
                'bank': {'ID_BCA': 'Bank BCA'},
                'ewallet': {'ID_DANA': 'DANA'},
              },
            },
          }),
          200,
        );
      }
      if (req.url.path.endsWith('/withdrawals')) {
        return http.Response(jsonEncode({'success': true, 'data': {'items': []}}), 200);
      }
      return http.Response('{}', 404);
    });

    const wallet = CustomerWalletSummary(
      walletId: 10,
      walletType: 'customer',
      currency: 'IDR',
      status: 'active',
      isFrozen: false,
      availableBalance: 200000,
      pendingBalance: 0,
      reservedBalance: 0,
      totalBalance: 200000,
      totalWithdrawn: 0,
      totalCredited: 200000,
      totalDebited: 0,
      mode: 'sandbox',
      isSandboxOrDemo: true,
      activePaymentProvider: 'xendit',
      withdrawalEnabled: true,
      withdrawalMinIdr: 10000,
      withdrawalMaxIdr: 5000000,
      withdrawalFeeIdr: 2500,
      topupMinIdr: 10000,
      topupMaxIdr: 10000000,
    );

    final svc = CustomerWalletService(
      client: client,
      baseUrl: 'https://example.test/api',
      tokenReader: () async => 'token',
    );

    await tester.pumpWidget(
      MaterialApp(home: CustomerWithdrawalScreen(wallet: wallet, service: svc)),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Rp 100.000'));
    await tester.tap(find.text('Rp 100.000'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Dana Diterima'));
    expect(find.text('Biaya Transaksi'), findsOneWidget);
    expect(find.text('Rp 2.500'), findsOneWidget);
    expect(find.text('Dana Diterima'), findsOneWidget);
    expect(find.text('Rp 97.500'), findsOneWidget);
  });

  testWidgets('CustomerWithdrawalStatusScreen refreshes PROCESSING payout into COMPLETED from backend', (tester) async {
    final client = MockClient((req) async {
      if (req.url.path.endsWith('/withdrawals/77')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'id': 77,
              'reference': 'WD-CUST-077',
              'owner_type': 'customer',
              'payout_type': 'customer_withdrawal',
              'provider': 'xendit',
              'mode': 'sandbox',
              'is_simulated': false,
              'channel_code': 'ID_DANA',
              'account_number_masked': '0812****7890',
              'account_holder_name': 'Budi Santoso',
              'amount': 50000,
              'fee': 2500,
              'net_amount': 47500,
              'status': 'completed',
              'provider_reference': 'disb-xendit-077',
              'status_history': [],
            },
          }),
          200,
        );
      }
      return http.Response('{}', 404);
    });

    final initial = PayoutTransactionV1.fromJson({
      'id': 77,
      'reference': 'WD-CUST-077',
      'owner_type': 'customer',
      'payout_type': 'customer_withdrawal',
      'provider': 'xendit',
      'mode': 'sandbox',
      'is_simulated': false,
      'channel_code': 'ID_DANA',
      'account_number_masked': '0812****7890',
      'account_holder_name': 'Budi Santoso',
      'amount': 50000,
      'fee': 2500,
      'net_amount': 47500,
      'status': 'processing',
      'provider_reference': 'disb-xendit-077',
      'status_history': [],
    });

    final svc = CustomerWalletService(
      client: client,
      baseUrl: 'https://example.test/api',
      tokenReader: () async => 'token',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: CustomerWithdrawalStatusScreen(
          initialPayout: initial,
          service: svc,
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Dana Sedang Diproses Otomatis'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Perbarui Status Sekarang'), 200);
    await tester.tap(find.text('Perbarui Status Sekarang'));
    await tester.pumpAndSettle();

    expect(find.text('Penarikan Berhasil Dikirim'), findsOneWidget);
    expect(find.text('disb-xendit-077'), findsOneWidget);
  });
}
