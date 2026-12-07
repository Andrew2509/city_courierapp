import 'package:flutter/material.dart';

/// Konfigurasi kapasitas satu jenis kendaraan pengiriman City Courier.
class VehicleCapacityLimit {
  final String id; // 'motor', 'mobil', 'pickup_truck', 'box_truck', 'large_truck'
  final String name; // Nama tampilan UI
  final double maxWeight; // kg (Berat Pengiriman maksimal)
  final double maxLength; // cm
  final double maxWidth; // cm
  final double maxHeight; // cm
  final String tagBadge;
  final String shortDescription;
  final IconData icon;

  const VehicleCapacityLimit({
    required this.id,
    required this.name,
    required this.maxWeight,
    required this.maxLength,
    required this.maxWidth,
    required this.maxHeight,
    this.tagBadge = '',
    this.shortDescription = '',
    this.icon = Icons.local_shipping_outlined,
  });

  /// Memeriksa apakah berat (berat pengiriman) dan seluruh dimensi memenuhi batas kapasitas secara bersamaan.
  bool fits({
    required double weight,
    required double length,
    required double width,
    required double height,
  }) {
    return weight <= maxWeight &&
        length <= maxLength &&
        width <= maxWidth &&
        height <= maxHeight;
  }

  /// Ringkasan dimensi maksimal `P×L×T cm`.
  String get dimensionsLabel =>
      '${maxLength.toInt()}×${maxWidth.toInt()}×${maxHeight.toInt()} cm';

  /// Ringkasan dimensi maksimal berjarak `P × L × T cm` untuk tampilan dropdown.
  String get dimensionsSpacedLabel =>
      '${maxLength.toInt()} × ${maxWidth.toInt()} × ${maxHeight.toInt()} cm';

  /// Ringkasan berat maksimal terformat (`20 kg`, `2.000 kg`, dst.).
  String get maxWeightLabel {
    final int w = maxWeight.toInt();
    final formatted = w.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    );
    return '$formatted kg';
  }
}

/// Status hasil deteksi jenis kendaraan.
enum VehicleDetectionStatus {
  /// Memenuhi batas Motor (berat <= 20 kg dan P<=40, L<=40, T<=50 cm).
  motorRecommended,

  /// Melebihi Motor tetapi memenuhi batas Mobil (berat <= 100 kg dan P<=100, L<=100, T<=80 cm).
  mobilAutoSelected,

  /// Melebihi Mobil tetapi memenuhi batas Pickup Truck (berat <= 800 kg dan P<=220, L<=150, T<=120 cm).
  pickupTruckAutoSelected,

  /// Melebihi Pickup Truck tetapi memenuhi batas Box Truck (berat <= 2.000 kg dan P<=310, L<=170, T<=170 cm).
  boxTruckAutoSelected,

  /// Melebihi Box Truck tetapi memenuhi batas Large Truck (berat <= 5.000 kg dan P<=420, L<=200, T<=200 cm).
  largeTruckAutoSelected,

  /// Melebihi batas seluruh armada yang tersedia (melebihi Large Truck).
  overCapacity,
}

/// Hasil evaluasi deteksi kendaraan beserta perincian berat dan pesan edukatif.
class VehicleDetectionResult {
  final VehicleDetectionStatus status;
  final String? recommendedVehicle; // null jika overCapacity
  final String message;
  final bool isValid;
  final List<String> exceededReasons;
  final double actualWeight;
  final double volumetricWeight;
  final double shippingWeight;

  const VehicleDetectionResult({
    required this.status,
    required this.recommendedVehicle,
    required this.message,
    required this.isValid,
    this.exceededReasons = const [],
    this.actualWeight = 0.0,
    this.volumetricWeight = 0.0,
    this.shippingWeight = 0.0,
  });

