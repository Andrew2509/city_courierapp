import 'package:latlong2/latlong.dart';

/// Status pengiriman standar CityCourier — harus match persis dengan backend
enum TrackingStatus {
  pending,
  confirmed,
  awaitingDropoff,
  droppedOff,
  processing,
  assigned,
  pickingUp,
  pickedUp,
  delivering,
  inTransit,
  arrivedAtDestination,
  delivered,
  cancelled,
  unknown;

  String get label {
    switch (this) {
      case TrackingStatus.pending:
        return 'Menunggu Pembayaran';
      case TrackingStatus.confirmed:
        return 'Pesanan Dikonfirmasi';
      case TrackingStatus.awaitingDropoff:
        return 'Menunggu Diantar ke Drop Point';
      case TrackingStatus.droppedOff:
        return 'Paket Diterima Petugas Drop Point';
      case TrackingStatus.processing:
        return 'Paket Diproses';
      case TrackingStatus.assigned:
        return 'Kurir Ditugaskan';
      case TrackingStatus.pickingUp:
        return 'Kurir Sedang Menjemput';
      case TrackingStatus.pickedUp:
        return 'Paket Dalam Perjalanan ke Penerima';
      case TrackingStatus.delivering:
        return 'Dalam Pengantaran';
      case TrackingStatus.inTransit:
        return 'Dalam Perjalanan';
      case TrackingStatus.arrivedAtDestination:
        return 'Sampai di Kota Tujuan';
      case TrackingStatus.delivered:
        return 'Paket Diterima';
      case TrackingStatus.cancelled:
        return 'Dibatalkan';
      case TrackingStatus.unknown:
        return 'Status Tidak Diketahui';
    }
  }

  /// Step index for progress bar (0-based, 4 steps total):
  /// 0 = Dibuat / Menunggu Dropoff, 1 = Dijemput / Diterima Drop Point,
  /// 2 = Dalam Perjalanan, 3 = Diterima
  int get progressIndex {
    switch (this) {
      case TrackingStatus.pending:
      case TrackingStatus.confirmed:
      case TrackingStatus.awaitingDropoff:
        return 0; // Dibuat
      case TrackingStatus.assigned:
      case TrackingStatus.pickingUp:
      case TrackingStatus.droppedOff:
      case TrackingStatus.processing:
        return 1; // Dijemput / Diterima di Drop Point
      case TrackingStatus.pickedUp:
      case TrackingStatus.delivering:
      case TrackingStatus.inTransit:
      case TrackingStatus.arrivedAtDestination:
        return 2; // Perjalanan
      case TrackingStatus.delivered:
        return 3; // Diterima
      case TrackingStatus.cancelled:
      case TrackingStatus.unknown:
        return -1;
    }
  }

  bool get isTerminal =>
      this == TrackingStatus.delivered ||
      this == TrackingStatus.cancelled;

  /// Status yang masih mengizinkan pelanggan membatalkan pesanan secara mandiri
  /// (menunggu penugasan kurir, menunggu pengantaran ke Drop Point, atau belum diambil).
  bool get isCustomerCancellableStatus =>
      this == TrackingStatus.pending ||
      this == TrackingStatus.confirmed ||
      this == TrackingStatus.awaitingDropoff ||
      this == TrackingStatus.assigned;

  static TrackingStatus fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'pending':
        return TrackingStatus.pending;
      case 'confirmed':
        return TrackingStatus.confirmed;
      case 'waiting_dropoff':
      case 'awaiting_dropoff':
      case 'waiting_drop_off':
        return TrackingStatus.awaitingDropoff;
      case 'dropped_off':
      case 'received_at_drop_point':
      case 'at_drop_point':
        return TrackingStatus.droppedOff;
      case 'processing':
      case 'processed':
        return TrackingStatus.processing;
      case 'assigned':
        return TrackingStatus.assigned;
      case 'picking_up':
        return TrackingStatus.pickingUp;
      case 'picked_up':
        return TrackingStatus.pickedUp;
      case 'delivering':
        return TrackingStatus.delivering;
      case 'in_transit':
        return TrackingStatus.inTransit;
      case 'arrived_at_destination':
      case 'at_destination_hub':
        return TrackingStatus.arrivedAtDestination;
      case 'delivered':
        return TrackingStatus.delivered;
      case 'cancelled':
        return TrackingStatus.cancelled;
      default:
        return TrackingStatus.unknown;
    }
  }
}

