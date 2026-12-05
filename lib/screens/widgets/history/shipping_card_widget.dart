import 'package:city_courierapp/core/config/app_typography.dart';
import 'package:city_courierapp/core/utils/currency_format.dart';
import 'package:flutter/material.dart';

class ShippingCardWidget extends StatelessWidget {
  final String orderId;
  final String status;
  final String? rawStatus;
  final String senderName;
  final String? ownerName;
  final String senderLoc;
  final String receiverName;
  final String receiverLoc;
  final String dateTime;
  final String? vehicleType;
  final double? totalCost;
  final String? courierName;
  final String? completedAt;
  final String actionLabel;
  final String? reviewBadgeText;
  final VoidCallback? onReviewPressed;
  final Color primaryColor;
  final bool isDarkMode;
  final VoidCallback onTrackPressed;

  static const Set<String> _trailingAdminNoise = {
    'indonesia',
    'id',
    'aceh',
    'sumatera utara',
    'sumatera barat',
    'riau',
    'kepulauan riau',
    'jambi',
    'sumatera selatan',
    'kepulauan bangka belitung',
    'bengkulu',
    'lampung',
    'dki jakarta',
    'jakarta',
    'jawa barat',
    'banten',
    'jawa tengah',
    'di yogyakarta',
    'yogyakarta',
    'jawa timur',
    'bali',
    'nusa tenggara barat',
    'nusa tenggara timur',
    'kalimantan barat',
    'kalimantan tengah',
    'kalimantan selatan',
    'kalimantan timur',
    'kalimantan utara',
    'sulawesi utara',
    'gorontalo',
    'sulawesi tengah',
    'sulawesi barat',
    'sulawesi selatan',
    'sulawesi tenggara',
    'maluku',
    'maluku utara',
    'papua',
    'papua barat',
    'papua selatan',
    'papua tengah',
    'papua pegunungan',
    'papua barat daya',
  };

  const ShippingCardWidget({
    super.key,
    required this.orderId,
    required this.status,
    this.rawStatus,
    required this.senderName,
    this.ownerName,
    required this.senderLoc,
    required this.receiverName,
    required this.receiverLoc,
    required this.dateTime,
    this.vehicleType,
    this.totalCost,
    this.courierName,
    this.completedAt,
    this.actionLabel = 'Lacak',
    this.reviewBadgeText,
    this.onReviewPressed,
    required this.primaryColor,
    required this.isDarkMode,
    required this.onTrackPressed,
  });

  /// Meringkas alamat panjang (mis. hasil geocoding) menjadi ringkasan singkat
  /// seperti "Tempat/Jalan Utama, Kota" agar kartu riwayat tetap ringkas.
  static String compactLocation(String rawAddress) {
    final trimmed = rawAddress.trim();
    if (trimmed.isEmpty) return '';

    final parts = trimmed
        .split(',')
        .map((part) => part.replaceAll(RegExp(r'\s*\b\d{5}\b$'), '').trim())
        .where((part) => part.isNotEmpty)
        .toList();

    if (parts.isEmpty) return trimmed;

    while (parts.length > 1) {
      final tail = parts.last.toLowerCase();
      if (_trailingAdminNoise.contains(tail) ||
          RegExp(r'^\d{5}$').hasMatch(tail)) {
        parts.removeLast();
      } else {
        break;
      }
    }

    if (parts.length <= 2) {
      return parts.join(', ');
    }

    final first = parts.first;
    final last = parts.last;
    if (first.toLowerCase() == last.toLowerCase()) {
      return first;
    }
    return '$first, $last';
  }

  /// Menggabungkan nama pihak terkait dan ringkasan lokasi dalam satu baris padat.
  static String formatParticipantSummary(String name, String rawAddress) {
    final cleanName = name.trim();
    final shortLoc = compactLocation(rawAddress);
    if (cleanName.isNotEmpty && shortLoc.isNotEmpty) {
      return '$cleanName • $shortLoc';
    }
    if (cleanName.isNotEmpty) return cleanName;
    if (shortLoc.isNotEmpty) return shortLoc;
    return '-';
  }

  bool get _hasMetaSection =>
      (vehicleType != null && vehicleType!.trim().isNotEmpty) ||
      (courierName != null && courierName!.trim().isNotEmpty) ||
      (completedAt != null && completedAt!.trim().isNotEmpty) ||
      (ownerName != null &&
          ownerName!.trim().isNotEmpty &&
          ownerName!.trim().toLowerCase() != senderName.trim().toLowerCase());