  bool get isMotor => status == VehicleDetectionStatus.motorRecommended;
  bool get isMobil => status == VehicleDetectionStatus.mobilAutoSelected;
  bool get isPickupTruck =>
      status == VehicleDetectionStatus.pickupTruckAutoSelected;
  bool get isBoxTruck => status == VehicleDetectionStatus.boxTruckAutoSelected;
  bool get isLargeTruck =>
      status == VehicleDetectionStatus.largeTruckAutoSelected;
  bool get isOverCapacity => status == VehicleDetectionStatus.overCapacity;
}

/// Hasil validasi pemilihan kendaraan manual oleh pengguna.
class VehicleSelectionValidation {
  final bool isValid;
  final String? recommendedVehicle;
  final String? message;
  final List<String> reasons;

  const VehicleSelectionValidation({
    required this.isValid,
    this.recommendedVehicle,
    this.message,
    this.reasons = const [],
  });
}

/// Konfigurasi sentral batas kapasitas 5 armada kendaraan City Courier.
///
/// Catatan operasional:
/// - `motor` dan `mobil` mempertahankan batas asli proyek.
/// - `pickup_truck`, `box_truck`, dan `large_truck` menggunakan asumsi kapasitas
///   armada kargo standar logistik Indonesia agar mudah dikonfigurasi ulang di satu tempat.
class VehicleCapacityConfig {
  /// Motor (eksisting): maks 20 kg, 40×40×50 cm.
  static const VehicleCapacityLimit motor = VehicleCapacityLimit(
    id: 'motor',
    name: 'Motor',
    maxWeight: 20.0,
    maxLength: 40.0,
    maxWidth: 40.0,
    maxHeight: 50.0,
    tagBadge: 'CEPAT',
    shortDescription: 'Standar reguler (Maks. 20 kg)',
    icon: Icons.two_wheeler,
  );

  /// Mobil (eksisting): maks 100 kg, 100×100×80 cm.
  static const VehicleCapacityLimit mobil = VehicleCapacityLimit(
    id: 'mobil',
    name: 'Mobil',
    maxWeight: 100.0,
    maxLength: 100.0,
    maxWidth: 100.0,
    maxHeight: 80.0,
    tagBadge: 'MPV / VAN',
    shortDescription: 'Kapasitas besar / banyak barang',
    icon: Icons.directions_car,
  );

  /// Pickup Truck (asumsi standar pickup bak terbuka): maks 800 kg, 220×150×120 cm.
  static const VehicleCapacityLimit pickupTruck = VehicleCapacityLimit(
    id: 'pickup_truck',
    name: 'Pickup Truck',
    maxWeight: 800.0,
    maxLength: 220.0,
    maxWidth: 150.0,
    maxHeight: 120.0,
    tagBadge: 'BAK TERBUKA',
    shortDescription: 'Barang besar & muatan bak pickup',
    icon: Icons.airport_shuttle,
  );

  /// Box Truck (asumsi engkel box tertutup 4 ban): maks 2.000 kg, 310×170×170 cm.
  static const VehicleCapacityLimit boxTruck = VehicleCapacityLimit(
    id: 'box_truck',
    name: 'Box Truck',
    maxWeight: 2000.0,
    maxLength: 310.0,
    maxWidth: 170.0,
    maxHeight: 170.0,
    tagBadge: 'BOX TERTUTUP',
    shortDescription: 'Kargo tertutup aman dari hujan',
    icon: Icons.local_shipping,
  );

  /// Large Truck (asumsi truk CDD / fuso kecil): maks 5.000 kg, 420×200×200 cm.
  static const VehicleCapacityLimit largeTruck = VehicleCapacityLimit(
    id: 'large_truck',
    name: 'Large Truck',
    maxWeight: 5000.0,
    maxLength: 420.0,
    maxWidth: 200.0,
    maxHeight: 200.0,
    tagBadge: 'KARGO BERAT',
    shortDescription: 'Muatan ekstra besar & industri',
    icon: Icons.fire_truck,
  );

