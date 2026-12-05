import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:city_courierapp/models/shipping/tracking_model.dart';

/// Peran tampilan timeline agar label dan narasi tahapan sesuai konteks pengguna.
enum ShipmentTimelineAudience {
  customer,
  courier,
}

/// Status visual semantik untuk setiap node pada timeline pengiriman.
enum TimelineNodeState {
  completed, // Hijau #16A34A — Tahapan berhasil diselesaikan
  active, // Oranye #FF5A00 — Tahapan sedang berlangsung
  upcoming, // Biru #0095FC — Tahapan berikutnya yang belum dimulai
  cancelled, // Merah #DC2626 — Pesanan dibatalkan atau tahapan gagal
}

/// Model siap-render untuk satu tahapan pada [ShipmentTimelineWidget].
class ShipmentTimelineEntry {
  final String status;
  final String title;
  final String description;
  final DateTime? timestamp;
  final TimelineNodeState state;
  final String? location;
  final String? photoUrl;
  final String? photoType;
  final DateTime? photoTakenAt;
  final TrackingTimelineItem? sourceItem;

  const ShipmentTimelineEntry({
    required this.status,
    required this.title,
    required this.description,
    required this.state,
    this.timestamp,
    this.location,
    this.photoUrl,
    this.photoType,
    this.photoTakenAt,
    this.sourceItem,
  });

  bool get isUpcoming => state == TimelineNodeState.upcoming;
}

/// Palet warna resmi timeline City Courier (konsisten Customer & Courier).
class ShipmentTimelineColors {
  static const Color completed = Color(0xFF16A34A); // Hijau
  static const Color completedBg = Color(0xFFECFDF5);
  static const Color completedBorder = Color(0xFFBBF7D0);

  static const Color active = Color(0xFFFF5A00); // Oranye Primary
  static const Color activeBg = Color(0xFFFFF7ED);
  static const Color activeBorder = Color(0xFFFED7AA);
  static const Color activeHalo = Color(0xFFFFEDD5);

  static const Color upcoming = Color(0xFF0095FC); // Biru Tertiary
  static const Color upcomingLine = Color(0xFF93C5FD);
  static const Color upcomingBg = Color(0xFFEFF6FF);
  static const Color upcomingBorder = Color(0xFFBFDBFE);

  static const Color cancelled = Color(0xFFDC2626); // Merah Error
  static const Color cancelledBg = Color(0xFFFEF2F2);
  static const Color cancelledBorder = Color(0xFFFECACA);
  static const Color cancelledLine = Color(0xFFFCA5A5);

  static const Color textPrimary = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF64748B);
  static const Color surfaceBg = Color(0xFFF8FAFC);
}

/// Komponen timeline pengiriman modern yang konsisten untuk Customer & Courier.
///
/// Menjamin:
/// - Tidak ada indikator abu-abu untuk tahapan yang sudah selesai.
/// - Hijau (#16A34A) + centang putih untuk tahapan selesai & garis yang telah dilewati.
/// - Oranye (#FF5A00) menonjol untuk tahapan yang sedang berlangsung.
/// - Biru (#0095FC) ringan (tanpa centang & tanpa waktu palsu) untuk tahapan berikutnya.
/// - Merah (#DC2626) + ikon peringatan untuk pembatalan/kegagalan (tanpa tahapan lanjutan).
/// - Deduplikasi defensif agar status berulang seperti "Segera Tiba" tidak muncul ganda.
class ShipmentTimelineWidget extends StatelessWidget {
  final List<TrackingTimelineItem> items;
  final String currentStatus;
  final ShipmentTimelineAudience audience;
  final String? cancellationReason;
  final bool showUpcomingSteps;
  final Widget? Function(ShipmentTimelineEntry entry)? mediaBuilder;
  final String emptyMessage;

  const ShipmentTimelineWidget({
    super.key,
    required this.items,
    required this.currentStatus,
    this.audience = ShipmentTimelineAudience.customer,
    this.cancellationReason,
    this.showUpcomingSteps = true,
    this.mediaBuilder,
    this.emptyMessage =
        'Belum ada riwayat aktivitas pelacakan tercatat dari server.',
  });

  /// Urutan tahapan standar backend City Courier (pickup flow).
  static const List<String> _standardStages = <String>[
    'pending',
    'confirmed',
    'assigned',
    'picking_up',
    'picked_up',
    'delivering',
    'delivered',
  ];

