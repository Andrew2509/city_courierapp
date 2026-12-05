import 'package:city_courierapp/core/config/app_typography.dart';
import 'package:city_courierapp/core/utils/auth_guard.dart';
import 'package:city_courierapp/models/shipping/shipment_model.dart';
import 'package:city_courierapp/screens/home/tracking/tracking_detail_screen.dart';
import 'package:city_courierapp/screens/widgets/history/shipping_card_widget.dart';
import 'package:city_courierapp/screens/widgets/home/bottom_nav_bar.dart';
import 'package:city_courierapp/services/shipping/shipment_service.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

typedef CustomerShipmentsFetcher = Future<Map<String, dynamic>> Function({
  String? status,
  String? search,
  int page,
  int perPage,
});

class _HistoryFilterCategory {
  final String key;
  final String label;
  final String? backendStatus;
  final Color activeColor;

  const _HistoryFilterCategory({
    required this.key,
    required this.label,
    required this.backendStatus,
    required this.activeColor,
  });
}

class ShippingHistoryScreen extends StatefulWidget {
  final CustomerShipmentsFetcher? shipmentsFetcher;

  const ShippingHistoryScreen({
    super.key,
    this.shipmentsFetcher,
  });

  @override
  State<ShippingHistoryScreen> createState() => _ShippingHistoryScreenState();
}

class _ShippingHistoryScreenState extends State<ShippingHistoryScreen> {
  static const List<_HistoryFilterCategory> _categories = [
    _HistoryFilterCategory(
      key: 'all',
      label: 'Semua',
      backendStatus: null,
      activeColor: Color(0xFF111827),
    ),
    _HistoryFilterCategory(
      key: 'waiting',
      label: 'Menunggu',
      backendStatus: 'pending',
      activeColor: Color(0xFFEA580C),
    ),
    _HistoryFilterCategory(
      key: 'processing',
      label: 'Diproses',
      backendStatus: 'confirmed,assigned,picking_up',
      activeColor: Color(0xFF0095FC),
    ),
    _HistoryFilterCategory(
      key: 'shipping',
      label: 'Dalam Pengiriman',
      backendStatus: 'picked_up,delivering,in_transit',
      activeColor: Color(0xFF0095FC),
    ),
    _HistoryFilterCategory(
      key: 'completed',
      label: 'Selesai',
      backendStatus: 'delivered',
      activeColor: Color(0xFF16A34A),
    ),
    _HistoryFilterCategory(
      key: 'cancelled',
      label: 'Dibatalkan',
      backendStatus: 'cancelled',
      activeColor: Color(0xFFDC2626),
    ),
  ];

