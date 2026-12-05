class ShipmentModel {
  final int id;
  final String orderNumber;
  final String? trackingNumber;
  /// Nama pemilik akun Customer yang membuat pesanan.
  final String customerName;
  final String? customerPhone;
  /// Nama orang yang menyerahkan barang di lokasi penjemputan.
  final String pickupContactName;
  /// Alias backward-compatible untuk kontak pickup.
  final String senderName;
  final String? senderPhone;
  final String recipientName;
  final String recipientPhone;
  final String pickupAddress;
  final String deliveryAddress;
  final double weight;
  final String? itemType;
  final double? itemLength;
  final double? itemWidth;
  final double? itemHeight;
  final double? distance;
  final double totalPrice;
  final String status;
  final String statusLabel;
  final int? courierId;
  final String? courierName;
  final String? courierPhone;
  final String? courierPhoto;
  final String? courierVehicleBrand;
  final String? courierVehicleModel;
  final String? courierVehiclePlate;
  final double? courierRatingAvg;
  final int? courierRatingCount;
  final DateTime? orderDate;

  /// Deskripsi kendaraan kurir (e.g. "Honda Vario • B 4920 SDC")
  String get courierVehicleDescription {
    final brandModel = [
      if (courierVehicleBrand != null && courierVehicleBrand!.trim().isNotEmpty)
        courierVehicleBrand!.trim(),
      if (courierVehicleModel != null && courierVehicleModel!.trim().isNotEmpty)
        courierVehicleModel!.trim(),
    ].join(' ');

    final plate = courierVehiclePlate?.trim() ?? '';

    if (brandModel.isNotEmpty && plate.isNotEmpty) {
      return '$brandModel • $plate';
    } else if (brandModel.isNotEmpty) {
      return brandModel;
    } else if (plate.isNotEmpty) {
      return plate;
    }
    return '';
  }
  final DateTime? pickupScheduledAt;
  final DateTime? estimatedDelivery;
  final DateTime? pickedUpAt;
  final DateTime? deliveredAt;
  final String? notes;
  final double? latitudePickup;
  final double? longitudePickup;
  final double? latitudeDelivery;
  final double? longitudeDelivery;
  final DateTime createdAt;
  final DateTime updatedAt;
  final PaymentInfo? paymentInfo;
  final String? vehicleType;
  final bool? scheduledPickup;
  final String? pickupTime;
  final String? shippingMethod;
  final int? dropPointId;
  final String? dropPointName;
  final String? dropPointAddress;
  final int? orderId;
  final int? courierUserId;
  final String? paymentMethod;
  final DateTime? cancelledAt;
  final String? cancellationReason;
  final bool hasReview;
  final bool canReview;
  final Map<String, dynamic>? review;

  bool get isDropoff {
    final m = (shippingMethod ?? '').toLowerCase();
    return m.contains('dropoff') ||
        dropPointId != null ||
        (dropPointName != null && dropPointName!.trim().isNotEmpty);
  }

  ShipmentModel({
    required this.id,
    required this.orderNumber,
    this.trackingNumber,
    String? customerName,
    this.customerPhone,
    String? pickupContactName,
    required this.senderName,
    this.senderPhone,
    required this.recipientName,
    required this.recipientPhone,
    required this.pickupAddress,
    required this.deliveryAddress,
    required this.weight,
    this.itemType,
    this.itemLength,
    this.itemWidth,
    this.itemHeight,
    this.distance,
    required this.totalPrice,
    required this.status,
    required this.statusLabel,
    this.courierId,
    this.courierName,
    this.courierPhone,
    this.courierPhoto,
    this.courierVehicleBrand,
    this.courierVehicleModel,
    this.courierVehiclePlate,
    this.courierRatingAvg,
    this.courierRatingCount,
    this.orderDate,
    this.pickupScheduledAt,
    this.estimatedDelivery,
    this.pickedUpAt,
    this.deliveredAt,
    this.notes,
    this.latitudePickup,
    this.longitudePickup,
    this.latitudeDelivery,
    this.longitudeDelivery,
    required this.createdAt,
    required this.updatedAt,
    this.paymentInfo,
    this.vehicleType,
    this.scheduledPickup,
    this.pickupTime,
    this.shippingMethod,
    this.dropPointId,
    this.dropPointName,
    this.dropPointAddress,
    this.orderId,
    this.courierUserId,
    this.paymentMethod,
    this.cancelledAt,
    this.cancellationReason,
    this.hasReview = false,
    this.canReview = false,
    this.review,
  })  : customerName = (customerName != null && customerName.trim().isNotEmpty)
            ? customerName.trim()
            : senderName,
        pickupContactName =
            (pickupContactName != null && pickupContactName.trim().isNotEmpty)
                ? pickupContactName.trim()
                : senderName;

  factory ShipmentModel.fromJson(Map<String, dynamic> json) {
    double parseDouble(dynamic value) {
      if (value == null) return 0.0;
      if (value is num) return value.toDouble();
      if (value is String) return double.tryParse(value) ?? 0.0;
      return 0.0;
    }

    final dropPointMap = json['drop_point'] is Map
        ? Map<String, dynamic>.from(json['drop_point'] as Map)
        : null;
    final dynamic rawDropPointId = json['drop_point_id'] ?? dropPointMap?['id'];
    final int? parsedDropPointId = rawDropPointId is int
        ? rawDropPointId
        : int.tryParse(rawDropPointId?.toString() ?? '');

    DateTime? parseDateSafe(dynamic value) {
      if (value == null) return null;
      if (value is DateTime) return value.isUtc ? value.toLocal() : value;
      final parsed = DateTime.tryParse(value.toString());
      if (parsed == null) return null;
      return parsed.isUtc ? parsed.toLocal() : parsed;
    }

    final rawOwner = (json['order_owner_name'] ?? json['customer_name'] ?? '')
        .toString()
        .trim();
    final rawPickupContact =
        (json['pickup_contact_name'] ?? json['sender_name'] ?? '')
            .toString()
            .trim();
    final resolvedOwner = rawOwner.isNotEmpty
        ? rawOwner
        : (rawPickupContact.isNotEmpty ? rawPickupContact : 'Pengirim');
    final resolvedPickupContact =
        rawPickupContact.isNotEmpty ? rawPickupContact : resolvedOwner;

    final courierMap = json['courier'] is Map
        ? Map<String, dynamic>.from(json['courier'] as Map)
        : null;
    final rawCourierName =
        (courierMap?['name'] ?? json['courier_name'])?.toString().trim();
    // Abaikan nama kendaraan lama ("Motor"/"Mobil") bila belum ada kurir ditugaskan
    final cleanCourierName = (rawCourierName != null &&
            rawCourierName.isNotEmpty &&
            (courierMap != null ||
                (rawCourierName.toLowerCase() != 'motor' &&
                    rawCourierName.toLowerCase() != 'mobil')))
        ? rawCourierName
        : null;

    return ShipmentModel(
      id: json['id'] ?? 0,
      orderNumber: json['shipment_number'] ?? json['order_number'] ?? '',
      trackingNumber: json['tracking_number'],
      customerName: resolvedOwner,
      customerPhone: json['customer_phone']?.toString(),
      pickupContactName: resolvedPickupContact,
      senderName: resolvedPickupContact,
      senderPhone: json['sender_phone'],
      recipientName: json['receiver_name'] ?? json['recipient_name'] ?? '',
      recipientPhone: json['receiver_phone'] ?? json['recipient_phone'] ?? '',
      pickupAddress: json['sender_address'] ?? json['pickup_address'] ?? '',
      deliveryAddress: json['receiver_address'] ?? json['delivery_address'] ?? '',
      weight: parseDouble(json['package_weight'] ?? json['weight']),
      itemType: json['package_description'] ?? json['item_type'],
      itemLength: json['item_length'] != null ? parseDouble(json['item_length']) : null,
      itemWidth: json['item_width'] != null ? parseDouble(json['item_width']) : null,
      itemHeight: json['item_height'] != null ? parseDouble(json['item_height']) : null,
      distance: json['distance'] != null ? parseDouble(json['distance']) : null,
      totalPrice: parseDouble(json['total_cost'] ?? json['total_price']),
      status: json['status'] ?? 'pending',
      statusLabel: json['status_label'] ?? 'Sedang Diproses',
      courierId: int.tryParse((json['courier_id'] ?? courierMap?['id'] ?? '').toString()),
      courierName: cleanCourierName,
      courierPhone: json['courier_phone'] ?? (courierMap?['phone']?.toString()),
      courierPhoto: json['courier_photo'] ??
          json['courier_avatar'] ??
          json['photo_url'] ??
          (courierMap != null
              ? (courierMap['photo'] ??
                  courierMap['avatar'] ??
                  courierMap['photo_url'] ??
                  courierMap['profile_photo_url'])
              : null),
      courierVehicleBrand: json['courier_vehicle_brand'] ??
          json['vehicle_brand'] ??
          (courierMap != null
              ? (courierMap['vehicle_brand'] ??
                  (courierMap['courier_details'] is Map ? courierMap['courier_details']['vehicle_brand'] : null))
              : null) ??
          (json['courier_details'] is Map ? json['courier_details']['vehicle_brand'] : null),
      courierVehicleModel: json['courier_vehicle_model'] ??
          json['vehicle_model'] ??
          (courierMap != null
              ? (courierMap['vehicle_model'] ??
                  (courierMap['courier_details'] is Map ? courierMap['courier_details']['vehicle_model'] : null))
              : null) ??
          (json['courier_details'] is Map ? json['courier_details']['vehicle_model'] : null),
      courierVehiclePlate: json['courier_vehicle_plate'] ??
          json['vehicle_plate'] ??
          json['plate_number'] ??
          json['courier_plate'] ??
          (courierMap != null
              ? (courierMap['vehicle_plate'] ??
                  courierMap['plate_number'] ??
                  (courierMap['courier_details'] is Map ? courierMap['courier_details']['vehicle_plate'] : null))
              : null) ??
          (json['courier_details'] is Map ? json['courier_details']['vehicle_plate'] : null),
      courierRatingAvg: (json['courier_rating_avg'] ?? courierMap?['rating_avg']) != null
          ? parseDouble(json['courier_rating_avg'] ?? courierMap?['rating_avg'])
          : null,
      courierRatingCount: int.tryParse(
        (json['courier_rating_count'] ?? courierMap?['rating_count'] ?? '').toString(),
      ),
      orderDate: parseDateSafe(json['order_date']),
      pickupScheduledAt: parseDateSafe(json['pickup_scheduled_at']),
      estimatedDelivery: parseDateSafe(json['estimated_delivery']),
      pickedUpAt: parseDateSafe(json['picked_up_at']),
      deliveredAt: parseDateSafe(json['delivered_at']),
      notes: json['notes'],
      latitudePickup: json['latitude_pickup'] != null ? parseDouble(json['latitude_pickup']) : null,
      longitudePickup: json['longitude_pickup'] != null ? parseDouble(json['longitude_pickup']) : null,
      latitudeDelivery: json['latitude_delivery'] != null ? parseDouble(json['latitude_delivery']) : null,
      longitudeDelivery: json['longitude_delivery'] != null ? parseDouble(json['longitude_delivery']) : null,
      createdAt: parseDateSafe(json['created_at']) ?? DateTime.now(),
      updatedAt: parseDateSafe(json['updated_at']) ?? DateTime.now(),
      paymentInfo: json['payment_info'] != null 
          ? PaymentInfo.fromJson(json['payment_info']) 
          : null,
      vehicleType: json['vehicle_type']?.toString() ?? json['vehicle']?.toString(),
      scheduledPickup: json['scheduled_pickup'] == true ||
          json['is_scheduled_pickup'] == true ||
          json['scheduled_pickup'] == 1,
      pickupTime: json['pickup_time']?.toString(),
      shippingMethod: (json['shipping_method'] ??
              json['delivery_method'] ??
              json['service_type'])
          ?.toString(),
      dropPointId: parsedDropPointId,
      dropPointName:
          (json['drop_point_name'] ?? dropPointMap?['name'])?.toString(),
      dropPointAddress:
          (json['drop_point_address'] ?? dropPointMap?['address'])?.toString(),
      orderId: int.tryParse((json['order_id'] ?? '').toString()),
      courierUserId: int.tryParse(
        (json['courier_user_id'] ??
                courierMap?['user_id'] ??
                '')
            .toString(),
      ),
      paymentMethod: json['payment_method']?.toString(),
      cancelledAt: parseDateSafe(json['cancelled_at']),
      cancellationReason: json['cancellation_reason']?.toString(),
      hasReview: json['has_review'] == true || json['review'] != null,
      canReview: json['can_review'] == true,
      review: json['review'] is Map
          ? Map<String, dynamic>.from(json['review'] as Map)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'order_number': orderNumber,
      'tracking_number': trackingNumber,
      'sender_name': senderName,
      'sender_phone': senderPhone,
      'recipient_name': recipientName,
      'recipient_phone': recipientPhone,
      'pickup_address': pickupAddress,
      'delivery_address': deliveryAddress,
      'weight': weight,
      'item_type': itemType,
      'item_length': itemLength,
      'item_width': itemWidth,
      'item_height': itemHeight,
      'distance': distance,
      'total_price': totalPrice,
      'status': status,
      'status_label': statusLabel,
      'courier_name': courierName,
      'courier_phone': courierPhone,
      'courier_photo': courierPhoto,
      'courier_vehicle_brand': courierVehicleBrand,
      'courier_vehicle_model': courierVehicleModel,
      'courier_vehicle_plate': courierVehiclePlate,
      'order_date': orderDate?.toIso8601String(),
      'scheduled_pickup': scheduledPickup ?? false,
      if (scheduledPickup == true && pickupScheduledAt != null)
        'pickup_scheduled_at': pickupScheduledAt!.toIso8601String(),
      if (scheduledPickup == true && pickupScheduledAt != null)
        'pickup_date': pickupScheduledAt!.toIso8601String().substring(0, 10),
      if (scheduledPickup == true && pickupTime != null) 'pickup_time': pickupTime,
      'estimated_delivery': estimatedDelivery?.toIso8601String(),
      'picked_up_at': pickedUpAt?.toIso8601String(),
      'delivered_at': deliveredAt?.toIso8601String(),
      'notes': notes,
      'latitude_pickup': latitudePickup,
      'longitude_pickup': longitudePickup,
      'latitude_delivery': latitudeDelivery,
      'longitude_delivery': longitudeDelivery,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'payment_info': paymentInfo?.toJson(),
      'vehicle_type': vehicleType,
      if (shippingMethod != null) 'shipping_method': shippingMethod,
      if (dropPointId != null) 'drop_point_id': dropPointId,
      if (dropPointName != null) 'drop_point_name': dropPointName,
      if (dropPointAddress != null) 'drop_point_address': dropPointAddress,
    };
  }
}

