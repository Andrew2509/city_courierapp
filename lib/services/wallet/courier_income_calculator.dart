import 'package:flutter/material.dart';

import 'package:city_courierapp/models/wallet/wallet_models.dart';
import 'package:city_courierapp/services/wallet/wallet_service.dart';

enum IncomePeriodFilter {
  today,
  month,
  year,
  customDate,
}

/// Kalkulator laporan pendapatan Courier berbasis zona waktu Asia/Jakarta (WIB).
///
/// Menjamin aturan akuntansi ketat:
/// - Penarikan saldo tidak pernah dihitung sebagai pendapatan baru.
/// - Transaksi gagal/dibatalkan tidak dihitung sebagai pendapatan berhasil.
/// - Tidak menghitung transaksi/order yang sama lebih dari satu kali.
class CourierIncomeCalculator {
  static const Duration _wibOffset = Duration(hours: 7);

  static const List<String> _fullMonths = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const List<String> _shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  /// Konversi DateTime apa pun ke representasi jam/tanggal lokal Asia/Jakarta (UTC+7).
  static DateTime toWib(DateTime value) {
    final utc = value.toUtc();
    return utc.add(_wibOffset);
  }

  static DateTime nowWib([DateTime? clockNow]) =>
      toWib(clockNow ?? DateTime.now());

  static String dateKeyWib(DateTime value) {
    final w = toWib(value);
    final m = w.month.toString().padLeft(2, '0');
    final d = w.day.toString().padLeft(2, '0');
    return '${w.year}-$m-$d';
  }

  static bool isSameWibDay(DateTime a, DateTime b) {
    final wa = toWib(a);
    final wb = toWib(b);
    return wa.year == wb.year && wa.month == wb.month && wa.day == wb.day;
  }

  static String formatFullDateWib(DateTime value) {
    final w = toWib(value);
    final d = w.day.toString().padLeft(2, '0');
    return '$d ${_fullMonths[w.month - 1]} ${w.year}';
  }

  static String formatShortDateWib(DateTime value) {
    final w = toWib(value);
    final d = w.day.toString().padLeft(2, '0');
    return '$d ${_shortMonths[w.month - 1]} ${w.year}';
  }

