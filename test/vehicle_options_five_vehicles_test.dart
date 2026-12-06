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
    test('Urutan grid 2 kolom dan batas kapasitas kelima armada konsisten', () {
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
      // Tier 1: Motor (10 kg, 30x25x20 cm)
      expect(
        VehicleCapacityConfig.detect(weight: 10, length: 30, width: 25, height: 20)
            .recommendedVehicle,
        'motor',
      );
      // Tier 2: Mobil (45 kg, 70x60x50 cm)
      expect(
        VehicleCapacityConfig.detect(weight: 45, length: 70, width: 60, height: 50)
            .recommendedVehicle,
        'mobil',
      );
      // Tier 3: Pickup Truck (350 kg, 150x110x90 cm)
      expect(
        VehicleCapacityConfig.detect(weight: 350, length: 150, width: 110, height: 90)
            .recommendedVehicle,
        'pickup_truck',
      );
      // Tier 4: Box Truck (1200 kg, 250x150x140 cm)
      expect(
        VehicleCapacityConfig.detect(weight: 1200, length: 250, width: 150, height: 140)
            .recommendedVehicle,
        'box_truck',
      );
      // Tier 5: Large Truck (3500 kg, 380x190x180 cm)
      expect(
        VehicleCapacityConfig.detect(weight: 3500, length: 380, width: 190, height: 180)
            .recommendedVehicle,
        'large_truck',
      );
      // Melebihi Large Truck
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

      // Motor: 9000 + 2*1800 = 12600
      expect(motor, 12600);
      // Mobil: 16000 + 2*3000 = 22000
      expect(mobil, 22000);
      // Setiap armada naik berjenjang & tidak pernah jatuh ke tarif motor
      expect(pickup, greaterThan(mobil));
      expect(box, greaterThan(pickup));
      expect(large, greaterThan(box));

      expect(CityCourierTariffService.isInternalCargoFleet('box_truck'), isTrue);
      expect(CityCourierTariffService.isInternalCargoFleet('pickup_truck'), isTrue);
      expect(CityCourierTariffService.isInternalCargoFleet('large_truck'), isTrue);
      expect(CityCourierTariffService.isInternalCargoFleet('motor'), isFalse);
    });
  });

  group('ItemInfoScreen — Grid 2 Kolom & 5 Pilihan Kendaraan', () {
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

    testWidgets('Menampilkan 5 kartu kendaraan dalam grid 2 kolom tanpa overflow pada 390px dan 310px',
        (tester) async {
      for (final viewport in [const Size(390, 844), const Size(310, 800)]) {
        await pumpItemInfo(tester, size: viewport);
        expect(tester.takeException(), isNull);

        expect(find.byKey(const Key('item_info_vehicle_motor')), findsOneWidget);
        expect(find.byKey(const Key('item_info_vehicle_mobil')), findsOneWidget);
        expect(find.byKey(const Key('item_info_vehicle_box_truck')), findsOneWidget);
        expect(find.byKey(const Key('item_info_vehicle_pickup_truck')), findsOneWidget);
        expect(find.byKey(const Key('item_info_vehicle_large_truck')), findsOneWidget);

        // Verifikasi posisi baris & lebar kartu konsisten
        final motorRect = tester.getRect(find.byKey(const Key('item_info_vehicle_motor')));
        final mobilRect = tester.getRect(find.byKey(const Key('item_info_vehicle_mobil')));
        final boxRect = tester.getRect(find.byKey(const Key('item_info_vehicle_box_truck')));
        final pickupRect = tester.getRect(find.byKey(const Key('item_info_vehicle_pickup_truck')));
        final largeRect = tester.getRect(find.byKey(const Key('item_info_vehicle_large_truck')));

        expect(motorRect.top, closeTo(mobilRect.top, 2.0));
        expect(boxRect.top, closeTo(pickupRect.top, 2.0));
        expect(boxRect.top, greaterThan(motorRect.bottom));
        expect(largeRect.top, greaterThan(boxRect.bottom));
        expect(largeRect.width, closeTo(motorRect.width, 2.0));
      }
    });

    testWidgets('Deteksi otomatis berubah dari Motor -> Box Truck saat berat diisi 1200 kg',
        (tester) async {
      await pumpItemInfo(tester);

      final weightField = find.byKey(const Key('field_berat'));
      await tester.enterText(weightField, '1200');
      await tester.pumpAndSettle();

      // Badge "Direkomendasikan" tampil & kartu box_truck mendapat rekomendasi + terpilih
      expect(find.text('Direkomendasikan'), findsOneWidget);
      final boxCard = find.byKey(const Key('item_info_vehicle_box_truck'));
      expect(
        find.descendant(of: boxCard, matching: find.text('Direkomendasikan')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: boxCard, matching: find.byIcon(Icons.check)),
        findsOneWidget,
      );
    });

    testWidgets('Memilih kendaraan yang terlalu kecil saat berat 350 kg ditolak dengan pesan',
        (tester) async {
      await pumpItemInfo(tester);

      final weightField = find.byKey(const Key('field_berat'));
      await tester.enterText(weightField, '350');
      await tester.pumpAndSettle();

      final motorCard = find.byKey(const Key('item_info_vehicle_motor'));
      await tester.ensureVisible(motorCard);
      await tester.tap(motorCard);
      await tester.pumpAndSettle();

      expect(find.textContaining('Pickup Truck'), findsWidgets);
    });

    testWidgets('Mempertahankan pilihan kendaraan edit yang valid saat kembali ke ItemInfoScreen',
        (tester) async {
      await pumpItemInfo(
        tester,
        initialBerat: 600,
        initialVehicle: 'box_truck',
      );

      final boxCard = find.byKey(const Key('item_info_vehicle_box_truck'));
      expect(
        find.descendant(of: boxCard, matching: find.byIcon(Icons.check)),
        findsOneWidget,
      );
    });
  });
}