  static String defaultTitleForStatus(
    String rawStatus,
    ShipmentTimelineAudience audience,
  ) {
    final norm = TrackingTimelineItem.normalizeStatus(rawStatus);
    if (audience == ShipmentTimelineAudience.courier) {
      switch (norm) {
        case 'pending':
          return 'Pesanan Dibuat';
        case 'confirmed':
          return 'Pesanan Dikonfirmasi';
        case 'assigned':
          return 'Pesanan Diterima';
        case 'picking_up':
          return 'Menuju Lokasi Pickup';
        case 'picked_up':
          return 'Paket Berhasil Dijemput';
        case 'delivering':
          return 'Dalam Perjalanan ke Penerima';
        case 'delivered':
          return 'Pengiriman Selesai';
        case 'cancelled':
          return 'Pesanan Dibatalkan';
        default:
          return rawStatus;
      }
    }

    switch (norm) {
      case 'pending':
        return 'Pesanan Dibuat';
      case 'confirmed':
        return 'Pesanan Dikonfirmasi';
      case 'assigned':
        return 'Kurir Ditugaskan';
      case 'picking_up':
        return 'Kurir Menuju Lokasi Pickup';
      case 'picked_up':
        return 'Paket Telah Dijemput';
      case 'delivering':
        return 'Paket Dalam Perjalanan';
      case 'delivered':
        return 'Paket Telah Diterima';
      case 'cancelled':
        return 'Pesanan Dibatalkan';
      default:
        return rawStatus;
    }
  }

  static String _upcomingDescriptionForStatus(
    String normStatus,
    ShipmentTimelineAudience audience,
  ) {
    if (audience == ShipmentTimelineAudience.courier) {
      switch (normStatus) {
        case 'assigned':
          return 'Menunggu kurir menerima penugasan pesanan.';
        case 'picking_up':
          return 'Kurir akan menuju lokasi penjemputan paket.';
        case 'picked_up':
          return 'Paket akan dikonfirmasi setelah berhasil dijemput.';
        case 'delivering':
          return 'Kurir akan mengantarkan paket menuju alamat penerima.';
        case 'delivered':
          return 'Pengiriman selesai setelah paket diserahkan ke penerima.';
        default:
          return 'Tahapan berikutnya akan diperbarui secara otomatis.';
      }
    }

    switch (normStatus) {
      case 'confirmed':
        return 'Menunggu konfirmasi pesanan oleh sistem.';
      case 'assigned':
        return 'Sistem akan menugaskan kurir terdekat untuk menjemput paket.';
      case 'picking_up':
        return 'Kurir akan berangkat menuju lokasi penjemputan.';
      case 'picked_up':
        return 'Paket akan dijemput dan didokumentasikan oleh kurir.';
      case 'delivering':
        return 'Paket akan diantar langsung menuju alamat tujuan.';
      case 'delivered':
        return 'Paket akan diserahkan kepada penerima di lokasi tujuan.';
      default:
        return 'Tahapan berikutnya belum dimulai.';
    }
  }

  static TimelineNodeState? _parseBackendState(String? rawState) {
    switch (rawState?.trim().toLowerCase()) {
      case 'completed':
      case 'done':
      case 'success':
        return TimelineNodeState.completed;
      case 'active':
      case 'in_progress':
      case 'current':
        return TimelineNodeState.active;
      case 'upcoming':
      case 'pending_step':
        return TimelineNodeState.upcoming;
      case 'cancelled':
      case 'failed':
      case 'error':
        return TimelineNodeState.cancelled;
      default:
        return null;
    }
  }