/// Model untuk data tracking dari backend
class TrackingModel {
  final String trackingNumber;
  final TrackingStatus status;
  final String statusLabel;
  final TrackingLocation? origin;
  final TrackingLocation? destination;
  final LatLng? currentLocation;
  final TrackingCourier? courier;
  final DateTime? estimatedDelivery;
  final List<TrackingTimelineItem> timeline;
  final String? courierService;
  final DateTime? orderDate;
  final DateTime? pickedUpAt;
  final DateTime? deliveredAt;
  final DateTime createdAt;
  final String? customerName;
  final String? customerPhone;
  final String? pickupContactName;
  final String? senderName;
  final String? senderPhone;
  final String? receiverName;
  final String? receiverPhone;
  final String? vehicle;
  final double? packageWeight;
  final String? paymentMethod;
  final int? totalCost;
  final String? scheduleText;
  final bool? scheduledPickup;
  final DateTime? pickupScheduledAt;
  final String? pickupTime;
  final bool? canCustomerCancel;
  final String? cancellationBlockReason;
  final String? cancellationBlockMessage;
  final int? minutesUntilPickup;
  final DateTime? cancelledAt;
  final String? cancelledBy;
  final String? cancelledByLabel;
  final String? cancellationReason;
  final String? qrCodeUrl;
  /// Foto bukti penerimaan yang diunggah kurir saat pesanan selesai.
  /// Ini berbeda dari foto profil kurir.
  final String? deliveryProofPhotoUrl;
  final String? shippingMethod;
  final String? dropPointName;
  final String? dropPointAddress;
  final int? shipmentId;
  final bool hasReview;
  final bool canReview;
  final Map<String, dynamic>? review;
  final Map<String, dynamic>? rawJson;

  bool get isDropoff {
    final m = (shippingMethod ?? '').toLowerCase();
    return m.contains('dropoff') ||
        (dropPointName != null && dropPointName!.trim().isNotEmpty);
  }

  int? get orderId =>
      int.tryParse((rawJson?['order_id'] ?? rawJson?['id'] ?? '').toString());

  const TrackingModel({
    required this.trackingNumber,
    required this.status,
    required this.statusLabel,
    this.origin,
    this.destination,
    this.currentLocation,
    this.courier,
    this.estimatedDelivery,
    this.timeline = const [],
    this.courierService,
    this.orderDate,
    this.pickedUpAt,
    this.deliveredAt,
    required this.createdAt,
    this.customerName,
    this.customerPhone,
    this.pickupContactName,
    this.senderName,
    this.senderPhone,
    this.receiverName,
    this.receiverPhone,
    this.vehicle,
    this.packageWeight,
    this.paymentMethod,
    this.totalCost,
    this.scheduleText,
    this.scheduledPickup,
    this.pickupScheduledAt,
    this.pickupTime,
    this.canCustomerCancel,
    this.cancellationBlockReason,
    this.cancellationBlockMessage,
    this.minutesUntilPickup,
    this.cancelledAt,
    this.cancelledBy,
    this.cancelledByLabel,
    this.cancellationReason,
    this.qrCodeUrl,
    this.deliveryProofPhotoUrl,
    this.shippingMethod,
    this.dropPointName,
    this.dropPointAddress,
    this.shipmentId,
    this.hasReview = false,
    this.canReview = false,
    this.review,
    this.rawJson,
  });

