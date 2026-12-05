import 'dart:convert';

import 'package:city_courierapp/models/shipping/shipment_model.dart';
import 'package:city_courierapp/screens/courier/ci_word/profile/driver_reviews_screen.dart';
import 'package:city_courierapp/screens/courier/ci_word/wallet/courier_earnings_overview_screen.dart';
import 'package:city_courierapp/screens/history/shipping_history_screen.dart';
import 'package:city_courierapp/screens/home/shipping/confirmation_screen.dart';
import 'package:city_courierapp/screens/home/tracking/widgets/courier_review_section.dart';
import 'package:city_courierapp/services/review_service.dart';
import 'package:city_courierapp/services/wallet/courier_wallet_v1_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Fitur 1 — Identitas Pengirim vs Kontak Penjemputan', () {
    testWidgets(
      'ConfirmationScreen memisahkan pemilik pesanan (Andi) dan kontak penjemputan (Budi) dalam payload & UI',
      (tester) async {
        Map<String, dynamic>? submittedBody;

        await tester.pumpWidget(
          MaterialApp(
            home: ConfirmationScreen(
              selectedCourier: const {
                'code': 'motor',
                'name': 'Motor',
                'service': 'Instant',
                'price': 20000,
                'duration': '30–60 menit',
              },
              itemDeskripsi: 'Dokumen Kontrak',
              itemBerat: 1.0,
              itemBeratVolume: 1.0,
              itemJumlah: 1,
              asuransiPengiriman: false,
              packingKayu: false,
              accountOwnerName: 'Andi',
              accountOwnerPhone: '081234567890',
              pickupContactName: 'Budi',
              senderData: const {
                'name': 'Budi',
                'phone': '081211112222',
                'address': 'Jl. Darmo No. 10, Surabaya',
              },
              receiverData: const {
                'name': 'Siti',
                'phone': '081299998888',
                'address': 'Jl. Ahmad Yani No. 5, Sidoarjo',
              },
              postShipmentFn: (endpoint, body) async {
                submittedBody = body;
                return {'success': false, 'message': 'Stop after capture'};
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Andi'), findsOneWidget);
        expect(find.text('Kontak Penjemputan: Budi'), findsOneWidget);

        await tester.tap(find.text('Bayar Sekarang'));
        await tester.pumpAndSettle();

        expect(submittedBody, isNotNull);
        expect(submittedBody!['customer_name'], 'Andi');
        expect(submittedBody!['pickup_contact_name'], 'Budi');
        expect(submittedBody!['sender_name'], 'Budi');
      },
    );

    testWidgets(
      'ConfirmationScreen otomatis memakai nama akun (Andi) sebagai kontak penjemputan jika tidak diisi',
      (tester) async {
        Map<String, dynamic>? submittedBody;

        await tester.pumpWidget(
          MaterialApp(
            home: ConfirmationScreen(
              selectedCourier: const {
                'code': 'motor',
                'name': 'Motor',
                'service': 'Instant',
                'price': 15000,
                'duration': '30–60 menit',
              },
              itemDeskripsi: 'Buku',
              itemBerat: 1.0,
              itemBeratVolume: 1.0,
              itemJumlah: 1,
              asuransiPengiriman: false,
              packingKayu: false,
              accountOwnerName: 'Andi',
              accountOwnerPhone: '081234567890',
              pickupContactName: null,
              senderData: const {
                'name': 'Alamat Kantor',
                'phone': '081211112222',
                'address': 'Jl. Tunjungan No. 1, Surabaya',
              },
              receiverData: const {
                'name': 'Rina',
                'phone': '081277776666',
                'address': 'Jl. Basuki Rahmat No. 2, Surabaya',
              },
              postShipmentFn: (endpoint, body) async {
                submittedBody = body;
                return {'success': false, 'message': 'Stop after capture'};
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Kontak Penjemputan: Andi'), findsOneWidget);

        await tester.tap(find.text('Bayar Sekarang'));
        await tester.pumpAndSettle();

        expect(submittedBody, isNotNull);
        expect(submittedBody!['customer_name'], 'Andi');
        expect(submittedBody!['pickup_contact_name'], '');
        expect(submittedBody!['sender_name'], 'Andi');
      },
    );
  });

  group('Fitur 2 — History Customer dengan Filter Status, Empty & Error State', () {
    testWidgets('ShippingHistoryScreen menampilkan filter status lengkap dan memuat data sesuai kategori', (tester) async {
      final requestedStatuses = <String?>[];
      final sampleShipment = ShipmentModel(
        id: 10,
        orderNumber: 'SHP-20261205-0001',
        trackingNumber: 'CC261205ABCD',
        customerName: 'Andi',
        pickupContactName: 'Budi',
        senderName: 'Budi',
        recipientName: 'Siti',
        recipientPhone: '081233334444',
        pickupAddress: 'Jl. Darmo No. 10, Surabaya',
        deliveryAddress: 'Jl. Diponegoro No. 20, Surabaya',
        weight: 2.0,
        totalPrice: 25000,
        status: 'delivered',
        statusLabel: 'Selesai',
        courierName: 'Kurir Joko',
        vehicleType: 'motor',
        deliveredAt: DateTime(2026, 12, 5, 14, 30),
        createdAt: DateTime(2026, 12, 5, 13, 0),
        updatedAt: DateTime(2026, 12, 5, 14, 30),
        canReview: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ShippingHistoryScreen(
            shipmentsFetcher: ({status, search, page = 1, perPage = 15}) async {
              requestedStatuses.add(status);
              if (status == 'cancelled') {
                return {'success': true, 'data': <ShipmentModel>[], 'has_more': false};
              }
              return {
                'success': true,
                'data': [sampleShipment],
                'current_page': 1,
                'last_page': 1,
                'has_more': false,
              };
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Semua'), findsOneWidget);
      expect(find.text('Menunggu'), findsOneWidget);
      expect(find.text('Diproses'), findsOneWidget);
      expect(find.text('Dalam Pengiriman'), findsOneWidget);
      expect(find.text('Selesai'), findsWidgets);
      expect(find.text('Dibatalkan'), findsOneWidget);
      expect(find.text('CC261205ABCD'), findsOneWidget);
      expect(find.text('Kurir Joko'), findsOneWidget);
      expect(find.text('Rp 25.000'), findsOneWidget);
      expect(find.text('Beri Ulasan'), findsOneWidget);

      // Pindah ke filter Dibatalkan -> tampilkan empty state
      final cancelledChip = find.byKey(const Key('customer_history_filter_cancelled'));
      await tester.ensureVisible(cancelledChip);
      await tester.pumpAndSettle();
      await tester.tap(cancelledChip);
      await tester.pumpAndSettle();

      expect(requestedStatuses.last, 'cancelled');
      expect(find.text('Belum ada riwayat (Dibatalkan)'), findsOneWidget);
    });
  });

  group('Fitur 3 — Laporan Pendapatan Courier dengan Filter Periode & Empty Chart', () {
    testWidgets('CourierEarningsOverviewScreen menampilkan laporan aktual, ganti periode, dan empty state tanpa dummy', (tester) async {
      final requestedPeriods = <String>[];
      final client = MockClient((req) async {
        if (req.url.path.endsWith('/earnings-report')) {
          final period = req.url.queryParameters['period'] ?? 'month';
          requestedPeriods.add(period);
          final isEmpty = period == 'today';
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'timezone': 'Asia/Jakarta',
                'period': {
                  'type': period,
                  'label': isEmpty ? 'Hari Ini' : 'Bulan Ini',
                  'start_date': '2026-12-01',
                  'end_date': '2026-12-31',
                },
                'summary': {
                  'total_net_earnings': 90000,
                  'total_gross_earnings': 100000,
                  'total_commission': 10000,
                  'commission_rate_percent': 10.0,
                  'today_earnings': 0,
                  'week_earnings': 45000,
                  'month_earnings': 90000,
                  'today_orders_count': 0,
                  'completed_orders_count': 2,
                  'earning_orders_count': 2,
                  'period_net_earnings': isEmpty ? 0 : 90000,
                  'period_gross_earnings': isEmpty ? 0 : 100000,
                  'period_commission': isEmpty ? 0 : 10000,
                  'period_completed_orders_count': isEmpty ? 0 : 2,
                  'period_earning_orders_count': isEmpty ? 0 : 2,
                },
                'wallet': {
                  'available_balance': 60000,
                  'pending_settlement_balance': 0,
                  'processing_withdrawal_balance': 10000,
                  'total_withdrawn': 20000,
                },
                'has_chart_data': !isEmpty,
                'chart': isEmpty
                    ? []
                    : [
                        {
                          'date_key': 'W1',
                          'label': 'Mgg 1',
                          'gross_amount': 100000,
                          'commission_amount': 10000,
                          'net_amount': 90000,
                          'orders_count': 2,
                        },
                      ],
                'earnings_history': isEmpty
                    ? []
                    : [
                        {
                          'id': 1,
                          'order_id': 11,
                          'reference': 'ERN-11',
                          'order_number': 'SHP-0011',
                          'tracking_number': 'CC26120511',
                          'gross_amount': 50000,
                          'commission_rate': 10.0,
                          'commission_amount': 5000,
                          'net_amount': 45000,
                          'status': 'available',
                          'status_label': 'Siap Dicairkan',
                          'earned_at': '2026-12-05T10:00:00+07:00',
                        },
                      ],
                'withdrawals_history': [],
              },
            }),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      final service = CourierWalletV1Service(
        client: client,
        baseUrl: 'https://example.test/api',
        tokenReader: () async => 'token',
      );

      await tester.pumpWidget(
        MaterialApp(home: CourierEarningsOverviewScreen(service: service)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Laporan Pendapatan'), findsOneWidget);
      expect(find.text('Rp 90.000'), findsWidgets);
      expect(find.text('Rp 60.000'), findsOneWidget); // Saldo tersedia
      expect(find.text('Mgg 1'), findsOneWidget);

      // Pilih periode Hari Ini -> tampilkan empty state grafik (bukan angka dummy)
      await tester.tap(find.byKey(const Key('earnings_period_today')));
      await tester.pumpAndSettle();

      expect(requestedPeriods.last, 'today');
      expect(find.byKey(const Key('earnings_chart_empty_state')), findsOneWidget);
    });
  });

  group('Fitur 4 — Review & Rating Courier (Customer & Courier)', () {
    testWidgets('CourierReviewSection mengirim rating 1–5 dan mengunci form setelah terkirim', (tester) async {
      Map<String, dynamic>? sentPayload;
      final client = MockClient((req) async {
        if (req.url.path.endsWith('/shipments/55/review') && req.method == 'POST') {
          sentPayload = jsonDecode(req.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              'success': true,
              'message': 'Terima kasih! Ulasan Anda berhasil disimpan.',
              'data': {
                'review': {
                  'id': 9,
                  'order_id': 55,
                  'shipment_id': 55,
                  'courier_id': 3,
                  'rating': sentPayload!['rating'],
                  'comment': sentPayload!['comment'],
                  'customer_name': 'Andi',
                  'created_at': '2026-12-05T15:00:00+07:00',
                },
                'courier_rating': {'rating_avg': 5.0, 'rating_count': 1},
              },
            }),
            201,
          );
        }
        return http.Response('{}', 404);
      });

      final reviewSvc = ReviewService(
        client: client,
        baseUrl: 'https://example.test/api',
        tokenReader: () async => 'token',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: CourierReviewSection(
                shipmentId: 55,
                courierName: 'Kurir Joko',
                reviewService: reviewSvc,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Berikan Penilaian untuk Courier'), findsOneWidget);

      // Tombol nonaktif sebelum bintang dipilih
      final submitBefore = tester.widget<ElevatedButton>(
        find.byKey(const Key('btn_submit_review')),
      );
      expect(submitBefore.onPressed, isNull);

      // Pilih 5 bintang + isi komentar + kirim
      await tester.tap(find.byKey(const Key('review_star_5')));
      await tester.enterText(
        find.byKey(const Key('review_comment_field')),
        'Pengiriman cepat dan aman!',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('btn_submit_review')));
      await tester.pumpAndSettle();

      expect(sentPayload?['rating'], 5);
      expect(sentPayload?['comment'], 'Pengiriman cepat dan aman!');
      expect(find.text('Ulasan Terkirim'), findsOneWidget);
      expect(find.byKey(const Key('btn_submit_review')), findsNothing);
    });

    testWidgets('DriverReviewsScreen menampilkan rating rata-rata, distribusi, dan daftar komentar', (tester) async {
      final client = MockClient((req) async {
        if (req.url.path.endsWith('/courier/reviews')) {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'rating_avg': 4.5,
                'rating_count': 2,
                'distribution': {'5': 1, '4': 1, '3': 0, '2': 0, '1': 0},
                'items': [
                  {
                    'id': 1,
                    'order_id': 10,
                    'shipment_id': 10,
                    'courier_id': 3,
                    'rating': 5,
                    'comment': 'Sangat ramah dan tepat waktu!',
                    'customer_name': 'Andi W.',
                    'tracking_number': 'CC26120510',
                    'created_at': '2026-12-05T14:00:00+07:00',
                  },
                ],
                'pagination': {
                  'current_page': 1,
                  'last_page': 1,
                  'per_page': 15,
                  'total': 1,
                },
              },
            }),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      final reviewSvc = ReviewService(
        client: client,
        baseUrl: 'https://example.test/api',
        tokenReader: () async => 'token',
      );

      await tester.pumpWidget(
        MaterialApp(home: DriverReviewsScreen(reviewService: reviewSvc)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Rating & Ulasan'), findsOneWidget);
      expect(find.text('4,5 / 5'), findsOneWidget);
      expect(find.text('2 Ulasan'), findsOneWidget);
      expect(find.text('Andi W.'), findsOneWidget);
      expect(find.text('Sangat ramah dan tepat waktu!'), findsOneWidget);
      expect(find.text('CC26120510'), findsOneWidget);
    });
  });
}