  /// Membangun daftar entry siap tampil dari data aktual backend + tahapan upcoming.
  static List<ShipmentTimelineEntry> buildEntries({
    required List<TrackingTimelineItem> items,
    required String currentStatus,
    required ShipmentTimelineAudience audience,
    String? cancellationReason,
    bool showUpcomingSteps = true,
  }) {
    final deduped = TrackingTimelineItem.deduplicate(items);
    if (deduped.isEmpty) return const [];

    final normCurrent = TrackingTimelineItem.normalizeStatus(currentStatus);
    final isDelivered = normCurrent == 'delivered';
    final isCancelled = normCurrent == 'cancelled' || normCurrent == 'failed';

    // Cari indeks event aktif saat pesanan belum terminal
    int activeIndex = -1;
    if (!isDelivered && !isCancelled) {
      for (int i = deduped.length - 1; i >= 0; i--) {
        if (TrackingTimelineItem.normalizeStatus(deduped[i].status) ==
            normCurrent) {
          activeIndex = i;
          break;
        }
      }
      if (activeIndex == -1) {
        activeIndex = deduped.length - 1;
      }
    }

    final entries = <ShipmentTimelineEntry>[];
    final seenStatuses = <String>{};

    for (int i = 0; i < deduped.length; i++) {
      final item = deduped[i];
      final normStatus = TrackingTimelineItem.normalizeStatus(item.status);
      seenStatuses.add(normStatus);

      TimelineNodeState resolvedState;
      final backendState = _parseBackendState(item.timelineState);
      if (normStatus == 'cancelled' || normStatus == 'failed') {
        resolvedState = TimelineNodeState.cancelled;
      } else if (isDelivered) {
        resolvedState = TimelineNodeState.completed;
      } else if (isCancelled) {
        resolvedState = TimelineNodeState.completed;
      } else if (backendState != null) {
        resolvedState = backendState;
      } else if (i == activeIndex) {
        resolvedState = TimelineNodeState.active;
      } else {
        resolvedState = TimelineNodeState.completed;
      }

      // Gunakan label yang bersih & konsisten (hindari "Segera Tiba" yang ambigu)
      final rawLabel = item.label?.trim() ?? '';
      final isAmbiguousLegacyLabel =
          normStatus == 'delivering' &&
          rawLabel.toLowerCase() == 'segera tiba';
      final title = (rawLabel.isNotEmpty && !isAmbiguousLegacyLabel)
          ? rawLabel
          : defaultTitleForStatus(normStatus, audience);

      var description = (item.description ?? '').trim();
      if (description.isEmpty) {
        if (normStatus == 'cancelled' &&
            cancellationReason != null &&
            cancellationReason.trim().isNotEmpty) {
          description = 'Alasan: ${cancellationReason.trim()}';
        } else {
          description = 'Pembaruan status pengiriman.';
        }
      } else if (normStatus == 'cancelled' &&
          cancellationReason != null &&
          cancellationReason.trim().isNotEmpty &&
          !description.toLowerCase().contains(
            cancellationReason.trim().toLowerCase(),
          )) {
        description = '$description Alasan: ${cancellationReason.trim()}';
      }

      entries.add(
        ShipmentTimelineEntry(
          status: normStatus,
          title: title,
          description: description,
          timestamp: item.createdAt,
          state: resolvedState,
          location: item.location,
          photoUrl: item.photoUrl,
          photoType: item.photoType,
          photoTakenAt: item.photoTakenAt,
          sourceItem: item,
        ),
      );
    }

    // Jika status sudah dibatalkan tetapi belum ada log cancelled eksplisit
    if (isCancelled && !seenStatuses.contains('cancelled')) {
      entries.add(
        ShipmentTimelineEntry(
          status: 'cancelled',
          title: defaultTitleForStatus('cancelled', audience),
          description: (cancellationReason != null &&
                  cancellationReason.trim().isNotEmpty)
              ? 'Alasan: ${cancellationReason.trim()}'
              : 'Pengiriman dibatalkan dan tidak dilanjutkan.',
          state: TimelineNodeState.cancelled,
        ),
      );
    }

    // Tambahkan tahapan berikutnya (biru / upcoming) HANYA jika pesanan masih berjalan
    // dan belum dibatalkan atau selesai. Tidak pernah memberi waktu palsu!
    if (showUpcomingSteps && !isDelivered && !isCancelled) {
      final currentStageIdx = _standardStages.indexOf(normCurrent);
      if (currentStageIdx >= 0 && currentStageIdx < _standardStages.length - 1) {
        final upcomingStages = _standardStages.sublist(currentStageIdx + 1);
        for (final stage in upcomingStages) {
          if (seenStatuses.contains(stage)) continue;
          // Untuk kurir, skip tahapan sistem awal bila entah mengapa muncul
          if (audience == ShipmentTimelineAudience.courier &&
              (stage == 'pending' || stage == 'confirmed')) {
            continue;
          }
          entries.add(
            ShipmentTimelineEntry(
              status: stage,
              title: defaultTitleForStatus(stage, audience),
              description: _upcomingDescriptionForStatus(stage, audience),
              timestamp: null,
              state: TimelineNodeState.upcoming,
            ),
          );
        }
      }
    }

    return entries;
  }