  /// Urutan evaluasi kapasitas dari terkecil ke terbesar (wajib untuk auto-detection).
  static const List<VehicleCapacityLimit> allByCapacity = [
    motor,
    mobil,
    pickupTruck,
    boxTruck,
    largeTruck,
  ];

  /// Urutan grid 2 kolom di halaman Informasi Barang:
  /// Baris 1: Motor | Mobil
  /// Baris 2: Box Truck | Pickup Truck
  /// Baris 3: Large Truck
  static const List<VehicleCapacityLimit> gridOrder = [
    motor,
    mobil,
    boxTruck,
    pickupTruck,
    largeTruck,
  ];

  /// Pesan standar sesuai spesifikasi City Courier.
  static const String messageMotorRecommended =
      'Barang kamu memenuhi batas ukuran dan berat untuk pengiriman menggunakan motor.';
  static const String messageMobilAutoSelected =
      'Barang terlalu besar atau terlalu berat untuk motor, sehingga kendaraan otomatis dipilih Mobil.';
  static const String messagePickupTruckAutoSelected =
      'Barang melebihi kapasitas Mobil, sehingga kendaraan otomatis dipilih Pickup Truck.';
  static const String messageBoxTruckAutoSelected =
      'Barang melebihi kapasitas Pickup Truck, sehingga kendaraan otomatis dipilih Box Truck.';
  static const String messageLargeTruckAutoSelected =
      'Barang berukuran sangat besar atau berat, sehingga kendaraan otomatis dipilih Large Truck.';
  static const String messageOverCapacity =
      'Barang melebihi batas ukuran atau berat kendaraan yang tersedia (maks. Large Truck 5.000 kg, 420×200×200 cm).';

  /// Menormalisasi ID/alias kendaraan (`car` -> `mobil`, `pickup` -> `pickup_truck`, dll.).
  static String normalizeId(String? raw) {
    final s = (raw ?? '').trim().toLowerCase().replaceAll('-', '_');
    if (s == 'motor') return 'motor';
    if (s == 'mobil' || s == 'car') return 'mobil';
    if (s == 'pickup_truck' || s == 'pickup truck' || s == 'pickup') {
      return 'pickup_truck';
    }
    if (s == 'box_truck' || s == 'box truck' || s == 'box') {
      return 'box_truck';
    }
    if (s == 'large_truck' || s == 'large truck' || s == 'truck') {
      return 'large_truck';
    }
    return 'motor';
  }

  /// Mengambil konfigurasi [VehicleCapacityLimit] berdasarkan ID kendaraan (null-safe fallback ke Motor).
  static VehicleCapacityLimit resolve(String? rawId) {
    final id = normalizeId(rawId);
    for (final v in allByCapacity) {
      if (v.id == id) return v;
    }
    return motor;
  }

  /// Mengambil konfigurasi [VehicleCapacityLimit] hanya jika [rawId] dikenali.
  static VehicleCapacityLimit? findById(String? rawId) {
    final s = (rawId ?? '').trim().toLowerCase().replaceAll('-', '_');
    if (s.isEmpty) return null;
    final id = normalizeId(s);
    if (s != 'motor' &&
        s != 'mobil' &&
        s != 'car' &&
        s != 'pickup_truck' &&
        s != 'pickup truck' &&
        s != 'pickup' &&
        s != 'box_truck' &&
        s != 'box truck' &&
        s != 'box' &&
        s != 'large_truck' &&
        s != 'large truck' &&
        s != 'truck') {
      return null;
    }
    return resolve(id);
  }

  static String displayName(String? rawId) => resolve(rawId).name;

  static IconData iconFor(String? rawId) => resolve(rawId).icon;

  /// Menghitung berat volumetrik dalam satuan kg: `(P × L × T) ÷ 6000`.
  static double calculateVolumetricWeight({
    required double length,
    required double width,
    required double height,
  }) {
    if (length <= 0 || width <= 0 || height <= 0) {
      return 0.0;
    }
    return (length * width * height) / 6000.0;
  }