  static String formatTimeWib(DateTime value) {
    final w = toWib(value);
    final hh = w.hour.toString().padLeft(2, '0');
    final mm = w.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  static String formatShortDateTimeWib(DateTime value) =>
      '${formatShortDateWib(value)}, ${formatTimeWib(value)} WIB';

  static String formatGroupHeaderWib(DateTime? value, {DateTime? now}) {
    if (value == null) return 'Tanpa Tanggal';
    final w = toWib(value);
    final ref = nowWib(now);
    final todayDate = DateTime.utc(ref.year, ref.month, ref.day);
    final targetDate = DateTime.utc(w.year, w.month, w.day);
    final diffDays = todayDate.difference(targetDate).inDays;

    if (diffDays == 0) {
      return 'Hari ini, ${formatFullDateWib(value)}';
    }
    if (diffDays == 1) {
      return 'Kemarin, ${formatFullDateWib(value)}';
    }
    return formatFullDateWib(value);
  }

  static String monthYearLabel(int year, int month) =>
      '${_fullMonths[month - 1]} $year';

  static String shortMonthName(int month) => _shortMonths[month - 1];

  /// Mengembalikan true bila item merupakan transaksi pemasukan pendapatan valid
  /// (bukan penarikan saldo dan bukan transaksi gagal/dibatalkan).
  static bool isCompletedEarning(WalletHistoryItem item) {
    if (item.isWithdrawal || !item.isIncoming) return false;
    final normKind = item.kind.trim().toLowerCase();
    if (normKind != 'earning' && normKind != 'bonus') return false;
    final normStatus = WalletHistoryItem.normalizeStatus(item.status);
    return normStatus == 'success';
  }

  /// Gabungkan & deduplikasi daftar transaksi tanpa menghitung ganda.
  static List<WalletHistoryItem> deduplicateAndSort(
    Iterable<WalletHistoryItem> raw,
  ) {
    final seenIds = <String>{};
    final seenEarningOrderIds = <int>{};
    final seenReferences = <String>{};
    final result = <WalletHistoryItem>[];

    for (final item in raw) {
      final idKey = item.id.trim();
      final refKey = (item.reference ?? '').trim();
      final orderId = !item.isWithdrawal ? item.orderId : null;

      if (idKey.isNotEmpty && seenIds.contains(idKey)) continue;
      if (orderId != null && seenEarningOrderIds.contains(orderId)) continue;
      if (refKey.isNotEmpty && seenReferences.contains(refKey)) continue;

      if (idKey.isNotEmpty) seenIds.add(idKey);
      if (orderId != null) seenEarningOrderIds.add(orderId);
      if (refKey.isNotEmpty) seenReferences.add(refKey);
      result.add(item);
    }

    result.sort((a, b) {
      final at = a.createdAt ?? a.processedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bt = b.createdAt ?? b.processedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bt.compareTo(at);
    });

    return result;
  }

  /// Gabungkan data dari report v1 (`earningsHistory` + `withdrawalsHistory`) dan history legacy.
  static List<WalletHistoryItem> mergeAllTransactions({
    CourierEarningsReportV1? report,
    List<WalletHistoryItem> legacyItems = const [],
    List<PayoutTransactionV1> v1Payouts = const [],
  }) {
    final all = <WalletHistoryItem>[];
    if (report != null) {
      for (final e in report.earningsHistory) {
        all.add(WalletHistoryItem.fromEarningReportItem(e));
      }
      for (final w in report.withdrawalsHistory) {
        final normStatus = WalletHistoryItem.normalizeStatus(w.status);
        all.add(
          WalletHistoryItem(
            id: w.id > 0 ? 'po-${w.id}' : w.reference,
            kind: 'withdrawal',
            title: 'Penarikan ke ${w.channel}',
            description: w.failureReason,
            amount: -w.amount.toDouble(),
            fee: w.fee.toDouble(),
            netAmount: w.netAmount.toDouble(),
            status: normStatus,
            statusLabel: WalletHistoryItem.statusLabelFor(normStatus),
            reference: w.reference,
            destination: w.accountMasked,
            provider: w.channel,
            payoutMethod: w.channel,
            createdAt: w.createdAt?.toLocal(),
          ),
        );
      }
    }

    all.addAll(
      WalletService.mergeHistoryWithPayouts(
        historyItems: legacyItems,
        payouts: v1Payouts,
      ),
    );

    return deduplicateAndSort(all);
  }

  static (DateTime startWib, DateTime endWib) resolvePeriodBounds({
    required IncomePeriodFilter period,
    DateTimeRange? customRange,
    DateTime? now,
  }) {
    final ref = nowWib(now);
    switch (period) {
      case IncomePeriodFilter.today:
        return (
          DateTime.utc(ref.year, ref.month, ref.day),
          DateTime.utc(ref.year, ref.month, ref.day, 23, 59, 59, 999),
        );
      case IncomePeriodFilter.month:
        final lastDay = DateTime.utc(ref.year, ref.month + 1, 0).day;
        return (
          DateTime.utc(ref.year, ref.month, 1),
          DateTime.utc(ref.year, ref.month, lastDay, 23, 59, 59, 999),
        );
      case IncomePeriodFilter.year:
        return (
          DateTime.utc(ref.year, 1, 1),
          DateTime.utc(ref.year, 12, 31, 23, 59, 59, 999),
        );
      case IncomePeriodFilter.customDate:
        final startSrc = customRange != null ? toWib(customRange.start) : ref;
        final endSrc = customRange != null ? toWib(customRange.end) : ref;
        return (
          DateTime.utc(startSrc.year, startSrc.month, startSrc.day),
          DateTime.utc(endSrc.year, endSrc.month, endSrc.day, 23, 59, 59, 999),
        );
    }
  }

  static bool isWithinBounds(DateTime? timestamp, DateTime startWib, DateTime endWib) {
    if (timestamp == null) return false;
    final w = toWib(timestamp);
    final normalized = DateTime.utc(
      w.year,
      w.month,
      w.day,
      w.hour,
      w.minute,
      w.second,
      w.millisecond,
    );
    return !normalized.isBefore(startWib) && !normalized.isAfter(endWib);
  }

  static List<WalletHistoryItem> filterTransactions({
    required List<WalletHistoryItem> allItems,
    required IncomePeriodFilter period,
    DateTimeRange? customRange,
    String typeFilter = 'all',
    String? statusFilter,
    DateTime? now,
  }) {
    final (startWib, endWib) = resolvePeriodBounds(
      period: period,
      customRange: customRange,
      now: now,
    );

    return allItems.where((item) {
      if (typeFilter == 'earning' &&
          item.kind != 'earning' &&
          item.kind != 'bonus') {
        return false;
      }
      if (typeFilter == 'withdrawal' &&
          item.kind != 'withdrawal' &&
          item.kind != 'reversal') {
        return false;
      }

      if (statusFilter != null && statusFilter.isNotEmpty) {
        final normItem = WalletHistoryItem.normalizeStatus(item.status);
        if (statusFilter == 'pending') {
          if (normItem != 'pending' && normItem != 'processing') return false;
        } else if (statusFilter == 'failed') {
          if (normItem != 'failed' && normItem != 'cancelled') return false;
        } else if (normItem != statusFilter) {
          return false;
        }
      }

      final ts = item.createdAt ?? item.processedAt;
      if (ts != null) {
        return isWithinBounds(ts, startWib, endWib);
      }
      return true;
    }).toList();
  }

  /// Hitung laporan fallback lokal bila server /earnings-report belum merespons
  /// (atau dalam widget test dengan data fetcher lokal).
  static CourierEarningsReportV1 buildFallbackReport({
    required List<WalletHistoryItem> allItems,
    required IncomePeriodFilter period,
    DateTimeRange? customRange,
    DateTime? now,
  }) {
    final ref = nowWib(now);
    final (startWib, endWib) = resolvePeriodBounds(
      period: period,
      customRange: customRange,
      now: now,
    );

    final (prevStart, prevEnd, compLabel) = switch (period) {
      IncomePeriodFilter.today => (
          startWib.subtract(const Duration(days: 1)),
          endWib.subtract(const Duration(days: 1)),
          'dari kemarin',
        ),
      IncomePeriodFilter.month => (
          DateTime.utc(ref.year, ref.month - 1, 1),
          DateTime.utc(ref.year, ref.month, 0, 23, 59, 59, 999),
          'dari bulan lalu',
        ),
      IncomePeriodFilter.year => (
          DateTime.utc(ref.year - 1, 1, 1),
          DateTime.utc(ref.year - 1, 12, 31, 23, 59, 59, 999),
          'dari tahun lalu',
        ),
      IncomePeriodFilter.customDate => () {
          final spanDays = endWib.difference(startWib).inDays + 1;
          return (
            startWib.subtract(Duration(days: spanDays)),
            startWib.subtract(const Duration(milliseconds: 1)),
            'dari periode sebelumnya',
          );
        }(),
    };

    final earningsOnly = deduplicateAndSort(allItems)
        .where(isCompletedEarning)
        .toList();

    int totalNet = 0;
    int periodNet = 0;
    int periodOrders = 0;
    int prevNet = 0;
    int prevOrders = 0;

    final calMap = <String, _MutableDayAgg>{};
    final monthMap = <String, _MutableMonthAgg>{};
    final periodItems = <WalletHistoryItem>[];

    for (final item in earningsOnly) {
      final net = item.amount.round();
      totalNet += net;
      final ts = item.createdAt ?? item.processedAt;
      if (ts == null) continue;
      final w = toWib(ts);
      final dayKey =
          '${w.year}-${w.month.toString().padLeft(2, '0')}-${w.day.toString().padLeft(2, '0')}';

      final dayAgg = calMap.putIfAbsent(dayKey, () => _MutableDayAgg(dayKey));
      dayAgg.net += net;
      dayAgg.gross += (item.grossAmount ?? item.amount).round();
      dayAgg.orders++;

      final mKey = '${w.year}-${w.month.toString().padLeft(2, '0')}';
      final mAgg = monthMap.putIfAbsent(
        mKey,
        () => _MutableMonthAgg(mKey, monthYearLabel(w.year, w.month)),
      );
      mAgg.net += net;
      mAgg.gross += (item.grossAmount ?? item.amount).round();
      mAgg.orders++;

      if (isWithinBounds(ts, startWib, endWib)) {
        periodNet += net;
        periodOrders++;
        periodItems.add(item);
      } else if (isWithinBounds(ts, prevStart, prevEnd)) {
        prevNet += net;
        prevOrders++;
      }
    }

    final double? compPercent = prevNet > 0
        ? double.parse((((periodNet - prevNet) / prevNet) * 100).toStringAsFixed(1))
        : null;

    final chart = _buildLocalChartSeries(
      period: period,
      startWib: startWib,
      endWib: endWib,
      items: periodItems,
    );
    final hasChart = chart.any((p) => p.netAmount > 0 || p.ordersCount > 0);

    final monthlyList = monthMap.values
        .map(
          (m) => CourierMonthlyBreakdown(
            monthKey: m.key,
            label: m.label,
            netAmount: m.net,
            grossAmount: m.gross,
            ordersCount: m.orders,
          ),
        )
        .toList()
      ..sort((a, b) => b.monthKey.compareTo(a.monthKey));

    final calendarDays = calMap.map(
      (k, v) => MapEntry(
        k,
        CourierCalendarDaySummary(
          date: v.dateKey,
          netAmount: v.net,
          grossAmount: v.gross,
          ordersCount: v.orders,
        ),
      ),
    );

    final periodTypeStr = switch (period) {
      IncomePeriodFilter.today => 'today',
      IncomePeriodFilter.month => 'month',
      IncomePeriodFilter.year => 'year',
      IncomePeriodFilter.customDate => 'custom',
    };

    return CourierEarningsReportV1(
      timezone: 'Asia/Jakarta',
      periodType: periodTypeStr,
      periodLabel: monthYearLabel(startWib.year, startWib.month),
      startDate: dateKeyWib(startWib.subtract(_wibOffset)),
      endDate: dateKeyWib(endWib.subtract(_wibOffset)),
      totalNetEarnings: totalNet,
      totalGrossEarnings: totalNet,
      totalCommission: 0,
      commissionRatePercent: 10,
      todayEarnings: period == IncomePeriodFilter.today ? periodNet : 0,
      weekEarnings: 0,
      monthEarnings: period == IncomePeriodFilter.month ? periodNet : 0,
      yearEarnings: period == IncomePeriodFilter.year ? periodNet : 0,
      todayOrdersCount: period == IncomePeriodFilter.today ? periodOrders : 0,
      completedOrdersCount: earningsOnly.length,
      earningOrdersCount: earningsOnly.length,
      periodNetEarnings: periodNet,
      periodGrossEarnings: periodNet,
      periodCommission: 0,
      periodCompletedOrdersCount: periodOrders,
      periodEarningOrdersCount: periodOrders,
      previousPeriodNetEarnings: prevNet,
      previousPeriodOrdersCount: prevOrders,
      comparisonPercent: compPercent,
      comparisonLabel: compLabel,
      availableBalance: 0,
      pendingSettlementBalance: 0,
      processingWithdrawalBalance: 0,
      totalWithdrawn: 0,
      hasChartData: hasChart,
      chart: chart,
      calendarDays: calendarDays,
      monthlyBreakdown: monthlyList,
      earningsHistory: const [],
      withdrawalsHistory: const [],
    );
  }

  static List<CourierEarningsChartPoint> _buildLocalChartSeries({
    required IncomePeriodFilter period,
    required DateTime startWib,
    required DateTime endWib,
    required List<WalletHistoryItem> items,
  }) {
    final spanDays = endWib.difference(startWib).inDays + 1;
    if (period == IncomePeriodFilter.today ||
        (period == IncomePeriodFilter.customDate && spanDays <= 1)) {
      final buckets = List.generate(24, (h) {
        final hh = h.toString().padLeft(2, '0');
        return _MutableChartPoint('$hh:00', '$hh:00');
      });
      for (final item in items) {
        final ts = item.createdAt ?? item.processedAt;
        if (ts == null) continue;
        final w = toWib(ts);
        final idx = w.hour.clamp(0, 23);
        buckets[idx].net += item.amount.round();
        buckets[idx].gross += (item.grossAmount ?? item.amount).round();
        buckets[idx].orders++;
      }
      return buckets.map((b) => b.toPoint()).toList();
    }

    if (period == IncomePeriodFilter.year) {
      final buckets = List.generate(12, (i) {
        final m = i + 1;
        final key = '${startWib.year}-${m.toString().padLeft(2, '0')}';
        return _MutableChartPoint(key, _shortMonths[i]);
      });
      for (final item in items) {
        final ts = item.createdAt ?? item.processedAt;
        if (ts == null) continue;
        final w = toWib(ts);
        final idx = (w.month - 1).clamp(0, 11);
        buckets[idx].net += item.amount.round();
        buckets[idx].gross += (item.grossAmount ?? item.amount).round();
        buckets[idx].orders++;
      }
      return buckets.map((b) => b.toPoint()).toList();
    }

    // Bulan Ini / Custom rentang harian
    final map = <String, _MutableChartPoint>{};
    var cursor = DateTime.utc(startWib.year, startWib.month, startWib.day);
    final endDay = DateTime.utc(endWib.year, endWib.month, endWib.day);
    while (!cursor.isAfter(endDay)) {
      final key =
          '${cursor.year}-${cursor.month.toString().padLeft(2, '0')}-${cursor.day.toString().padLeft(2, '0')}';
      final label = period == IncomePeriodFilter.month
          ? '${cursor.day}'
          : '${cursor.day}/${cursor.month}';
      map[key] = _MutableChartPoint(key, label);
      cursor = cursor.add(const Duration(days: 1));
    }
    for (final item in items) {
      final ts = item.createdAt ?? item.processedAt;
      if (ts == null) continue;
      final w = toWib(ts);
      final key =
          '${w.year}-${w.month.toString().padLeft(2, '0')}-${w.day.toString().padLeft(2, '0')}';
      final pt = map[key];
      if (pt != null) {
        pt.net += item.amount.round();
        pt.gross += (item.grossAmount ?? item.amount).round();
        pt.orders++;
      }
    }
    return map.values.map((b) => b.toPoint()).toList();
  }
}

class _MutableDayAgg {
  final String dateKey;
  int net = 0;
  int gross = 0;
  int orders = 0;

  _MutableDayAgg(this.dateKey);
}

class _MutableMonthAgg {
  final String key;
  final String label;
  int net = 0;
  int gross = 0;
  int orders = 0;

  _MutableMonthAgg(this.key, this.label);
}

class _MutableChartPoint {
  final String key;
  final String label;
  int net = 0;
  int gross = 0;
  int orders = 0;

  _MutableChartPoint(this.key, this.label);

  CourierEarningsChartPoint toPoint() => CourierEarningsChartPoint(
        dateKey: key,
        label: label,
        grossAmount: gross,
        commissionAmount: (gross - net).clamp(0, gross),
        netAmount: net,
        ordersCount: orders,
      );
}