  @override
  Widget build(BuildContext context) {
    final entries = buildEntries(
      items: items,
      currentStatus: currentStatus,
      audience: audience,
      cancellationReason: cancellationReason,
      showUpcomingSteps: showUpcomingSteps,
    );

    if (entries.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: ShipmentTimelineColors.surfaceBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.timeline_rounded,
              size: 18,
              color: ShipmentTimelineColors.upcoming,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                emptyMessage,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: ShipmentTimelineColors.textMuted,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List.generate(entries.length, (idx) {
        final entry = entries[idx];
        final nextEntry = idx < entries.length - 1 ? entries[idx + 1] : null;
        final media = (!entry.isUpcoming && mediaBuilder != null)
            ? mediaBuilder!(entry)
            : null;
        return _TimelineRow(
          entry: entry,
          nextEntry: nextEntry,
          isLast: idx == entries.length - 1,
          media: media,
        );
      }),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  final ShipmentTimelineEntry entry;
  final ShipmentTimelineEntry? nextEntry;
  final bool isLast;
  final Widget? media;

  const _TimelineRow({
    required this.entry,
    required this.nextEntry,
    required this.isLast,
    this.media,
  });

  String get _badgeText {
    switch (entry.state) {
      case TimelineNodeState.completed:
        return 'Selesai';
      case TimelineNodeState.active:
        return 'Sedang Berlangsung';
      case TimelineNodeState.upcoming:
        return 'Berikutnya';
      case TimelineNodeState.cancelled:
        return 'Dibatalkan';
    }
  }

  Color get _badgeBg {
    switch (entry.state) {
      case TimelineNodeState.completed:
        return ShipmentTimelineColors.completedBg;
      case TimelineNodeState.active:
        return ShipmentTimelineColors.activeBg;
      case TimelineNodeState.upcoming:
        return ShipmentTimelineColors.upcomingBg;
      case TimelineNodeState.cancelled:
        return ShipmentTimelineColors.cancelledBg;
    }
  }

  Color get _badgeBorder {
    switch (entry.state) {
      case TimelineNodeState.completed:
        return ShipmentTimelineColors.completedBorder;
      case TimelineNodeState.active:
        return ShipmentTimelineColors.activeBorder;
      case TimelineNodeState.upcoming:
        return ShipmentTimelineColors.upcomingBorder;
      case TimelineNodeState.cancelled:
        return ShipmentTimelineColors.cancelledBorder;
    }
  }

  Color get _badgeTextColor {
    switch (entry.state) {
      case TimelineNodeState.completed:
        return ShipmentTimelineColors.completed;
      case TimelineNodeState.active:
        return ShipmentTimelineColors.active;
      case TimelineNodeState.upcoming:
        return ShipmentTimelineColors.upcoming;
      case TimelineNodeState.cancelled:
        return ShipmentTimelineColors.cancelled;
    }
  }

  Widget _buildIndicator() {
    switch (entry.state) {
      case TimelineNodeState.completed:
        return Container(
          key: Key('timeline_indicator_${entry.status}_completed'),
          width: 24,
          height: 24,
          decoration: const BoxDecoration(
            color: ShipmentTimelineColors.completed,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.check_rounded,
            size: 14,
            color: Colors.white,
          ),
        );
      case TimelineNodeState.active:
        return Container(
          key: Key('timeline_indicator_${entry.status}_active'),
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: ShipmentTimelineColors.active,
            shape: BoxShape.circle,
            border: Border.all(
              color: ShipmentTimelineColors.activeHalo,
              width: 3.5,
            ),
            boxShadow: [
              BoxShadow(
                color: ShipmentTimelineColors.active.withValues(alpha: 0.28),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: const Icon(
            Icons.local_shipping_rounded,
            size: 13,
            color: Colors.white,
          ),
        );
      case TimelineNodeState.upcoming:
        return Container(
          key: Key('timeline_indicator_${entry.status}_upcoming'),
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: ShipmentTimelineColors.upcomingBg,
            shape: BoxShape.circle,
            border: Border.all(
              color: ShipmentTimelineColors.upcoming,
              width: 2,
            ),
          ),
          child: Center(
            child: Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                color: ShipmentTimelineColors.upcoming,
                shape: BoxShape.circle,
              ),
            ),
          ),
        );
      case TimelineNodeState.cancelled:
        return Container(
          key: Key('timeline_indicator_${entry.status}_cancelled'),
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: ShipmentTimelineColors.cancelled,
            shape: BoxShape.circle,
            border: Border.all(
              color: ShipmentTimelineColors.cancelledBorder,
              width: 3,
            ),
          ),
          child: const Icon(
            Icons.priority_high_rounded,
            size: 14,
            color: Colors.white,
          ),
        );
    }
  }

