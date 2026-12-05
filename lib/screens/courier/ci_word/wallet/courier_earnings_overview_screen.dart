import 'dart:math' as math;

import 'package:city_courierapp/core/utils/currency_format.dart';
import 'package:city_courierapp/models/wallet/wallet_models.dart';
import 'package:city_courierapp/screens/wallet/widgets/wallet_ui_components.dart';
import 'package:city_courierapp/services/wallet/courier_wallet_v1_service.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class CourierEarningsOverviewScreen extends StatefulWidget {
  final CourierWalletV1Service? service;

  const CourierEarningsOverviewScreen({super.key, this.service});

  @override
  State<CourierEarningsOverviewScreen> createState() =>
      _CourierEarningsOverviewScreenState();
}

class _CourierEarningsOverviewScreenState
    extends State<CourierEarningsOverviewScreen> {
  static const Color _primaryColor = Color(0xFFFF5A00);
  static const Color _secondaryColor = Color(0xFF111827);
  static const Color _tertiaryColor = Color(0xFF0095FC);
  static const Color _neutralBg = Color(0xFFF8FAFC);

  late final CourierWalletV1Service _service =
      widget.service ?? CourierWalletV1Service.instance;

  CourierEarningsReportV1? _report;
  String _selectedPeriod = 'month';
  DateTimeRange? _customRange;
  int? _selectedBarIndex;
  int _activeHistoryTab = 0; // 0 = Riwayat Pendapatan, 1 = Riwayat Penarikan
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      _selectedBarIndex = null;
    });
    try {
      String? startDate;
      String? endDate;
      if (_selectedPeriod == 'custom' && _customRange != null) {
        startDate = DateFormat('yyyy-MM-dd').format(_customRange!.start);
        endDate = DateFormat('yyyy-MM-dd').format(_customRange!.end);
      }

      CourierEarningsReportV1 report;
      try {
        report = await _service.getEarningsReport(
          period: _selectedPeriod,
          startDate: startDate,
          endDate: endDate,
        );
      } on WalletApiException catch (e) {
        if (e.statusCode != 404) rethrow;
        // Fallback kompatibel bila endpoint /earnings-report belum tersedia
        final legacy = await _service.getEarnings();
        final s = legacy.summary;
        final netTotal = s.pendingEarnings +
            s.availableEarnings +
            s.reservedEarnings +
            s.paidEarnings;
        report = CourierEarningsReportV1(
          timezone: 'Asia/Jakarta',
          periodType: _selectedPeriod,
          periodLabel: 'Bulan Ini',
          startDate: '',
          endDate: '',
          totalNetEarnings: netTotal,
          totalGrossEarnings: s.totalGrossEarnings,
          totalCommission: s.totalCommissionDeducted,
          commissionRatePercent: s.commissionRatePercent,
          todayEarnings: 0,
          weekEarnings: 0,
          monthEarnings: netTotal,
          todayOrdersCount: 0,
          completedOrdersCount: legacy.items.length,
          earningOrdersCount: legacy.items.length,
          periodNetEarnings: netTotal,
          periodGrossEarnings: s.totalGrossEarnings,
          periodCommission: s.totalCommissionDeducted,
          periodCompletedOrdersCount: legacy.items.length,
          periodEarningOrdersCount: legacy.items.length,
          availableBalance: s.availableEarnings,
          pendingSettlementBalance: s.pendingEarnings,
          processingWithdrawalBalance: s.reservedEarnings,
          totalWithdrawn: s.paidEarnings,
          hasChartData: false,
          chart: const [],
          earningsHistory: legacy.items
              .map(
                (item) => CourierEarningReportItem(
                  id: item.id,
                  orderId: item.orderId,
                  reference: item.reference,
                  orderNumber: '#${item.orderId}',
                  trackingNumber: '#${item.orderId}',
                  grossAmount: item.grossAmount,
                  commissionRate: item.commissionRate,
                  commissionAmount: item.commissionAmount,
                  netAmount: item.netAmount,
                  status: item.status,
                  statusLabel: item.status,
                  earnedAt: item.earnedAt,
                ),
              )
              .toList(),
          withdrawalsHistory: const [],
        );
      }
      if (!mounted) return;
      setState(() {
        _report = report;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _selectPeriod(String period) async {
    if (period == 'custom') {
      final now = DateTime.now();
      final picked = await showDateRangePicker(
        context: context,
        firstDate: DateTime(now.year - 2),
        lastDate: now,
        initialDateRange: _customRange ??
            DateTimeRange(
              start: now.subtract(const Duration(days: 6)),
              end: now,
            ),
        builder: (ctx, child) {
          return Theme(
            data: Theme.of(ctx).copyWith(
              colorScheme: const ColorScheme.light(
                primary: _primaryColor,
                onPrimary: Colors.white,
                onSurface: _secondaryColor,
              ),
            ),
            child: child!,
          );
        },
      );
      if (picked == null || !mounted) return;
      setState(() {
        _selectedPeriod = 'custom';
        _customRange = picked;
      });
      await _load();
      return;
    }

    if (_selectedPeriod == period) return;
    setState(() {
      _selectedPeriod = period;
    });
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _neutralBg,
      appBar: AppBar(
        title: const Text(
          'Laporan Pendapatan',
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
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: _primaryColor),
            )
          : _error != null
              ? WalletErrorState(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  color: _primaryColor,
                  onRefresh: _load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                    children: [
                      // 1. Ringkasan Pendapatan & Pemisahan Saldo
                      _buildSummaryHero(_report!),
                      const SizedBox(height: 14),
                      _buildWalletDistinctionRow(_report!),
                      const SizedBox(height: 16),

                      // 2. Filter Periode
                      _buildPeriodFilterBar(),
                      const SizedBox(height: 14),

                      // 3. Grafik Pendapatan
                      _buildEarningsChartCard(_report!),
                      const SizedBox(height: 14),

                      // 4. Statistik Jumlah Pengiriman & Rincian Periode
                      _buildDeliveryStatsCard(_report!),
                      const SizedBox(height: 18),

                      // 5 & 6. Riwayat Pendapatan & Riwayat Penarikan
                      _buildHistorySection(_report!),
                    ],
                  ),
                ),
    );
  }

  Widget _buildSummaryHero(CourierEarningsReportV1 r) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_secondaryColor, Color(0xFF1F2937)],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: _secondaryColor.withValues(alpha: 0.14),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total Pendapatan Bersih',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _primaryColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Komisi ${r.commissionRatePercent.toStringAsFixed(0)}%',
                  style: const TextStyle(
                    color: Color(0xFFFDBA74),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            formatRupiah(r.totalNetEarnings),
            key: const Key('report_total_net_earnings'),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Pendapatan Kotor: ',
                    style: TextStyle(color: Colors.white60, fontSize: 11.5),
                  ),
                  Text(
                    formatRupiah(r.totalGrossEarnings),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              Text(
                'Potongan: ${formatRupiah(r.totalCommission)}',
                style: const TextStyle(color: Colors.white60, fontSize: 11.5),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _miniHeroMetric('Hari Ini', formatRupiah(r.todayEarnings)),
                ),
                Container(width: 1, height: 28, color: Colors.white12),
                Expanded(
                  child: _miniHeroMetric('Minggu Ini', formatRupiah(r.weekEarnings)),
                ),
                Container(width: 1, height: 28, color: Colors.white12),
                Expanded(
                  child: _miniHeroMetric('Bulan Ini', formatRupiah(r.monthEarnings)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniHeroMetric(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: Colors.white60, fontSize: 10),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  /// Membedakan secara eksplisit antara Saldo Tersedia, Penarikan Diproses,
  /// dan Pendapatan Menunggu Settlement (tidak disamakan dengan Total Pendapatan).
  Widget _buildWalletDistinctionRow(CourierEarningsReportV1 r) {
    return Row(
      children: [
        Expanded(
          child: _infoMetricTile(
            label: 'Saldo Tersedia',
            value: formatRupiah(r.availableBalance),
            accent: const Color(0xFF15803D),
            icon: Icons.account_balance_wallet_outlined,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _infoMetricTile(
            label: 'Diproses Tarik',
            value: formatRupiah(r.processingWithdrawalBalance),
            accent: _tertiaryColor,
            icon: Icons.sync_rounded,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _infoMetricTile(
            label: 'Settlement',
            value: formatRupiah(r.pendingSettlementBalance),
            accent: const Color(0xFFEA580C),
            icon: Icons.hourglass_bottom_rounded,
          ),
        ),
      ],
    );
  }

  Widget _infoMetricTile({
    required String label,
    required String value,
    required Color accent,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: accent),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodFilterBar() {
    final options = [
      ('today', 'Hari Ini'),
      ('week', 'Minggu Ini'),
      ('month', 'Bulan Ini'),
      ('custom', 'Rentang Tanggal'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: options.map((opt) {
              final isSelected = _selectedPeriod == opt.$1;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: GestureDetector(
                  key: Key('earnings_period_${opt.$1}'),
                  onTap: () => _selectPeriod(opt.$1),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected ? _primaryColor : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected
                            ? _primaryColor
                            : const Color(0xFFE2E8F0),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (opt.$1 == 'custom') ...[
                          Icon(
                            Icons.date_range_rounded,
                            size: 14,
                            color: isSelected
                                ? Colors.white
                                : const Color(0xFF64748B),
                          ),
                          const SizedBox(width: 5),
                        ],
                        Text(
                          opt.$2,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: isSelected
                                ? Colors.white
                                : const Color(0xFF475569),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        if (_report != null) ...[
          const SizedBox(height: 6),
          Text(
            'Periode aktif: ${_report!.periodLabel} (WIB)',
            style: const TextStyle(
              fontSize: 11,
              color: Color(0xFF64748B),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildEarningsChartCard(CourierEarningsReportV1 r) {
    final selectedPoint = (_selectedBarIndex != null &&
            _selectedBarIndex! >= 0 &&
            _selectedBarIndex! < r.chart.length)
        ? r.chart[_selectedBarIndex!]
        : null;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Grafik Pendapatan',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: _secondaryColor,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Pendapatan bersih aktual sesuai periode',
                    style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                  ),
                ],
              ),
              Text(
                formatRupiah(r.periodNetEarnings),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: _primaryColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (!r.hasChartData || r.chart.isEmpty)
            Container(
              key: const Key('earnings_chart_empty_state'),
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
              decoration: BoxDecoration(
                color: _neutralBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.bar_chart_rounded,
                    size: 40,
                    color: Color(0xFFCBD5E1),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Belum ada data pendapatan pada periode ini',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF475569),
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'Grafik akan otomatis terisi setelah pesanan selesai dikirim.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                  ),
                ],
              ),
            )
          else ...[
            if (selectedPoint != null)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFED7AA)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${selectedPoint.label} (${selectedPoint.ordersCount} pesanan)',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: _secondaryColor,
                      ),
                    ),
                    Text(
                      formatRupiah(selectedPoint.netAmount),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: _primaryColor,
                      ),
                    ),
                  ],
                ),
              ),
            SizedBox(
              height: 165,
              child: _EarningsBarChart(
                points: r.chart,
                selectedIndex: _selectedBarIndex,
                onSelect: (idx) => setState(() {
                  _selectedBarIndex = _selectedBarIndex == idx ? null : idx;
                }),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDeliveryStatsCard(CourierEarningsReportV1 r) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Statistik Pengiriman & Keuangan',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: _secondaryColor,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _statBox(
                  'Pesanan Selesai (Periode)',
                  '${r.periodCompletedOrdersCount}',
                  Icons.check_circle_outline_rounded,
                  const Color(0xFF15803D),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _statBox(
                  'Hasilkan Pendapatan',
                  '${r.periodEarningOrdersCount}',
                  Icons.monetization_on_outlined,
                  _primaryColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _statBox(
                  'Total Pesanan Selesai',
                  '${r.completedOrdersCount}',
                  Icons.local_shipping_outlined,
                  _tertiaryColor,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _statBox(
                  'Total Penarikan Berhasil',
                  formatRupiah(r.totalWithdrawn),
                  Icons.account_balance_outlined,
                  _secondaryColor,
                ),
              ),
            ],
          ),
          const Divider(height: 22, color: Color(0xFFF1F5F9)),
          _breakdownRow('Pendapatan Kotor Periode', formatRupiah(r.periodGrossEarnings)),
          const SizedBox(height: 6),
          _breakdownRow(
            'Potongan Komisi (${r.commissionRatePercent.toStringAsFixed(0)}%)',
            '- ${formatRupiah(r.periodCommission)}',
            valueColor: const Color(0xFFDC2626),
          ),
          const SizedBox(height: 6),
          _breakdownRow(
            'Pendapatan Bersih Periode',
            formatRupiah(r.periodNetEarnings),
            isBold: true,
            valueColor: const Color(0xFF15803D),
          ),
        ],
      ),
    );
  }

  Widget _statBox(String label, String value, IconData icon, Color accent) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _neutralBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: accent),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10.5,
              color: Color(0xFF64748B),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _breakdownRow(
    String label,
    String value, {
    bool isBold = false,
    Color? valueColor,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
            color: isBold ? _secondaryColor : const Color(0xFF64748B),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: isBold ? FontWeight.w800 : FontWeight.w700,
            color: valueColor ?? _secondaryColor,
          ),
        ),
      ],
    );
  }

  Widget _buildHistorySection(CourierEarningsReportV1 r) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              Expanded(
                child: _historyTabButton(
                  label: 'Riwayat Pendapatan (${r.earningsHistory.length})',
                  active: _activeHistoryTab == 0,
                  onTap: () => setState(() => _activeHistoryTab = 0),
                ),
              ),
              Expanded(
                child: _historyTabButton(
                  label: 'Riwayat Penarikan (${r.withdrawalsHistory.length})',
                  active: _activeHistoryTab == 1,
                  onTap: () => setState(() => _activeHistoryTab = 1),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (_activeHistoryTab == 0)
          _buildEarningsList(r.earningsHistory)
        else
          _buildWithdrawalsList(r.withdrawalsHistory),
      ],
    );
  }

  Widget _historyTabButton({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: active ? _secondaryColor : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: active ? Colors.white : const Color(0xFF64748B),
          ),
        ),
      ),
    );
  }

  Widget _buildEarningsList(List<CourierEarningReportItem> items) {
    if (items.isEmpty) {
      return _emptyListCard(
        icon: Icons.receipt_long_outlined,
        title: 'Belum ada riwayat pendapatan',
        subtitle: 'Tidak ada pesanan selesai yang menghasilkan pendapatan pada periode ini.',
      );
    }

    return Column(
      children: items.map((e) {
        final dateText = e.earnedAt != null
            ? DateFormat('dd MMM yyyy, HH:mm').format(e.earnedAt!.toLocal())
            : '-';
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
                      e.trackingNumber.isNotEmpty
                          ? e.trackingNumber
                          : 'Order #${e.orderId ?? '-'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: _secondaryColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  WalletStatusChip(status: e.status),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Kotor ${formatRupiah(e.grossAmount)} • Komisi ${formatRupiah(e.commissionAmount)}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  Text(
                    '+ ${formatRupiah(e.netAmount)}',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF15803D),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                dateText,
                style: const TextStyle(fontSize: 10.5, color: Color(0xFF94A3B8)),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildWithdrawalsList(List<CourierWithdrawalReportItem> items) {
    if (items.isEmpty) {
      return _emptyListCard(
        icon: Icons.account_balance_wallet_outlined,
        title: 'Belum ada riwayat penarikan',
        subtitle: 'Transaksi penarikan saldo Anda pada periode ini akan muncul di sini.',
      );
    }

    return Column(
      children: items.map((w) {
        final dateText = w.createdAt != null
            ? DateFormat('dd MMM yyyy, HH:mm').format(w.createdAt!.toLocal())
            : '-';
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
                      '${w.channel}${w.accountMasked != null && w.accountMasked!.isNotEmpty ? ' • ${w.accountMasked}' : ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: _secondaryColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  WalletStatusChip(status: w.status),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    w.reference.isNotEmpty ? w.reference : 'Penarikan Saldo',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  Text(
                    '- ${formatRupiah(w.amount)}',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: _secondaryColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    dateText,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                  if (w.fee > 0)
                    Text(
                      'Biaya admin ${formatRupiah(w.fee)}',
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: Color(0xFF64748B),
                      ),
                    ),
                ],
              ),
              if (w.failureReason != null && w.failureReason!.trim().isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  w.failureReason!,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: Color(0xFFDC2626),
                  ),
                ),
              ],
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _emptyListCard({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          Icon(icon, size: 38, color: const Color(0xFFCBD5E1)),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: _secondaryColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }
}

class _EarningsBarChart extends StatelessWidget {
  final List<CourierEarningsChartPoint> points;
  final int? selectedIndex;
  final ValueChanged<int> onSelect;

  const _EarningsBarChart({
    required this.points,
    required this.selectedIndex,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final maxNet = points.fold<int>(0, (prev, p) => math.max(prev, p.netAmount));
    final effectiveMax = maxNet > 0 ? maxNet : 1;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(points.length, (i) {
        final pt = points[i];
        final ratio = (pt.netAmount / effectiveMax).clamp(0.0, 1.0);
        final isSelected = selectedIndex == i;
        final barHeight = pt.netAmount > 0 ? math.max(8.0, 118.0 * ratio) : 4.0;

        return Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onSelect(i),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (pt.netAmount > 0)
                    Text(
                      _shortRp(pt.netAmount),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: isSelected
                            ? const Color(0xFFFF5A00)
                            : const Color(0xFF64748B),
                      ),
                    ),
                  const SizedBox(height: 4),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    width: double.infinity,
                    constraints: const BoxConstraints(maxWidth: 28),
                    height: barHeight,
                    decoration: BoxDecoration(
                      color: pt.netAmount == 0
                          ? const Color(0xFFE2E8F0)
                          : (isSelected
                              ? const Color(0xFF0095FC)
                              : const Color(0xFFFF5A00)),
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(6),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    pt.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight:
                          isSelected ? FontWeight.w800 : FontWeight.w600,
                      color: isSelected
                          ? const Color(0xFF111827)
                          : const Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }

  String _shortRp(int amount) {
    if (amount >= 1000000) {
      return '${(amount / 1000000).toStringAsFixed(1)}jt';
    }
    if (amount >= 1000) {
      return '${(amount / 1000).round()}rb';
    }
    return '$amount';
  }
}
