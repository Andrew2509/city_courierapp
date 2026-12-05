class CourierReviewModel {
  final int id;
  final int orderId;
  final int? shipmentId;
  final int courierId;
  final int rating;
  final String? comment;
  final String customerName;
  final String? orderNumber;
  final String? trackingNumber;
  final DateTime? createdAt;

  const CourierReviewModel({
    required this.id,
    required this.orderId,
    this.shipmentId,
    required this.courierId,
    required this.rating,
    this.comment,
    required this.customerName,
    this.orderNumber,
    this.trackingNumber,
    this.createdAt,
  });

  factory CourierReviewModel.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic v) {
      if (v == null) return null;
      if (v is DateTime) return v.isUtc ? v.toLocal() : v;
      final dt = DateTime.tryParse(v.toString());
      return dt != null && dt.isUtc ? dt.toLocal() : dt;
    }

    int asInt(dynamic v, [int fallback = 0]) {
      if (v is int) return v;
      if (v is num) return v.toInt();
      return int.tryParse(v?.toString() ?? '') ?? fallback;
    }

    return CourierReviewModel(
      id: asInt(json['id']),
      orderId: asInt(json['order_id']),
      shipmentId: json['shipment_id'] != null ? asInt(json['shipment_id']) : null,
      courierId: asInt(json['courier_id']),
      rating: asInt(json['rating']).clamp(1, 5),
      comment: json['comment']?.toString(),
      customerName: (json['customer_name'] ?? 'Pelanggan City Courier').toString(),
      orderNumber: json['order_number']?.toString(),
      trackingNumber: json['tracking_number']?.toString(),
      createdAt: parseDate(json['created_at']),
    );
  }
}

class CourierReviewSummaryModel {
  final double? ratingAvg;
  final int ratingCount;
  final Map<int, int> distribution;
  final List<CourierReviewModel> items;
  final int currentPage;
  final int lastPage;
  final int total;

  const CourierReviewSummaryModel({
    required this.ratingAvg,
    required this.ratingCount,
    required this.distribution,
    required this.items,
    required this.currentPage,
    required this.lastPage,
    required this.total,
  });

  bool get hasMore => currentPage < lastPage;

  factory CourierReviewSummaryModel.fromJson(Map<String, dynamic> json) {
    final distMap = <int, int>{5: 0, 4: 0, 3: 0, 2: 0, 1: 0};
    if (json['distribution'] is Map) {
      final raw = json['distribution'] as Map;
      for (final star in [5, 4, 3, 2, 1]) {
        final v = raw['$star'] ?? raw[star];
        distMap[star] = v is num ? v.toInt() : (int.tryParse(v?.toString() ?? '') ?? 0);
      }
    }

    final pagination = json['pagination'] is Map
        ? Map<String, dynamic>.from(json['pagination'] as Map)
        : const <String, dynamic>{};

    final itemsList = (json['items'] as List? ?? [])
        .whereType<Map>()
        .map((e) => CourierReviewModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    final rawAvg = json['rating_avg'];
    final double? parsedAvg = rawAvg == null
        ? null
        : (rawAvg is num ? rawAvg.toDouble() : double.tryParse(rawAvg.toString()));

    final rawCount = json['rating_count'];
    final int parsedCount = rawCount is num
        ? rawCount.toInt()
        : (int.tryParse(rawCount?.toString() ?? '') ?? 0);

    return CourierReviewSummaryModel(
      ratingAvg: parsedAvg,
      ratingCount: parsedCount,
      distribution: distMap,
      items: itemsList,
      currentPage: (pagination['current_page'] as num?)?.toInt() ?? 1,
      lastPage: (pagination['last_page'] as num?)?.toInt() ?? 1,
      total: (pagination['total'] as num?)?.toInt() ?? itemsList.length,
    );
  }
}