  TrackingModel copyWith({
    String? trackingNumber,
    TrackingStatus? status,
    String? statusLabel,
    TrackingLocation? origin,
    TrackingLocation? destination,
    LatLng? currentLocation,
    TrackingCourier? courier,
    DateTime? estimatedDelivery,
    List<TrackingTimelineItem>? timeline,
    String? courierService,
    DateTime? orderDate,
    DateTime? pickedUpAt,
    DateTime? deliveredAt,
    DateTime? createdAt,
    String? customerName,
    String? customerPhone,
    String? pickupContactName,
    String? senderName,
    String? senderPhone,
    String? receiverName,
    String? receiverPhone,
    String? vehicle,
    double? packageWeight,
    String? paymentMethod,
    int? totalCost,
    String? scheduleText,
    bool? scheduledPickup,
    DateTime? pickupScheduledAt,
    String? pickupTime,
    bool? canCustomerCancel,
    String? cancellationBlockReason,
    String? cancellationBlockMessage,
    int? minutesUntilPickup,
    DateTime? cancelledAt,
    String? cancelledBy,
    String? cancelledByLabel,
    String? cancellationReason,
    String? qrCodeUrl,
    String? deliveryProofPhotoUrl,
    String? shippingMethod,
    String? dropPointName,
    String? dropPointAddress,
    int? shipmentId,
    bool? hasReview,
    bool? canReview,
    Map<String, dynamic>? review,
    Map<String, dynamic>? rawJson,
  }) {
    return TrackingModel(
      trackingNumber: trackingNumber ?? this.trackingNumber,
      status: status ?? this.status,
      statusLabel: statusLabel ?? this.statusLabel,
      origin: origin ?? this.origin,
      destination: destination ?? this.destination,
      currentLocation: currentLocation ?? this.currentLocation,
      courier: courier ?? this.courier,
      estimatedDelivery: estimatedDelivery ?? this.estimatedDelivery,
      timeline: timeline ?? this.timeline,
      courierService: courierService ?? this.courierService,
      orderDate: orderDate ?? this.orderDate,
      pickedUpAt: pickedUpAt ?? this.pickedUpAt,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      createdAt: createdAt ?? this.createdAt,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      pickupContactName: pickupContactName ?? this.pickupContactName,
      senderName: senderName ?? this.senderName,
      senderPhone: senderPhone ?? this.senderPhone,
      receiverName: receiverName ?? this.receiverName,
      receiverPhone: receiverPhone ?? this.receiverPhone,
      vehicle: vehicle ?? this.vehicle,
      packageWeight: packageWeight ?? this.packageWeight,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      totalCost: totalCost ?? this.totalCost,
      scheduleText: scheduleText ?? this.scheduleText,
      scheduledPickup: scheduledPickup ?? this.scheduledPickup,
      pickupScheduledAt: pickupScheduledAt ?? this.pickupScheduledAt,
      pickupTime: pickupTime ?? this.pickupTime,
      canCustomerCancel: canCustomerCancel ?? this.canCustomerCancel,
      cancellationBlockReason: cancellationBlockReason ?? this.cancellationBlockReason,
      cancellationBlockMessage: cancellationBlockMessage ?? this.cancellationBlockMessage,
      minutesUntilPickup: minutesUntilPickup ?? this.minutesUntilPickup,
      cancelledAt: cancelledAt ?? this.cancelledAt,
      cancelledBy: cancelledBy ?? this.cancelledBy,
      cancelledByLabel: cancelledByLabel ?? this.cancelledByLabel,
      cancellationReason: cancellationReason ?? this.cancellationReason,
      qrCodeUrl: qrCodeUrl ?? this.qrCodeUrl,
      deliveryProofPhotoUrl:
          deliveryProofPhotoUrl ?? this.deliveryProofPhotoUrl,
      shippingMethod: shippingMethod ?? this.shippingMethod,
      dropPointName: dropPointName ?? this.dropPointName,
      dropPointAddress: dropPointAddress ?? this.dropPointAddress,
      shipmentId: shipmentId ?? this.shipmentId,
      hasReview: hasReview ?? this.hasReview,
      canReview: canReview ?? this.canReview,
      review: review ?? this.review,
      rawJson: rawJson ?? this.rawJson,
    );
  }

