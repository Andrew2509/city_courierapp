import 'package:flutter/material.dart';

import 'package:city_courierapp/core/config/app_typography.dart';
import 'package:city_courierapp/core/utils/currency_format.dart';
import 'package:city_courierapp/models/wallet/wallet_models.dart';
import 'package:city_courierapp/screens/courier/ci_word/wallet/transaction_detail_screen.dart';
import 'package:city_courierapp/screens/courier/ci_word/wallet/widgets/courier_income_calendar.dart';
import 'package:city_courierapp/screens/courier/ci_word/wallet/widgets/courier_income_chart.dart';
import 'package:city_courierapp/screens/wallet/widgets/wallet_ui_components.dart';
import 'package:city_courierapp/services/wallet/courier_income_calculator.dart';
import 'package:city_courierapp/services/wallet/courier_wallet_v1_service.dart';
import 'package:city_courierapp/services/wallet/wallet_service.dart';

/// Halaman Riwayat Pendapatan Courier.
///
/// Menggantikan tampilan Riwayat Transaksi lama dengan laporan pemasukan
/// terpadu berbasis zona waktu Asia/Jakarta (WIB):
/// - Ringkasan pendapatan per periode (Hari Ini, Bulan Ini, Tahun Ini, Pilih Tanggal)
/// - Kalender interaktif (satu tanggal & rentang tanggal)
/// - Grafik pendapatan interaktif (jam / tanggal / bulan)
/// - Daftar riwayat transaksi dikelompokkan per tanggal + filter status & jenis
/// - Detail transaksi yang memisahkan ongkos kirim, potongan, dan pendapatan bersih.
class RiwayatTransaksiScreen extends StatefulWidget {
  final String initialFilter;
  final CourierWalletV1Service? v1Service;
  final Future<Map<String, dynamic>> Function({
    int page,
    String? filter,
    String? status,
  })?
  historyFetcher;
  final DateTime Function()? clock;

  const RiwayatTransaksiScreen({
    super.key,
    this.initialFilter = 'all',
    this.v1Service,
    this.historyFetcher,
    this.clock,
  });

  @override
  State<RiwayatTransaksiScreen> createState() => _RiwayatTransaksiScreenState();
}

class _RiwayatTransaksiScreenState extends State<RiwayatTransaksiScreen> {
  static const Color _primary = Color(0xFFFF5A00);
  static const Color _primaryLight = Color(0xFFFF7A2F);
  static const Color _ink = Color(0xFF111827);
  static const Color _muted = Color(0xFF64748B);
  static const Color _neutralBg = Color(0xFFF8FAFC);
  static const Color _green = Color(0xFF16A34A);

  static const _typeFilters = <String, String>{
    'all': 'Semua',
    'earning': 'Pendapatan',
    'withdrawal': 'Penarikan',
  };

  static const _statusFilters = <String?, String>{
    null: 'Semua',
    'success': 'Berhasil',
    'pending': 'Menunggu',
    'failed': 'Gagal',
  };

  late final CourierWalletV1Service _v1Service =
      widget.v1Service ?? CourierWalletV1Service.instance;

  late String _typeFilter;
  String? _statusFilter;
  IncomePeriodFilter _period = IncomePeriodFilter.today;
  late DateTimeRange _customRange;
  bool _showCalendar = false;

  CourierEarningsReportV1? _report;
  List<WalletHistoryItem> _allTransactions = const [];
  bool _isLoading = true;
  String? _error;