class PaymentInfo {
  /// ID transaksi Xendit. Dipakai layar pembayaran untuk "Cek Status" dan
  /// "Batalkan Pesanan" saat pesanan dibuka ulang dari daftar belum dibayar.
  final String? paymentId;
  final String? vaNumber;
  final String? bankName;
  final double amount;
  final DateTime? expiredAt;
  final String? paymentUrl;
  final String? qrString;
  final String? status;

  PaymentInfo({
    this.paymentId,
    this.vaNumber,
    this.bankName,
    required this.amount,
    this.expiredAt,
    this.paymentUrl,
    this.qrString,
    this.status,
  });

  factory PaymentInfo.fromJson(Map<String, dynamic> json) {
    return PaymentInfo(
      paymentId: json['payment_id']?.toString(),
      vaNumber: json['va_number'],
      bankName: json['bank_name'],
      amount: (json['amount'] ?? 0).toDouble(),
      expiredAt: json['expired_at'] != null 
          ? DateTime.parse(json['expired_at']) 
          : null,
      paymentUrl: json['payment_url'],
      qrString: json['qr_string'],
      status: json['status']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'payment_id': paymentId,
      'va_number': vaNumber,
      'bank_name': bankName,
      'amount': amount,
      'expired_at': expiredAt?.toIso8601String(),
      'payment_url': paymentUrl,
      'qr_string': qrString,
      'status': status,
    };
  }
}