  @override
  Widget build(BuildContext context) {
    final Color inkPrimary =
        isDarkMode ? Colors.white : const Color(0xFF111827);
    final Color labelColor =
        isDarkMode ? Colors.grey.shade400 : const Color(0xFF64748B);
    final Color borderColor = isDarkMode
        ? Colors.white.withValues(alpha: 0.08)
        : const Color(0xFFE2E8F0);
    final Color dividerColor = isDarkMode
        ? Colors.white.withValues(alpha: 0.06)
        : const Color(0xFFF1F5F9);
    final Color cardBg =
        isDarkMode ? const Color(0xFF1E293B) : Colors.white;
    final String senderSummary =
        formatParticipantSummary(senderName, senderLoc);
    final String receiverSummary =
        formatParticipantSummary(receiverName, receiverLoc);
    final bool hasDistinctOwner = ownerName != null &&
        ownerName!.trim().isNotEmpty &&
        ownerName!.trim().toLowerCase() != senderName.trim().toLowerCase();

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
        boxShadow: [
          if (!isDarkMode)
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 1. Header: No. Resi & Status Badge
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'No. Resi',
                        style: AppTypography.caption.copyWith(
                          color: labelColor,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        orderId,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.titleSmall.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: 13.5,
                          color: inkPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _buildStatusBadge(),
              ],
            ),
          ),
          Divider(height: 1, color: dividerColor),

