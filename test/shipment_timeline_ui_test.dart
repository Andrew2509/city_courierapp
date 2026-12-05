import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:city_courierapp/models/shipping/tracking_model.dart';
import 'package:city_courierapp/screens/courier/ci_word/shipment/driver_detail_shipment_screen.dart';
import 'package:city_courierapp/screens/home/tracking/tracking_detail_screen.dart';
import 'package:city_courierapp/widgets/timeline/shipment_timeline_widget.dart';

class _FakeHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _FakeHttpClient();
}

class _FakeHttpClient extends Fake implements HttpClient {
  @override
  bool autoUncompress = true;
  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _FakeHttpClientRequest();
  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async =>
      _FakeHttpClientRequest();
  @override
  void close({bool force = false}) {}
}

class _FakeHttpClientRequest extends Fake implements HttpClientRequest {
  @override
  final HttpHeaders headers = _FakeHttpHeaders();
  @override
  bool followRedirects = true;
  @override
  int maxRedirects = 5;
  @override
  int contentLength = 0;
  @override
  Future<HttpClientResponse> close() async => _FakeHttpClientResponse();
}

class _FakeHttpHeaders extends Fake implements HttpHeaders {
  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {}
  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {}
}

class _FakeHttpClientResponse extends Fake implements HttpClientResponse {
  @override
  int get statusCode => 200;
  @override
  int get contentLength => 0;
  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;
  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return const Stream<List<int>>.empty().listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }
}

