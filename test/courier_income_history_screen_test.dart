import 'dart:convert';

import 'package:city_courierapp/screens/courier/ci_word/wallet/riwayat_transaksi_screen.dart';
import 'package:city_courierapp/screens/courier/ci_word/wallet/transaction_detail_screen.dart';
import 'package:city_courierapp/services/wallet/courier_income_calculator.dart';
import 'package:city_courierapp/services/wallet/courier_wallet_v1_service.dart';
import 'package:city_courierapp/services/wallet/wallet_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final fixedNowLocal = DateTime(2026, 12, 6, 11, 0);

  CourierWalletV1Service buildMockIncomeService({
    required List<String> requestedPeriods,
    required List<(String?, String?)> requestedCustomDates,
    bool extraRefreshItem = false,
    int Function()? refreshCounter,
  }) {
    final client = MockClient((req) async {
      final path = req.url.path;

      if (path.endsWith('/v1/courier/wallet/payouts')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'auto_payout_status': {},
              'items': [
                {
                  'id': 90,
                  'reference': 'WD-20261206-01',
                  'owner_type': 'courier',
                  'payout_type': 'courier_manual_withdrawal',
                  'provider': 'mock',
                  'mode': 'sandbox',
                  'is_simulated': true,
                  'channel_code': 'ID_DANA',
                  'account_number_masked': '0812****890',
                  'account_holder_name': 'Kurir Andrew',
                  'amount': 50000,
                  'fee': 0,
                  'net_amount': 50000,
                  'status': 'completed',
                  'status_history': [],
                  'created_at': '2026-12-06T09:00:00+07:00',
                  'completed_at': '2026-12-06T09:05:00+07:00',
                },
              ],
            },
          }),
          200,
        );
      }

      if (path.endsWith('/v1/courier/wallet/earnings-report')) {
        final period = req.url.queryParameters['period'] ?? 'month';
        final startDate = req.url.queryParameters['start_date'];
        final endDate = req.url.queryParameters['end_date'];
        requestedPeriods.add(period);
        requestedCustomDates.add((startDate, endDate));

        final calendarDays = {
          '2026-12-06': {
            'date': '2026-12-06',
            'net_amount': 18000,
            'gross_amount': 20000,
            'orders_count': 2,
          },
          '2026-12-05': {
            'date': '2026-12-05',
            'net_amount': 10500,
            'gross_amount': 12000,
            'orders_count': 1,
          },
        };

        final monthlyBreakdown = [
          {
            'month_key': '2026-12',
            'label': 'Desember 2026',
            'net_amount': 5420000,
            'gross_amount': 6022000,
            'orders_count': 182,
          },
          {
            'month_key': '2026-11',
            'label': 'November 2026',
            'net_amount': 7890000,
            'gross_amount': 8766000,
            'orders_count': 260,
          },
        ];

        final order62 = {
          'id': 62,
          'order_id': 62,
          'reference': 'TRX-20261206-001245',
          'order_number': 'CC62841',
          'tracking_number': 'CC62841',
          'sender_name': 'Daniel Pratama',
          'receiver_name': 'Rina Kusuma',
          'pickup_address': 'Jl. Ngagel Jaya No. 45, Surabaya',
          'delivery_address': 'Jl. Bratang Gede No. 27, Surabaya',
          'gross_amount': 20000,
          'commission_rate': 10.0,
          'commission_amount': 2000,
          'net_amount': 8100,
          'status': 'available',
          'status_label': 'Siap Dicairkan',
          'earned_at': '2026-12-06T10:58:00+07:00',
        };

        final pendingOrder = {
          'id': 63,
          'order_id': 63,
          'reference': 'TRX-20261206-001246',
          'order_number': 'CC62842',
          'tracking_number': 'CC62842',
          'sender_name': 'Budi Santoso',
          'pickup_address': 'Jl. Semolowaru No. 10, Surabaya',
          'delivery_address': 'Jl. Mulyosari No. 88, Surabaya',
          'gross_amount': 11000,
          'commission_rate': 10.0,
          'commission_amount': 1100,
          'net_amount': 9900,
          'status': 'pending',
          'status_label': 'Menunggu Settlement',
          'earned_at': '2026-12-06T10:21:00+07:00',
        };

        final refreshCount = refreshCounter?.call() ?? 0;

        if (period == 'custom' && startDate == '2026-12-03') {
          // Tanggal tanpa transaksi
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'timezone': 'Asia/Jakarta',
                'period': {
                  'type': 'custom',
                  'label': '03 Des 2026',
                  'start_date': '2026-12-03',
                  'end_date': '2026-12-03',
                },
                'summary': {
                  'total_net_earnings': 58730000,
                  'total_gross_earnings': 65255000,
                  'total_commission': 6525000,
                  'commission_rate_percent': 10.0,
                  'today_earnings': 18000,
                  'week_earnings': 28500,
                  'month_earnings': 5420000,
                  'year_earnings': 58730000,
                  'today_orders_count': 2,
                  'completed_orders_count': 2041,
                  'earning_orders_count': 2041,
                  'period_net_earnings': 0,
                  'period_gross_earnings': 0,
                  'period_commission': 0,
                  'period_completed_orders_count': 0,
                  'period_earning_orders_count': 0,
                  'comparison_percent': null,
                  'comparison_label': 'dari periode sebelumnya',
                },
                'wallet': {
                  'available_balance': 50000,
                  'pending_settlement_balance': 9900,
                  'processing_withdrawal_balance': 0,
                  'total_withdrawn': 50000,
                },
                'has_chart_data': false,
                'chart': [],
                'calendar_days': calendarDays,
                'monthly_breakdown': monthlyBreakdown,
                'earnings_history': [],
                'withdrawals_history': [],
              },
            }),
            200,
          );
        }

        if (period == 'custom' && startDate == '2026-12-05') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'timezone': 'Asia/Jakarta',
                'period': {
                  'type': 'custom',
                  'label': '05 Des 2026',
                  'start_date': '2026-12-05',
                  'end_date': '2026-12-05',
                },
                'summary': {
                  'total_net_earnings': 58730000,
                  'total_gross_earnings': 65255000,
                  'total_commission': 6525000,
                  'commission_rate_percent': 10.0,
                  'today_earnings': 18000,
                  'week_earnings': 28500,
                  'month_earnings': 5420000,
                  'year_earnings': 58730000,
                  'today_orders_count': 2,
                  'completed_orders_count': 2041,
                  'earning_orders_count': 2041,
                  'period_net_earnings': 10500,
                  'period_gross_earnings': 12000,
                  'period_commission': 1500,
                  'period_completed_orders_count': 1,
                  'period_earning_orders_count': 1,
                  'comparison_percent': null,
                  'comparison_label': 'dari periode sebelumnya',
                },
                'wallet': {
                  'available_balance': 50000,
                  'pending_settlement_balance': 9900,
                  'processing_withdrawal_balance': 0,
                  'total_withdrawn': 50000,
                },
                'has_chart_data': true,
                'chart': [
                  {
                    'date_key': '2026-12-05 14:00',
                    'label': '14:00',
                    'gross_amount': 12000,
                    'commission_amount': 1500,
                    'net_amount': 10500,
                    'orders_count': 1,
                  },
                ],
                'calendar_days': calendarDays,
                'monthly_breakdown': monthlyBreakdown,
                'earnings_history': [
                  {
                    'id': 61,
                    'order_id': 61,
                    'reference': 'TRX-20261205-001100',
                    'order_number': 'CC64871',
                    'tracking_number': 'CC64871',
                    'sender_name': 'Tari Wulandari',
                    'pickup_address': 'Jl. Darmo No. 1, Surabaya',
                    'delivery_address': 'Jl. Basuki Rahmat No. 9, Surabaya',
                    'gross_amount': 12000,
                    'commission_rate': 10.0,
                    'commission_amount': 1500,
                    'net_amount': 10500,
                    'status': 'available',
                    'status_label': 'Siap Dicairkan',
                    'earned_at': '2026-12-05T14:12:00+07:00',
                  },
                ],
                'withdrawals_history': [],
              },
            }),
            200,
          );
        }

        final (periodNet, ordersCount, compPct, compLbl, chart) =
            switch (period) {
              'month' => (
                  5420000,
                  182,
                  18.4,
                  'dari bulan lalu',
                  [
                    {
                      'date_key': '2026-12-05',
                      'label': '5',
                      'gross_amount': 12000,
                      'commission_amount': 1500,
                      'net_amount': 10500,
                      'orders_count': 1,
                    },
                    {
                      'date_key': '2026-12-06',
                      'label': '6',
                      'gross_amount': 350000,
                      'commission_amount': 30000,
                      'net_amount': 320000,
                      'orders_count': 10,
                    },
                  ],
                ),
              'year' => (
                  58730000,
                  2041,
                  24.1,
                  'dari tahun lalu',
                  [
                    {
                      'date_key': '2026-10',
                      'label': 'Okt',
                      'gross_amount': 9350000,
                      'commission_amount': 930000,
                      'net_amount': 8420000,
                      'orders_count': 280,
                    },
                    {
                      'date_key': '2026-11',
                      'label': 'Nov',
                      'gross_amount': 8766000,
                      'commission_amount': 876000,
                      'net_amount': 7890000,
                      'orders_count': 260,
                    },
                    {
                      'date_key': '2026-12',
                      'label': 'Des',
                      'gross_amount': 6022000,
                      'commission_amount': 602000,
                      'net_amount': 5420000,
                      'orders_count': 182,
                    },
                  ],
                ),
              _ => (
                  extraRefreshItem && refreshCount > 1 ? 195000 : 186500,
                  extraRefreshItem && refreshCount > 1 ? 8 : 7,
                  12.6,
                  'dari kemarin',
                  [
                    {
                      'date_key': '2026-12-06 08:00',
                      'label': '08:00',
                      'gross_amount': 20000,
                      'commission_amount': 2000,
                      'net_amount': 18000,
                      'orders_count': 1,
                    },
                    {
                      'date_key': '2026-12-06 10:00',
                      'label': '10:00',
                      'gross_amount': 46000,
                      'commission_amount': 4000,
                      'net_amount': 42000,
                      'orders_count': 2,
                    },
                  ],
                ),
            };

        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'timezone': 'Asia/Jakarta',
              'period': {
                'type': period,
                'label': period,
                'start_date': '2026-12-01',
                'end_date': '2026-12-31',
              },
              'summary': {
                'total_net_earnings': 58730000,
                'total_gross_earnings': 65255000,
                'total_commission': 6525000,
                'commission_rate_percent': 10.0,
                'today_earnings': 186500,
                'week_earnings': 500000,
                'month_earnings': 5420000,
                'year_earnings': 58730000,
                'today_orders_count': 7,
                'completed_orders_count': 2041,
                'earning_orders_count': 2041,
                'period_net_earnings': periodNet,
                'period_gross_earnings': periodNet,
                'period_commission': 2000,
                'period_completed_orders_count': ordersCount,
                'period_earning_orders_count': ordersCount,
                'comparison_percent': compPct,
                'comparison_label': compLbl,
              },
              'wallet': {
                'available_balance': 50000,
                'pending_settlement_balance': 9900,
                'processing_withdrawal_balance': 0,
                'total_withdrawn': 50000,
              },
              'has_chart_data': true,
              'chart': chart,
              'calendar_days': calendarDays,
              'monthly_breakdown': monthlyBreakdown,
              'earnings_history': [order62, pendingOrder],
              'withdrawals_history': [],
            },
          }),
          200,
        );
      }

      return http.Response('{}', 404);
    });

    return CourierWalletV1Service(
      client: client,
      baseUrl: 'https://example.test/api',
      tokenReader: () async => 'test-token',
    );
  }

  group('CourierIncomeCalculator — Perhitungan Akurat & Deduplikasi WIB', () {
    test(
      'mengabaikan penarikan, gagal, dan duplikat serta mengelompokkan tanggal WIB',
      () {
        final items = [
          WalletHistoryItem(
            id: 'ern-10',
            kind: 'earning',
            title: 'Pendapatan Order #10',
            amount: 8100,
            status: 'success',
            statusLabel: 'Berhasil',
            orderId: 10,
            reference: 'REF-10',
            createdAt: DateTime.utc(2026, 12, 5, 20, 0), // 06 Des 03:00 WIB
          ),
          // Duplikat orderId 10 -> wajib diabaikan
          WalletHistoryItem(
            id: 'tx-dup-10',
            kind: 'earning',
            title: 'Pendapatan Order #10',
            amount: 8100,
            status: 'success',
            statusLabel: 'Berhasil',
            orderId: 10,
            reference: 'REF-10-DUP',
            createdAt: DateTime.utc(2026, 12, 5, 20, 0),
          ),
          // Transaksi gagal -> tidak boleh dihitung pendapatan
          WalletHistoryItem(
            id: 'ern-11',
            kind: 'earning',
            title: 'Pendapatan Order #11',
            amount: 15000,
            status: 'failed',
            statusLabel: 'Gagal',
            orderId: 11,
            createdAt: DateTime.utc(2026, 12, 6, 3, 0),
          ),
          // Penarikan saldo -> tidak boleh dihitung pendapatan
          WalletHistoryItem(
            id: 'po-99',
            kind: 'withdrawal',
            title: 'Penarikan ke DANA',
            amount: -50000,
            status: 'success',
            statusLabel: 'Berhasil',
            createdAt: DateTime.utc(2026, 12, 6, 4, 0),
          ),
        ];

        final deduped = CourierIncomeCalculator.deduplicateAndSort(items);
        expect(deduped.length, 3);

        final report = CourierIncomeCalculator.buildFallbackReport(
          allItems: deduped,
          period: IncomePeriodFilter.today,
          now: DateTime.utc(2026, 12, 6, 4, 0), // 11:00 WIB pada 06 Des 2026
        );

        expect(report.periodNetEarnings, 8100);
        expect(report.periodCompletedOrdersCount, 1);
        expect(report.calendarDays['2026-12-06']?.netAmount, 8100);
      },
    );
  });

  group('Riwayat Pendapatan & Detail Pendapatan — Skenario 1-15', () {
    testWidgets(
      'menampilkan Hari Ini, berpindah ke Bulan Ini & Tahun Ini, memilih tanggal isi vs kosong, filter status, detail transaksi, dan refresh tanpa duplikasi',
      (tester) async {
        final requestedPeriods = <String>[];
        final requestedCustomDates = <(String?, String?)>[];
        int calls = 0;

        final v1Service = buildMockIncomeService(
          requestedPeriods: requestedPeriods,
          requestedCustomDates: requestedCustomDates,
          extraRefreshItem: true,
          refreshCounter: () {
            calls++;
            return calls;
          },
        );

        await tester.pumpWidget(
          MaterialApp(
            home: RiwayatTransaksiScreen(
              v1Service: v1Service,
              historyFetcher: ({int page = 1, String? filter, String? status}) async =>
                  {'success': true, 'items': <WalletHistoryItem>[], 'hasMore': false},
              clock: () => fixedNowLocal,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Skenario 1 & 2: Halaman Riwayat Pendapatan + Ringkasan Hari Ini
        expect(find.text('Riwayat Pendapatan'), findsNWidgets(2));
        expect(find.text('Rp 186.500'), findsOneWidget);
        expect(find.text('7'), findsOneWidget);
        expect(find.textContaining('+12,6% dari kemarin'), findsOneWidget);
        expect(find.text('Grafik Pendapatan (Hari Ini)'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Pendapatan Order #CC62841'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Pendapatan Order #CC62841'), findsOneWidget);

        // Filter Status Menunggu -> hanya order pending yang muncul
        await tester.tap(find.byKey(const Key('income_status_filter_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Menunggu').last);
        await tester.pumpAndSettle();
        expect(find.text('Pendapatan Order #CC62842'), findsOneWidget);
        expect(find.text('Pendapatan Order #CC62841'), findsNothing);

        // Reset filter status ke Semua
        await tester.tap(find.byKey(const Key('income_status_filter_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Semua').last);
        await tester.pumpAndSettle();
        expect(find.text('Pendapatan Order #CC62841'), findsOneWidget);

        // Skenario 3 & 4: Pilih Bulan Ini
        await tester.tap(find.byKey(const Key('period_chip_month')));
        await tester.pumpAndSettle();
        expect(requestedPeriods.last, 'month');
        await tester.scrollUntilVisible(
          find.text('Rp 5.420.000'),
          -200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Rp 5.420.000'), findsWidgets);
        expect(find.text('182'), findsOneWidget);
        expect(find.text('Grafik Pendapatan (Bulan Ini)'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Pendapatan per Bulan'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Pendapatan per Bulan'), findsOneWidget);

        // Skenario 5 & 6: Pilih Tahun Ini
        await tester.tap(find.byKey(const Key('period_chip_year')));
        await tester.pumpAndSettle();
        expect(requestedPeriods.last, 'year');
        await tester.scrollUntilVisible(
          find.text('Rp 58.730.000'),
          -200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Rp 58.730.000'), findsOneWidget);
        expect(find.text('2.041'), findsOneWidget);
        expect(find.text('Grafik Pendapatan (Tahun Ini)'), findsOneWidget);

        // Skenario 7, 8, 9: Buka Kalender & pilih tanggal yang memiliki transaksi (05 Des 2026)
        await tester.tap(find.byKey(const Key('period_chip_custom')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('calendar_day_2026-12-05')));
        await tester.pumpAndSettle();
        expect(requestedPeriods.last, 'custom');
        expect(requestedCustomDates.last, ('2026-12-05', '2026-12-05'));
        await tester.scrollUntilVisible(
          find.text('Pendapatan Order #CC64871'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Pendapatan Order #CC64871'), findsOneWidget);

        // Skenario 10 & 11: Pilih tanggal tanpa transaksi (03 Des 2026) -> tampil kondisi kosong
        await tester.drag(find.byType(Scrollable).first, const Offset(0, 800));
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const Key('calendar_day_2026-12-03')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('calendar_day_2026-12-03')));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.byKey(const Key('income_chart_empty_state')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.byKey(const Key('income_chart_empty_state')), findsOneWidget);
        await tester.scrollUntilVisible(
          find.byKey(const Key('income_empty_state')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.byKey(const Key('income_empty_state')), findsOneWidget);

        // Kembalikan ke Hari Ini melalui tombol Hari Ini pada kalender, lalu buka Detail Transaksi (Skenario 12 & 13)
        await tester.tap(find.byKey(const Key('period_chip_today')));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('Pendapatan Order #CC62841'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Pendapatan Order #CC62841'));
        await tester.pumpAndSettle();

        expect(find.byType(TransactionDetailScreen), findsOneWidget);
        expect(find.text('Detail Pendapatan'), findsOneWidget);
        expect(find.text('Pendapatan Diterima'), findsOneWidget);
        expect(find.text('TRX-20261206-001245'), findsOneWidget);
        expect(find.text('CC62841'), findsOneWidget);
        expect(find.text('Daniel Pratama'), findsOneWidget);
        expect(find.text('Jl. Ngagel Jaya No. 45, Surabaya'), findsOneWidget);
        expect(find.text('Jl. Bratang Gede No. 27, Surabaya'), findsOneWidget);
        expect(find.text('Rp 20.000'), findsOneWidget);
        expect(find.text('-Rp 2.000'), findsOneWidget);
        expect(find.text('Rp 8.100'), findsWidgets);

        // Tutup detail -> Skenario 14 & 15: Refresh tanpa duplikasi
        await tester.tap(find.text('Selesai'));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('income_refresh_button')));
        await tester.pumpAndSettle();

        expect(find.text('Pendapatan Order #CC62841'), findsOneWidget);
      },
    );
  });
}