  Widget _buildConnectorLine() {
    final nextState = nextEntry?.state;

    // Garis antar tahapan selesai -> Hijau solid
    if (entry.state == TimelineNodeState.completed &&
        nextState == TimelineNodeState.completed) {
      return Container(
        key: Key('timeline_line_${entry.status}_completed'),
        width: 2.5,
        color: ShipmentTimelineColors.completed,
      );
    }

    // Garis dari selesai menuju aktif -> Gradasi Hijau ke Oranye
    if (entry.state == TimelineNodeState.completed &&
        nextState == TimelineNodeState.active) {
      return Container(
        key: Key('timeline_line_${entry.status}_to_active'),
        width: 2.5,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              ShipmentTimelineColors.completed,
              ShipmentTimelineColors.active,
            ],
          ),
        ),
      );
    }

    // Garis menuju dibatalkan -> Gradasi ke Merah
    if (nextState == TimelineNodeState.cancelled ||
        entry.state == TimelineNodeState.cancelled) {
      return Container(
        key: Key('timeline_line_${entry.status}_cancelled'),
        width: 2.5,
        color: ShipmentTimelineColors.cancelledLine,
      );
    }

    // Garis dari aktif menuju tahapan berikutnya -> Gradasi Oranye ke Biru Muda
    if (entry.state == TimelineNodeState.active &&
        nextState == TimelineNodeState.upcoming) {
      return Container(
        key: Key('timeline_line_${entry.status}_to_upcoming'),
        width: 2.5,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              ShipmentTimelineColors.active,
              ShipmentTimelineColors.upcomingLine,
            ],
          ),
        ),
      );
    }

    // Garis menuju tahapan berikutnya (belum dimulai) -> Biru muda
    return Container(
      key: Key('timeline_line_${entry.status}_upcoming'),
      width: 2,
      color: ShipmentTimelineColors.upcomingLine,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isUpcoming = entry.state == TimelineNodeState.upcoming;
    final isActive = entry.state == TimelineNodeState.active;
    final isCancelled = entry.state == TimelineNodeState.cancelled;
    final formattedTime = entry.timestamp != null
        ? DateFormat('d MMM yyyy, HH:mm').format(entry.timestamp!)
        : null;

    return IntrinsicHeight(
      key: Key('timeline_node_${entry.status}'),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Kolom kiri: indikator titik + garis vertikal sejajar
          SizedBox(
            width: 30,
            child: Column(
              children: [
                SizedBox(
                  height: 28,
                  child: Center(child: _buildIndicator()),
                ),
                if (!isLast) Expanded(child: Center(child: _buildConnectorLine())),
              ],
            ),
          ),
          const SizedBox(width: 10),
          // Kolom kanan: konten tahapan
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 2 : 16),
              child: Container(
                padding: isActive || isCancelled
                    ? const EdgeInsets.all(10)
                    : const EdgeInsets.only(top: 2),
                decoration: isActive
                    ? BoxDecoration(
                        color: ShipmentTimelineColors.activeBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: ShipmentTimelineColors.activeBorder,
                        ),
                      )
                    : isCancelled
                    ? BoxDecoration(
                        color: ShipmentTimelineColors.cancelledBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: ShipmentTimelineColors.cancelledBorder,
                        ),
                      )
                    : null,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            entry.title,
                            style: TextStyle(
                              fontSize: isActive ? 13 : 12.5,
                              fontWeight: isUpcoming
                                  ? FontWeight.w600
                                  : FontWeight.w800,
                              color: isUpcoming
                                  ? const Color(0xFF334155)
                                  : isCancelled
                                  ? const Color(0xFF991B1B)
                                  : ShipmentTimelineColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          key: Key('timeline_badge_${entry.status}_${entry.state.name}'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: _badgeBg,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: _badgeBorder),
                          ),
                          child: Text(
                            _badgeText,
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: _badgeTextColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      entry.description,
                      style: TextStyle(
                        fontSize: 11.5,
                        height: 1.4,
                        color: isUpcoming
                            ? ShipmentTimelineColors.textMuted
                            : isCancelled
                            ? const Color(0xFF7F1D1D)
                            : ShipmentTimelineColors.textSecondary,
                      ),
                    ),
                    if (formattedTime != null) ...[
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Icon(
                            Icons.schedule_rounded,
                            size: 12,
                            color: isActive
                                ? ShipmentTimelineColors.active
                                : ShipmentTimelineColors.textMuted,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            formattedTime,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: isActive
                                  ? const Color(0xFFC2410C)
                                  : ShipmentTimelineColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ] else if (isUpcoming) ...[
                      const SizedBox(height: 4),
                      const Text(
                        'Belum dimulai',
                        style: TextStyle(
                          fontSize: 10,
                          fontStyle: FontStyle.italic,
                          color: ShipmentTimelineColors.upcoming,
                        ),
                      ),
                    ],
                    if (media != null) ...[
                      const SizedBox(height: 10),
                      media!,
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
