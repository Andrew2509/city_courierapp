import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:city_courierapp/services/courier/courier_contact_helper.dart';
import 'package:city_courierapp/models/review/courier_review_model.dart';
import 'package:city_courierapp/models/shipping/tracking_model.dart';
import 'package:city_courierapp/screens/home/tracking/widgets/courier_review_section.dart';
import 'package:city_courierapp/widgets/timeline/shipment_timeline_widget.dart';
import 'package:city_courierapp/models/shipping/schedule_time_config.dart';
import 'package:city_courierapp/data/models/address_model.dart';
import 'package:city_courierapp/models/shipping/route_model.dart'
    as shipping_route;
import 'package:city_courierapp/services/shipping/tracking_service.dart';
import 'package:city_courierapp/services/shipping/routing_service.dart';
import 'package:city_courierapp/screens/home/tracking/widgets/tracking_map_widget.dart';
import 'package:city_courierapp/core/config/map_config.dart';
import 'package:city_courierapp/core/utils/address_region.dart';
import 'package:city_courierapp/services/maps/location_repository.dart';
import 'package:city_courierapp/services/shipping/active_order_service.dart';
import 'package:city_courierapp/services/shipping/shipment_service.dart';

/// UI state untuk TrackingDetailScreen
enum TrackingViewState { initial, loading, loaded, error, notFound }

/// Halaman Live Delivery Tracking City Courier:
/// Desain berbasis kartu sesuai panduan visual modern City Courier.
class TrackingDetailScreen extends StatefulWidget {
  final Map<String, dynamic>? trackingData;
  final String? trackingNumber;
  final Map<String, dynamic>? shipmentData;

  const TrackingDetailScreen({
    super.key,
    this.trackingData,
    this.trackingNumber,
    this.shipmentData,
  });

  @override
  State<TrackingDetailScreen> createState() => _TrackingDetailScreenState();
}

class _TrackingDetailScreenState extends State<TrackingDetailScreen> {
  final MapController _mapController = MapController();

  TrackingModel? _tracking;
  TrackingViewState _viewState = TrackingViewState.initial;
  String? _errorMessage;
  bool _isLoadingRoute = false;
  bool _isCancelling = false;

  shipping_route.RouteModel? _route;
  Timer? _pollingTimer;
  final LocationRepository _locationRepository = LocationRepository();
  String _lastUpdatedTime = '';

  String get _resi =>
      widget.trackingNumber ??
      widget.trackingData?['tracking_number'] ??
      widget.trackingData?['shipment_number'] ??
      widget.shipmentData?['tracking_number'] ??
      widget.shipmentData?['shipment_number'] ??
      '';

  @override
  void initState() {
    super.initState();
    _lastUpdatedTime = DateFormat('h:mm:ss a').format(DateTime.now());
    _initTracking();
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _locationRepository.dispose();
    super.dispose();
  }

  Future<void> _initTracking() async {
    if (widget.trackingData != null) {
      try {
        var model = TrackingModel.fromJson(widget.trackingData!);
        model = await TrackingService.enrichWithCourierDirectory(model);
        _tracking = model;
        _viewState = TrackingViewState.loaded;
      } catch (e) {
        _viewState = TrackingViewState.error;
        _errorMessage = 'Gagal memproses data tracking.';
      }
    } else if (_resi.isNotEmpty) {
      await _fetchTracking();
    } else {
      _viewState = TrackingViewState.error;
      _errorMessage = 'Nomor resi tidak tersedia.';
    }

    if (mounted) setState(() {});

    if (_tracking != null) {
      _loadRoute();
      _startPollingIfNeeded();
    }
  }

  Future<void> _fetchTracking() async {
    setState(() => _viewState = TrackingViewState.loading);
    final result = await TrackingService.trackPackage(_resi);
    if (!mounted) return;

    if (result.type == TrackingResultType.success && result.model != null) {
      setState(() {
        _tracking = result.model;
        _viewState = TrackingViewState.loaded;
        _lastUpdatedTime = DateFormat('h:mm:ss a').format(DateTime.now());
      });
      ActiveOrderService.updateFromTrackingModel(result.model!);
    } else if (result.type == TrackingResultType.notFound) {
      setState(() => _viewState = TrackingViewState.notFound);
    } else {
      setState(() {
        _viewState = TrackingViewState.error;
        _errorMessage = result.errorMessage ?? 'Terjadi kesalahan.';
      });
    }
  }

