import 'package:city_courierapp/models/review/courier_review_model.dart';
import 'package:city_courierapp/services/review_service.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Kartu ulasan & rating kurir yang ditampilkan kepada Customer
/// hanya setelah pesanan berstatus selesai (delivered).
class CourierReviewSection extends StatefulWidget {
  final int shipmentId;
  final String courierName;
  final String? courierPhoto;
  final CourierReviewModel? initialReview;
  final ReviewService? reviewService;
  final ValueChanged<CourierReviewModel>? onReviewSubmitted;

  const CourierReviewSection({
    super.key,
    required this.shipmentId,
    required this.courierName,
    this.courierPhoto,
    this.initialReview,
    this.reviewService,
    this.onReviewSubmitted,
  });

  @override
  State<CourierReviewSection> createState() => _CourierReviewSectionState();
}

class _CourierReviewSectionState extends State<CourierReviewSection> {
  static const Color _primaryColor = Color(0xFFFF5A00);
  static const Color _secondaryColor = Color(0xFF111827);
  static const Color _starColor = Color(0xFFF59E0B);

  late final ReviewService _service =
      widget.reviewService ?? ReviewService.instance;
  final TextEditingController _commentController = TextEditingController();

  CourierReviewModel? _submittedReview;
  int _selectedRating = 0;
  bool _isSubmitting = false;
  String? _errorText;

  static const Map<int, String> _ratingLabels = {
    1: 'Sangat Kurang',
    2: 'Kurang Memuaskan',
    3: 'Cukup Baik',
    4: 'Baik',
    5: 'Sangat Memuaskan',
  };

  @override
  void initState() {
    super.initState();
    _submittedReview = widget.initialReview;
  }

  @override
  void didUpdateWidget(covariant CourierReviewSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialReview != null && _submittedReview == null) {
      _submittedReview = widget.initialReview;
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_selectedRating < 1 || _selectedRating > 5 || _isSubmitting) return;

    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });

    final result = await _service.submitShipmentReview(
      shipmentId: widget.shipmentId,
      rating: _selectedRating,
      comment: _commentController.text.trim(),
    );

    if (!mounted) return;

    if (result['success'] == true) {
      final created = result['review'] as CourierReviewModel? ??
          CourierReviewModel(
            id: 0,
            orderId: 0,
            shipmentId: widget.shipmentId,
            courierId: 0,
            rating: _selectedRating,
            comment: _commentController.text.trim().isNotEmpty
                ? _commentController.text.trim()
                : null,
            customerName: 'Anda',
            createdAt: DateTime.now(),
          );
      setState(() {
        _submittedReview = created;
        _isSubmitting = false;
      });
      widget.onReviewSubmitted?.call(created);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result['message']?.toString() ??
                'Terima kasih! Ulasan Anda berhasil disimpan.',
          ),
          backgroundColor: const Color(0xFF16A34A),
        ),
      );
    } else {
      setState(() {
        _isSubmitting = false;
        _errorText = result['message']?.toString() ?? 'Gagal mengirim ulasan.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('customer_courier_review_card'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: _submittedReview != null
          ? _buildSubmittedView(_submittedReview!)
          : _buildFormView(),
    );
  }

  Widget _buildCourierIdentityRow({Widget? trailing}) {
    final initial = widget.courierName.trim().isNotEmpty
        ? widget.courierName.trim().substring(0, 1).toUpperCase()
        : 'K';

    return Row(
      children: [
        CircleAvatar(
          radius: 20,
          backgroundColor: const Color(0xFFFFF7ED),
          backgroundImage: widget.courierPhoto != null &&
                  widget.courierPhoto!.trim().isNotEmpty
              ? NetworkImage(widget.courierPhoto!)
              : null,
          child: widget.courierPhoto == null ||
                  widget.courierPhoto!.trim().isEmpty
              ? Text(
                  initial,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: _primaryColor,
                  ),
                )
              : null,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.courierName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: _secondaryColor,
                ),
              ),
              const Text(
                'Courier City Courier',
                style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
              ),
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }

  Widget _buildFormView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Berikan Penilaian untuk Courier',
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w800,
            color: _secondaryColor,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Penilaian Anda membantu kami menjaga kualitas pelayanan pengiriman.',
          style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
        ),
        const SizedBox(height: 12),
        _buildCourierIdentityRow(),
        const SizedBox(height: 14),
        Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(5, (index) {
              final star = index + 1;
              final filled = star <= _selectedRating;
              return IconButton(
                key: Key('review_star_$star'),
                onPressed: _isSubmitting
                    ? null
                    : () => setState(() {
                          _selectedRating = star;
                          _errorText = null;
                        }),
                iconSize: 34,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                constraints: const BoxConstraints(),
                icon: Icon(
                  filled ? Icons.star_rounded : Icons.star_border_rounded,
                  color: filled ? _starColor : const Color(0xFFCBD5E1),
                ),
              );
            }),
          ),
        ),
        if (_selectedRating > 0) ...[
          const SizedBox(height: 4),
          Center(
            child: Text(
              _ratingLabels[_selectedRating] ?? '',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: _primaryColor,
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        TextField(
          key: const Key('review_comment_field'),
          controller: _commentController,
          enabled: !_isSubmitting,
          maxLines: 3,
          maxLength: 500,
          style: const TextStyle(fontSize: 13, color: _secondaryColor),
          decoration: InputDecoration(
            hintText: 'Tulis ulasan Anda tentang pelayanan kurir (opsional)...',
            hintStyle: const TextStyle(fontSize: 12.5, color: Color(0xFF94A3B8)),
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            contentPadding: const EdgeInsets.all(12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _primaryColor, width: 1.5),
            ),
          ),
        ),
        if (_errorText != null) ...[
          const SizedBox(height: 6),
          Text(
            _errorText!,
            style: const TextStyle(
              fontSize: 11.5,
              color: Color(0xFFDC2626),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          height: 44,
          child: ElevatedButton(
            key: const Key('btn_submit_review'),
            onPressed: (_selectedRating >= 1 && !_isSubmitting) ? _submit : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryColor,
              disabledBackgroundColor: const Color(0xFFE2E8F0),
              foregroundColor: Colors.white,
              disabledForegroundColor: const Color(0xFF94A3B8),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: _isSubmitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text(
                    'Kirim Ulasan',
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildSubmittedView(CourierReviewModel review) {
    final dateText = review.createdAt != null
        ? DateFormat('dd MMM yyyy, HH:mm').format(review.createdAt!)
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildCourierIdentityRow(
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFDCFCE7),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_circle_rounded,
                    size: 13, color: Color(0xFF15803D)),
                SizedBox(width: 4),
                Text(
                  'Ulasan Terkirim',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF15803D),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            ...List.generate(5, (i) {
              return Icon(
                i < review.rating ? Icons.star_rounded : Icons.star_border_rounded,
                size: 20,
                color: i < review.rating ? _starColor : const Color(0xFFCBD5E1),
              );
            }),
            const SizedBox(width: 8),
            Text(
              '${review.rating} / 5',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: _secondaryColor,
              ),
            ),
            const Spacer(),
            if (dateText != null)
              Text(
                dateText,
                style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B)),
              ),
          ],
        ),
        if (review.comment != null && review.comment!.trim().isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Text(
              review.comment!.trim(),
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF334155),
                height: 1.4,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