  factory TrackingModel.fromJson(Map<String, dynamic> json) {
    double? parseDouble(dynamic v) {
      if (v == null) return null;
      if (v is num) return v.toDouble();
      if (v is String) return double.tryParse(v);
      return null;
    }

    DateTime? parseDate(dynamic v) {
      if (v == null) return null;
      if (v is DateTime) return v.isUtc ? v.toLocal() : v;
      if (v is String) {
        final dt = DateTime.tryParse(v);
        return dt != null && dt.isUtc ? dt.toLocal() : dt;
      }
      return null;
    }

    String? firstNonEmpty(Iterable<dynamic> values) {
      for (final value in values) {
        final text = value?.toString().trim() ?? '';
        if (text.isNotEmpty) return text;
      }
      return null;
    }

    Map<String, dynamic>? asStringMap(dynamic value) {
      if (value is Map<String, dynamic>) return value;
      if (value is Map) return Map<String, dynamic>.from(value);
      return null;
    }

    // ── Origin (pickup location) ──
    // Backend returns: sender_address, sender_latitude, sender_longitude
    // Also handles: origin (Map), pickup_address, latitude_pickup
    TrackingLocation? origin;
    if (json['origin'] is Map) {
      final o = json['origin'] as Map<String, dynamic>;
      origin = TrackingLocation.fromJson(o);
    } else if (json['sender_address'] != null ||
        json['pickup_address'] != null) {
      // Try multiple field names for latitude/longitude
      final lat = parseDouble(json['sender_latitude']) ??
          parseDouble(json['latitude_pickup']) ??
          parseDouble(json['pickup_lat']) ??
          parseDouble(json['lat_pickup']);
      final lng = parseDouble(json['sender_longitude']) ??
          parseDouble(json['longitude_pickup']) ??
          parseDouble(json['pickup_lng']) ??
          parseDouble(json['lng_pickup']);
      origin = TrackingLocation(
        address: (json['sender_address'] ?? json['pickup_address'] ?? '').toString(),
        latitude: lat,
        longitude: lng,
      );
    }

    // ── Destination (delivery location) ──
    // Backend returns: receiver_address, receiver_latitude, receiver_longitude
    // Also handles: destination (Map), delivery_address, latitude_delivery
    TrackingLocation? destination;
    if (json['destination'] is Map) {
      final d = json['destination'] as Map<String, dynamic>;
      destination = TrackingLocation.fromJson(d);
    } else if (json['receiver_address'] != null ||
        json['delivery_address'] != null) {
      // Try multiple field names for latitude/longitude
      final lat = parseDouble(json['receiver_latitude']) ??
          parseDouble(json['latitude_delivery']) ??
          parseDouble(json['delivery_lat']) ??
          parseDouble(json['lat_delivery']);
      final lng = parseDouble(json['receiver_longitude']) ??
          parseDouble(json['longitude_delivery']) ??
          parseDouble(json['delivery_lng']) ??
          parseDouble(json['lng_delivery']);
      destination = TrackingLocation(
        address: (json['receiver_address'] ?? json['delivery_address'] ?? '').toString(),
        latitude: lat,
        longitude: lng,
      );
    }

    // ── Current location (kurir) ──
    // Prioritas key (backend memakai nama berbeda-beda):
    //   current_location (Map) — versi Flutter lama
    //   courier_location (Map) — key yang dikeluarkan TrackingService backend
    LatLng? currentLocation;
    final Map<String, dynamic>? locMap = json['current_location'] is Map
        ? json['current_location'] as Map<String, dynamic>
        : (json['courier_location'] is Map
            ? json['courier_location'] as Map<String, dynamic>
            : null);
    if (locMap != null) {
      final lat = parseDouble(locMap['latitude']);
      final lng = parseDouble(locMap['longitude']);
      if (lat != null && lng != null) currentLocation = LatLng(lat, lng);
    }

    // ── Courier ──
    TrackingCourier? courier;
    if (json['courier'] is Map) {
      courier = TrackingCourier.fromJson(json['courier'] as Map<String, dynamic>);
    } else if (json['courier_name'] != null || json['courier_phone'] != null || json['courier_photo'] != null) {
      courier = TrackingCourier(
        name: (json['courier_name'] ?? 'Kurir City Courier').toString(),
        phone: json['courier_phone']?.toString(),
        photo: (json['courier_photo'] ??
                json['courier_avatar'] ??
                json['photo_url'] ??
                json['photo'] ??
                json['avatar'])
            ?.toString(),
      );
    }

    // ── Timeline / logs ──
    // Backend mengembalikan array logs dengan field:
    //   status, location, description, created_at, timeline_state
    List<TrackingTimelineItem> timeline = [];
    Map<String, dynamic>? deliveredTimelineEntry;
    final logsData = json['logs'] ?? json['timeline'] ?? json['status_history'] ?? json['history'];
    if (logsData is List) {
      final parsedItems = logsData
          .whereType<Map<String, dynamic>>()
          .map((e) => TrackingTimelineItem.fromJson(e))
          .toList();
      timeline = TrackingTimelineItem.deduplicate(parsedItems);
      for (final entry in logsData.whereType<Map>()) {
        final item = Map<String, dynamic>.from(entry);
        final status = item['status']?.toString().toLowerCase();
        if (status == 'delivered' || status == 'received') {
          deliveredTimelineEntry = item;
          break;
        }
      }
    }

    // ── Status ──
    final status = TrackingStatus.fromString(json['status']);
    final statusLabel =
        (json['status_label'] ?? json['status_label_id'] ?? status.label).toString();

    // ── Tracking number ──
    final trackingNumber = (json['tracking_number'] ??
        json['shipment_number'] ??
        json['order_number'] ??
        '').toString();

    // ── Extra Details ──
    final customerName = (json['order_owner_name'] ?? json['customer_name'])?.toString();
    final customerPhone = json['customer_phone']?.toString();
    final pickupContactName = (json['pickup_contact_name'] ?? json['sender_name'])?.toString();
    final senderName = pickupContactName ?? json['sender_name']?.toString();
    final senderPhone = json['sender_phone']?.toString();
    final shipmentId = int.tryParse((json['shipment_id'] ?? json['id'] ?? '').toString());
    final hasReview = json['has_review'] == true || json['review'] != null;
    final canReview = json['can_review'] == true;
    final reviewMap = json['review'] is Map ? Map<String, dynamic>.from(json['review'] as Map) : null;
    final receiverName = json['receiver_name']?.toString();
    final receiverPhone = json['receiver_phone']?.toString();
    final vehicle = (courier?.vehicleDescription.isNotEmpty == true)
        ? courier!.vehicleDescription
        : (json['vehicle']?.toString() ?? json['vehicle_type']?.toString());
    final packageWeight = parseDouble(json['package_weight']) ?? parseDouble(json['actual_weight']);
    final paymentMethod = json['payment_method']?.toString();
    final totalCost = (json['total_cost'] is num)
        ? (json['total_cost'] as num).toInt()
        : int.tryParse(json['total_cost']?.toString() ?? '');
    final scheduleText = json['schedule_pickup_text']?.toString() ?? json['pickup_time']?.toString();
    final scheduledPickup = json['scheduled_pickup'] == true ||
        json['is_scheduled_pickup'] == true ||
        json['scheduled_pickup'] == 1 ||
        json['pickup_scheduled_at'] != null;
    final pickupScheduledAt = parseDate(json['pickup_scheduled_at']);
    final pickupTime = json['pickup_time']?.toString();
    final bool? canCustomerCancel = json['can_customer_cancel'] is bool
        ? json['can_customer_cancel'] as bool
        : null;
    final cancellationBlockReason = json['cancellation_block_reason']?.toString();
    final cancellationBlockMessage = json['cancellation_block_message']?.toString();
    final int? minutesUntilPickup = json['minutes_until_pickup'] is num
        ? (json['minutes_until_pickup'] as num).toInt()
        : int.tryParse(json['minutes_until_pickup']?.toString() ?? '');
    final cancelledAt = parseDate(json['cancelled_at']);
    final cancelledBy = json['cancelled_by']?.toString();
    final cancelledByLabel = json['cancelled_by_label']?.toString();
    final cancellationReason = json['cancellation_reason']?.toString();
    final qrCodeUrl = json['qr_code_url']?.toString();
    final rawDeliveryProof =
        json['delivery_proof'] ?? json['proof_of_delivery'];
    final deliveryProof = asStringMap(rawDeliveryProof);
    final delivery = asStringMap(json['delivery']);
    final order = asStringMap(json['order']);
    final deliveryProofPhotoUrl = firstNonEmpty([
      json['delivery_proof_photo_url'],
      json['delivery_proof_url'],
      json['proof_of_delivery_url'],
      json['proof_photo_url'],
      json['delivery_photo_url'],
      json['delivery_proof_photo_path'],
      json['delivery_photo'],
      json['proof_photo'],
      rawDeliveryProof is Map ? null : rawDeliveryProof,
      deliveryProof?['photo_url'],
      deliveryProof?['image_url'],
      deliveryProof?['file_url'],
      deliveryProof?['url'],
      deliveryProof?['photo'],
      deliveryProof?['path'],
      delivery?['proof_photo_url'],
      delivery?['photo_url'],
      delivery?['photo'],
      deliveredTimelineEntry?['delivery_proof_photo_url'],
      deliveredTimelineEntry?['proof_photo_url'],
      deliveredTimelineEntry?['photo_url'],
      deliveredTimelineEntry?['photo'],
      order?['delivery_proof_photo_url'],
      order?['delivery_proof_url'],
      order?['proof_photo_url'],
      order?['delivery_photo_url'],
    ]);
    final dropPointMap = json['drop_point'] is Map
        ? Map<String, dynamic>.from(json['drop_point'] as Map)
        : null;
    final shippingMethod = (json['shipping_method'] ??
            json['delivery_method'] ??
            json['service_type'])
        ?.toString();
    final dropPointName =
        (json['drop_point_name'] ?? dropPointMap?['name'])?.toString();
    final dropPointAddress =
        (json['drop_point_address'] ?? dropPointMap?['address'])?.toString();

    return TrackingModel(
      trackingNumber: trackingNumber,
      status: status,
      statusLabel: statusLabel,
      origin: origin,
      destination: destination,
      currentLocation: currentLocation,
      courier: courier,
      estimatedDelivery: parseDate(json['estimated_delivery']),
      timeline: timeline,
      courierService: json['courier_service']?.toString(),
      orderDate: parseDate(json['order_date']),
      pickedUpAt: parseDate(json['picked_up_at']),
      deliveredAt: parseDate(json['delivered_at']),
      createdAt: parseDate(json['created_at']) ?? DateTime.now(),
      customerName: customerName,
      customerPhone: customerPhone,
      pickupContactName: pickupContactName,
      senderName: senderName,
      senderPhone: senderPhone,
      receiverName: receiverName,
      receiverPhone: receiverPhone,
      vehicle: vehicle,
      packageWeight: packageWeight,
      paymentMethod: paymentMethod,
      totalCost: totalCost,
      scheduleText: scheduleText,
      scheduledPickup: scheduledPickup,
      pickupScheduledAt: pickupScheduledAt,
      pickupTime: pickupTime,
      canCustomerCancel: canCustomerCancel,
      cancellationBlockReason: cancellationBlockReason,
      cancellationBlockMessage: cancellationBlockMessage,
      minutesUntilPickup: minutesUntilPickup,
      cancelledAt: cancelledAt,
      cancelledBy: cancelledBy,
      cancelledByLabel: cancelledByLabel,
      cancellationReason: cancellationReason,
      qrCodeUrl: qrCodeUrl,
      deliveryProofPhotoUrl: deliveryProofPhotoUrl,
      shippingMethod: shippingMethod,
      dropPointName: dropPointName,
      dropPointAddress: dropPointAddress,
      shipmentId: shipmentId,
      hasReview: hasReview,
      canReview: canReview,
      review: reviewMap,
      rawJson: json,
    );
  }
}