void main() {
  setUpAll(() {
    HttpOverrides.global = _FakeHttpOverrides();
  });

  group('ShipmentTimelineWidget - Semantic Colors, Deduplication & States', () {
    testWidgets(
      '1. Pesanan sedang dalam perjalanan menampilkan hijau (selesai), oranye (aktif), biru (berikutnya) & deduplikasi Segera Tiba',
      (tester) async {
        final rawItems = [
          TrackingTimelineItem(
            status: 'pending',
            label: 'Pesanan Dibuat',
            description: 'Pesanan berhasil dibuat.',
            createdAt: DateTime(2026, 12, 4, 4, 0),
          ),
          TrackingTimelineItem(
            status: 'confirmed',
            label: 'Pesanan Dikonfirmasi',
            description: 'Pembayaran berhasil dikonfirmasi.',
            createdAt: DateTime(2026, 12, 4, 4, 2),
          ),
          TrackingTimelineItem(
            status: 'assigned',
            label: 'Kurir Ditugaskan',
            description: 'Kurir telah ditugaskan.',
            createdAt: DateTime(2026, 12, 4, 4, 5),
          ),
          TrackingTimelineItem(
            status: 'picking_up',
            label: 'Kurir Menuju Lokasi Pickup',
            description: 'Kurir menuju lokasi pengirim.',
            createdAt: DateTime(2026, 12, 4, 4, 8),
          ),
          TrackingTimelineItem(
            status: 'picked_up',
            label: 'Paket Telah Dijemput',
            description: 'Paket telah dijemput oleh kurir.',
            createdAt: DateTime(2026, 12, 4, 4, 15),
          ),
          // Simulasi duplikasi "Segera Tiba" 3x seperti pada bug lama
          TrackingTimelineItem(
            status: 'delivering',
            label: 'Segera Tiba',
            description: 'Kurir hampir sampai di lokasi penerima.',
            createdAt: DateTime(2026, 12, 4, 4, 18),
          ),
          TrackingTimelineItem(
            status: 'delivering',
            label: 'Segera Tiba',
            description: 'Kurir hampir sampai di lokasi penerima.',
            createdAt: DateTime(2026, 12, 4, 4, 19),
          ),
          TrackingTimelineItem(
            status: 'delivering',
            label: 'Segera Tiba',
            description: 'Kurir hampir sampai di lokasi penerima.',
            createdAt: DateTime(2026, 12, 4, 4, 20),
          ),
        ];

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: ShipmentTimelineWidget(
                  items: rawItems,
                  currentStatus: 'delivering',
                  audience: ShipmentTimelineAudience.customer,
                ),
              ),
            ),
          ),
        );

        // Tidak ada duplikasi "Segera Tiba"; hanya 1 node 'delivering' dengan label bersih
        expect(find.text('Segera Tiba'), findsNothing);
        expect(find.byKey(const Key('timeline_node_delivering')), findsOneWidget);
        expect(find.text('Paket Dalam Perjalanan'), findsOneWidget);

        // Tahapan selesai berwarna hijau (#16A34A) dengan ikon centang
        final pendingDot = tester.widget<Container>(
          find.byKey(const Key('timeline_indicator_pending_completed')),
        );
        expect(
          (pendingDot.decoration as BoxDecoration).color,
          ShipmentTimelineColors.completed,
        );
        expect(
          find.byKey(const Key('timeline_badge_pending_completed')),
          findsOneWidget,
        );

        // Tahapan aktif berwarna oranye (#FF5A00)
        final deliveringDot = tester.widget<Container>(
          find.byKey(const Key('timeline_indicator_delivering_active')),
        );
        expect(
          (deliveringDot.decoration as BoxDecoration).color,
          ShipmentTimelineColors.active,
        );
        expect(
          find.byKey(const Key('timeline_badge_delivering_active')),
          findsOneWidget,
        );

        // Tahapan berikutnya ('delivered') berwarna biru (#0095FC) tanpa centang
        final deliveredDot = tester.widget<Container>(
          find.byKey(const Key('timeline_indicator_delivered_upcoming')),
        );
        expect(
          ((deliveredDot.decoration as BoxDecoration).border as Border).top.color,
          ShipmentTimelineColors.upcoming,
        );
        expect(
          find.byKey(const Key('timeline_badge_delivered_upcoming')),
          findsOneWidget,
        );
        expect(find.text('Belum dimulai'), findsOneWidget);
      },
    );

    testWidgets(
      '2. Pesanan selesai (delivered) membuat seluruh tahapan hijau dan tidak menampilkan pesan menunggu upload foto',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(
            home: TrackingDetailScreen(
              trackingNumber: 'CC-DONE-NO-PHOTO',
              trackingData: {
                'tracking_number': 'CC-DONE-NO-PHOTO',
                'status': 'delivered',
                'status_label': 'Paket Diterima',
                'timeline': [
                  {
                    'status': 'pending',
                    'label': 'Pesanan Dibuat',
                    'description': 'Pesanan dibuat.',
                    'timestamp': '2026-12-04T04:00:00',
                  },
                  {
                    'status': 'delivered',
                    'label': 'Paket Telah Diterima',
                    'description': 'Paket berhasil diserahkan kepada penerima.',
                    'timestamp': '2026-12-04T04:22:00',
                  },
                ],
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Seluruh tahapan berwarna hijau selesai (tidak ada abu-abu atau upcoming)
        expect(
          find.byKey(const Key('timeline_indicator_pending_completed')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('timeline_indicator_delivered_completed')),
          findsOneWidget,
        );
        expect(find.text('Berikutnya'), findsOneWidget); // hanya dari legend
        expect(find.text('Belum dimulai'), findsNothing);

        // Foto bukti tidak ada pada pesanan selesai -> pesan netral, BUKAN "Menunggu foto dari sistem tracking."
        expect(
          find.text('Dokumentasi foto tidak tersedia untuk pengiriman ini.'),
          findsOneWidget,
        );
        expect(find.text('Menunggu foto dari sistem tracking.'), findsNothing);
      },
    );

    testWidgets(
      '3. Pesanan dibatalkan menampilkan indikator merah dengan alasan dan tidak menampilkan tahapan lanjutan',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: ShipmentTimelineWidget(
                  items: [
                    TrackingTimelineItem(
                      status: 'pending',
                      label: 'Pesanan Dibuat',
                      description: 'Pesanan berhasil dibuat.',
                      createdAt: DateTime(2026, 12, 4, 10, 0),
                    ),
                    TrackingTimelineItem(
                      status: 'cancelled',
                      label: 'Pesanan Dibatalkan',
                      description: 'Dibatalkan oleh pelanggan.',
                      createdAt: DateTime(2026, 12, 4, 10, 10),
                    ),
                  ],
                  currentStatus: 'cancelled',
                  cancellationReason: 'Salah alamat tujuan',
                  audience: ShipmentTimelineAudience.customer,
                ),
              ),
            ),
          ),
        );

        final cancelDot = tester.widget<Container>(
          find.byKey(const Key('timeline_indicator_cancelled_cancelled')),
        );
        expect(
          (cancelDot.decoration as BoxDecoration).color,
          ShipmentTimelineColors.cancelled,
        );
        expect(find.textContaining('Salah alamat tujuan'), findsOneWidget);
        // Tidak boleh ada tahapan upcoming setelah dibatalkan
        expect(find.byKey(const Key('timeline_node_delivered')), findsNothing);
        expect(find.text('Belum dimulai'), findsNothing);
      },
    );

    testWidgets(
      '4. Halaman detail Courier memakai standar timeline yang sama dengan label berorientasi kurir',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          MaterialApp(
            home: DriverDetailShipmentScreen(
              enableAutoTrafficSummary: false,
              shipment: {
                'id': 501,
                'tracking_number': 'CC-COUR-TIMELINE',
                'order_number': 'SHP-COUR-501',
                'status': 'delivering',
                'customer_name': 'Andi',
                'pickup_contact_name': 'Budi',
                'sender_name': 'Budi',
                'pickup_address': 'Jl. Darmo No. 1, Surabaya',
                'pickup_latitude': -7.28,
                'pickup_longitude': 112.74,
                'receiver_name': 'Citra',
                'dropoff_address': 'Jl. Tunjungan No. 5, Surabaya',
                'dropoff_latitude': -7.26,
                'dropoff_longitude': 112.73,
                'vehicle': 'motor',
                'price': 25000,
                'courier_earning': 20000,
                'timeline': [
                  {
                    'status': 'assigned',
                    'label': 'Pesanan Diterima',
                    'description': 'Kurir menerima penugasan.',
                    'timestamp': '2026-12-04T09:00:00',
                  },
                  {
                    'status': 'picked_up',
                    'label': 'Paket Berhasil Dijemput',
                    'description': 'Paket telah diambil di lokasi pengirim.',
                    'timestamp': '2026-12-04T09:20:00',
                    'photo_url': 'orders/pickup/p1.jpg',
                    'photo_type': 'pickup_proof',
                  },
                  {
                    'status': 'delivering',
                    'label': 'Dalam Perjalanan ke Penerima',
                    'description': 'Paket sedang diantar ke penerima.',
                    'timestamp': '2026-12-04T09:25:00',
                  },
                ],
              },
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.text('Riwayat Perjalanan Kurir'), findsOneWidget);
        expect(find.text('Pesanan Diterima'), findsOneWidget);
        expect(find.text('Paket Berhasil Dijemput'), findsOneWidget);
        expect(find.text('Dalam Perjalanan ke Penerima'), findsOneWidget);
        expect(find.text('Pengiriman Selesai'), findsOneWidget); // Upcoming (Biru)
        expect(
          find.byKey(const Key('timeline_indicator_assigned_completed')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('timeline_indicator_delivering_active')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('timeline_indicator_delivered_upcoming')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('courier_pickup_proof_photo_card')),
          findsOneWidget,
        );
      },
    );
  });
}