          // 2. Rute Pickup & Tujuan
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            child: Column(
              children: [
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        width: 16,
                        child: Column(
                          children: [
                            const SizedBox(height: 2),
                            Icon(
                              Icons.radio_button_checked,
                              color: primaryColor,
                              size: 13,
                            ),
                            const SizedBox(height: 2),
                            Expanded(
                              child: Container(
                                width: 1,
                                color: borderColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _buildLocationInfo(
                            hasDistinctOwner ? 'Kontak Penjemputan' : 'Pengirim',
                            senderSummary,
                            inkPrimary,
                            labelColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 16,
                      child: Column(
                        children: [
                          Container(
                            width: 1,
                            height: 2,
                            color: borderColor,
                          ),
                          const Icon(
                            Icons.location_on,
                            color: Color(0xFF0095FC),
                            size: 15,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildLocationInfo(
                        'Penerima',
                        receiverSummary,
                        inkPrimary,
                        labelColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // 3. Meta Info (Kendaraan, Kurir, Pemilik Pesanan, Waktu Selesai)
          if (_hasMetaSection)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (vehicleType != null && vehicleType!.trim().isNotEmpty)
                      _metaChip(
                        icon: vehicleType!.toLowerCase().contains('mobil')
                            ? Icons.directions_car_outlined
                            : Icons.two_wheeler_outlined,
                        label: vehicleType!.toLowerCase().contains('mobil')
                            ? 'Mobil'
                            : 'Motor',
                        isDarkMode: isDarkMode,
                      ),
                    if (courierName != null && courierName!.trim().isNotEmpty)
                      _metaChip(
                        icon: Icons.delivery_dining_outlined,
                        label: courierName!.trim(),
                        isDarkMode: isDarkMode,
                      ),
                    if (hasDistinctOwner)
                      _metaChip(
                        icon: Icons.person_outline_rounded,
                        label: 'Pengirim: ${ownerName!.trim()}',
                        isDarkMode: isDarkMode,
                      ),
                    if (completedAt != null && completedAt!.trim().isNotEmpty)
                      _metaChip(
                        icon: Icons.check_circle_outline_rounded,
                        label: 'Selesai ${completedAt!.trim()}',
                        isDarkMode: isDarkMode,
                        tintColor: const Color(0xFF15803D),
                      ),
                  ],
                ),
              ),
            ),

          if (totalCost != null) Divider(height: 1, color: dividerColor),

          // 4. Footer: Tanggal, Biaya, dan Tombol Detail / Ulasan
          Padding(
            padding: EdgeInsets.fromLTRB(
              14,
              totalCost != null ? 10 : 0,
              14,
              12,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (totalCost != null) ...[
                        Text(
                          formatRupiah(totalCost!.round()),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.titleSmall.copyWith(
                            color: inkPrimary,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                      ],
                      Row(
                        children: [
                          Icon(
                            Icons.calendar_today_outlined,
                            color: labelColor,
                            size: 12.5,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              dateTime,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.caption.copyWith(
                                color: labelColor,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (reviewBadgeText != null && reviewBadgeText!.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: onReviewPressed ?? onTrackPressed,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFD97706),
                      side: const BorderSide(color: Color(0xFFFCD34D)),
                      backgroundColor: isDarkMode
                          ? const Color(0xFFF59E0B).withValues(alpha: 0.14)
                          : const Color(0xFFFFFBEB),
                      minimumSize: const Size(0, 34),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      reviewBadgeText!,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: onTrackPressed,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: const Size(0, 34),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    textStyle: AppTypography.titleSmall.copyWith(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(actionLabel),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _metaChip({
    required IconData icon,
    required String label,
    required bool isDarkMode,
    Color? tintColor,
  }) {
    final fg = tintColor ??
        (isDarkMode ? Colors.grey.shade300 : const Color(0xFF475569));
    final bg = tintColor != null
        ? tintColor.withValues(alpha: isDarkMode ? 0.16 : 0.08)
        : (isDarkMode
            ? Colors.white.withValues(alpha: 0.06)
            : const Color(0xFFF8FAFC));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: tintColor != null
              ? tintColor.withValues(alpha: 0.25)
              : (isDarkMode
                  ? Colors.white.withValues(alpha: 0.08)
                  : const Color(0xFFE2E8F0)),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: fg),
          const SizedBox(width: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }

  /// Warna status konsisten:
  /// Menunggu = Oranye, Diproses / Dalam Pengiriman = Biru, Selesai = Hijau, Dibatalkan = Merah.
  Widget _buildStatusBadge() {
    final code = (rawStatus ?? '').toLowerCase().trim();
    final labelLower = status.toLowerCase();

    Color bgColor;
    Color textColor;

    if (code == 'delivered' ||
        labelLower.contains('selesai') ||
        labelLower.contains('terkirim')) {
      bgColor = isDarkMode
          ? const Color(0xFF16A34A).withValues(alpha: 0.18)
          : const Color(0xFFDCFCE7);
      textColor =
          isDarkMode ? const Color(0xFF86EFAC) : const Color(0xFF15803D);
    } else if (code == 'cancelled' || labelLower.contains('batal')) {
      bgColor = isDarkMode
          ? const Color(0xFFDC2626).withValues(alpha: 0.18)
          : const Color(0xFFFEE2E2);
      textColor =
          isDarkMode ? const Color(0xFFFCA5A5) : const Color(0xFFDC2626);
    } else if (code == 'pending' || labelLower.contains('menunggu')) {
      bgColor = isDarkMode
          ? const Color(0xFFFF5A00).withValues(alpha: 0.18)
          : const Color(0xFFFFF7ED);
      textColor =
          isDarkMode ? const Color(0xFFFDBA74) : const Color(0xFFEA580C);
    } else if (code == 'confirmed' ||
        code == 'assigned' ||
        code == 'picking_up' ||
        code == 'picked_up' ||
        code == 'delivering' ||
        code == 'in_transit' ||
        labelLower.contains('proses') ||
        labelLower.contains('perjalanan') ||
        labelLower.contains('pickup') ||
        labelLower.contains('ditugaskan') ||
        labelLower.contains('dikonfirmasi') ||
        labelLower.contains('diambil')) {
      bgColor = isDarkMode
          ? const Color(0xFF0095FC).withValues(alpha: 0.18)
          : const Color(0xFFE0F2FE);
      textColor =
          isDarkMode ? const Color(0xFF7DD3FC) : const Color(0xFF0284C7);
    } else {
      bgColor = isDarkMode
          ? Colors.white.withValues(alpha: 0.08)
          : const Color(0xFFF1F5F9);
      textColor =
          isDarkMode ? Colors.grey.shade300 : const Color(0xFF64748B);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.caption.copyWith(
          color: textColor,
          fontSize: 10.5,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildLocationInfo(
    String label,
    String value,
    Color inkPrimary,
    Color labelColor,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.caption.copyWith(
            color: labelColor,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          softWrap: false,
          style: AppTypography.bodySmall.copyWith(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: inkPrimary,
          ),
        ),
      ],
    );
  }
}