/// Lokasi pada tracking (pickup / destination)
class TrackingLocation {
  final String address;
  final double? latitude;
  final double? longitude;

  const TrackingLocation({
    required this.address,
    this.latitude,
    this.longitude,
  });

  LatLng? get latLng {
    if (latitude != null && longitude != null) {
      return LatLng(latitude!, longitude!);
    }
    return null;
  }

  factory TrackingLocation.fromJson(Map<String, dynamic> json) {
    double? parseDouble(dynamic v) {
      if (v == null) return null;
      if (v is num) return v.toDouble();
      if (v is String) return double.tryParse(v);
      return null;
    }

    return TrackingLocation(
      address: (json['address'] ?? '').toString(),
      latitude: parseDouble(json['latitude']),
      longitude: parseDouble(json['longitude']),
    );
  }
}

/// Info kurir
class TrackingCourier {
  final int? id;
  final String name;
  final String? phone;
  final String? photo;
  final String? vehicleBrand;
  final String? vehicleModel;
  final String? vehiclePlate;
  final String? vehicleType;
  final double? ratingAvg;
  final int? ratingCount;

  const TrackingCourier({
    this.id,
    required this.name,
    this.phone,
    this.photo,
    this.vehicleBrand,
    this.vehicleModel,
    this.vehiclePlate,
    this.vehicleType,
    this.ratingAvg,
    this.ratingCount,
  });

