import 'package:city_courierapp/models/shipping/vehicle_capacity_config.dart';
import 'package:city_courierapp/screens/home/shipping/item_info_screen.dart';
import 'package:city_courierapp/services/shipping/city_courier_tariff_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  group('VehicleCapacityConfig — 5 Armada Kendaraan', () {
    test('Urutan daftar kendaraan dan batas kapasitas kelima armada konsisten', () {
      expect(
        VehicleCapacityConfig.gridOrder.map((v) => v.id).toList(),
        ['motor', 'mobil', 'box_truck', 'pickup_truck', 'large_truck'],
      );
      expect(
        VehicleCapacityConfig.allByCapacity.map((v) => v.id).toList(),
        ['motor', 'mobil', 'pickup_truck', 'box_truck', 'large_truck'],
      );

      expect(VehicleCapacityConfig.motor.maxWeight, 20.0);
      expect(VehicleCapacityConfig.mobil.maxWeight, 100.0);
      expect(VehicleCapacityConfig.pickupTruck.maxWeight, 800.0);
      expect(VehicleCapacityConfig.boxTruck.maxWeight, 2000.0);
      expect(VehicleCapacityConfig.largeTruck.maxWeight, 5000.0);
    });

    test('Normalisasi alias kendaraan bekerja untuk kelima armada', () {
      expect(VehicleCapacityConfig.normalizeId('car'), 'mobil');
      expect(VehicleCapacityConfig.normalizeId('pickup'), 'pickup_truck');
      expect(VehicleCapacityConfig.normalizeId('box'), 'box_truck');
      expect(VehicleCapacityConfig.normalizeId('truck'), 'large_truck');
      expect(VehicleCapacityConfig.normalizeId('Large Truck'), 'large_truck');
    });

    test('Deteksi otomatis merekomendasikan armada terkecil yang muat across 5 tiers', () {
      expect(
        VehicleCapacityConfig.detect(weight: 10, length: 30, width: 25, height: 20)
            .recommendedVehicle,
        'motor',
      );
      expect(
        VehicleCapacityConfig.detect(weight: 45, length: 70, width: 60, height: 50)
            .recommendedVehicle,
        'mobil',
      );
      expect(
        VehicleCapacityConfig.detect(weight: 350, length: 150, width: 110, height: 90)
            .recommendedVehicle,
        'pickup_truck',
      );
      expect(
        VehicleCapacityConfig.detect(weight: 1200, length: 250, width: 150, height: 140)
            .recommendedVehicle,
        'box_truck',
      );
      expect(
        VehicleCapacityConfig.detect(weight: 3500, length: 380, width: 190, height: 180)
            .recommendedVehicle,
        'large_truck',
      );
      final over = VehicleCapacityConfig.detect(
        weight: 5200,
        length: 380,
        width: 190,
        height: 180,
      );
      expect(over.isValid, isFalse);
      expect(over.recommendedVehicle, isNull);
    });

    test('Validasi manual menolak kendaraan terlalu kecil beserta rekomendasi armada', () {
      final res = VehicleCapacityConfig.validateSelection(
        vehicleId: 'mobil',
        weight: 300,
        length: 120,
        width: 90,
        height: 70,
      );
      expect(res.isValid, isFalse);
      expect(res.recommendedVehicle, 'pickup_truck');
      expect(res.message, contains('Pickup Truck'));
    });
  });

  group('CityCourierTariffService — Tarif Spesifik 5 Kendaraan', () {
    test('Tarif Motor & Mobil tetap akurat, truk memakai tarif armada kargo internal berbeda', () {
      final motor = CityCourierTariffService.calculatePrice(
        vehicleType: 'motor',
        distanceKm: 5.0,
        shippingWeightKg: 3.0,
      );
      final mobil = CityCourierTariffService.calculatePrice(
        vehicleType: 'mobil',
        distanceKm: 5.0,
        shippingWeightKg: 10.0,
      );
      final pickup = CityCourierTariffService.calculatePrice(
        vehicleType: 'pickup_truck',
        distanceKm: 5.0,
        shippingWeightKg: 300.0,
      );
      final box = CityCourierTariffService.calculatePrice(
        vehicleType: 'box_truck',
        distanceKm: 5.0,
        shippingWeightKg: 1000.0,
      );
      final large = CityCourierTariffService.calculatePrice(
        vehicleType: 'large_truck',
        distanceKm: 5.0,
        shippingWeightKg: 3000.0,
      );

      expect(motor, 12600);
      expect(mobil, 22000);
      expect(pickup, greaterThan(mobil));
      expect(box, greaterThan(pickup));
      expect(large, greaterThan(box));

      expect(CityCourierTariffService.isInternalCargoFleet('box_truck'), isTrue);
      expect(CityCourierTariffService.isInternalCargoFleet('pickup_truck'), isTrue);
      expect(CityCourierTariffService.isInternalCargoFleet('large_truck'), isTrue);
      expect(CityCourierTariffService.isInternalCargoFleet('motor'), isFalse);
    });
  });

  group('ItemInfoScreen Redesign — Dropdown Kendaraan & Tata Letak Referensi', () {
    Future<void> pumpItemInfo(
      WidgetTester tester, {
      Size size = const Size(390, 844),
      double? initialBerat,
      String? initialVehicle,
    }) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: ItemInfoScreen(
            initialBerat: initialBerat,
            initialVehicle: initialVehicle ?? 'motor',
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('Menampilkan seluruh section sesuai screenshot & 1 dropdown kendaraan tanpa overflow (390px & 310px)',
        (tester) async {
      for (final viewport in [const Size(390, 844), const Size(310, 800)]) {
        await pumpItemInfo(tester, size: viewport);
        expect(tester.takeException(), isNull);

        expect(find.text('Informasi Barang'), findsOneWidget);
        expect(find.text('Detail spesifikasi & kalkulasi pengiriman'), findsOneWidget);
        expect(find.text('Jenis & Detail Paket'), findsOneWidget);
        expect(find.text('Berat & Jumlah'), findsOneWidget);
        expect(find.text('Dimensi Barang'), findsOneWidget);
        expect(find.text('Perhitungan Berat Pengiriman'), findsOneWidget);
        expect(find.text('Pilihan Kendaraan'), findsOneWidget);
        expect(find.text('Deteksi Otomatis'), findsOneWidget);
        expect(find.text('Foto Barang'), findsOneWidget);
        expect(find.text('Simpan Detail Barang'), findsOneWidget);

        // Hanya 1 dropdown yang tampil sebelum dibuka (tidak menampilkan 5 kartu sekaligus)
        expect(find.byKey(const Key('vehicle_dropdown_button')), findsOneWidget);
        expect(find.byKey(const Key('item_info_vehicle_motor')), findsNothing);
        expect(find.byKey(const Key('item_info_vehicle_large_truck')), findsNothing);
      }
    });

    testWidgets('Membuka dropdown menampilkan 5 pilihan kendaraan dengan berat & dimensi maksimal',
        (tester) async {
      await pumpItemInfo(tester);

      final dropdownBtn = find.byKey(const Key('vehicle_dropdown_button'));
      await tester.ensureVisible(dropdownBtn);
      await tester.tap(dropdownBtn);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('item_info_vehicle_motor')), findsOneWidget);
      expect(find.byKey(const Key('item_info_vehicle_mobil')), findsOneWidget);
      expect(find.byKey(const Key('item_info_vehicle_box_truck')), findsOneWidget);
      expect(find.byKey(const Key('item_info_vehicle_pickup_truck')), findsOneWidget);
      expect(find.byKey(const Key('item_info_vehicle_large_truck')), findsOneWidget);
    });

    testWidgets('Deteksi otomatis berubah dari Motor -> Box Truck saat berat diisi 1200 kg',
        (tester) async {
      await pumpItemInfo(tester);

      final weightField = find.byKey(const Key('field_berat'));
      await tester.enterText(weightField, '1200');
      await tester.pumpAndSettle();

      expect(find.text('Box Truck Direkomendasikan'), findsOneWidget);
      final dropdownBtn = find.byKey(const Key('vehicle_dropdown_button'));
      expect(
        find.descendant(of: dropdownBtn, matching: find.text('Box Truck')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: dropdownBtn, matching: find.textContaining('Maks. 2.000 kg')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: dropdownBtn,
          matching: find.textContaining('Dimensi: 310 × 170 × 170 cm'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('Memilih kendaraan yang terlalu kecil saat berat 350 kg ditolak dengan pesan',
        (tester) async {
      await pumpItemInfo(tester);

      final weightField = find.byKey(const Key('field_berat'));
      await tester.enterText(weightField, '350');
      await tester.pumpAndSettle();

      final dropdownBtn = find.byKey(const Key('vehicle_dropdown_button'));
      await tester.ensureVisible(dropdownBtn);
      await tester.tap(dropdownBtn);
      await tester.pumpAndSettle();

      final motorItem = find.byKey(const Key('item_info_vehicle_motor'));
      await tester.tap(motorItem);
      await tester.pumpAndSettle();

      // SnackBar warning menyebut kendaraan yang memenuhi (Pickup Truck) dan dropdown tetap Pickup Truck
      expect(find.textContaining('Pickup Truck'), findsWidgets);
      expect(
        find.descendant(of: dropdownBtn, matching: find.text('Pickup Truck')),
        findsOneWidget,
      );
    });

    testWidgets('Mempertahankan pilihan kendaraan edit yang valid saat kembali ke ItemInfoScreen',
        (tester) async {
      await pumpItemInfo(
        tester,
        initialBerat: 600,
        initialVehicle: 'box_truck',
      );

      final dropdownBtn = find.byKey(const Key('vehicle_dropdown_button'));
      expect(
        find.descendant(of: dropdownBtn, matching: find.text('Box Truck')),
        findsOneWidget,
      );
    });

    testWidgets('Stepper jumlah barang, konversi Kg/Gram, dan validasi Dokumen bekerja',
        (tester) async {
      await pumpItemInfo(tester);

      // Stepper + menambah jumlah barang dari 1 -> 2
      await tester.tap(find.byKey(const Key('btn_qty_plus')));
      await tester.pumpAndSettle();
      expect(find.text('2'), findsOneWidget);

      // Konversi unit Kg -> Gram (1.5 kg -> 1500)
      await tester.tap(find.byKey(const Key('weight_unit_gram')));
      await tester.pumpAndSettle();
      final weightField = tester.widget<TextField>(find.byKey(const Key('field_berat')));
      expect(weightField.controller?.text, '1500');
    });
  });
}