  void _startPollingIfNeeded() {
    if (_tracking == null || _tracking!.status.isTerminal) return;
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => _pollUpdate(),
    );
  }

  Future<void> _pollUpdate() async {
    if (!mounted || _resi.isEmpty) return;
    final result = await TrackingService.trackPackage(_resi);
    if (!mounted) return;
    if (result.type == TrackingResultType.success && result.model != null) {
      final oldStatus = _tracking?.status;
      final merged = _mergeTrackingCoordinates(_tracking, result.model!);
      setState(() {
        _tracking = merged;
        _lastUpdatedTime = DateFormat('h:mm:ss a').format(DateTime.now());
      });
      ActiveOrderService.updateFromTrackingModel(merged);
      if (oldStatus != merged.status) _loadRoute();
      if (merged.status.isTerminal) _pollingTimer?.cancel();
    }
  }

  TrackingModel _mergeTrackingCoordinates(
    TrackingModel? oldModel,
    TrackingModel newModel,
  ) {
    if (oldModel == null) return newModel;

    TrackingLocation? mergeLocation(
      TrackingLocation? oldLoc,
      TrackingLocation? newLoc,
    ) {
      if (newLoc == null) return oldLoc;
      if (newLoc.latitude != null && newLoc.longitude != null) return newLoc;
      if (oldLoc != null &&
          oldLoc.latitude != null &&
          oldLoc.longitude != null &&
          oldLoc.address == newLoc.address) {
        return TrackingLocation(
          address: newLoc.address,
          latitude: oldLoc.latitude,
          longitude: oldLoc.longitude,
        );
      }
      return newLoc;
    }

    final mergedOrigin = mergeLocation(oldModel.origin, newModel.origin);
    final mergedDestination = mergeLocation(
      oldModel.destination,
      newModel.destination,
    );

    return TrackingModel(
      trackingNumber: newModel.trackingNumber,
      status: newModel.status,
      statusLabel: newModel.statusLabel,
      origin: mergedOrigin,
      destination: mergedDestination,
      currentLocation: newModel.currentLocation,
      courier: newModel.courier,
      estimatedDelivery: newModel.estimatedDelivery,
      timeline: newModel.timeline,
      courierService: newModel.courierService,
      orderDate: newModel.orderDate,
      pickedUpAt: newModel.pickedUpAt,
      deliveredAt: newModel.deliveredAt,
      createdAt: newModel.createdAt,
      customerName: newModel.customerName ?? oldModel.customerName,
      customerPhone: newModel.customerPhone ?? oldModel.customerPhone,
      pickupContactName: newModel.pickupContactName ?? oldModel.pickupContactName,
      senderName: newModel.senderName ?? oldModel.senderName,
      senderPhone: newModel.senderPhone ?? oldModel.senderPhone,
      receiverName: newModel.receiverName ?? oldModel.receiverName,
      receiverPhone: newModel.receiverPhone ?? oldModel.receiverPhone,
      vehicle: newModel.vehicle ?? oldModel.vehicle,
      packageWeight: newModel.packageWeight ?? oldModel.packageWeight,
      paymentMethod: newModel.paymentMethod ?? oldModel.paymentMethod,
      totalCost: newModel.totalCost ?? oldModel.totalCost,
      scheduleText: newModel.scheduleText ?? oldModel.scheduleText,
      qrCodeUrl: newModel.qrCodeUrl ?? oldModel.qrCodeUrl,
      deliveryProofPhotoUrl:
          newModel.deliveryProofPhotoUrl ?? oldModel.deliveryProofPhotoUrl,
      shipmentId: newModel.shipmentId ?? oldModel.shipmentId,
      hasReview: newModel.hasReview || oldModel.hasReview,
      canReview: newModel.canReview,
      review: newModel.review ?? oldModel.review,
      rawJson: newModel.rawJson ?? oldModel.rawJson,
    );
  }

  Future<void> _loadRoute() async {
    if (_tracking == null) return;
    await _geocodeIfNeeded();

    final origin = _tracking!.origin?.latLng;
    final destination = _tracking!.destination?.latLng;

    if (origin == null && destination == null) return;
    if (origin == null || destination == null) {
      final centerPoint = origin ?? destination;
      if (centerPoint != null) {
        try {
          _mapController.move(centerPoint, 15);
        } catch (_) {}
      }
      return;
    }

    setState(() => _isLoadingRoute = true);

    try {
      final route = await CityCourierRoutingService().getRoute(
        origin: origin,
        destination: destination,
      );
      if (mounted)
        setState(() {
          _route = route;
          _isLoadingRoute = false;
        });
      return;
    } catch (_) {}

    try {
      final route = await _getRouteFromOSRM(origin, destination);
      if (route != null && mounted) {
        setState(() {
          _route = route;
          _isLoadingRoute = false;
        });
        return;
      }
    } catch (_) {}

    if (mounted) {
      setState(() {
        _route = shipping_route.RouteModel(
          coordinates: [origin, destination],
          distanceMeters: const Distance().as(
            LengthUnit.Meter,
            origin,
            destination,
          ),
          durationSeconds: 0,
        );
        _isLoadingRoute = false;
      });
    }
  }

  Future<void> _geocodeIfNeeded() async {
    if (_tracking == null) return;
    final origin = _tracking!.origin;
    final destination = _tracking!.destination;

    final needsOrigin =
        origin != null && origin.latLng == null && origin.address.isNotEmpty;
    final needsDest =
        destination != null &&
        destination.latLng == null &&
        destination.address.isNotEmpty;

    if (!needsOrigin && !needsDest) return;

    final repo = _locationRepository;
    final targets = <(TrackingLocation, String)>[];
    if (needsOrigin) targets.add((origin, origin.address));
    if (needsDest) targets.add((destination, destination.address));

    final isOrigin = <bool>[];
    final addresses = <TrackingLocation>[];
    if (needsOrigin) {
      isOrigin.add(true);
      addresses.add(origin);
    }
    if (needsDest) {
      isOrigin.add(false);
      addresses.add(destination);
    }

    final latLngs = <(double, double)?>[];
    for (final t in targets) {
      if (!mounted) return;
      final res = await _geocodeBestEffort(repo, t.$2);
      latLngs.add(res);
    }

    int idx = 0;
    for (final loc in addresses) {
      final coord = latLngs[idx];
      if (coord != null) {
        if (isOrigin[idx]) {
          _tracking = _rebuildTracking(
            origin: TrackingLocation(
              address: loc.address,
              latitude: coord.$1,
              longitude: coord.$2,
            ),
          );
        } else {
          _tracking = _rebuildTracking(
            destination: TrackingLocation(
              address: loc.address,
              latitude: coord.$1,
              longitude: coord.$2,
            ),
          );
        }
      }
      idx++;
    }

    if (mounted) setState(() {});
    final firstPoint =
        _tracking?.origin?.latLng ?? _tracking?.destination?.latLng;
    if (firstPoint != null) {
      try {
        _mapController.move(firstPoint, 14);
      } catch (_) {}
    }
  }

  Future<(double, double)?> _geocodeBestEffort(
    LocationRepository repo,
    String address,
  ) async {
    final fullQuery = address.trim();
    var results = await _searchSafe(repo, fullQuery);
    if (results.isNotEmpty)
      return (results.first.latitude, results.first.longitude);

    final deduped = _removeDuplicateParts(fullQuery);
    if (deduped != fullQuery) {
      results = await _searchSafe(repo, deduped);
      if (results.isNotEmpty)
        return (results.first.latitude, results.first.longitude);
    }

    final region = extractRegion(fullQuery);
    if (region.isNotEmpty && region != fullQuery) {
      results = await _searchSafe(repo, region);
      if (results.isNotEmpty)
        return (results.first.latitude, results.first.longitude);
    }
    return null;
  }

  String _removeDuplicateParts(String address) {
    final parts = address
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final seen = <String>{};
    final unique = <String>[];
    for (final part in parts) {
      final lower = part.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
      final stripped = lower.replaceAll(RegExp(r'\s*\d{4,6}$'), '').trim();
      final key = stripped.isNotEmpty ? stripped : lower;
      if (!seen.contains(key)) {
        seen.add(key);
        unique.add(part);
      }
    }
    return unique.join(', ');
  }

  Future<List<Address>> _searchSafe(
    LocationRepository repo,
    String query,
  ) async {
    if (query.trim().isEmpty) return [];
    try {
      return await repo
          .searchAddress(query, minResults: 1)
          .timeout(const Duration(seconds: 4));
    } catch (_) {
      return [];
    }
  }

  TrackingModel _rebuildTracking({
    TrackingLocation? origin,
    TrackingLocation? destination,
  }) {
    final t = _tracking!;
    return TrackingModel(
      trackingNumber: t.trackingNumber,
      status: t.status,
      statusLabel: t.statusLabel,
      origin: origin ?? t.origin,
      destination: destination ?? t.destination,
      currentLocation: t.currentLocation,
      courier: t.courier,
      estimatedDelivery: t.estimatedDelivery,
      timeline: t.timeline,
      courierService: t.courierService,
      orderDate: t.orderDate,
      pickedUpAt: t.pickedUpAt,
      deliveredAt: t.deliveredAt,
      createdAt: t.createdAt,
      customerName: t.customerName,
      customerPhone: t.customerPhone,
      pickupContactName: t.pickupContactName,
      senderName: t.senderName,
      senderPhone: t.senderPhone,
      receiverName: t.receiverName,
      receiverPhone: t.receiverPhone,
      vehicle: t.vehicle,
      packageWeight: t.packageWeight,
      paymentMethod: t.paymentMethod,
      totalCost: t.totalCost,
      scheduleText: t.scheduleText,
      qrCodeUrl: t.qrCodeUrl,
      deliveryProofPhotoUrl: t.deliveryProofPhotoUrl,
      shipmentId: t.shipmentId,
      hasReview: t.hasReview,
      canReview: t.canReview,
      review: t.review,
      rawJson: t.rawJson,
    );
  }

  Future<shipping_route.RouteModel?> _getRouteFromOSRM(
    LatLng origin,
    LatLng destination,
  ) async {
    final coords =
        '${origin.longitude},${origin.latitude};${destination.longitude},${destination.latitude}';
    final url = Uri.parse('${MapConfig.osrmBaseUrl}/route/v1/driving/$coords')
        .replace(
          queryParameters: {
            'overview': 'full',
            'geometries': 'geojson',
            'steps': 'false',
          },
        );
    final response = await http.get(url).timeout(MapConfig.networkTimeout);
    if (response.statusCode != 200) return null;
    final data = jsonDecode(response.body);
    if (data['code'] != 'Ok' ||
        data['routes'] == null ||
        (data['routes'] as List).isEmpty) {
      return null;
    }
    final routeData = data['routes'][0] as Map<String, dynamic>;
    final geometry = routeData['geometry'] as Map<String, dynamic>?;

    final List<LatLng> coordinates = [];
    if (geometry != null && geometry['coordinates'] is List) {
      for (final coord in geometry['coordinates'] as List) {
        if (coord is List && coord.length >= 2) {
          coordinates.add(LatLng(coord[1].toDouble(), coord[0].toDouble()));
        }
      }
    }

    final distance = (routeData['distance'] as num?)?.toDouble() ?? 0.0;
    final duration = (routeData['duration'] as num?)?.toDouble() ?? 0.0;

    return shipping_route.RouteModel(
      coordinates: coordinates,
      distanceMeters: distance,
      durationSeconds: duration,
    );
  }

  void _centerMap() {
    final points = <LatLng>[];
    if (_tracking?.origin?.latLng != null)
      points.add(_tracking!.origin!.latLng!);
    if (_tracking?.currentLocation != null)
      points.add(_tracking!.currentLocation!);
    if (_tracking?.destination?.latLng != null)
      points.add(_tracking!.destination!.latLng!);

    if (points.isEmpty) return;
    if (points.length == 1) {
      _mapController.move(points.first, 15);
    } else {
      final bounds = LatLngBounds.fromPoints(points);
      try {
        _mapController.fitCamera(
          CameraFit.bounds(bounds: bounds, padding: const EdgeInsets.all(40)),
        );
      } catch (_) {
        _mapController.move(bounds.center, 13);
      }
    }
  }

  Future<void> _shareTracking() async {
    final trackNum = _resi;
    final sName = _getSenderName();
    final rName = _getReceiverName();
    final veh = _getVehicleName();
    final status = _tracking?.statusLabel ?? 'Menunggu Kurir';
    final trackUrl = 'https://www.neonflux.my.id/track/$trackNum';

    final text =
        '📦 *Live Tracking City Courier*\n\n'
        'Nomor Resi: $trackNum\n'
        'Status: $status\n\n'
        '📍 Pengirim: $sName\n'
        '📍 Penerima: $rName\n'
        '🚚 Kendaraan: $veh\n\n'
        '🔗 Cek posisi kurir secara live di sini:\n$trackUrl';

    final uri = Uri.parse('whatsapp://send?text=${Uri.encodeComponent(text)}');
    final webUri = Uri.parse(
      'https://wa.me/?text=${Uri.encodeComponent(text)}',
    );

    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        final launched = await launchUrl(
          webUri,
          mode: LaunchMode.externalApplication,
        );
        if (!launched) {
          throw Exception('Could not launch WhatsApp web');
        }
      }
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: text));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tautan tracking disalin ke clipboard!'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _contactSupport() async {
    await CourierContactHelper.openWhatsAppChat(
      context,
      phone: '6281343323155',
      role: WhatsAppContactRole.support,
      trackingNumber: _resi,
    );
  }

  /// Memeriksa apakah status pesanan masih memenuhi syarat untuk dibatalkan
  /// (menunggu penugasan kurir: pending/confirmed, atau sudah ditugaskan: assigned tetapi proses pickup belum dimulai).
  bool get _canCancelOrder {
    if (_tracking == null) return false;
    return _tracking!.status.isCustomerCancellableStatus;
  }

  /// Mengambil DateTime jadwal pickup jika pesanan merupakan pickup terjadwal
  DateTime? get _pickupScheduledAt {
    return _tracking?.pickupScheduledAt ??
        ScheduleTimeConfig.parseDateTimeSafe(
          widget.shipmentData?['pickup_scheduled_at'] ??
              widget.trackingData?['pickup_scheduled_at'],
        );
  }

  /// Apakah pesanan menggunakan fitur jadwal pickup
  bool get _isScheduledOrder {
    return (_tracking?.scheduledPickup == true) ||
        (widget.shipmentData?['scheduled_pickup'] == true) ||
        (widget.trackingData?['scheduled_pickup'] == true) ||
        _pickupScheduledAt != null;
  }

  /// Memeriksa apakah waktu sekarang masih > 2 jam (120 menit) sebelum jadwal pickup
  bool get _canSelfCancelByTime {
    if (!_canCancelOrder) return false;

    final blockReason = _tracking?.cancellationBlockReason;
    if (blockReason == 'within_2_hours' ||
        blockReason == 'pickup_time_passed') {
      return false;
    }

    final scheduledAt = _pickupScheduledAt;
    if (scheduledAt != null) {
      return ScheduleTimeConfig.canCustomerCancelScheduledPickup(scheduledAt);
    }

    if (_tracking?.canCustomerCancel == false) {
      return false;
    }

    return true;
  }

  /// Memeriksa apakah jadwal pickup sudah tiba atau terlewati namun belum di-pickup
  bool get _isPickupScheduleOverdue {
    if (!_canCancelOrder || !_isScheduledOrder) return false;
    if (_tracking?.cancellationBlockReason == 'pickup_time_passed') return true;
    final scheduledAt = _pickupScheduledAt;
    if (scheduledAt == null) return false;
    return !DateTime.now().isBefore(scheduledAt);
  }

  /// Format informasi jadwal pickup lengkap untuk ditampilkan pada dialog pembatalan
  String _getFormattedPickupScheduleInfo() {
    final scheduledAt = _pickupScheduledAt;
    final rawTime =
        _tracking?.pickupTime ??
        widget.shipmentData?['pickup_time']?.toString() ??
        widget.trackingData?['pickup_time']?.toString();

    if (scheduledAt != null) {
      final dayLabel = ScheduleTimeConfig.formatDisplayDay(scheduledAt);
      final timeLabel = ScheduleTimeConfig.extractTimeOnly(
        rawTime,
        scheduledAtFallback: scheduledAt,
      );
      return '$dayLabel • $timeLabel';
    }

    final schedText = _getScheduleText();
    if (schedText.isNotEmpty) {
      return schedText;
    }
    return 'Pickup Instan (Sekarang)';
  }

  /// Menampilkan dialog saat pesanan tidak dapat dibatalkan mandiri karena sisa waktu <= 2 jam
  Future<void> _showCannotCancelDialog({String? customMessage}) async {
    final message = (customMessage != null && customMessage.trim().isNotEmpty)
        ? customMessage.trim()
        : ScheduleTimeConfig.customerCancelWithinCutoffMessage;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          backgroundColor: Colors.white,
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
          contentPadding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
          actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          title: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  color: Color(0xFFFEF2F2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.access_time_filled_rounded,
                  color: Color(0xFFDC2626),
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Pesanan Tidak Dapat Dibatalkan',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                message,
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF475569),
                  height: 1.45,
                ),
              ),
              if (_isScheduledOrder) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFED7AA)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.event_available_rounded,
                        size: 16,
                        color: Color(0xFFEA580C),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Jadwal Pickup: ${_getFormattedPickupScheduleInfo()}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF9A3412),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          actions: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      side: const BorderSide(color: Color(0xFFCBD5E1)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'Tutup',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF475569),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(dialogContext).pop();
                      _contactSupport();
                    },
                    icon: const Icon(
                      Icons.support_agent_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                    label: const Text(
                      'Hubungi Admin',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFEA580C),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  /// Dialog informasi hasil pembatalan (mis. pesanan sudah dibayar / status
  /// pembayaran belum bisa diverifikasi).
  Future<void> _showCancellationNoticeDialog({
    required String title,
    required String message,
    IconData icon = Icons.info_rounded,
    Color color = const Color(0xFFEA580C),
    bool offerSupport = false,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: Colors.white,
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
        contentPadding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
              ),
            ),
          ],
        ),
        content: Text(
          message,
          style: const TextStyle(
            fontSize: 12.5,
            height: 1.5,
            color: Color(0xFF475569),
          ),
        ),
        actions: [
          if (offerSupport)
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  _contactSupport();
                },
                icon: const Icon(
                  Icons.support_agent_rounded,
                  size: 16,
                  color: Colors.white,
                ),
                label: const Text(
                  'Hubungi Admin',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: color,
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          Expanded(
            child: OutlinedButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Color(0xFFE2E8F0)),
                padding: const EdgeInsets.symmetric(vertical: 11),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'Mengerti',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF475569),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Memproses pembatalan pesanan dan sinkronisasi ke backend website
  Future<void> _handleCancelOrder() async {
    // Jika waktu pickup tersisa <= 2 jam atau sudah lewat, tampilkan dialog pembatasan
    if (!_canSelfCancelByTime) {
      await _showCannotCancelDialog(
        customMessage: _tracking?.cancellationBlockMessage,
      );
      return;
    }

    final reason = await _showCancelConfirmationDialog();
    if (reason == null) return;

    // Validasi ulang batas waktu tepat sebelum request dikirim
    if (!_canSelfCancelByTime) {
      await _showCannotCancelDialog();
      return;
    }

    setState(() => _isCancelling = true);

    try {
      final resi = _resi;
      final result = await ShipmentService.cancelShipment(resi, reason: reason);

      if (!mounted) return;

      if (result['success'] == true) {
        // Hapus active order floating widget pada layar utama
        await ActiveOrderService.clearActiveOrder();
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? 'Pesanan berhasil dibatalkan.'),
            backgroundColor: const Color(0xFFDC2626),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 3),
          ),
        );

        // Muat ulang data tracking agar tampilan berpindah ke status dibatalkan
        await _fetchTracking();
      } else {
        final errorCode = result['error_code']?.toString();

        // Pembayaran sudah diterima Xendit: pembatalan memerlukan refund.
        if (errorCode == 'payment_already_paid') {
          await _fetchTracking();
          if (!mounted) return;
          await _showCancellationNoticeDialog(
            title: 'Pesanan Sudah Dibayar',
            message:
                result['message']?.toString() ??
                'Pesanan sudah dibayar melalui Xendit. Pembatalan pesanan '
                    'memerlukan proses pengembalian dana sesuai kebijakan layanan.',
            icon: Icons.receipt_long_rounded,
            color: const Color(0xFF2563EB),
            offerSupport: true,
          );
          return;
        }

        // Status pembayaran belum bisa dipastikan → jangan klaim berhasil/batal.
        if (errorCode == 'payment_status_unknown') {
          await _fetchTracking();
          if (!mounted) return;
          await _showCancellationNoticeDialog(
            title: 'Pembatalan Sedang Diproses',
            message:
                result['message']?.toString() ??
                'Permintaan pembatalan sedang diproses. Silakan periksa kembali '
                    'status pesanan beberapa saat lagi.',
            icon: Icons.hourglass_top_rounded,
          );
          return;
        }

        if (errorCode == 'within_2_hours' ||
            errorCode == 'pickup_time_passed') {
          await _fetchTracking();
          if (!mounted) return;
          await _showCannotCancelDialog(
            customMessage: result['message']?.toString(),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['message'] ?? 'Gagal membatalkan pesanan.'),
              backgroundColor: const Color(0xFFEF4444),
              behavior: SnackBarBehavior.floating,
            ),
          );
          await _fetchTracking();
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Terjadi kesalahan: $e'),
            backgroundColor: const Color(0xFFEF4444),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isCancelling = false);
      }
    }
  }

  /// Menampilkan dialog konfirmasi pembatalan pesanan lengkap dengan jadwal pickup & pilihan alasan
  Future<String?> _showCancelConfirmationDialog() async {
    String selectedReason = 'Ingin mengubah alamat pengiriman';
    final TextEditingController customReasonController =
        TextEditingController();
    bool isCustom = false;

    final reasons = [
      'Ingin mengubah alamat pengiriman',
      'Salah memasukkan informasi paket',
      'Ingin mengubah jadwal penjemputan',
      'Ingin mengganti metode pembayaran',
      'Lainnya',
    ];

    final scheduleInfo = _getFormattedPickupScheduleInfo();

    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: EdgeInsets.only(
                top: 20,
                left: 20,
                right: 20,
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Handle bar
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFCBD5E1),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Title Row with Warning Icon
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: const BoxDecoration(
                          color: Color(0xFFFEE2E2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.warning_amber_rounded,
                          color: Color(0xFFDC2626),
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Batalkan Pesanan?',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Apakah kamu yakin ingin membatalkan pesanan ini?',
                              style: TextStyle(
                                fontSize: 12,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Informasi Jadwal Pickup
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF7ED),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFFED7AA)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.schedule_rounded,
                          size: 17,
                          color: Color(0xFFEA580C),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Jadwal Pickup Pesanan',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF9A3412),
                                ),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                scheduleInfo,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  const Text(
                    'Pilih alasan pembatalan:',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 8),

                  ...reasons.map((r) {
                    final isSelected = isCustom
                        ? (r == 'Lainnya')
                        : (selectedReason == r);
                    return InkWell(
                      onTap: () {
                        setModalState(() {
                          if (r == 'Lainnya') {
                            isCustom = true;
                          } else {
                            isCustom = false;
                            selectedReason = r;
                          }
                        });
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 6,
                          horizontal: 4,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isSelected
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_off,
                              size: 18,
                              color: isSelected
                                  ? const Color(0xFFEA580C)
                                  : const Color(0xFF94A3B8),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                r,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: isSelected
                                      ? const Color(0xFF0F172A)
                                      : const Color(0xFF475569),
                                  fontWeight: isSelected
                                      ? FontWeight.w600
                                      : FontWeight.normal,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),

                  if (isCustom) ...[
                    const SizedBox(height: 8),
                    TextField(
                      controller: customReasonController,
                      decoration: InputDecoration(
                        hintText: 'Tuliskan alasan pembatalan...',
                        hintStyle: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF94A3B8),
                        ),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(
                            color: Color(0xFFE2E8F0),
                          ),
                        ),
                      ),
                      maxLines: 2,
                    ),
                  ],

                  const SizedBox(height: 20),

                  // Action Buttons: Kembali / Ya, Batalkan Pesanan
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(sheetContext, null),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            side: const BorderSide(color: Color(0xFFCBD5E1)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text(
                            'Kembali',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF475569),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            final finalReason = isCustom
                                ? (customReasonController.text.trim().isNotEmpty
                                      ? customReasonController.text.trim()
                                      : 'Lainnya')
                                : selectedReason;
                            Navigator.pop(sheetContext, finalReason);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFDC2626),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            elevation: 0,
                          ),
                          child: const Text(
                            'Ya, Batalkan Pesanan',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  String _getOwnerName() =>
      _tracking?.customerName ??
      widget.shipmentData?['customer_name']?.toString() ??
      widget.trackingData?['customer_name']?.toString() ??
      _getSenderName();

  String _getSenderName() =>
      _tracking?.pickupContactName ??
      _tracking?.senderName ??
      widget.shipmentData?['pickup_contact_name']?.toString() ??
      widget.shipmentData?['sender_name']?.toString() ??
      widget.trackingData?['pickup_contact_name']?.toString() ??
      widget.trackingData?['sender_name']?.toString() ??
      '-';

  String _getSenderPhone() =>
      _tracking?.senderPhone ??
      widget.shipmentData?['sender_phone']?.toString() ??
      widget.trackingData?['sender_phone']?.toString() ??
      '';

  String _getSenderAddress() =>
      _tracking?.origin?.address ??
      widget.shipmentData?['sender_address']?.toString() ??
      '-';

  String _getReceiverName() =>
      _tracking?.receiverName ??
      widget.shipmentData?['receiver_name']?.toString() ??
      widget.trackingData?['receiver_name']?.toString() ??
      '-';

  String _getReceiverPhone() =>
      _tracking?.receiverPhone ??
      widget.shipmentData?['receiver_phone']?.toString() ??
      widget.trackingData?['receiver_phone']?.toString() ??
      '';

  String _getReceiverAddress() =>
      _tracking?.destination?.address ??
      widget.shipmentData?['receiver_address']?.toString() ??
      '-';

  String _getVehicleName() {
    final raw =
        (_tracking?.vehicle ??
                widget.shipmentData?['vehicle'] ??
                widget.shipmentData?['vehicle_type'] ??
                'motor')
            .toString()
            .toLowerCase();
    return raw.contains('mobil') || raw.contains('car') ? 'Mobil' : 'Motor';
  }

  String _getPackageWeight() {
    final w =
        _tracking?.packageWeight ??
        widget.shipmentData?['package_weight'] ??
        widget.shipmentData?['actual_weight'] ??
        1.5;
    final numVal = (w is num)
        ? w.toDouble()
        : double.tryParse(w.toString()) ?? 1.5;
    return '${numVal.toStringAsFixed(2)} kg';
  }

  String _getPaymentMethod() {
    final m =
        (_tracking?.paymentMethod ??
                widget.shipmentData?['payment_method'] ??
                'TUNAI')
            .toString()
            .toUpperCase();
    return m.isEmpty ? 'TUNAI' : m;
  }

  String _getTotalCost() {
    final c =
        _tracking?.totalCost ??
        widget.shipmentData?['total_cost'] ??
        widget.shipmentData?['total_amount'] ??
        widget.shipmentData?['amount'] ??
        18200;
    final intVal = (c is num) ? c.toInt() : int.tryParse(c.toString()) ?? 18200;
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp',
      decimalDigits: 0,
    ).format(intVal);
  }

  String _getScheduleText() =>
      _tracking?.scheduleText ??
      widget.shipmentData?['schedule_pickup_text'] ??
      'Sekarang';

  @override
  Widget build(BuildContext context) {
    const Color bgScaffold = Color(0xFFF8FAFC);
    const Color darkNavy = Color(0xFF0F172A);

    return Scaffold(
      backgroundColor: bgScaffold,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: darkNavy,
            size: 18,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/images/Logo City Courie.png',
              height: 26,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: const Color(0xFFEC5B13),
                  borderRadius: BorderRadius.circular(6),
                ),
                alignment: Alignment.center,
                child: const Text(
                  'CC',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 2),
            const Text(
              'Live Delivery Tracking',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFF64748B),
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFA7F3D0)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '●',
                      style: TextStyle(color: Color(0xFF10B981), fontSize: 9),
                    ),
                    SizedBox(width: 5),
                    Text(
                      'Live',
                      style: TextStyle(
                        color: Color(0xFF059669),
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    switch (_viewState) {
      case TrackingViewState.loading:
        return const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: Color(0xFFEC5B13)),
              SizedBox(height: 16),
              Text(
                'Memuat data live tracking...',
                style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
              ),
            ],
          ),
        );
      case TrackingViewState.error:
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  color: Colors.redAccent,
                  size: 48,
                ),
                const SizedBox(height: 12),
                Text(
                  _errorMessage ?? 'Gagal memuat tracking.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _initTracking,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F172A),
                  ),
                  child: const Text(
                    'Coba Lagi',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        );
      case TrackingViewState.notFound:
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.search_off_rounded,
                  color: Colors.orange,
                  size: 48,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Nomor resi tidak ditemukan.',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F172A),
                  ),
                  child: const Text(
                    'Kembali',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        );
      case TrackingViewState.loaded:
      default:
        return _buildLoadedContent();
    }
  }

  Widget _buildLoadedContent() {
    const Color darkNavy = Color(0xFF0F172A);
    const Color orangeAccent = Color(0xFFEA580C);

    final isCourierAssigned =
        _tracking?.courier != null ||
        (_tracking?.status != TrackingStatus.pending &&
            _tracking?.status != TrackingStatus.confirmed &&
            _tracking?.status != TrackingStatus.cancelled);

    return Stack(
      children: [
        // ── 1. PETA UTAMA INTERAKTIF (Latar Belakang Penuh) ──
        Positioned.fill(
          child: _tracking != null
              ? TrackingMapWidget(
                  tracking: _tracking!,
                  route: _route,
                  isLoadingRoute: _isLoadingRoute,
                  mapController: _mapController,
                )
              : Container(color: Colors.grey.shade100),
        ),

        // ── 2. Top Info Bar di Atas Peta dengan Tombol Pusatkan ──
        Positioned(
          top: 12,
          left: 16,
          right: 16,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Info Label: Peta Rute & Waktu Pembaruan
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '●',
                            style: TextStyle(color: orangeAccent, fontSize: 9),
                          ),
                          SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              'Peta Rute & Posisi Kurir',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold,
                                color: darkNavy,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.access_time_rounded,
                            size: 11,
                            color: Color(0xFF94A3B8),
                          ),
                          const SizedBox(width: 3),
                          Text(
                            'Diperbarui: $_lastUpdatedTime',
                            style: const TextStyle(
                              fontSize: 10,
                              color: Color(0xFF64748B),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),

                // Tombol "Pusatkan" Rapi & Menyatu di Top Bar
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: _centerMap,
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF7ED),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFFED7AA)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.near_me_rounded,
                            size: 13,
                            color: orangeAccent,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Pusatkan',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                              color: orangeAccent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // ── 3. Zoom Controls (Kanan Atas, Rapi di Bawah Top Bar) ──
        Positioned(
          top: 68,
          right: 16,
          child: Column(
            children: [
              _buildMiniIconButton(
                icon: Icons.add,
                onTap: () {
                  final currentZoom = _mapController.camera.zoom;
                  _mapController.move(
                    _mapController.camera.center,
                    currentZoom + 1,
                  );
                },
              ),
              const SizedBox(height: 6),
              _buildMiniIconButton(
                icon: Icons.remove,
                onTap: () {
                  final currentZoom = _mapController.camera.zoom;
                  _mapController.move(
                    _mapController.camera.center,
                    currentZoom - 1,
                  );
                },
              ),
            ],
          ),
        ),

        // ── 5. GoSend-Style Draggable Bottom Sheet Ringkas ──
        DraggableScrollableSheet(
          initialChildSize: 0.38,
          minChildSize: 0.22,
          maxChildSize: 0.90,
          builder: (context, scrollController) {
            return Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.12),
                    blurRadius: 20,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SingleChildScrollView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Drag Handle Bar
                    Center(
                      child: Container(
                        width: 38,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFCBD5E1),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // ── SEKSI 1: Status & Resi ──
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Nomor Resi',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF64748B),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      _resi,
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.bold,
                                        color: darkNavy,
                                        letterSpacing: 0.5,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  InkWell(
                                    onTap: () {
                                      Clipboard.setData(
                                        ClipboardData(text: _resi),
                                      );
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Nomor resi disalin ke clipboard!',
                                          ),
                                          behavior: SnackBarBehavior.floating,
                                        ),
                                      );
                                    },
                                    borderRadius: BorderRadius.circular(4),
                                    child: const Padding(
                                      padding: EdgeInsets.all(2),
                                      child: Icon(
                                        Icons.copy_rounded,
                                        size: 15,
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Status Badge Pill
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: _tracking?.status == TrackingStatus.cancelled
                                ? const Color(0xFFFEF2F2)
                                : _tracking?.status == TrackingStatus.delivered
                                ? const Color(0xFFECFDF5)
                                : const Color(0xFFFFF7ED),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color:
                                  _tracking?.status == TrackingStatus.cancelled
                                  ? const Color(0xFFFECACA)
                                  : _tracking?.status ==
                                        TrackingStatus.delivered
                                  ? const Color(0xFFA7F3D0)
                                  : const Color(0xFFFED7AA),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _tracking?.status == TrackingStatus.cancelled
                                    ? Icons.cancel_outlined
                                    : _tracking?.status ==
                                          TrackingStatus.delivered
                                    ? Icons.check_circle_outline_rounded
                                    : Icons.access_time_rounded,
                                size: 13,
                                color:
                                    _tracking?.status ==
                                        TrackingStatus.cancelled
                                    ? const Color(0xFFDC2626)
                                    : _tracking?.status ==
                                          TrackingStatus.delivered
                                    ? const Color(0xFF059669)
                                    : orangeAccent,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                _tracking?.statusLabel ?? 'Menunggu Kurir',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.bold,
                                  color:
                                      _tracking?.status ==
                                          TrackingStatus.cancelled
                                      ? const Color(0xFFDC2626)
                                      : _tracking?.status ==
                                            TrackingStatus.delivered
                                      ? const Color(0xFF059669)
                                      : orangeAccent,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (_tracking?.estimatedDelivery != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          'Estimasi tiba: ${DateFormat('d MMM yyyy, HH:mm').format(_tracking!.estimatedDelivery!)}',
                          key: const Key('tracking_eta_text'),
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: orangeAccent,
                          ),
                        ),
                      ),
                    const SizedBox(height: 10),

                    // Notice Banner Kurir / Status
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: _tracking?.status == TrackingStatus.cancelled
                            ? const Color(0xFFFEF2F2)
                            : _tracking?.status == TrackingStatus.delivered
                            ? const Color(0xFFECFDF5)
                            : const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _tracking?.status == TrackingStatus.cancelled
                              ? const Color(0xFFFECACA)
                              : _tracking?.status == TrackingStatus.delivered
                              ? const Color(0xFFA7F3D0)
                              : const Color(0xFFFEF3C7),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color:
                                  _tracking?.status == TrackingStatus.cancelled
                                  ? const Color(0xFFDC2626)
                                  : _tracking?.status ==
                                        TrackingStatus.delivered
                                  ? const Color(0xFF10B981)
                                  : orangeAccent,
                              shape: BoxShape.circle,
                            ),
                            clipBehavior: Clip.antiAlias,
                            alignment: Alignment.center,
                            child: _tracking?.status == TrackingStatus.cancelled
                                ? const Icon(
                                    Icons.close_rounded,
                                    size: 16,
                                    color: Colors.white,
                                  )
                                : _tracking?.status == TrackingStatus.delivered
                                ? const Icon(
                                    Icons.check_rounded,
                                    size: 16,
                                    color: Colors.white,
                                  )
                                : (isCourierAssigned
                                      ? _buildCourierPhotoOrAsset(
                                          _tracking?.courier?.photo,
                                          _tracking?.courier?.name,
                                        )
                                      : const Icon(
                                          Icons.hourglass_top_rounded,
                                          size: 16,
                                          color: Colors.white,
                                        )),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _tracking?.status == TrackingStatus.cancelled
                                      ? 'Pengiriman Dibatalkan'
                                      : _tracking?.status ==
                                            TrackingStatus.delivered
                                      ? 'Paket Berhasil Diterima'
                                      : (isCourierAssigned
                                            ? 'Kurir Ditugaskan: ${_tracking?.courier?.name ?? "Kurir City Courier"}'
                                            : 'Menunggu kurir menerima pesanan.'),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color:
                                        _tracking?.status ==
                                            TrackingStatus.cancelled
                                        ? const Color(0xFF991B1B)
                                        : darkNavy,
                                  ),
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  _tracking?.status == TrackingStatus.cancelled
                                      ? 'Pesanan ini telah dibatalkan. Tidak ada kurir yang aktif.'
                                      : _tracking?.status ==
                                            TrackingStatus.delivered
                                      ? 'Paket telah berhasil diserahkan kepada penerima.'
                                      : (isCourierAssigned
                                            ? (_tracking
                                                          ?.courier
                                                          ?.vehicleDescription
                                                          .isNotEmpty ==
                                                      true
                                                  ? '${_tracking!.courier!.vehicleDescription} • Menuju lokasi'
                                                  : 'Kurir sedang dalam proses penjemputan/pengantaran paket Anda.')
                                            : 'Lokasi kurir akan muncul secara live setelah kurir mengambil tugas ini.'),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color:
                                        _tracking?.status ==
                                            TrackingStatus.cancelled
                                        ? const Color(0xFFB91C1C)
                                        : const Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (isCourierAssigned &&
                              _tracking?.status != TrackingStatus.cancelled &&
                              _tracking?.status !=
                                  TrackingStatus.delivered) ...[
                            const SizedBox(width: 8),
                            CourierWhatsAppIconButton(
                              key: const Key('tracking_courier_wa_button'),
                              size: 36,
                              iconSize: 17,
                              tooltip: 'Chat WA Kurir',
                              onTap: () =>
                                  CourierContactHelper.openWhatsAppChat(
                                    context,
                                    phone: _tracking?.courier?.phone,
                                    role: WhatsAppContactRole.courier,
                                    trackingNumber: _resi,
                                    contactName: _tracking?.courier?.name,
                                  ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Hint Geser ke Atas
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.keyboard_arrow_up_rounded,
                          size: 16,
                          color: Color(0xFF94A3B8),
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Geser ke atas untuk detail pengiriman & QR',
                          style: TextStyle(
                            fontSize: 11,
                            color: Color(0xFF94A3B8),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Divider(color: Color(0xFFF1F5F9), height: 1),
                    const SizedBox(height: 14),

                    // ── SEKSI 2: Informasi Pengiriman ──
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFF1F5F9)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF7ED),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.local_shipping_outlined,
                                  size: 15,
                                  color: orangeAccent,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                'Informasi Pengiriman',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.bold,
                                  color: darkNavy,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          // Pickup & Destination (Vertical Route Stepper)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Indicator Pin & Line
                              Column(
                                children: [
                                  Container(
                                    width: 22,
                                    height: 22,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFECFDF5),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: const Color(0xFFA7F3D0),
                                        width: 1.5,
                                      ),
                                    ),
                                    child: const Center(
                                      child: Icon(
                                        Icons.circle,
                                        size: 7,
                                        color: Color(0xFF10B981),
                                      ),
                                    ),
                                  ),
                                  Container(
                                    width: 1.5,
                                    height: 52,
                                    color: const Color(0xFFE2E8F0),
                                  ),
                                  Container(
                                    width: 22,
                                    height: 22,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFEF2F2),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: const Color(0xFFFECACA),
                                        width: 1.5,
                                      ),
                                    ),
                                    child: const Center(
                                      child: Icon(
                                        Icons.location_on_rounded,
                                        size: 12,
                                        color: Color(0xFFEF4444),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(width: 12),

                              // Text Details
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // 1. Lokasi Pickup
                                    Wrap(
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      spacing: 8,
                                      runSpacing: 4,
                                      children: [
                                        const Text(
                                          'Lokasi Pickup',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF059669),
                                          ),
                                        ),
                                        if (_getScheduleText().isNotEmpty)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFF1F5F9),
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(
                                                  Icons.schedule_rounded,
                                                  size: 10,
                                                  color: Color(0xFF64748B),
                                                ),
                                                const SizedBox(width: 3),
                                                Text(
                                                  'Jadwal: ${_getScheduleText()}',
                                                  style: const TextStyle(
                                                    fontSize: 9.5,
                                                    fontWeight: FontWeight.w600,
                                                    color: Color(0xFF475569),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            _getSenderName(),
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.bold,
                                              color: darkNavy,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        InkWell(
                                          key: const Key(
                                            'tracking_sender_wa_button',
                                          ),
                                          onTap: () =>
                                              CourierContactHelper.openWhatsAppChat(
                                                context,
                                                phone: _getSenderPhone(),
                                                role:
                                                    WhatsAppContactRole.sender,
                                                trackingNumber: _resi,
                                                contactName: _getSenderName(),
                                              ),
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: CourierContactHelper
                                                  .whatsappBgColor,
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                              border: Border.all(
                                                color: CourierContactHelper
                                                    .whatsappBorderColor
                                                    .withValues(alpha: 0.4),
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const FaIcon(
                                                  FontAwesomeIcons.whatsapp,
                                                  size: 11,
                                                  color: CourierContactHelper
                                                      .whatsappColor,
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  _getSenderPhone() != '-' &&
                                                          _getSenderPhone()
                                                              .trim()
                                                              .isNotEmpty
                                                      ? _getSenderPhone()
                                                      : 'WhatsApp',
                                                  style: const TextStyle(
                                                    fontSize: 10.5,
                                                    fontWeight: FontWeight.w600,
                                                    color: CourierContactHelper
                                                        .whatsappColor,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    if (_getOwnerName().trim().isNotEmpty &&
                                        _getOwnerName().trim().toLowerCase() !=
                                            _getSenderName().trim().toLowerCase()) ...[
                                      Text(
                                        'Nama Pengirim (Pemilik Pesanan): ${_getOwnerName()}',
                                        style: const TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF475569),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                    ],
                                    Text(
                                      _getSenderAddress(),
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Color(0xFF64748B),
                                        height: 1.3,
                                      ),
                                    ),

                                    const SizedBox(height: 16),

                                    // 2. Lokasi Tujuan
                                    const Text(
                                      'Lokasi Tujuan',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFFDC2626),
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            _getReceiverName(),
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.bold,
                                              color: darkNavy,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        InkWell(
                                          key: const Key(
                                            'tracking_receiver_wa_button',
                                          ),
                                          onTap: () =>
                                              CourierContactHelper.openWhatsAppChat(
                                                context,
                                                phone: _getReceiverPhone(),
                                                role: WhatsAppContactRole
                                                    .receiver,
                                                trackingNumber: _resi,
                                                contactName: _getReceiverName(),
                                              ),
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: CourierContactHelper
                                                  .whatsappBgColor,
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                              border: Border.all(
                                                color: CourierContactHelper
                                                    .whatsappBorderColor
                                                    .withValues(alpha: 0.4),
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const FaIcon(
                                                  FontAwesomeIcons.whatsapp,
                                                  size: 11,
                                                  color: CourierContactHelper
                                                      .whatsappColor,
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  _getReceiverPhone() != '-' &&
                                                          _getReceiverPhone()
                                                              .trim()
                                                              .isNotEmpty
                                                      ? _getReceiverPhone()
                                                      : 'WhatsApp',
                                                  style: const TextStyle(
                                                    fontSize: 10.5,
                                                    fontWeight: FontWeight.w600,
                                                    color: CourierContactHelper
                                                        .whatsappColor,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _getReceiverAddress(),
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Color(0xFF64748B),
                                        height: 1.3,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          const Divider(color: Color(0xFFF1F5F9), height: 1),
                          const SizedBox(height: 12),

                          // 4-Box Specs Grid
                          Row(
                            children: [
                              _buildSpecBox(
                                label: 'Kendaraan',
                                icon: Icons.two_wheeler_rounded,
                                value: _getVehicleName(),
                              ),
                              const SizedBox(width: 6),
                              _buildSpecBox(
                                label: 'Berat Barang',
                                icon: Icons.scale_rounded,
                                value: _getPackageWeight(),
                              ),
                              const SizedBox(width: 6),
                              _buildSpecBox(
                                label: 'Pembayaran',
                                icon: Icons.account_balance_wallet_outlined,
                                value: _getPaymentMethod(),
                              ),
                              const SizedBox(width: 6),
                              _buildSpecBox(
                                label: 'Total Biaya',
                                icon: Icons.payments_outlined,
                                value: _getTotalCost(),
                                isHighlight: true,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // ── SEKSI 3: Riwayat Perjalanan ──
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFF1F5F9)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Riwayat Perjalanan',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.bold,
                                  color: darkNavy,
                                ),
                              ),
                              Icon(
                                Icons.timeline_rounded,
                                size: 18,
                                color: Color(0xFFFF5A00),
                              ),
                            ],
                          ),
                          if ((_tracking?.timeline ?? const []).isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 10,
                              runSpacing: 6,
                              children: [
                                _buildLegendDot(
                                  ShipmentTimelineColors.completed,
                                  'Selesai',
                                ),
                                _buildLegendDot(
                                  ShipmentTimelineColors.active,
                                  'Berlangsung',
                                ),
                                _buildLegendDot(
                                  ShipmentTimelineColors.upcoming,
                                  'Berikutnya',
                                ),
                                if (_tracking?.status ==
                                    TrackingStatus.cancelled)
                                  _buildLegendDot(
                                    ShipmentTimelineColors.cancelled,
                                    'Dibatalkan',
                                  ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 12),
                          _buildTimelineList(),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // ── SEKSI 4: QR Code Pesanan & Action Buttons ──
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFF1F5F9)),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              // QR Code Box with Bracket Accents
                              Container(
                                width: 72,
                                height: 72,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: orangeAccent,
                                    width: 1.5,
                                  ),
                                ),
                                padding: const EdgeInsets.all(4),
                                child: QrImageView(
                                  data: _resi,
                                  version: QrVersions.auto,
                                  size: 64,
                                  eyeStyle: const QrEyeStyle(
                                    eyeShape: QrEyeShape.square,
                                    color: darkNavy,
                                  ),
                                  dataModuleStyle: const QrDataModuleStyle(
                                    dataModuleShape: QrDataModuleShape.square,
                                    color: darkNavy,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),

                              // QR Texts
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'QR Code Pesanan',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: darkNavy,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    const Text(
                                      'Tunjukkan QR Code ini kepada kurir saat proses pickup.',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        color: Color(0xFF64748B),
                                        height: 1.3,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2.5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF8FAFC),
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(
                                          color: const Color(0xFFE2E8F0),
                                        ),
                                      ),
                                      child: Text(
                                        _resi,
                                        style: const TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 0.5,
                                          color: darkNavy,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          const Divider(color: Color(0xFFF1F5F9), height: 1),
                          const SizedBox(height: 10),

                          // Buttons: [ 💬 Bantuan ] & [ 🔗 Bagikan Resi ]
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _contactSupport,
                                  icon: const FaIcon(
                                    FontAwesomeIcons.whatsapp,
                                    size: 15,
                                    color: CourierContactHelper.whatsappColor,
                                  ),
                                  label: const Text(
                                    'Bantuan',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: darkNavy,
                                    ),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(
                                      color: Color(0xFFE2E8F0),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: _shareTracking,
                                  icon: const Icon(
                                    Icons.share_rounded,
                                    size: 15,
                                    color: Colors.white,
                                  ),
                                  label: const Text(
                                    'Bagikan Resi',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: orangeAccent,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),

                          // Tombol Batalkan Pesanan (hanya jika status menunggu penugasan kurir / belum mulai pickup)
                          if (_canCancelOrder) ...[
                            if (!_canSelfCancelByTime) ...[
                              const SizedBox(height: 8),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFFBEB),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: const Color(0xFFFDE68A),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.lock_clock_rounded,
                                          size: 15,
                                          color: Color(0xFFD97706),
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            _isPickupScheduleOverdue
                                                ? 'Jadwal Pickup Telah Tiba / Terlewati'
                                                : 'Pembatalan Mandiri Terkunci (≤ 2 Jam)',
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFF92400E),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      _isPickupScheduleOverdue
                                          ? 'Jadwal pickup sudah tiba atau terlewati dan pesanan belum di-pickup. Silakan hubungi admin City Courier jika ingin membatalkan atau mengubah jadwal.'
                                          : ScheduleTimeConfig
                                                .customerCancelWithinCutoffMessage,
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        color: Color(0xFF78350F),
                                        height: 1.35,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: _isCancelling
                                    ? null
                                    : _handleCancelOrder,
                                icon: _isCancelling
                                    ? const SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Color(0xFFDC2626),
                                        ),
                                      )
                                    : Icon(
                                        _canSelfCancelByTime
                                            ? Icons.cancel_outlined
                                            : Icons.lock_outline_rounded,
                                        size: 15,
                                        color: _canSelfCancelByTime
                                            ? const Color(0xFFDC2626)
                                            : const Color(0xFF64748B),
                                      ),
                                label: Text(
                                  _isCancelling
                                      ? 'Membatalkan Pesanan...'
                                      : 'Batalkan Pesanan',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: _canSelfCancelByTime
                                        ? const Color(0xFFDC2626)
                                        : const Color(0xFF64748B),
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  side: BorderSide(
                                    color: _canSelfCancelByTime
                                        ? const Color(0xFFFECACA)
                                        : const Color(0xFFCBD5E1),
                                  ),
                                  backgroundColor: _canSelfCancelByTime
                                      ? const Color(0xFFFEF2F2)
                                      : const Color(0xFFF8FAFC),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                            ),
                          ],

                          if (_tracking?.status ==
                              TrackingStatus.cancelled) ...[
                            const SizedBox(height: 8),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                vertical: 10,
                                horizontal: 12,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEF2F2),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: const Color(0xFFFECACA),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Row(
                                    children: [
                                      Icon(
                                        Icons.info_outline_rounded,
                                        size: 15,
                                        color: Color(0xFFDC2626),
                                      ),
                                      SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          'Pengiriman ini telah dibatalkan',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFFDC2626),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (_tracking?.cancellationReason != null &&
                                      _tracking!.cancellationReason!
                                          .trim()
                                          .isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      'Alasan: ${_tracking!.cancellationReason}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Color(0xFF991B1B),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ── REVIEW KURIR (khusus pesanan selesai yang ditangani kurir) ──
                    if (_tracking != null &&
                        _tracking!.status == TrackingStatus.delivered &&
                        _tracking!.courier != null &&
                        _tracking!.shipmentId != null &&
                        (_tracking!.canReview || _tracking!.hasReview)) ...[
                      CourierReviewSection(
                        shipmentId: _tracking!.shipmentId!,
                        courierName: _tracking!.courier!.name,
                        courierPhoto: _tracking!.courier!.photo,
                        initialReview: _tracking!.review != null
                            ? CourierReviewModel.fromJson(_tracking!.review!)
                            : null,
                        onReviewSubmitted: (review) {
                          if (!mounted || _tracking == null) return;
                          setState(() {
                            _tracking = _tracking!.copyWith(
                              hasReview: true,
                              canReview: false,
                              review: {
                                'id': review.id,
                                'order_id': review.orderId,
                                'shipment_id': review.shipmentId,
                                'courier_id': review.courierId,
                                'rating': review.rating,
                                'comment': review.comment,
                                'customer_name': review.customerName,
                                'created_at': review.createdAt?.toIso8601String(),
                              },
                            );
                          });
                        },
                      ),
                      const SizedBox(height: 16),
                    ],

                    // ── FOOTER ──
                    const Center(
                      child: Text(
                        '© 2026 City Courier • Pengiriman Kilat Dalam Kota',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildSpecBox({
    required String label,
    required IconData icon,
    required String value,
    bool isHighlight = false,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: isHighlight
              ? const Color(0xFFFFF7ED)
              : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isHighlight
                ? const Color(0xFFFED7AA)
                : const Color(0xFFE2E8F0),
          ),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 13,
                  color: isHighlight
                      ? const Color(0xFFEA580C)
                      : const Color(0xFF64748B),
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      color: isHighlight
                          ? const Color(0xFFEA580C)
                          : const Color(0xFF64748B),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              value,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: isHighlight
                    ? const Color(0xFFEA580C)
                    : const Color(0xFF0F172A),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  String _resolvedCurrentStatusCode() {
    final raw = _tracking?.rawJson?['status']?.toString().trim();
    if (raw != null && raw.isNotEmpty) {
      return TrackingTimelineItem.normalizeStatus(raw);
    }
    switch (_tracking?.status) {
      case TrackingStatus.pending:
        return 'pending';
      case TrackingStatus.confirmed:
        return 'confirmed';
      case TrackingStatus.assigned:
        return 'assigned';
      case TrackingStatus.pickingUp:
        return 'picking_up';
      case TrackingStatus.pickedUp:
        return 'picked_up';
      case TrackingStatus.delivering:
      case TrackingStatus.inTransit:
        return 'delivering';
      case TrackingStatus.delivered:
        return 'delivered';
      case TrackingStatus.cancelled:
        return 'cancelled';
      default:
        return '';
    }
  }

  Widget _buildLegendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: Color(0xFF475569),
          ),
        ),
      ],
    );
  }

  Widget _buildTimelineList() {
    final timeline = _tracking?.timeline ?? [];
    final currentStatusCode = _resolvedCurrentStatusCode();

    return ShipmentTimelineWidget(
      items: timeline,
      currentStatus: currentStatusCode,
      audience: ShipmentTimelineAudience.customer,
      cancellationReason: _tracking?.cancellationReason,
      mediaBuilder: (entry) {
        final src = entry.sourceItem;
        if (src == null) return null;
        return _buildTimelineMedia(src);
      },
    );
  }

  String _timelineProofTypeLabel(String? rawType, String fallbackLabel) {
    switch (rawType?.trim().toLowerCase()) {
      case 'pickup_proof':
        return 'Bukti Penjemputan';
      case 'delivery_proof':
        return 'Bukti Pengantaran';
      default:
        return fallbackLabel;
    }
  }

  Widget? _buildTimelineMedia(TrackingTimelineItem item) {
    final status = item.status
        .replaceAllMapped(
          RegExp(r'([a-z])([A-Z])'),
          (match) => '${match.group(1)}_${match.group(2)}',
        )
        .toLowerCase();
    final timelinePhoto = item.photoUrl?.trim() ?? '';
    final hasTimelinePhoto = timelinePhoto.isNotEmpty;
    final photoType = item.photoType?.trim();

    final isTerminalOrder = _tracking?.status.isTerminal == true;
    final missingSubMessage = isTerminalOrder
        ? 'Dokumentasi foto tidak tersedia untuk pengiriman ini.'
        : 'Foto belum diunggah oleh kurir.';

    switch (status) {
      case 'picked_up':
        if (!hasTimelinePhoto) {
          return _buildMissingTimelinePhotoCard(
            key: const Key('pickup_proof_photo_card'),
            title: 'Foto Bukti Penjemputan',
            description: 'Foto bukti belum tersedia',
            noteText: missingSubMessage,
            isTerminalOrder: isTerminalOrder,
            placeholderIcon: Icons.photo_camera_outlined,
          );
        }
        return _buildTimelinePhotoCard(
          timelinePhoto,
          key: const Key('pickup_proof_photo_card'),
          title: 'Foto Bukti Penjemputan',
          description: item.description?.trim().isNotEmpty ?? false
              ? item.description!.trim()
              : 'Kurir telah menjemput paket.',
          photoType: _timelineProofTypeLabel(photoType, 'Bukti Penjemputan'),
          documentedAt: item.photoTakenAt ?? item.createdAt,
        );
      case 'delivered':
      case 'received':
        final fallbackPhoto = _tracking?.deliveryProofPhotoUrl?.trim();
        final proofPhoto = hasTimelinePhoto
            ? timelinePhoto
            : (fallbackPhoto != null && fallbackPhoto.isNotEmpty
                  ? fallbackPhoto
                  : null);
        if (proofPhoto == null) {
          return _buildMissingTimelinePhotoCard(
            key: const Key('delivery_proof_photo_card'),
            title: 'Foto Bukti Penerimaan',
            description: 'Foto bukti belum tersedia',
            noteText: missingSubMessage,
            isTerminalOrder: isTerminalOrder,
            placeholderIcon: Icons.photo_camera_outlined,
          );
        }
        return _buildTimelinePhotoCard(
          proofPhoto,
          key: const Key('delivery_proof_photo_card'),
          title: 'Foto Bukti Penerimaan',
          description: item.description?.trim().isNotEmpty ?? false
              ? item.description!.trim()
              : 'Paket telah diterima oleh penerima.',
          photoType: _timelineProofTypeLabel(photoType, 'Bukti Pengantaran'),
          documentedAt: item.photoTakenAt ?? item.createdAt,
        );
      default:
        return null;
    }
  }

  Widget _buildTimelinePhotoCard(
    String rawUrl, {
    required Key key,
    required String title,
    required String description,
    String? photoType,
    DateTime? documentedAt,
  }) {
    final photoUrl = _resolvePublicImageUrl(rawUrl);
    return Semantics(
      label: title,
      button: true,
      child: InkWell(
        key: key,
        onTap: () => _showDeliveryProofPhoto(photoUrl, title: title),
        borderRadius: BorderRadius.circular(12),
        child: Ink(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFFF0FDF4),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFBBF7D0)),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  photoUrl,
                  width: 72,
                  height: 72,
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return const SizedBox(
                      width: 72,
                      height: 72,
                      child: Center(
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFF16A34A),
                        ),
                      ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) => Container(
                    width: 72,
                    height: 72,
                    padding: const EdgeInsets.all(4),
                    color: const Color(0xFFFEF2F2),
                    alignment: Alignment.center,
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.broken_image_outlined,
                          size: 20,
                          color: Color(0xFFDC2626),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Foto gagal dimuat',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF991B1B),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      description,
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: Color(0xFF475569),
                      ),
                    ),
                    if (photoType != null && photoType.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        photoType,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF15803D),
                        ),
                      ),
                    ],
                    if (documentedAt != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        DateFormat('d MMM yyyy, HH:mm').format(documentedAt),
                        style: const TextStyle(
                          fontSize: 10,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                    const SizedBox(height: 5),
                    const Row(
                      children: [
                        Icon(
                          Icons.zoom_in_rounded,
                          size: 14,
                          color: Color(0xFF16A34A),
                        ),
                        SizedBox(width: 3),
                        Text(
                          'Ketuk untuk memperbesar',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF16A34A),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMissingTimelinePhotoCard({
    required Key key,
    required String title,
    required String description,
    required String noteText,
    required bool isTerminalOrder,
    required IconData placeholderIcon,
  }) {
    return Semantics(
      label: title,
      child: Container(
        key: key,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isTerminalOrder
                ? const Color(0xFFE2E8F0)
                : const Color(0xFFBFDBFE),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 64,
              height: 64,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isTerminalOrder
                    ? const Color(0xFFF1F5F9)
                    : const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                placeholderIcon,
                color: isTerminalOrder
                    ? const Color(0xFF64748B)
                    : const Color(0xFF0095FC),
                size: 26,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF111827),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    description,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF475569),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    noteText,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: isTerminalOrder
                          ? const Color(0xFF64748B)
                          : const Color(0xFF0284C7),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showDeliveryProofPhoto(
    String photoUrl, {
    String title = 'Foto Bukti Penerimaan',
  }) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.all(20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    icon: const Icon(Icons.close_rounded),
                    tooltip: 'Tutup',
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 480),
                child: InteractiveViewer(
                  child: Image.network(
                    photoUrl,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) =>
                        const SizedBox(
                          height: 180,
                          child: Center(
                            child: Text('Foto bukti tidak dapat dimuat.'),
                          ),
                        ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _resolvePublicImageUrl(String rawUrl) {
    final photo = rawUrl.trim();
    if (photo.startsWith('http://') || photo.startsWith('https://')) {
      return photo;
    }

    const baseHost = 'https://www.neonflux.my.id';
    if (photo.startsWith('/storage/')) return '$baseHost$photo';
    if (photo.startsWith('storage/')) return '$baseHost/$photo';
    if (photo.startsWith('/')) return '$baseHost/storage$photo';
    return '$baseHost/storage/$photo';
  }

  Widget _buildCourierPhotoOrAsset(String? photoUrl, String? courierName) {
    final photo = photoUrl?.trim();
    if (photo != null && photo.isNotEmpty) {
      return Image.network(
        _resolvePublicImageUrl(photo),
        width: 30,
        height: 30,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) =>
            _buildDefaultCourierAsset(courierName),
      );
    }
    return _buildDefaultCourierAsset(courierName);
  }

  Widget _buildDefaultCourierAsset(String? courierName) {
    return Image.asset(
      'assets/images/kurir_avatar_default.png',
      width: 30,
      height: 30,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        return const Center(
          child: Icon(
            Icons.delivery_dining_rounded,
            size: 16,
            color: Colors.white,
          ),
        );
      },
    );
  }

  Widget _buildMiniIconButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      elevation: 2,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Icon(icon, size: 16, color: const Color(0xFF475569)),
        ),
      ),
    );
  }
}