  /// Format deskripsi kendaraan kurir (e.g. "Honda Vario • B 4920 SDC")
  String get vehicleDescription {
    final brandModel = [
      if (vehicleBrand != null && vehicleBrand!.trim().isNotEmpty) vehicleBrand!.trim(),
      if (vehicleModel != null && vehicleModel!.trim().isNotEmpty) vehicleModel!.trim(),
    ].join(' ');

    final plate = vehiclePlate?.trim() ?? '';

    if (brandModel.isNotEmpty && plate.isNotEmpty) {
      return '$brandModel • $plate';
    } else if (brandModel.isNotEmpty) {
      return brandModel;
    } else if (plate.isNotEmpty) {
      return plate;
    }
    return '';
  }

  TrackingCourier copyWith({
    int? id,
    String? name,
    String? phone,
    String? photo,
    String? vehicleBrand,
    String? vehicleModel,
    String? vehiclePlate,
    String? vehicleType,
    double? ratingAvg,
    int? ratingCount,
  }) {
    return TrackingCourier(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      photo: photo ?? this.photo,
      vehicleBrand: vehicleBrand ?? this.vehicleBrand,
      vehicleModel: vehicleModel ?? this.vehicleModel,
      vehiclePlate: vehiclePlate ?? this.vehiclePlate,
      vehicleType: vehicleType ?? this.vehicleType,
      ratingAvg: ratingAvg ?? this.ratingAvg,
      ratingCount: ratingCount ?? this.ratingCount,
    );
  }