  /// Menentukan berat yang digunakan untuk pengiriman: `MAX(Berat Aktual, Berat Volumetrik)`.
  static double calculateShippingWeight({
    required double actualWeight,
    required double volumetricWeight,
  }) {
    final safeActual = actualWeight > 0 ? actualWeight : 0.0;
    final safeVolumetric = volumetricWeight > 0 ? volumetricWeight : 0.0;
    return safeActual > safeVolumetric ? safeActual : safeVolumetric;
  }

  static List<String> _buildExceededReasons({
    required VehicleCapacityLimit limit,
    required double actualWeight,
    required double volumetricWeight,
    required double shippingWeight,
    required double length,
    required double width,
    required double height,
  }) {
    String formatKg(double val) {
      return val % 1 == 0
          ? '${val.toInt()} kg'
          : '${val.toStringAsFixed(1)} kg';
    }

    final reasons = <String>[];
    if (shippingWeight > limit.maxWeight) {
      if (volumetricWeight > actualWeight) {
        reasons.add(
          'Berat volumetrik (${formatKg(shippingWeight)}) melebihi batas ${limit.name} ${limit.maxWeightLabel}',
        );
      } else {
        reasons.add(
          'Berat aktual (${formatKg(shippingWeight)}) melebihi batas ${limit.name} ${limit.maxWeightLabel}',
        );
      }
    }
    if (length > limit.maxLength) {
      reasons.add(
        'Panjang ${length.toStringAsFixed(1)} cm melebihi batas ${limit.name} ${limit.maxLength.toInt()} cm',
      );
    }
    if (width > limit.maxWidth) {
      reasons.add(
        'Lebar ${width.toStringAsFixed(1)} cm melebihi batas ${limit.name} ${limit.maxWidth.toInt()} cm',
      );
    }
    if (height > limit.maxHeight) {
      reasons.add(
        'Tinggi ${height.toStringAsFixed(1)} cm melebihi batas ${limit.name} ${limit.maxHeight.toInt()} cm',
      );
    }
    return reasons;
  }

  /// Validasi apakah [vehicleId] mampu menampung barang dengan berat dan dimensi tertentu.
  static VehicleSelectionValidation validateSelection({
    required String vehicleId,
    required double weight,
    required double length,
    required double width,
    required double height,
  }) {
    final double actualWeight = weight > 0 ? weight : 0.0;
    final double safeLength = length > 0 ? length : 0.0;
    final double safeWidth = width > 0 ? width : 0.0;
    final double safeHeight = height > 0 ? height : 0.0;

    final double volumetricWeight = calculateVolumetricWeight(
      length: safeLength,
      width: safeWidth,
      height: safeHeight,
    );
    final double shippingWeight = calculateShippingWeight(
      actualWeight: actualWeight,
      volumetricWeight: volumetricWeight,
    );

    final target = resolve(vehicleId);
    if (target.fits(
      weight: shippingWeight,
      length: safeLength,
      width: safeWidth,
      height: safeHeight,
    )) {
      return const VehicleSelectionValidation(isValid: true);
    }

    final reasons = _buildExceededReasons(
      limit: target,
      actualWeight: actualWeight,
      volumetricWeight: volumetricWeight,
      shippingWeight: shippingWeight,
      length: safeLength,
      width: safeWidth,
      height: safeHeight,
    );

    final detection = detect(
      weight: actualWeight,
      length: safeLength,
      width: safeWidth,
      height: safeHeight,
    );

    final recName = detection.recommendedVehicle != null
        ? displayName(detection.recommendedVehicle)
        : null;
    final recommendationHint = recName != null
        ? ' Silakan pilih kendaraan dengan kapasitas lebih besar ($recName direkomendasikan).'
        : ' Berat atau dimensi melebihi kapasitas maksimal seluruh armada kami.';

    return VehicleSelectionValidation(
      isValid: false,
      recommendedVehicle: detection.recommendedVehicle,
      reasons: reasons,
      message:
          'Ukuran barang melebihi kapasitas ${target.name} (maks. ${target.maxWeightLabel}, ${target.dimensionsLabel}).$recommendationHint',
    );
  }

