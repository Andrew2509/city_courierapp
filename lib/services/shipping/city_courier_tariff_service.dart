import 'dart:math';
import 'package:latlong2/latlong.dart';
import 'package:city_courierapp/models/shipping/vehicle_capacity_config.dart';
import 'package:city_courierapp/models/shipping/schedule_time_config.dart';

/// Layanan kalkulasi tarif dan estimasi pengiriman instan City Courier.
/// Menyesuaikan dengan model bisnis on-demand dalam kota (seperti GoSend).
class CityCourierTariffService {
  CityCourierTariffService._();

  /// Jam operasional layanan City Courier (08:00 AM - 07:00 PM)
  static const int operatingStartHour = 8;
  static const int operatingEndHour = 19;

  /// Mengonversi nilai dynamic (num, int, double, String) ke double? secara aman tanpa exception.
  static double? parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    if (value is String) {
      final trimmed = value.trim();
      if (trimmed.isEmpty) return null;
      return double.tryParse(trimmed);
    }
    return null;
  }

  /// Rumus Berat Volumetrik (kg):
  /// (Panjang × Lebar × Tinggi) ÷ 6000
  static double calculateVolumetricWeight({
    required double length,
    required double width,
    required double height,
  }) {
    return VehicleCapacityConfig.calculateVolumetricWeight(
      length: length,
      width: width,
      height: height,
    );
  }

  /// Rumus Berat Pengiriman (kg):
  /// MAX(Berat Aktual, Berat Volumetrik)
  static double calculateShippingWeight({
    required double actualWeight,
    required double volumetricWeight,
  }) {
    return VehicleCapacityConfig.calculateShippingWeight(
      actualWeight: actualWeight,
      volumetricWeight: volumetricWeight,
    );
  }

  /// Menghitung estimasi jarak pengiriman dalam satuan kilometer (km).
  /// Menggunakan koordinat jika tersedia (dengan faktor jalan riil kota ~1.35x),
  /// atau estimasi jarak antar-wilayah jika koordinat kosong.
  static double calculateDistanceKm({
    dynamic originLat,
    dynamic originLng,
    dynamic destLat,
    dynamic destLng,
    String? originName,
    String? destName,
  }) {
    final oLat = parseDouble(originLat);
    final oLng = parseDouble(originLng);
    final dLat = parseDouble(destLat);
    final dLng = parseDouble(destLng);

    // 1. Cek koordinat valid (bukan 0.0 atau null)
    if (oLat != null &&
        oLng != null &&
        dLat != null &&
        dLng != null &&
        oLat != 0.0 &&
        oLng != 0.0 &&
        dLat != 0.0 &&
        dLng != 0.0) {
      final p1 = LatLng(oLat, oLng);
      final p2 = LatLng(dLat, dLng);
      const dist = Distance();
      final straightKm = dist.as(LengthUnit.Kilometer, p1, p2);

      // Faktor rute jalan perkotaan (detour factor)
      final roadKm = straightKm * 1.35;
      return max(1.0, double.parse(roadKm.toStringAsFixed(1)));
    }

    // 2. Fallback cerdas berdasarkan nama wilayah (misal Sidoarjo - Surabaya)
    final orig = (originName ?? '').toUpperCase();
    final dest = (destName ?? '').toUpperCase();

    if (orig.isNotEmpty && dest.isNotEmpty) {
      // Jika antar kota berbeda di Jawa Timur / Jabodetabek
      if ((orig.contains('SIDOARJO') && dest.contains('SURABAYA')) ||
          (orig.contains('SURABAYA') && dest.contains('SIDOARJO'))) {
        return 18.0;
      }
      if ((orig.contains('JAKARTA') && dest.contains('TANGERANG')) ||
          (orig.contains('TANGERANG') && dest.contains('JAKARTA'))) {
        return 22.0;
      }
      if ((orig.contains('JAKARTA') && dest.contains('BEKASI')) ||
          (orig.contains('BEKASI') && dest.contains('JAKARTA'))) {
        return 20.0;
      }
      if ((orig.contains('JAKARTA') && dest.contains('DEPOK')) ||
          (orig.contains('DEPOK') && dest.contains('JAKARTA'))) {
        return 25.0;
      }
    }

    // Standar pengiriman dalam kota rata-rata 5-8 km
    return 5.0;
  }

  /// Cek apakah saat ini berada dalam jam operasional layanan penjemputan sekarang (08:00 - 19:00).
  static bool isOperatingNow({DateTime? referenceNow}) {
    final now = referenceNow ?? DateTime.now();
    return now.hour >= operatingStartHour && now.hour < operatingEndHour;
  }

  /// Menghitung tarif pengiriman City Courier untuk seluruh 5 pilihan armada:
  /// - `motor`: Rp9.000 (3 km pertama) + Rp1.800/km + Rp800/kg (> 5 kg)
  /// - `mobil`: Rp16.000 (3 km pertama) + Rp3.000/km + Rp500/kg (> 20 kg)
  /// - `pickup_truck`: Rp65.000 (3 km pertama) + Rp6.500/km + Rp400/kg (> 100 kg)
  /// - `box_truck`: Rp95.000 (3 km pertama) + Rp8.500/km + Rp350/kg (> 300 kg)
  /// - `large_truck`: Rp165.000 (3 km pertama) + Rp12.500/km + Rp300/kg (> 1.000 kg)
  ///
  /// Pembulatan hasil akhir ke kelipatan Rp100 terdekat.
  static int calculatePrice({
    required String vehicleType,
    required double distanceKm,
    required double shippingWeightKg,
  }) {
    final normalized = VehicleCapacityConfig.normalizeId(vehicleType);
    final dist = max(1.0, distanceKm);
    final weight = max(0.1, shippingWeightKg);

    const double baseKm = 3.0;
    final ({int basePrice, int pricePerKm, double weightThreshold, int surchargePerKg}) spec =
        switch (normalized) {
      'mobil' => (
          basePrice: 16000,
          pricePerKm: 3000,
          weightThreshold: 20.0,
          surchargePerKg: 500,
        ),
      'pickup_truck' => (
          basePrice: 65000,
          pricePerKm: 6500,
          weightThreshold: 100.0,
          surchargePerKg: 400,
        ),
      'box_truck' => (
          basePrice: 95000,
          pricePerKm: 8500,
          weightThreshold: 300.0,
          surchargePerKg: 350,
        ),
      'large_truck' => (
          basePrice: 165000,
          pricePerKm: 12500,
          weightThreshold: 1000.0,
          surchargePerKg: 300,
        ),
      _ => (
          basePrice: 9000,
          pricePerKm: 1800,
          weightThreshold: 5.0,
          surchargePerKg: 800,
        ),
    };

    double total = spec.basePrice.toDouble();
    if (dist > baseKm) {
      total += (dist - baseKm) * spec.pricePerKm;
    }
    if (weight > spec.weightThreshold) {
      total += (weight - spec.weightThreshold) * spec.surchargePerKg;
    }

    return (total / 100).round() * 100;
  }

  /// Apakah kendaraan ini termasuk armada kargo internal City Courier
  /// (tidak menggunakan tarif paket reguler RajaOngkir).
  static bool isInternalCargoFleet(String vehicleType) {
    final id = VehicleCapacityConfig.normalizeId(vehicleType);
    return id == 'pickup_truck' || id == 'box_truck' || id == 'large_truck';
  }

  /// Label sumber perhitungan tarif untuk transparansi di UI.
  static String pricingSourceLabel(String vehicleType) {
    final id = VehicleCapacityConfig.normalizeId(vehicleType);
    return isInternalCargoFleet(id)
        ? 'Tarif Armada Kargo City Courier (${VehicleCapacityConfig.displayName(id)})'
        : 'Tarif Instan City Courier (${VehicleCapacityConfig.displayName(id)})';
  }

  /// Format teks estimasi tiba berbasis waktu (bukan hari):
  /// - Pickup Sekarang: "Estimasi 30–60 menit" / "Estimasi 60–90 menit" / jam
  /// - Jadwal Pickup: "Tiba sekitar 11:00 AM–12:00 PM"
  static String calculateEstimationText({
    required String vehicleType,
    required double distanceKm,
    bool isScheduled = false,
    DateTime? scheduledDateTime,
    DateTime? referenceNow,
  }) {
    final normalized = VehicleCapacityConfig.normalizeId(vehicleType);
    final dist = max(1.0, distanceKm);

    final ({double prepMins, double minsPerKm}) timing = switch (normalized) {
      'mobil' => (prepMins: 20.0, minsPerKm: 3.5),
      'pickup_truck' => (prepMins: 25.0, minsPerKm: 4.0),
      'box_truck' => (prepMins: 30.0, minsPerKm: 4.5),
      'large_truck' => (prepMins: 40.0, minsPerKm: 5.0),
      _ => (prepMins: 15.0, minsPerKm: 2.5),
    };

    // 1. Jika Dijadwalkan (isScheduled == true dan ada waktu pickup)
    if (isScheduled && scheduledDateTime != null) {
      final double travelMins = timing.prepMins + dist * timing.minsPerKm;
      final startMins = max(30, (travelMins * 0.8).round());
      final endMins = max(startMins + 30, (travelMins * 1.3).round());

      final startArrival = scheduledDateTime.add(Duration(minutes: startMins));
      final endArrival = scheduledDateTime.add(Duration(minutes: endMins));

      final startStr =
          ScheduleTimeConfig.format12Hour(startArrival.hour, startArrival.minute);
      final endStr =
          ScheduleTimeConfig.format12Hour(endArrival.hour, endArrival.minute);

      return 'Tiba sekitar $startStr–$endStr';
    }

    // 2. Pickup Sekarang
    final totalMinutes = timing.prepMins + (dist * timing.minsPerKm);
    if (normalized == 'motor') {
      if (totalMinutes <= 45) return 'Estimasi 30–60 menit';
      if (totalMinutes <= 75) return 'Estimasi 45–60 menit';
    } else if (normalized == 'mobil') {
      if (totalMinutes <= 60) return 'Estimasi 30–90 menit';
      if (totalMinutes <= 90) return 'Estimasi 60–90 menit';
    } else {
      if (totalMinutes <= 75) return 'Estimasi 45–90 menit';
      if (totalMinutes <= 120) return 'Estimasi 60–120 menit';
    }

    final startH = max(1, (totalMinutes / 60).floor());
    final endH = max(startH + 1, (totalMinutes / 60).ceil());
    return 'Estimasi $startH–$endH jam';
  }
}

