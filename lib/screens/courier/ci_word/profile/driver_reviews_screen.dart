import 'package:city_courierapp/models/review/courier_review_model.dart';
import 'package:city_courierapp/services/review_service.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Halaman Rating & Ulasan pada akun Courier.
/// Menampilkan rating rata-rata aktual, total ulasan, distribusi bintang 1–5,
/// serta daftar komentar Customer yang aman.
class DriverReviewsScreen extends StatefulWidget {
  final ReviewService? reviewService;

  const DriverReviewsScreen({super.key, this.reviewService});

  @override
  State<DriverReviewsScreen> createState() => _DriverReviewsScreenState();
}

class _DriverReviewsScreenState extends State<DriverReviewsScreen> {
  static const Color _primaryColor = Color(0xFFFF5A00);
  static const Color _secondaryColor = Color(0xFF111827);
  static const Color _neutralBg = Color(0xFFF8FAFC);
  static const Color _starColor = Color(0xFFF59E0B);

  late final ReviewService _service =
      widget.reviewService ?? ReviewService.instance;

  CourierReviewSummaryModel? _summary;
  List<CourierReviewModel> _items = [];
  int? _starFilter;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

  Future<void> _load({bool reset = true}) async {
    final nextPage = reset ? 1 : ((_summary?.currentPage ?? 1) + 1);
    setState(() {
      if (reset) {
        _isLoading = true;
        _errorMessage = null;
      } else {
        _isLoadingMore = true;
      }
    });

    final res = await _service.getCourierReviews(
      page: nextPage,
      ratingFilter: _starFilter,
    );
    if (!mounted) return;

    if (res['success'] == true && res['data'] is CourierReviewSummaryModel) {
      final fetched = res['data'] as CourierReviewSummaryModel;
      setState(() {
        _summary = fetched;
        if (reset) {
          _items = List<CourierReviewModel>.from(fetched.items);
        } else {
          final seen = _items.map((e) => e.id).toSet();
          for (final r in fetched.items) {
            if (seen.add(r.id)) _items.add(r);
          }
        }
        _isLoading = false;
        _isLoadingMore = false;
        _errorMessage = null;
      });
    } else {
      setState(() {
        if (reset) {
          _errorMessage =
              res['message']?.toString() ?? 'Gagal memuat data ulasan.';
        }
        _isLoading = false;
        _isLoadingMore = false;
      });
    }
  }