  /// Mendeteksi jenis kendaraan yang sesuai secara otomatis berdasarkan berat dan dimensi barang.
  static VehicleDetectionResult detect({
    required double weight, // Berat Aktual (kg)
    required double length, // Panjang (cm)
    required double width, // Lebar (cm)
    required double height, // Tinggi (cm)
  }) {
    final double actualWeight = weight > 0 ? weight : 0.0;
    final double safeLength = length > 0 ? length : 0.0;
    final double safeWidth = width > 0 ? width : 0.0;
    final double safeHeight = height > 0 ? height : 0.0;

    final double volumetricWeight = calculateVolumetricWeight(
      length: safeLength,
      width: safeWidth,
      height: safeHeight,
    );

    final double shippingWeight = calculateShippingWeight(
      actualWeight: actualWeight,
      volumetricWeight: volumetricWeight,
    );

    for (int i = 0; i < allByCapacity.length; i++) {
      final candidate = allByCapacity[i];
      if (candidate.fits(
        weight: shippingWeight,
        length: safeLength,
        width: safeWidth,
        height: safeHeight,
      )) {
        final status = switch (candidate.id) {
          'motor' => VehicleDetectionStatus.motorRecommended,
          'mobil' => VehicleDetectionStatus.mobilAutoSelected,
          'pickup_truck' => VehicleDetectionStatus.pickupTruckAutoSelected,
          'box_truck' => VehicleDetectionStatus.boxTruckAutoSelected,
          _ => VehicleDetectionStatus.largeTruckAutoSelected,
        };
        final msg = switch (candidate.id) {
          'motor' => messageMotorRecommended,
          'mobil' => messageMobilAutoSelected,
          'pickup_truck' => messagePickupTruckAutoSelected,
          'box_truck' => messageBoxTruckAutoSelected,
          _ => messageLargeTruckAutoSelected,
        };

        final prevReasons = i > 0
            ? _buildExceededReasons(
                limit: allByCapacity[i - 1],
                actualWeight: actualWeight,
                volumetricWeight: volumetricWeight,
                shippingWeight: shippingWeight,
                length: safeLength,
                width: safeWidth,
                height: safeHeight,
              )
            : const <String>[];

        return VehicleDetectionResult(
          status: status,
          recommendedVehicle: candidate.id,
          message: msg,
          isValid: true,
          exceededReasons: prevReasons,
          actualWeight: actualWeight,
          volumetricWeight: volumetricWeight,
          shippingWeight: shippingWeight,
        );
      }
    }

    final overAllReasons = _buildExceededReasons(
      limit: largeTruck,
      actualWeight: actualWeight,
      volumetricWeight: volumetricWeight,
      shippingWeight: shippingWeight,
      length: safeLength,
      width: safeWidth,
      height: safeHeight,
    );

    return VehicleDetectionResult(
      status: VehicleDetectionStatus.overCapacity,
      recommendedVehicle: null,
      message: messageOverCapacity,
      isValid: false,
      exceededReasons: overAllReasons,
      actualWeight: actualWeight,
      volumetricWeight: volumetricWeight,
      shippingWeight: shippingWeight,
    );
  }

  /// Menghitung volume dalam satuan cm³ (`P × L × T`).
  static double calculateVolumeCm3({
    required double length,
    required double width,
    required double height,
  }) {
    if (length <= 0 || width <= 0 || height <= 0) return 0.0;
    return length * width * height;
  }

  /// Mengonversi volume cm³ ke satuan Liter (`1 Liter = 1.000 cm³`).
  static double convertCm3ToLiter(double volumeCm3) {
    if (volumeCm3 <= 0) return 0.0;
    return volumeCm3 / 1000.0;
  }
}
