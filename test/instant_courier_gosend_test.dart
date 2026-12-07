import 'package:flutter_test/flutter_test.dart';
import 'package:city_courierapp/services/shipping/city_courier_tariff_service.dart';

void main() {
  group('CityCourierTariffService - Unit Tests', () {
    test('Perhitungan Berat Volumetrik dan Berat Pengiriman', () {
      // P: 30 cm, L: 30 cm, T: 30 cm -> Volumetrik = 27000 / 6000 = 4.5 kg
      final vol = CityCourierTariffService.calculateVolumetricWeight(
        length: 30,
        width: 30,
        height: 30,
      );
      expect(vol, 4.5);

      // Aktual: 5 kg, Volumetrik: 4.5 kg -> MAX = 5 kg
      final shippingWeight = CityCourierTariffService.calculateShippingWeight(
        actualWeight: 5.0,
        volumetricWeight: vol,
      );
      expect(shippingWeight, 5.0);

      // Aktual: 2 kg, Volumetrik: 4.5 kg -> MAX = 4.5 kg
      final shippingWeightVol = CityCourierTariffService.calculateShippingWeight(
        actualWeight: 2.0,
        volumetricWeight: vol,
      );
      expect(shippingWeightVol, 4.5);
    });

    test('Perhitungan Tarif Motor (Rp12.600 untuk 5 km) dan Mobil (Rp20.000 untuk 4.3 km)', () {
      // Motor: 5 km, 5 kg -> 9.000 + (2 km * 1.800) = Rp12.600
      final priceMotor = CityCourierTariffService.calculatePrice(
        vehicleType: 'motor',
        distanceKm: 5.0,
        shippingWeightKg: 5.0,
      );
      expect(priceMotor, 12600);

      // Mobil: 4.33 km, 10 kg -> 16.000 + (1.33 km * 3.000) = Rp20.000
      final priceMobil = CityCourierTariffService.calculatePrice(
        vehicleType: 'mobil',
        distanceKm: 4.33,
        shippingWeightKg: 10.0,
      );
      expect(priceMobil, 20000);
    });

    test('Estimasi Berbasis Waktu Instant (menit/jam)', () {
      final textMotor = CityCourierTariffService.calculateEstimationText(
        vehicleType: 'motor',
        distanceKm: 5.0,
        isScheduled: false,
      );
      expect(textMotor.contains('menit') || textMotor.contains('jam'), true);
      expect(textMotor.contains('hari'), false);

      final textMobil = CityCourierTariffService.calculateEstimationText(
        vehicleType: 'mobil',
        distanceKm: 5.0,
        isScheduled: false,
      );
      expect(textMobil.contains('menit') || textMobil.contains('jam'), true);
      expect(textMobil.contains('hari'), false);
    });

    test('Estimasi Terjadwal dihitung dari jam pickup (contoh: 10:00 AM -> 11:00 AM–12:00 PM)', () {
      final pickupDt = DateTime(2026, 10, 29, 10, 0); // Besok 10:00 AM
      final textScheduled = CityCourierTariffService.calculateEstimationText(
        vehicleType: 'motor',
        distanceKm: 8.0,
        isScheduled: true,
        scheduledDateTime: pickupDt,
      );

      expect(textScheduled.startsWith('Tiba sekitar'), true);
      expect(textScheduled.contains('AM') || textScheduled.contains('PM'), true);
      expect(textScheduled.contains('hari'), false);
    });
  });
}