  factory TrackingCourier.fromJson(Map<String, dynamic> json) {
    final user = json['user'] is Map ? json['user'] as Map<String, dynamic> : null;
    final details = json['courier_details'] is Map
        ? json['courier_details'] as Map<String, dynamic>
        : (json['details'] is Map ? json['details'] as Map<String, dynamic> : null);

    final name = (json['name'] ??
            user?['name'] ??
            json['courier_name'] ??
            'Kurir City Courier')
        .toString();

    final phone = (json['phone'] ??
            user?['phone'] ??
            json['courier_phone'] ??
            details?['phone'])
        ?.toString();

    final photo = (json['photo'] ??
            json['photo_url'] ??
            user?['photo'] ??
            user?['avatar'] ??
            user?['photo_url'] ??
            json['avatar'] ??
            json['courier_photo'] ??
            json['courier_avatar'] ??
            json['profile_photo_url'])
        ?.toString();

    final vehicleBrand = (json['vehicle_brand'] ??
            details?['vehicle_brand'] ??
            json['courier_vehicle_brand'] ??
            json['brand'])
        ?.toString();

    final vehicleModel = (json['vehicle_model'] ??
            details?['vehicle_model'] ??
            json['courier_vehicle_model'] ??
            json['model'])
        ?.toString();

    final vehiclePlate = (json['vehicle_plate'] ??
            details?['vehicle_plate'] ??
            json['plate_number'] ??
            json['courier_vehicle_plate'] ??
            json['courier_plate'] ??
            json['plate'] ??
            json['license_plate'])
        ?.toString();

    final vehicleType = (json['vehicle_type'] ??
            details?['vehicle_type'] ??
            json['vehicle'])
        ?.toString();

    return TrackingCourier(
      id: int.tryParse((json['id'] ?? '').toString()),
      name: name,
      phone: phone,
      photo: photo,
      vehicleBrand: vehicleBrand,
      vehicleModel: vehicleModel,
      vehiclePlate: vehiclePlate,
      vehicleType: vehicleType,
      ratingAvg: json['rating_avg'] != null
          ? double.tryParse(json['rating_avg'].toString())
          : null,
      ratingCount: int.tryParse((json['rating_count'] ?? '').toString()),
    );
  }
}

/// Item pada timeline pengiriman
class TrackingTimelineItem {
  final String status;
  final String? label;
  final String? location;
  final String? description;
  final DateTime? createdAt;
  final String? photoUrl;
  final String? photoType;
  final DateTime? photoTakenAt;
  final bool isCurrent;
  final String? timelineState;

  const TrackingTimelineItem({
    required this.status,
    this.label,
    this.location,
    this.description,
    this.createdAt,
    this.photoUrl,
    this.photoType,
    this.photoTakenAt,
    this.isCurrent = false,
    this.timelineState,
  });

  static String normalizeStatus(String? raw) {
    final normalized = (raw ?? '')
        .replaceAllMapped(
          RegExp(r'([a-z])([A-Z])'),
          (m) => '${m.group(1)}_${m.group(2)}',
        )
        .trim()
        .toLowerCase();
    switch (normalized) {
      case 'in_transit':
      case 'on_delivery':
      case 'arriving':
        return 'delivering';
      case 'received':
      case 'completed':
        return 'delivered';
      default:
        return normalized;
    }
  }

  static bool _isDistinctCustomDescription(String? desc) {
    final text = (desc ?? '').trim().toLowerCase();
    if (text.isEmpty) return false;
    return text.contains('laporan kendala') ||
        text.contains('permintaan pembatalan') ||
        text.contains('penugasan dilepas') ||
        text.contains('alasan:') ||
        text.contains('prioritas tinggi');
  }