  void _toggleStarFilter(int? star) {
    final next = _starFilter == star ? null : star;
    setState(() => _starFilter = next);
    _load(reset: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _neutralBg,
      appBar: AppBar(
        title: const Text(
          'Rating & Ulasan',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: _secondaryColor,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: _secondaryColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: Color(0xFFE2E8F0)),
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: _primaryColor),
            )
          : _errorMessage != null
              ? _buildErrorState()
              : RefreshIndicator(
                  color: _primaryColor,
                  onRefresh: () => _load(reset: true),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                    children: [
                      _buildRatingSummaryCard(_summary!),
                      const SizedBox(height: 14),
                      _buildStarFilterChips(),
                      const SizedBox(height: 14),
                      if (_items.isEmpty)
                        _buildEmptyReviews()
                      else ...[
                        ..._items.map(_buildReviewTile),
                        if (_summary?.hasMore == true)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Center(
                              child: _isLoadingMore
                                  ? const CircularProgressIndicator(
                                      color: _primaryColor,
                                    )
                                  : OutlinedButton(
                                      onPressed: () => _load(reset: false),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: _primaryColor,
                                        side: const BorderSide(
                                          color: _primaryColor,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                      ),
                                      child: const Text('Muat Lebih Banyak'),
                                    ),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
    );
  }

  Widget _buildRatingSummaryCard(CourierReviewSummaryModel s) {
    final hasReviews = s.ratingCount > 0 && s.ratingAvg != null;
    final avgText =
        hasReviews ? s.ratingAvg!.toStringAsFixed(1).replaceAll('.', ',') : '-';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Left: Average Score
          SizedBox(
            width: 112,
            child: Column(
              children: [
                Text(
                  hasReviews ? '$avgText / 5' : '-',
                  key: const Key('courier_avg_rating_text'),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: _secondaryColor,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (i) {
                    final avg = s.ratingAvg ?? 0;
                    IconData icon;
                    if (avg >= i + 1) {
                      icon = Icons.star_rounded;
                    } else if (avg >= i + 0.5) {
                      icon = Icons.star_half_rounded;
                    } else {
                      icon = Icons.star_border_rounded;
                    }
                    return Icon(
                      icon,
                      size: 16,
                      color: hasReviews ? _starColor : const Color(0xFFCBD5E1),
                    );
                  }),
                ),
                const SizedBox(height: 6),
                Text(
                  '${s.ratingCount} Ulasan',
                  key: const Key('courier_total_reviews_text'),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 1,
            height: 92,
            margin: const EdgeInsets.symmetric(horizontal: 14),
            color: const Color(0xFFE2E8F0),
          ),
          // Right: Distribution 5 -> 1
          Expanded(
            child: Column(
              children: [5, 4, 3, 2, 1].map((star) {
                final count = s.distribution[star] ?? 0;
                final ratio =
                    s.ratingCount > 0 ? (count / s.ratingCount) : 0.0;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2.5),
                  child: Row(
                    children: [
                      Text(
                        '$star',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: _secondaryColor,
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(
                        Icons.star_rounded,
                        size: 12,
                        color: _starColor,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: ratio,
                            minHeight: 7,
                            backgroundColor: const Color(0xFFF1F5F9),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              _starColor,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 24,
                        child: Text(
                          '$count',
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStarFilterChips() {
    final filters = <int?>[null, 5, 4, 3, 2, 1];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((star) {
          final active = _starFilter == star;
          final label = star == null ? 'Semua' : 'Bintang $star';
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => _toggleStarFilter(star),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: active ? _primaryColor : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: active ? _primaryColor : const Color(0xFFE2E8F0),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (star != null) ...[
                      Icon(
                        Icons.star_rounded,
                        size: 13,
                        color: active ? Colors.white : _starColor,
                      ),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: active ? Colors.white : const Color(0xFF475569),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildReviewTile(CourierReviewModel r) {
    final dateText = r.createdAt != null
        ? DateFormat('dd MMM yyyy, HH:mm').format(r.createdAt!)
        : '-';
    final orderRef = (r.trackingNumber ?? r.orderNumber ?? '').trim();

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  r.customerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: _secondaryColor,
                  ),
                ),
              ),
              Text(
                dateText,
                style: const TextStyle(
                  fontSize: 10.5,
                  color: Color(0xFF94A3B8),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              ...List.generate(
                5,
                (i) => Icon(
                  i < r.rating ? Icons.star_rounded : Icons.star_border_rounded,
                  size: 16,
                  color: i < r.rating ? _starColor : const Color(0xFFCBD5E1),
                ),
              ),
              const SizedBox(width: 8),
              if (orderRef.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    orderRef,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF475569),
                    ),
                  ),
                ),
            ],
          ),
          if (r.comment != null && r.comment!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              r.comment!.trim(),
              style: const TextStyle(
                fontSize: 12.5,
                color: Color(0xFF334155),
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyReviews() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.rate_review_outlined,
            size: 46,
            color: Color(0xFFCBD5E1),
          ),
          const SizedBox(height: 10),
          Text(
            _starFilter == null
                ? 'Belum ada ulasan dari pelanggan'
                : 'Belum ada ulasan dengan bintang $_starFilter',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: _secondaryColor,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Rating dan komentar pelanggan setelah pengiriman selesai akan tampil di sini.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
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
            const SizedBox(height: 12),
            Text(
              _errorMessage ?? 'Gagal memuat data ulasan',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => _load(reset: true),
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryColor,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }
}
