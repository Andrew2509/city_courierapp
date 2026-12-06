import 'package:city_courierapp/data/models/address_model.dart';
import 'package:city_courierapp/screens/home/cek_ongkir/cek_ongkir_screen.dart';
import 'package:city_courierapp/screens/home/cek_ongkir/estimation_result_screen.dart';
import 'package:city_courierapp/screens/maps/location_picker_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'CekOngkirScreen picks origin & destination directly from map and resolves RajaOngkir IDs',
    (tester) async {
      bool? lastWasSender;

      final screen = CekOngkirScreen(
        onPickLocation: (isSender, initial) async {
          lastWasSender = isSender;
          if (isSender) {
            return LocationPickerResult(
              address: Address(
                formattedAddress: 'Jl. Brigjen Katamso, Waru, Sidoarjo',
                poiName: 'Bundaran Waru',
                district: 'Waru',
                city: 'Sidoarjo',
                province: 'Jawa Timur',
                latitude: -7.3532,
                longitude: 112.7289,
                locationSource: 'manual_pin',
              ),
              latitude: -7.3532,
              longitude: 112.7289,
              isRajaOngkirMatched: true,
              rajaOngkirMatch: {
                'matched': true,
                'district_name': 'Waru',
                'city_name': 'Sidoarjo',
                'rajaongkir_subdistrict_id': '5781',
                'rajaongkir_city_id': '409',
              },
            );
          }

          return LocationPickerResult(
            address: Address(
              formattedAddress: 'Jl. Dharmawangsa No. 10, Gubeng, Surabaya',
              poiName: 'RSUD Dr. Soetomo',
              district: 'Gubeng',
              city: 'Surabaya',
              province: 'Jawa Timur',
              latitude: -7.2681,
              longitude: 112.7582,
              locationSource: 'manual_pin',
            ),
            latitude: -7.2681,
            longitude: 112.7582,
            isRajaOngkirMatched: true,
            rajaOngkirMatch: {
              'matched': true,
              'district_name': 'Gubeng',
              'city_name': 'Surabaya',
              'rajaongkir_subdistrict_id': '6122',
              'rajaongkir_city_id': '444',
            },
          );
        },
      );

      await tester.pumpWidget(MaterialApp(home: screen));
      await tester.pumpAndSettle();

      // Tap Lokasi Pengirim -> otomatis dari peta + wilayah RajaOngkir
      await tester.tap(find.text('Pilih lokasi asal di peta'));
      await tester.pumpAndSettle();
      expect(lastWasSender, isTrue);
      expect(find.text('Waru, Sidoarjo'), findsOneWidget);

      // Tap Lokasi Penerima -> otomatis dari peta + wilayah RajaOngkir
      await tester.tap(find.text('Pilih lokasi tujuan di peta'));
      await tester.pumpAndSettle();
      expect(lastWasSender, isFalse);
      expect(find.text('Gubeng, Surabaya'), findsOneWidget);

      // Isi berat barang 1 Kg lalu tekan Cek Ongkir
      await tester.enterText(find.byType(TextField).first, '1.5');
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Cek Ongkir'));
      await tester.tap(find.widgetWithText(ElevatedButton, 'Cek Ongkir'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      final est = tester.widget<EstimationResultScreen>(
        find.byType(EstimationResultScreen),
      );
      expect(est.originId, '5781');
      expect(est.originFallbackIds, ['409']);
      expect(est.destinationId, '6122');
      expect(est.destinationFallbackIds, ['444']);
      expect(est.weight, 1.5);
    },
  );

  testWidgets('LocationPickerScreen mapOnly hides Isi Manual and Patokan', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: LocationPickerScreen(
          title: 'Pilih Lokasi Pengirim',
          mapOnly: true,
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Isi Manual'), findsNothing);
    expect(find.text('Patokan (opsional)'), findsNothing);
    expect(find.text('Lanjut'), findsOneWidget);
  });
}