  /// Deduplikasi defensif untuk mencegah event status identik beruntun
  /// (mis. "Segera Tiba" berulang akibat retry / legacy log) tanpa menghapus
  /// kejadian valid yang berbeda.
  static List<TrackingTimelineItem> deduplicate(
    List<TrackingTimelineItem> items,
  ) {
    if (items.length <= 1) return List<TrackingTimelineItem>.from(items);

    final indexed = items.asMap().entries.toList();
    indexed.sort((a, b) {
      final ta = a.value.createdAt;
      final tb = b.value.createdAt;
      if (ta != null && tb != null) {
        final cmp = ta.compareTo(tb);
        if (cmp != 0) return cmp;
      }
      return a.key.compareTo(b.key);
    });

    final result = <TrackingTimelineItem>[];
    for (final entry in indexed) {
      final item = entry.value;
      final normStatus = normalizeStatus(item.status);
      if (result.isNotEmpty) {
        final prev = result.last;
        final prevStatus = normalizeStatus(prev.status);
        final sameStatus = prevStatus == normStatus;
        final prevDesc = (prev.description ?? '').trim().toLowerCase();
        final currDesc = (item.description ?? '').trim().toLowerCase();
        final sameDesc = prevDesc == currDesc;
        final bothGeneric = !_isDistinctCustomDescription(prev.description) &&
            !_isDistinctCustomDescription(item.description);

        if (sameStatus && (sameDesc || bothGeneric)) {
          final mergedPhoto = (prev.photoUrl?.trim().isNotEmpty == true)
              ? prev.photoUrl
              : item.photoUrl;
          final mergedPhotoType = (prev.photoType?.trim().isNotEmpty == true)
              ? prev.photoType
              : item.photoType;
          final mergedPhotoTakenAt = prev.photoTakenAt ?? item.photoTakenAt;
          final mergedState = item.timelineState ?? prev.timelineState;
          result[result.length - 1] = TrackingTimelineItem(
            status: prev.status,
            label: prev.label ?? item.label,
            location: prev.location ?? item.location,
            description: (prev.description?.trim().isNotEmpty == true)
                ? prev.description
                : item.description,
            createdAt: prev.createdAt ?? item.createdAt,
            photoUrl: mergedPhoto,
            photoType: mergedPhotoType,
            photoTakenAt: mergedPhotoTakenAt,
            isCurrent: prev.isCurrent || item.isCurrent,
            timelineState: mergedState,
          );
          continue;
        }
      }
      result.add(item);
    }
    return result;
  }

  factory TrackingTimelineItem.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic v) {
      if (v == null) return null;
      if (v is DateTime) return v.isUtc ? v.toLocal() : v;
      if (v is String) {
        final dt = DateTime.tryParse(v);
        return dt != null && dt.isUtc ? dt.toLocal() : dt;
      }
      return null;
    }

    return TrackingTimelineItem(
      status: (json['status'] ?? '').toString(),
      label: json['label']?.toString() ?? json['status_label']?.toString(),
      location: json['location']?.toString(),
      description: json['description']?.toString(),
      createdAt: parseDate(json['created_at']) ?? parseDate(json['timestamp']),
      photoUrl: json['photo_url']?.toString() ??
          json['proof_photo_url']?.toString(),
      photoType: json['photo_type']?.toString(),
      photoTakenAt: parseDate(json['photo_taken_at']),
      isCurrent: json['is_current'] == true,
      timelineState: json['timeline_state']?.toString(),
    );
  }

  String get statusLabel {
    if (label != null && label!.isNotEmpty) return label!;
    switch (status.toLowerCase()) {
      case 'pending':
        return 'Pesanan Dibuat';
      case 'confirmed':
        return 'Pesanan Dikonfirmasi';
      case 'waiting_dropoff':
      case 'awaiting_dropoff':
      case 'waiting_drop_off':
        return 'Menunggu Paket Diantar ke Drop Point';
      case 'dropped_off':
      case 'received_at_drop_point':
      case 'at_drop_point':
        return 'Paket Diterima Petugas Drop Point';
      case 'processing':
      case 'processed':
        return 'Paket Diproses';
      case 'assigned':
        return 'Kurir Ditugaskan';
      case 'picking_up':
        return 'Kurir Menuju Lokasi Pickup';
      case 'picked_up':
        return 'Paket Telah Dijemput';
      case 'delivering':
      case 'in_transit':
      case 'arriving':
        return 'Paket Dalam Perjalanan';
      case 'arrived_at_destination':
      case 'at_destination_hub':
        return 'Sampai di Kota Tujuan';
      case 'delivered':
      case 'received':
        return 'Paket Telah Diterima';
      case 'cancelled':
        return 'Pesanan Dibatalkan';
      default:
        return location ?? status;
    }
  }
}