  DateTime get _nowLocal => widget.clock?.call() ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    _typeFilter = widget.initialFilter;
    final todayWib = CourierIncomeCalculator.nowWib(_nowLocal);
    final todayDate = DateTime(todayWib.year, todayWib.month, todayWib.day);
    _customRange = DateTimeRange(start: todayDate, end: todayDate);
    _load();
  }

  String _backendPeriodParam() {
    switch (_period) {
      case IncomePeriodFilter.today:
        return 'today';
      case IncomePeriodFilter.month:
        return 'month';
      case IncomePeriodFilter.year:
        return 'year';
      case IncomePeriodFilter.customDate:
        return 'custom';
    }
  }

  String _toYmd(DateTime dt) {
    final w = CourierIncomeCalculator.toWib(dt);
    return '${w.year}-${w.month.toString().padLeft(2, '0')}-${w.day.toString().padLeft(2, '0')}';
  }

  Future<Map<String, dynamic>> _fetchHistoryPage() {
    final fetcher = widget.historyFetcher;
    if (fetcher != null) {
      return fetcher(page: 1, filter: 'all', status: null);
    }
    return WalletService.getHistory(page: 1, perPage: 50, filter: 'all');
  }

  Future<List<PayoutTransactionV1>?> _fetchV1Payouts() async {
    if (widget.historyFetcher != null && widget.v1Service == null) return null;
    try {
      final res = await _v1Service.getPayouts(page: 1);
      return res.items;
    } catch (_) {
      return null;
    }
  }

  Future<CourierEarningsReportV1?> _fetchReport() async {
    if (widget.historyFetcher != null && widget.v1Service == null) return null;
    try {
      return await _v1Service.getEarningsReport(
        period: _backendPeriodParam(),
        startDate: _period == IncomePeriodFilter.customDate
            ? _toYmd(_customRange.start)
            : null,
        endDate: _period == IncomePeriodFilter.customDate
            ? _toYmd(_customRange.end)
            : null,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final results = await Future.wait<dynamic>([
      _fetchReport(),
      _fetchHistoryPage(),
      _fetchV1Payouts(),
    ]);

    if (!mounted) return;

    final serverReport = results[0] as CourierEarningsReportV1?;
    final legacyRes = results[1] as Map<String, dynamic>;
    final v1Payouts = results[2] as List<PayoutTransactionV1>?;

    final legacyOk = legacyRes['success'] == true;
    final legacyItems = legacyOk
        ? (legacyRes['items'] as List<WalletHistoryItem>)
        : const <WalletHistoryItem>[];

    final anySourceOk =
        serverReport != null || legacyOk || v1Payouts != null;

    if (!anySourceOk) {
      setState(() {
        _isLoading = false;
        _report = null;
        _allTransactions = const [];
        _error =
            legacyRes['message']?.toString() ??
            'Gagal memuat riwayat pendapatan';
      });
      return;
    }

    final mergedTransactions = CourierIncomeCalculator.mergeAllTransactions(
      report: serverReport,
      legacyItems: legacyItems,
      v1Payouts: v1Payouts ?? const <PayoutTransactionV1>[],
    );

    final effectiveReport =
        serverReport ??
        CourierIncomeCalculator.buildFallbackReport(
          allItems: mergedTransactions,
          period: _period,
          customRange: _customRange,
          now: _nowLocal,
        );

    setState(() {
      _isLoading = false;
      _report = effectiveReport;
      _allTransactions = mergedTransactions;
    });
  }

  void _selectPeriod(IncomePeriodFilter nextPeriod) {
    if (nextPeriod == IncomePeriodFilter.customDate) {
      setState(() {
        _period = IncomePeriodFilter.customDate;
        _showCalendar = true;
      });
      _load();
      return;
    }

    if (_period == nextPeriod && !_showCalendar) return;
    setState(() {
      _period = nextPeriod;
      _showCalendar = false;
    });
    _load();
  }

  void _onCalendarRangeSelected(DateTimeRange range) {
    setState(() {
      _period = IncomePeriodFilter.customDate;
      _customRange = range;
    });
    _load();
  }

  Future<void> _pickStatus() async {
    final selected = await showModalBottomSheet<String?>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 14),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'Filter Status',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: _ink,
                ),
              ),
            ),
            const SizedBox(height: 4),
            for (final entry in _statusFilters.entries)
              ListTile(
                dense: true,
                title: Text(
                  entry.value,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: entry.key == _statusFilter
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: _ink,
                  ),
                ),
                trailing: entry.key == _statusFilter
                    ? const Icon(Icons.check, size: 18, color: _primary)
                    : null,
                onTap: () => Navigator.pop(
                  sheetContext,
                  entry.key ?? '__all__',
                ),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );

    if (selected == null || !mounted) return;
    setState(() {
      _statusFilter = selected == '__all__' ? null : selected;
    });
  }

  List<WalletHistoryItem> get _filteredTransactions {
    return CourierIncomeCalculator.filterTransactions(
      allItems: _allTransactions,
      period: _period,
      customRange: _customRange,
      typeFilter: _typeFilter,
      statusFilter: _statusFilter,
      now: _nowLocal,
    );
  }

  String get _chartTitle {
    switch (_period) {
      case IncomePeriodFilter.today:
        return 'Grafik Pendapatan (Hari Ini)';
      case IncomePeriodFilter.month:
        return 'Grafik Pendapatan (Bulan Ini)';
      case IncomePeriodFilter.year:
        return 'Grafik Pendapatan (Tahun Ini)';
      case IncomePeriodFilter.customDate:
        return 'Grafik Pendapatan (Tanggal Dipilih)';
    }
  }

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.canPop(context);
    return Scaffold(
      backgroundColor: _neutralBg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: canPop
            ? IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back, color: _ink),
              )
            : null,
        title: const Text(
          'Riwayat Pendapatan',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: _ink,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            key: const Key('income_refresh_button'),
            onPressed: _isLoading ? null : _load,
            icon: const Icon(Icons.refresh_rounded, color: _ink, size: 22),
            tooltip: 'Muat ulang',
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: Color(0xFFE2E8F0)),
        ),
      ),
      body: Column(
        children: [
          _buildPeriodFilterBar(),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: _primary),
                  )
                : _error != null
                    ? WalletErrorState(message: _error!, onRetry: _load)
                    : _buildBody(),
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodFilterBar() {
    final items = <(IncomePeriodFilter, String, Key)>[
      (IncomePeriodFilter.today, 'Hari Ini', const Key('period_chip_today')),
      (IncomePeriodFilter.month, 'Bulan Ini', const Key('period_chip_month')),
      (IncomePeriodFilter.year, 'Tahun Ini', const Key('period_chip_year')),
      (IncomePeriodFilter.customDate, 'Tanggal', const Key('period_chip_custom')),
    ];

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Row(
        children: List.generate(items.length, (i) {
          final (filterVal, label, key) = items[i];
          final active = _period == filterVal;
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: i < items.length - 1 ? 6 : 0),
              child: InkWell(
                key: key,
                onTap: () => _selectPeriod(filterVal),
                borderRadius: BorderRadius.circular(20),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: active ? _primary : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (filterVal == IncomePeriodFilter.customDate) ...[
                        Icon(
                          Icons.calendar_today_rounded,
                          size: 12,
                          color: active ? Colors.white : _ink,
                        ),
                        const SizedBox(width: 4),
                      ],
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: active ? Colors.white : _ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildBody() {
    final report = _report!;
    final filtered = _filteredTransactions;
    final todayWib = CourierIncomeCalculator.nowWib(_nowLocal);

    return RefreshIndicator(
      color: _primary,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          if (_showCalendar) ...[
            CourierIncomeCalendarCard(
              selectedRange: _customRange,
              calendarDays: report.calendarDays,
              todayWib: todayWib,
              selectedNetEarnings: report.periodNetEarnings,
              selectedOrdersCount: report.periodCompletedOrdersCount,
              onRangeSelected: _onCalendarRangeSelected,
            ),
            const SizedBox(height: 12),
          ],

          _buildSummaryHeroCard(report),
          const SizedBox(height: 10),
          _buildQuickMetricRow(report),
          const SizedBox(height: 12),

          CourierIncomeChartCard(
            title: _chartTitle,
            points: report.chart,
            hasData: report.hasChartData,
            useAreaLineChart: _period == IncomePeriodFilter.month,
          ),

          if ((_period == IncomePeriodFilter.month ||
                  _period == IncomePeriodFilter.year) &&
              report.monthlyBreakdown.isNotEmpty) ...[
            const SizedBox(height: 14),
            _buildMonthlyBreakdownSection(report.monthlyBreakdown),
          ],

          const SizedBox(height: 16),
          _buildHistoryHeader(filtered.length),
          const SizedBox(height: 8),
          _buildTypeChips(),
          const SizedBox(height: 10),

          if (filtered.isEmpty)
            _buildEmptyTransactionsCard()
          else
            ..._buildGroupedTransactionCards(filtered, todayWib),
        ],
      ),
    );
  }

  Widget _buildSummaryHeroCard(CourierEarningsReportV1 r) {
    final comp = r.comparisonPercent;
    final isPositive = (comp ?? 0) >= 0;
    final compText = comp != null
        ? '${isPositive ? '▲ +' : '▼ '}${comp.toStringAsFixed(1).replaceAll('.', ',')}% ${r.comparisonLabel ?? ''}'
        : null;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_primary, _primaryLight],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: _primary.withValues(alpha: 0.22),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total Pendapatan',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withValues(alpha: 0.92),
                  ),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    formatRupiah(r.periodNetEarnings),
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: -0.4,
                    ),
                  ),
                ),
                if (compText != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      compText,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: isPositive
                            ? _green
                            : const Color(0xFFDC2626),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.account_balance_wallet_rounded,
              color: Colors.white,
              size: 32,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickMetricRow(CourierEarningsReportV1 r) {
    final orders = r.periodCompletedOrdersCount;
    final avg = orders > 0 ? (r.periodNetEarnings / orders).round() : 0;

    return Row(
      children: [
        Expanded(
          child: _metricBox(
            icon: Icons.inventory_2_rounded,
            value: formatRupiahDigits(orders),
            label: 'Order Selesai',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _metricBox(
            icon: Icons.bar_chart_rounded,
            value: formatRupiah(avg),
            label: 'Rata-rata / Order',
          ),
        ),
      ],
    );
  }

  Widget _metricBox({
    required IconData icon,
    required String value,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: const Color(0xFFFFF4ED),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: _primary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: _ink,
                    ),
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: _muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthlyBreakdownSection(List<CourierMonthlyBreakdown> months) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Pendapatan per Bulan',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: _ink,
          ),
        ),
        const SizedBox(height: 8),
        for (final m in months.take(6))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              onTap: () {
                final parts = m.monthKey.split('-');
                if (parts.length == 2) {
                  final y = int.tryParse(parts[0]);
                  final mo = int.tryParse(parts[1]);
                  if (y != null && mo != null) {
                    final lastDay = DateTime(y, mo + 1, 0).day;
                    _onCalendarRangeSelected(
                      DateTimeRange(
                        start: DateTime(y, mo, 1),
                        end: DateTime(y, mo, lastDay),
                      ),
                    );
                    setState(() => _showCalendar = true);
                  }
                }
              },
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF4ED),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.calendar_month_rounded,
                        size: 17,
                        color: _primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        m.label,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: _ink,
                        ),
                      ),
                    ),
                    Text(
                      formatRupiah(m.netAmount),
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: _ink,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: _muted,
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildHistoryHeader(int count) {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'Riwayat Pendapatan',
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
              color: _ink,
            ),
          ),
        ),
        OutlinedButton.icon(
          key: const Key('income_status_filter_button'),
          onPressed: _pickStatus,
          icon: Text(
            _statusFilters[_statusFilter] ?? 'Semua',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: _statusFilter == null ? _ink : _primary,
            ),
          ),
          label: Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 17,
            color: _statusFilter == null ? _ink : _primary,
          ),
          style: OutlinedButton.styleFrom(
            backgroundColor: Colors.white,
            side: BorderSide(
              color: _statusFilter == null
                  ? const Color(0xFFE2E8F0)
                  : _primary,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTypeChips() {
    return Row(
      children: [
        for (final entry in _typeFilters.entries)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(
                entry.value,
                style: AppTypography.caption.copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: _typeFilter == entry.key ? _primary : _muted,
                ),
              ),
              selected: _typeFilter == entry.key,
              showCheckmark: false,
              selectedColor: _primary.withValues(alpha: 0.10),
              backgroundColor: Colors.white,
              side: BorderSide(
                color: _typeFilter == entry.key
                    ? _primary
                    : const Color(0xFFE2E8F0),
              ),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              onSelected: (_) {
                if (_typeFilter == entry.key) return;
                setState(() => _typeFilter = entry.key);
              },
            ),
          ),
        const Spacer(),
        Text(
          '${_filteredTransactions.length} transaksi',
          style: const TextStyle(fontSize: 11.5, color: _muted),
        ),
      ],
    );
  }

  List<Widget> _buildGroupedTransactionCards(
    List<WalletHistoryItem> items,
    DateTime todayWib,
  ) {
    final widgets = <Widget>[];
    for (int i = 0; i < items.length; i++) {
      final item = items[i];
      final prev = i > 0 ? items[i - 1] : null;
      final itemTs = item.createdAt ?? item.processedAt;
      final prevTs = prev?.createdAt ?? prev?.processedAt;
      final showHeader =
          itemTs == null ||
          prevTs == null ||
          !CourierIncomeCalculator.isSameWibDay(prevTs, itemTs);

      if (showHeader) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 10, 2, 6),
            child: Text(
              CourierIncomeCalculator.formatGroupHeaderWib(
                itemTs,
                now: _nowLocal,
              ),
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: _ink,
              ),
            ),
          ),
        );
      }
      widgets.add(_buildIncomeTransactionCard(item));
    }
    return widgets;
  }

  Widget _buildIncomeTransactionCard(WalletHistoryItem item) {
    final isIncoming = item.isIncoming;
    final normStatus = WalletHistoryItem.normalizeStatus(item.status);
    final statusColor = switch (normStatus) {
      'success' => _green,
      'processing' || 'pending' => const Color(0xFFD97706),
      _ => const Color(0xFFDC2626),
    };
    final statusBg = switch (normStatus) {
      'success' => const Color(0xFFDCFCE7),
      'processing' || 'pending' => const Color(0xFFFEF3C7),
      _ => const Color(0xFFFEE2E2),
    };
    final ts = item.createdAt ?? item.processedAt;
    final timeStr = ts != null
        ? '${CourierIncomeCalculator.formatShortDateWib(ts)}, ${CourierIncomeCalculator.formatTimeWib(ts)} WIB'
        : '';

    final iconData = item.isWithdrawal
        ? Icons.north_east_rounded
        : (item.kind == 'reversal'
              ? Icons.undo_rounded
              : Icons.south_west_rounded);
    final iconBg = isIncoming
        ? const Color(0xFFDCFCE7)
        : const Color(0xFFFFF4ED);
    final iconColor = isIncoming ? _green : _primary;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => TransactionDetailScreen(
                  item: item,
                  v1Service: _v1Service,
                ),
              ),
            );
            if (mounted) await _load();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: iconBg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(iconData, size: 19, color: iconColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: _ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (timeStr.isNotEmpty)
                            Text(
                              timeStr,
                              style: const TextStyle(
                                fontSize: 11,
                                color: _muted,
                              ),
                            ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: statusBg,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              item.statusLabel,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: statusColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${isIncoming ? '+' : '-'}${formatRupiah(item.amount.abs())}',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: isIncoming ? _green : _ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyTransactionsCard() {
    return Container(
      key: const Key('income_empty_state'),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: const Column(
        children: [
          Icon(Icons.receipt_long_outlined, size: 42, color: _muted),
          SizedBox(height: 10),
          Text(
            'Belum ada transaksi',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: _ink,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Belum ada catatan pendapatan pada periode atau status yang dipilih.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: _muted, height: 1.4),
          ),
        ],
      ),
    );
  }
}
