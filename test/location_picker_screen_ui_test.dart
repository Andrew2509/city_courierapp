import 'package:city_courierapp/data/models/address_model.dart';
import 'package:city_courierapp/screens/maps/location_picker_screen.dart';
import 'package:city_courierapp/services/maps/geocoding_service.dart';
import 'package:city_courierapp/services/maps/location_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _StubGeocodingService implements GeocodingService {
  final Address? reverseResult;

  _StubGeocodingService({this.reverseResult});

  @override
  Future<Address?> getPlaceDetails(String placeId) async => reverseResult;

  @override
  Future<Address?> reverseGeocode(double lat, double lng) async =>
      reverseResult;

  @override
  Future<List<Address>> searchAddress(
    String query, {
    double? latitude,
    double? longitude,
    int limit = 5,
  }) async =>
      reverseResult != null ? [reverseResult!] : const [];
}

void main() {
  testWidgets(
    'LocationPickerScreen menampilkan layout baru sesuai referensi dan menyimpan patokan',
    (WidgetTester tester) async {
      final initialAddress = Address(
        formattedAddress:
            'Jl. Kanginan I, Ketabang, Kec. Genteng, Surabaya, Jawa Timur 60136',
        streetName: 'Jalan Kanginan I',
        village: 'Ketabang',
        district: 'Genteng',
        city: 'Surabaya',
        province: 'Jawa Timur',
        postalCode: '60136',
        latitude: -7.2587,
        longitude: 112.7485,
        locationSource: 'manual_pin',
      );

      final stubService = _StubGeocodingService(reverseResult: initialAddress);
      final repository = LocationRepository(
        backend: stubService,
        nominatim: stubService,
        photon: stubService,
      );

      LocationPickerResult? poppedResult;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () async {
                    final result = await Navigator.push<LocationPickerResult>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => LocationPickerScreen(
                          initialAddress: initialAddress,
                          title: 'Set lokasi pengirim',
                          locationRepository: repository,
                        ),
                      ),
                    );
                    poppedResult = result;
                  },
                  child: const Text('Buka Peta'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka Peta'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Search pill & floating map action buttons
      expect(find.text('Cari alamat, jalan, atau tempat'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
      expect(find.byIcon(Icons.mic_none_rounded), findsOneWidget);
      expect(find.byIcon(Icons.layers_outlined), findsOneWidget);
      expect(find.byIcon(Icons.explore_outlined), findsOneWidget);
      expect(find.byIcon(Icons.my_location_rounded), findsOneWidget);

      // Clean minimalist bottom sheet
      expect(find.text('Set lokasi pengirim'), findsOneWidget);
      expect(find.text('Jalan Kanginan I'), findsOneWidget);
      expect(find.text('Patokan (opsional)'), findsOneWidget);
      expect(
        find.text('Contoh: Di depan Pos Satpam Gerbang Utama'),
        findsOneWidget,
      );
      expect(find.text('Lanjut'), findsOneWidget);

      // Old UI elements must no longer appear
      expect(find.text('Akurasi Tinggi'), findsNothing);
      expect(find.textContaining('Titik Jemput:'), findsNothing);

      // Edit Patokan via bottom sheet
      await tester.tap(find.text('Patokan (opsional)'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextField).last,
        'Depan gerbang kampus',
      );
      await tester.tap(find.text('Simpan Patokan'));
      await tester.pumpAndSettle();

      expect(find.text('Depan gerbang kampus'), findsOneWidget);

      // Confirm location -> returns LocationPickerResult
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();

      expect(poppedResult, isNotNull);
      expect(poppedResult!.benchmarkNote, 'Depan gerbang kampus');
      expect(poppedResult!.city, 'Surabaya');
    },
  );
}