  final TextEditingController searchController = TextEditingController();
  int _selectedCategoryIndex = 0;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  int _currentPage = 1;
  bool _hasMore = false;
  List<ShipmentModel> _shipments = [];
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchData(reset: true);
  }

  Future<void> _fetchData({bool reset = true}) async {
    if (widget.shipmentsFetcher == null) {
      final isAuthed = await AuthGuard.guardScreen(context);
      if (!isAuthed) return;
    }

    final category = _categories[_selectedCategoryIndex];
    final nextPage = reset ? 1 : _currentPage + 1;

    if (mounted) {
      setState(() {
        if (reset) {
          _isLoading = true;
          _errorMessage = null;
        } else {
          _isLoadingMore = true;
        }
      });
    }

    try {
      final fetcher = widget.shipmentsFetcher ?? ShipmentService.getUserShipments;
      final result = await fetcher(
        status: category.backendStatus,
        search: searchController.text.trim().isNotEmpty
            ? searchController.text.trim()
            : null,
        page: nextPage,
        perPage: 15,
      );

      if (!mounted) return;

      if (result['success'] == true) {
        final fetched = List<ShipmentModel>.from(result['data'] as List? ?? const []);
        setState(() {
          if (reset) {
            _shipments = fetched;
          } else {
            final existingIds = _shipments.map((e) => e.id).toSet();
            for (final item in fetched) {
              if (item.id == 0 || existingIds.add(item.id)) {
                _shipments.add(item);
              }
            }
          }
          _currentPage = (result['current_page'] as num?)?.toInt() ?? nextPage;
          _hasMore = result['has_more'] == true;
          _isLoading = false;
          _isLoadingMore = false;
          _errorMessage = null;
        });
      } else {
        setState(() {
          if (reset) {
            _errorMessage =
                result['message']?.toString() ?? 'Gagal memuat riwayat pengiriman';
          }
          _isLoading = false;
          _isLoadingMore = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        if (reset) {
          _errorMessage = 'Terjadi kesalahan saat memuat data: $e';
        }
        _isLoading = false;
        _isLoadingMore = false;
      });
    }
  }

  void _onSelectCategory(int index) {
    if (_selectedCategoryIndex == index) return;
    setState(() {
      _selectedCategoryIndex = index;
    });
    _fetchData(reset: true);
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  List<ShipmentModel> get _visibleShipments {
    final query = searchController.text.trim().toLowerCase();
    if (query.isEmpty) return _shipments;
    return _shipments.where((s) {
      final resi = (s.trackingNumber ?? s.orderNumber).toLowerCase();
      final receiver = s.recipientName.toLowerCase();
      final pickup = s.pickupContactName.toLowerCase();
      return resi.contains(query) ||
          receiver.contains(query) ||
          pickup.contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFFEC5B13);
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final scaffoldBg =
        isDarkMode ? const Color(0xFF0F172A) : const Color(0xFFF9FAFB);
    final surfaceBg = isDarkMode ? const Color(0xFF1E293B) : Colors.white;
    final inkPrimary = isDarkMode ? Colors.white : const Color(0xFF111827);
    final inkSecondary =
        isDarkMode ? Colors.grey.shade400 : const Color(0xFF64748B);
    final borderColor = isDarkMode
        ? Colors.white.withValues(alpha: 0.08)
        : const Color(0xFFE2E8F0);

    return Scaffold(
      backgroundColor: scaffoldBg,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: surfaceBg,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: inkPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Riwayat Pengiriman',
          style: AppTypography.titleMedium.copyWith(
            color: inkPrimary,
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: borderColor),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => _fetchData(reset: true),
        color: primaryColor,
        child: Stack(
          children: [
            Column(
              children: [
                // Search Bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: TextField(
                    controller: searchController,
                    style: AppTypography.bodySmall.copyWith(
                      fontSize: 14,
                      color: inkPrimary,
                    ),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: surfaceBg,
                      hintText: 'Cari No. Resi, penerima, atau kontak pickup...',
                      hintStyle: AppTypography.bodySmall.copyWith(
                        color: isDarkMode
                            ? Colors.grey.shade500
                            : const Color(0xFF94A3B8),
                        fontSize: 13,
                      ),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: Color(0xFF94A3B8),
                        size: 20,
                      ),
                      suffixIcon: searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(
                                Icons.close_rounded,
                                color: Color(0xFF94A3B8),
                                size: 18,
                              ),
                              onPressed: () {
                                searchController.clear();
                                setState(() {});
                              },
                            )
                          : null,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: borderColor),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: borderColor),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: primaryColor,
                          width: 1.5,
                        ),
                      ),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),

                // Filter Status Chips
                SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _categories.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final cat = _categories[index];
                      final isSelected = _selectedCategoryIndex == index;
                      return GestureDetector(
                        key: Key('customer_history_filter_${cat.key}'),
                        onTap: () => _onSelectCategory(index),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected ? cat.activeColor : surfaceBg,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isSelected ? cat.activeColor : borderColor,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              cat.label,
                              style: AppTypography.caption.copyWith(
                                fontSize: 12,
                                fontWeight:
                                    isSelected ? FontWeight.w700 : FontWeight.w600,
                                color: isSelected ? Colors.white : inkSecondary,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),

                // Content
                Expanded(
                  child: _isLoading
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: primaryColor,
                          ),
                        )
                      : _errorMessage != null
                          ? _buildErrorView(primaryColor, inkSecondary)
                          : _buildShipmentList(
                              _visibleShipments,
                              primaryColor,
                              isDarkMode,
                            ),
                ),
              ],
            ),
            const BottomNavBar(activeIndex: 1),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorView(Color primaryColor, Color inkSecondary) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 48,
              color: Color(0xFFDC2626),
            ),
            const SizedBox(height: 14),
            Text(
              _errorMessage ?? 'Terjadi kesalahan',
              textAlign: TextAlign.center,
              style: AppTypography.bodySmall.copyWith(
                fontSize: 13.5,
                color: inkSecondary,
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: () => _fetchData(reset: true),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                elevation: 0,
                minimumSize: const Size(160, 48),
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                textStyle: AppTypography.titleSmall.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShipmentList(
    List<ShipmentModel> shipments,
    Color primaryColor,
    bool isDarkMode,
  ) {
    final inkSecondary =
        isDarkMode ? Colors.grey.shade400 : const Color(0xFF64748B);
    final currentCatLabel = _categories[_selectedCategoryIndex].label;

    if (shipments.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(height: MediaQuery.of(context).size.height * 0.16),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.history_rounded,
                    size: 64,
                    color: isDarkMode ? Colors.white12 : const Color(0xFFCBD5E1),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Belum ada riwayat ($currentCatLabel)',
                    textAlign: TextAlign.center,
                    style: AppTypography.titleSmall.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: isDarkMode
                          ? Colors.white70
                          : const Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Pengiriman Anda pada kategori ini akan tampil secara otomatis di sini.',
                    textAlign: TextAlign.center,
                    style: AppTypography.caption.copyWith(
                      fontSize: 12.5,
                      color: inkSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
      itemCount: shipments.length + (_hasMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == shipments.length) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Center(
              child: _isLoadingMore
                  ? const CircularProgressIndicator(color: Color(0xFFEC5B13))
                  : OutlinedButton(
                      onPressed: () => _fetchData(reset: false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: primaryColor,
                        side: const BorderSide(color: Color(0xFFEC5B13)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Muat Lebih Banyak'),
                    ),
            ),
          );
        }

        final item = shipments[index];
        final completedText = item.deliveredAt != null
            ? DateFormat('dd MMM, HH:mm').format(item.deliveredAt!)
            : null;
        String? reviewBadge;
        if (item.status.toLowerCase() == 'delivered') {
          if (item.hasReview && item.review?['rating'] != null) {
            reviewBadge = '★ ${item.review!['rating']}';
          } else if (item.canReview || item.courierId != null) {
            reviewBadge = 'Beri Ulasan';
          }
        }

        return ShippingCardWidget(
          orderId: item.trackingNumber ?? item.orderNumber,
          status: item.statusLabel,
          rawStatus: item.status,
          senderName: item.pickupContactName,
          ownerName: item.customerName,
          senderLoc: item.pickupAddress,
          receiverName: item.recipientName,
          receiverLoc: item.deliveryAddress,
          dateTime: DateFormat('dd MMM yyyy, HH:mm').format(item.createdAt),
          vehicleType: item.vehicleType,
          totalCost: item.totalPrice,
          courierName: item.courierName,
          completedAt: completedText,
          actionLabel: 'Detail',
          reviewBadgeText: reviewBadge,
          primaryColor: primaryColor,
          isDarkMode: isDarkMode,
          onTrackPressed: () {
            final resi = item.trackingNumber ?? item.orderNumber;
            if (resi.isNotEmpty) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => TrackingDetailScreen(
                    trackingNumber: resi,
                  ),
                ),
              ).then((_) => _fetchData(reset: true));
            }
          },
        );
      },
    );
  }
}
