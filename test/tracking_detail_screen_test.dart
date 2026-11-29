import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:city_courierapp/models/shipping/schedule_time_config.dart';
import 'package:city_courierapp/models/shipping/tracking_model.dart';
import 'package:city_courierapp/screens/home/tracking/tracking_detail_screen.dart';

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

  group('TrackingDetailScreen - Modern Live Tracking Card Design Tests', () {
    testWidgets(
      'Menampilkan seluruh 5 kartu: Resi, Peta Rute, Informasi Pengiriman, Riwayat, dan QR Code',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final mockTrackingData = {
          'tracking_number': 'CC2610284680',
          'status': 'confirmed',
          'status_label': 'Menunggu Kurir',
          'sender_name': 'brightness',
          'sender_phone': '813 4332 2155',
          'sender_address':
              'Wedoro, Waru, Sidoarjo, Jawa Timur, 60236, Indonesia',
          'receiver_name': 'andrew',
          'receiver_phone': '813 4332 2155',
          'receiver_address':
              'Universitas 17 Agustus 1945 Surabaya, Jalan Semolowaru Praja',
          'vehicle': 'motor',
          'package_weight': 1.50,
          'payment_method': 'TUNAI',
          'total_cost': 18200,
          'schedule_pickup_text': 'Sekarang',
          'timeline': [
            {
              'status': 'confirmed',
              'label': 'Pesanan Dikonfirmasi',
              'description':
                  'Pesanan dikonfirmasi! Pembayaran tunai saat pickup.',
              'timestamp': '2026-10-28T14:20:00Z',
            },
            {
              'status': 'pending',
              'label': 'Pesanan Dibuat',
              'description': 'Pesanan berhasil dibuat.',
              'timestamp': '2026-10-28T14:20:00Z',
            },
          ],
        };

        await tester.pumpWidget(
          MaterialApp(
            home: TrackingDetailScreen(
              trackingData: mockTrackingData,
              trackingNumber: 'CC2610284680',
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Verifikasi Header
        expect(find.text('City Courier'), findsNothing);
        expect(find.text('Live Delivery Tracking'), findsOneWidget);
        expect(find.text('Live'), findsOneWidget);

        // 2. Card 1: Nomor Resi & Status
        expect(find.text('Nomor Resi'), findsOneWidget);
        expect(find.text('CC2610284680'), findsNWidgets(2)); // Card 1 & Card 5
        expect(find.text('Menunggu Kurir'), findsOneWidget);
        expect(find.text('Menunggu kurir menerima pesanan.'), findsOneWidget);

        // 3. Card 2: Peta Rute
        expect(find.text('Peta Rute & Posisi Kurir'), findsOneWidget);
        expect(find.text('Pusatkan'), findsOneWidget);

        // 4. Card 3: Informasi Pengiriman
        expect(find.text('Informasi Pengiriman'), findsOneWidget);
        expect(find.text('Lokasi Pickup'), findsOneWidget);
        expect(find.text('brightness'), findsOneWidget);
        expect(find.text('Lokasi Tujuan'), findsOneWidget);
        expect(find.text('andrew'), findsOneWidget);
        expect(find.text('Kendaraan'), findsOneWidget);
        expect(find.text('Motor'), findsOneWidget);
        expect(find.text('Berat Barang'), findsOneWidget);
        expect(find.text('1.50 kg'), findsOneWidget);
        expect(find.text('Pembayaran'), findsOneWidget);
        expect(find.text('TUNAI'), findsOneWidget);
        expect(find.text('Total Biaya'), findsOneWidget);
        expect(find.text('Rp18.200'), findsOneWidget);

        // 5. Card 4: Riwayat Perjalanan
        expect(find.text('Riwayat Perjalanan'), findsOneWidget);
        expect(find.text('Pesanan Dikonfirmasi'), findsOneWidget);
        expect(find.text('Pesanan Dibuat'), findsOneWidget);

        // 6. Card 5: QR Code & Tombol Aksi
        expect(find.text('QR Code Pesanan'), findsOneWidget);
        expect(find.text('Bantuan'), findsOneWidget);
        expect(find.text('Bagikan Resi'), findsOneWidget);
        expect(find.text('Batalkan Pesanan'), findsOneWidget);

        // 7. Footer
        expect(
          find.text('© 2026 City Courier • Pengiriman Kilat Dalam Kota'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Membuka bottom sheet alasan pembatalan saat tombol Batalkan Pesanan diklik',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final mockTrackingData = {
          'tracking_number': 'CC2610284680',
          'status': 'confirmed',
          'status_label': 'Menunggu Kurir',
          'timeline': [],
        };

        await tester.pumpWidget(
          MaterialApp(
            home: TrackingDetailScreen(
              trackingData: mockTrackingData,
              trackingNumber: 'CC2610284680',
            ),
          ),
        );
        await tester.pumpAndSettle();

        final cancelBtn = find.text('Batalkan Pesanan');
        // Scroll bottom sheet agar tombol Batalkan Pesanan terlihat di layar
        await tester.scrollUntilVisible(cancelBtn, 200);
        await tester.pumpAndSettle();
        expect(cancelBtn, findsOneWidget);

        await tester.tap(cancelBtn);
        await tester.pumpAndSettle();

        // Dialog konfirmasi pembatalan muncul
        expect(find.text('Batalkan Pesanan?'), findsOneWidget);
        expect(
          find.text('Apakah kamu yakin ingin membatalkan pesanan ini?'),
          findsOneWidget,
        );
        expect(find.text('Pilih alasan pembatalan:'), findsOneWidget);
        expect(find.text('Ingin mengubah alamat pengiriman'), findsOneWidget);
        expect(find.text('Ya, Batalkan Pesanan'), findsOneWidget);
        expect(find.text('Kembali'), findsOneWidget);

        // Tutup dialog
        await tester.tap(find.text('Kembali'));
        await tester.pumpAndSettle();
        expect(find.text('Batalkan Pesanan?'), findsNothing);
      },
    );

    testWidgets(
      'Pesanan terjadwal > 2 jam sebelum pickup membuka dialog konfirmasi Batalkan Pesanan?',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final futureScheduledAt = DateTime.now()
            .add(const Duration(hours: 3))
            .toIso8601String();
        final mockTrackingData = {
          'tracking_number': 'CC2610284681',
          'status': 'assigned',
          'status_label': 'Kurir Ditugaskan',
          'scheduled_pickup': true,
          'pickup_scheduled_at': futureScheduledAt,
          'pickup_time': '03:00 PM',
          'can_customer_cancel': true,
          'timeline': [],
        };

        await tester.pumpWidget(
          MaterialApp(
            home: TrackingDetailScreen(
              trackingData: mockTrackingData,
              trackingNumber: 'CC2610284681',
            ),
          ),
        );
        await tester.pumpAndSettle();

        final cancelBtn = find.text('Batalkan Pesanan');
        await tester.scrollUntilVisible(cancelBtn, 200);
        await tester.pumpAndSettle();
        expect(cancelBtn, findsOneWidget);

        await tester.tap(cancelBtn);
        await tester.pumpAndSettle();

        expect(find.text('Batalkan Pesanan?'), findsOneWidget);
        expect(
          find.text('Apakah kamu yakin ingin membatalkan pesanan ini?'),
          findsOneWidget,
        );
        expect(find.text('Jadwal Pickup Pesanan'), findsOneWidget);
        expect(find.text('Ya, Batalkan Pesanan'), findsOneWidget);
      },
    );

    testWidgets(
      'Pesanan terjadwal <= 2 jam sebelum pickup membuka dialog Pesanan Tidak Dapat Dibatalkan dengan Hubungi Admin',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final nearScheduledAt = DateTime.now()
            .add(const Duration(minutes: 60))
            .toIso8601String();
        final mockTrackingData = {
          'tracking_number': 'CC2610284682',
          'status': 'assigned',
          'status_label': 'Kurir Ditugaskan',
          'scheduled_pickup': true,
          'pickup_scheduled_at': nearScheduledAt,
          'pickup_time': '02:00 PM',
          'can_customer_cancel': false,
          'cancellation_block_reason': 'within_2_hours',
          'timeline': [],
        };

        await tester.pumpWidget(
          MaterialApp(
            home: TrackingDetailScreen(
              trackingData: mockTrackingData,
              trackingNumber: 'CC2610284682',
            ),
          ),
        );
        await tester.pumpAndSettle();

        final cancelBtn = find.text('Batalkan Pesanan');
        await tester.scrollUntilVisible(cancelBtn, 200);
        await tester.pumpAndSettle();
        expect(cancelBtn, findsOneWidget);

        await tester.tap(cancelBtn);
        await tester.pumpAndSettle();

        expect(find.text('Pesanan Tidak Dapat Dibatalkan'), findsOneWidget);
        expect(
          find.text(
            'Pembatalan mandiri hanya dapat dilakukan lebih dari 2 jam sebelum jadwal pickup. Karena jadwal pickup kamu sudah terlalu dekat, silakan hubungi admin City Courier untuk mendapatkan bantuan.',
          ),
          findsWidgets,
        );
        expect(find.text('Tutup'), findsOneWidget);
        expect(find.text('Hubungi Admin'), findsOneWidget);

        await tester.tap(find.text('Tutup'));
        await tester.pumpAndSettle();
        expect(find.text('Pesanan Tidak Dapat Dibatalkan'), findsNothing);
      },
    );

    testWidgets(
      'Menyembunyikan tombol Batalkan Pesanan saat status picking_up atau picked_up',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        for (final activeStatus in [
          'picking_up',
          'picked_up',
          'delivering',
          'delivered',
        ]) {
          final mockTrackingData = {
            'tracking_number': 'CC2610284683',
            'status': activeStatus,
            'status_label': 'Sedang Diproses',
            'timeline': [],
          };

          await tester.pumpWidget(
            MaterialApp(
              home: TrackingDetailScreen(
                trackingData: mockTrackingData,
                trackingNumber: 'CC2610284683',
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Batalkan Pesanan'), findsNothing);
        }
      },
    );

    testWidgets(
      'Menampilkan banner Pengiriman Dibatalkan saat status cancelled',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final mockTrackingData = {
          'tracking_number': 'CC2610284680',
          'status': 'cancelled',
          'status_label': 'Dibatalkan',
          'cancellation_reason': 'Ingin mengubah jadwal pickup',
          'timeline': [],
        };

        await tester.pumpWidget(
          MaterialApp(
            home: TrackingDetailScreen(
              trackingData: mockTrackingData,
              trackingNumber: 'CC2610284680',
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Tombol batal tidak muncul karena status terminal
        expect(find.text('Batalkan Pesanan'), findsNothing);

        // Banner cancelled muncul beserta alasan
        expect(find.text('Pengiriman ini telah dibatalkan'), findsOneWidget);
        expect(find.text('Pengiriman Dibatalkan'), findsOneWidget);
        expect(
          find.textContaining('Ingin mengubah jadwal pickup'),
          findsOneWidget,
        );
      },
    );
  });

  group('ScheduleTimeConfig - Aturan Batas Waktu Pembatalan 2 Jam (120 Menit)', () {
    test(
      'Mengizinkan pembatalan mandiri jika sisa waktu > 120 menit (misal 121 menit atau 3 jam)',
      () {
        final now = DateTime(2026, 10, 30, 12, 59, 0);
        final pickup = DateTime(2026, 10, 30, 15, 0, 0); // 121 menit

        expect(
          ScheduleTimeConfig.canCustomerCancelScheduledPickup(
            pickup,
            referenceNow: now,
          ),
          isTrue,
        );
      },
    );

    test(
      'Menolak pembatalan mandiri jika sisa waktu tepat 120 menit (2 jam)',
      () {
        final now = DateTime(2026, 10, 30, 13, 0, 0);
        final pickup = DateTime(2026, 10, 30, 15, 0, 0); // Tepat 120 menit

        expect(
          ScheduleTimeConfig.canCustomerCancelScheduledPickup(
            pickup,
            referenceNow: now,
          ),
          isFalse,
        );
      },
    );

    test(
      'Menolak pembatalan mandiri jika sisa waktu < 120 menit (misal 60 menit / 1 jam)',
      () {
        final now = DateTime(2026, 10, 30, 14, 0, 0);
        final pickup = DateTime(2026, 10, 30, 15, 0, 0); // 60 menit

        expect(
          ScheduleTimeConfig.canCustomerCancelScheduledPickup(
            pickup,
            referenceNow: now,
          ),
          isFalse,
        );
      },
    );

    test(
      'Menolak pembatalan mandiri jika waktu pickup sudah tiba atau terlewat',
      () {
        final pickup = DateTime(2026, 10, 30, 15, 0, 0);

        expect(
          ScheduleTimeConfig.canCustomerCancelScheduledPickup(
            pickup,
            referenceNow: DateTime(2026, 10, 30, 15, 0, 0),
          ),
          isFalse,
        );
        expect(
          ScheduleTimeConfig.canCustomerCancelScheduledPickup(
            pickup,
            referenceNow: DateTime(2026, 10, 30, 15, 30, 0),
          ),
          isFalse,
        );
      },
    );
  });

  group('TrackingDetailScreen - WhatsApp Only Contacts', () {
    testWidgets(
      'Menampilkan tombol WhatsApp Kurir, Pengirim, dan Penerima tanpa ikon telepon',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final assignedTracking = {
          'tracking_number': 'CC2610289998',
          'status': 'delivering',
          'status_label': 'Dalam Pengantaran',
          'contacts_authorized': true,
          'customer_name': 'Sinta Customer',
          'customer_phone': '081988887777',
          'sender_name': 'Toko A',
          'sender_phone': '081234567890',
          'sender_address': 'Jl. Pickup No. 1',
          'receiver_name': 'Penerima B',
          'receiver_phone': '081398765432',
          'receiver_address': 'Jl. Dropoff No. 2',
          'courier_name': 'Budi Kurir',
          'courier_phone': '081511112222',
          'courier': {
            'id': 7,
            'name': 'Budi Kurir',
            'phone': '081511112222',
            'vehicle_description': 'Honda Beat • L 1234 AB',
          },
          'vehicle': 'motor',
          'package_weight': 1.0,
          'payment_method': 'TUNAI',
          'total_cost': 15000,
          'timeline': [],
        };

        await tester.pumpWidget(
          MaterialApp(
            home: TrackingDetailScreen(
              trackingData: assignedTracking,
              trackingNumber: 'CC2610289998',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('tracking_courier_wa_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('tracking_sender_wa_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('tracking_receiver_wa_button')),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.phone_outlined), findsNothing);
        expect(find.byIcon(Icons.phone), findsNothing);
        expect(find.byIcon(Icons.chat_bubble_outline_rounded), findsNothing);
      },
    );
  });

  group('TrackingDetailScreen - Bukti Penerimaan', () {
    test('membaca foto bukti dari entri status terkirim pada timeline', () {
      final tracking = TrackingModel.fromJson({
        'tracking_number': 'CC-POD-TIMELINE',
        'status': 'delivered',
        'timeline': [
          {
            'status': 'delivered',
            'proof_photo_url': 'delivery-proofs/pod-timeline.jpg',
          },
        ],
      });

      expect(
        tracking.deliveryProofPhotoUrl,
        'delivery-proofs/pod-timeline.jpg',
      );
    });

    testWidgets(
      'menampilkan foto bukti penerimaan di Riwayat Perjalanan ketika URL foto tersedia',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(
            home: TrackingDetailScreen(
              trackingNumber: 'CC-POD-001',
              trackingData: {
                'tracking_number': 'CC-POD-001',
                'status': 'delivered',
                'status_label': 'Terkirim',
                'delivery_proof_photo_url': 'delivery-proofs/pod-001.jpg',
                'courier': {
                  'name': 'Budi Kurir',
                  'photo_url': 'couriers/budi.jpg',
                },
                'timeline': [
                  {
                    'status': 'delivered',
                    'label': 'Paket Diterima',
                    'description': 'Paket telah diterima oleh penerima.',
                    'timestamp': '2026-11-29T10:00:00Z',
                  },
                  {
                    'status': 'assigned',
                    'label': 'Kurir Ditugaskan',
                    'description': 'Kurir sudah menerima penugasan.',
                    'timestamp': '2026-11-29T09:00:00Z',
                  },
                ],
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        final proofCard = find.byKey(const Key('delivery_proof_photo_card'));
        await tester.ensureVisible(proofCard);
        expect(proofCard, findsOneWidget);
        expect(
          find.byKey(const Key('assigned_courier_photo_card')),
          findsNothing,
        );
        expect(find.text('Foto Kurir Ditugaskan'), findsNothing);
        expect(find.text('Foto Bukti Penerimaan'), findsOneWidget);

        await tester.tap(proofCard);
        await tester.pumpAndSettle();
        expect(find.text('Foto Bukti Penerimaan'), findsNWidgets(2));
      },
    );

    testWidgets('pickup_proof_shows_on_picked_up_timeline_item', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        const MaterialApp(
          home: TrackingDetailScreen(
            trackingNumber: 'CC-PICKUP-001',
            trackingData: {
              'tracking_number': 'CC-PICKUP-001',
              'status': 'picked_up',
              'status_label': 'Paket Dijemput',
              'timeline': [
                {
                  'status': 'picked_up',
                  'label': 'Paket Dijemput',
                  'description': 'Kurir telah menjemput paket.',
                  'timestamp': '2026-11-30T09:00:00',
                  'photo_url': 'pickup-proofs/pickup-001.jpg',
                  'photo_type': 'pickup_proof',
                },
              ],
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      final proofCard = find.byKey(const Key('pickup_proof_photo_card'));
      await tester.ensureVisible(proofCard);
      expect(proofCard, findsOneWidget);
      expect(find.text('Foto Bukti Penjemputan'), findsOneWidget);
      expect(find.text('Bukti Penjemputan'), findsOneWidget);
      expect(find.text('pickup_proof'), findsNothing);
    });

    testWidgets('delivery_proof_uses_timeline_photo_url', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        const MaterialApp(
          home: TrackingDetailScreen(
            trackingNumber: 'CC-POD-TIMELINE-URL',
            trackingData: {
              'tracking_number': 'CC-POD-TIMELINE-URL',
              'status': 'delivered',
              'status_label': 'Terkirim',
              'delivery_proof_photo_url': 'delivery-proofs/pod-fallback.jpg',
              'timeline': [
                {
                  'status': 'delivered',
                  'label': 'Paket Diterima',
                  'description': 'Paket telah diterima oleh penerima.',
                  'timestamp': '2026-11-30T10:00:00',
                  'photo_url': 'delivery-proofs/pod-timeline-url.jpg',
                  'photo_type': 'delivery_proof',
                },
              ],
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      final proofCard = find.byKey(const Key('delivery_proof_photo_card'));
      await tester.ensureVisible(proofCard);
      expect(proofCard, findsOneWidget);
      expect(find.text('Ketuk untuk memperbesar'), findsOneWidget);
      expect(find.text('Foto bukti belum tersedia'), findsNothing);
      expect(find.text('Bukti Pengantaran'), findsOneWidget);
      expect(find.text('delivery_proof'), findsNothing);

      final cardImage = tester.widget<Image>(
        find.descendant(of: proofCard, matching: find.byType(Image)),
      );
      final imageUrl = (cardImage.image as NetworkImage).url;
      expect(imageUrl, contains('pod-timeline-url.jpg'));
      expect(imageUrl, isNot(contains('pod-fallback.jpg')));
    });

    testWidgets('delivery_proof_falls_back_to_timeline_time', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        const MaterialApp(
          home: TrackingDetailScreen(
            trackingNumber: 'CC-POD-TIME-FALLBACK',
            trackingData: {
              'tracking_number': 'CC-POD-TIME-FALLBACK',
              'status': 'delivered',
              'status_label': 'Terkirim',
              'timeline': [
                {
                  'status': 'delivered',
                  'label': 'Paket Diterima',
                  'description': 'Paket telah diterima oleh penerima.',
                  'timestamp': '2026-11-30T10:00:00',
                  'photo_url': 'delivery-proofs/pod-time-fallback.jpg',
                },
              ],
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      final proofCard = find.byKey(const Key('delivery_proof_photo_card'));
      await tester.ensureVisible(proofCard);
      expect(
        find.descendant(
          of: proofCard,
          matching: find.text('30 Nov 2026, 10:00'),
        ),
        findsOneWidget,
      );
      expect(find.text('Bukti Pengantaran'), findsOneWidget);
      expect(find.text('Foto Bukti Penerimaan'), findsOneWidget);
    });

    testWidgets('missing_proof_shows_exact_message', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        const MaterialApp(
          home: TrackingDetailScreen(
            trackingNumber: 'CC-PICKUP-NO-PHOTO',
            trackingData: {
              'tracking_number': 'CC-PICKUP-NO-PHOTO',
              'status': 'picked_up',
              'status_label': 'Paket Dijemput',
              'timeline': [
                {
                  'status': 'picked_up',
                  'label': 'Paket Dijemput',
                  'description': 'Kurir telah menjemput paket.',
                  'timestamp': '2026-11-30T09:00:00',
                },
              ],
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      final proofCard = find.byKey(const Key('pickup_proof_photo_card'));
      await tester.ensureVisible(proofCard);
      expect(proofCard, findsOneWidget);
      expect(find.text('Foto bukti belum tersedia'), findsOneWidget);
    });

    testWidgets('pickup_proof_renders_documented_photo_time', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        const MaterialApp(
          home: TrackingDetailScreen(
            trackingNumber: 'CC-PICKUP-TIME',
            trackingData: {
              'tracking_number': 'CC-PICKUP-TIME',
              'status': 'picked_up',
              'status_label': 'Paket Dijemput',
              'timeline': [
                {
                  'status': 'picked_up',
                  'label': 'Paket Dijemput',
                  'description': 'Kurir telah menjemput paket.',
                  'timestamp': '2026-11-30T09:00:00',
                  'photo_url': 'pickup-proofs/pickup-002.jpg',
                  'photo_taken_at': '2026-11-30T09:45:00',
                },
              ],
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      final proofCard = find.byKey(const Key('pickup_proof_photo_card'));
      await tester.ensureVisible(proofCard);
      expect(find.text('30 Nov 2026, 09:45'), findsOneWidget);
    });
  });

  group('TrackingDetailScreen - Estimasi Tiba', () {
    testWidgets('eta_shown_when_available', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final estimatedDelivery = DateTime.parse(
        '2026-11-29T12:00:00Z',
      ).toLocal();
      final mockTrackingData = {
        'tracking_number': 'CC-ETA-001',
        'status': 'delivering',
        'status_label': 'Dalam Pengantaran',
        'estimated_delivery': '2026-11-29T12:00:00Z',
        'timeline': [],
      };

      await tester.pumpWidget(
        MaterialApp(
          home: TrackingDetailScreen(
            trackingData: mockTrackingData,
            trackingNumber: 'CC-ETA-001',
          ),
        ),
      );
      await tester.pumpAndSettle();

      final etaFinder = find.byKey(const Key('tracking_eta_text'));
      expect(etaFinder, findsOneWidget);
      expect(
        tester.widget<Text>(etaFinder).data,
        'Estimasi tiba: ${DateFormat('d MMM yyyy, HH:mm').format(estimatedDelivery)}',
      );
      expect(
        tester.widget<Text>(etaFinder).style?.color,
        const Color(0xFFEA580C),
      );
    });

    testWidgets('eta_hidden_when_missing', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final mockTrackingData = {
        'tracking_number': 'CC-ETA-002',
        'status': 'delivering',
        'status_label': 'Dalam Pengantaran',
        'timeline': [],
      };

      await tester.pumpWidget(
        MaterialApp(
          home: TrackingDetailScreen(
            trackingData: mockTrackingData,
            trackingNumber: 'CC-ETA-002',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('tracking_eta_text')), findsNothing);
    });
  });
}
