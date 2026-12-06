import 'package:flutter/material.dart';

import 'package:city_courierapp/core/utils/currency_format.dart';
import 'package:city_courierapp/models/wallet/wallet_models.dart';
import 'package:city_courierapp/services/wallet/courier_income_calculator.dart';

class CourierIncomeCalendarCard extends StatefulWidget {
  final DateTimeRange selectedRange;
  final Map<String, CourierCalendarDaySummary> calendarDays;
  final DateTime todayWib;
  final int selectedNetEarnings;
  final int selectedOrdersCount;
  final ValueChanged<DateTimeRange> onRangeSelected;

  const CourierIncomeCalendarCard({
    super.key,
    required this.selectedRange,
    required this.calendarDays,
    required this.todayWib,
    required this.selectedNetEarnings,
    required this.selectedOrdersCount,
    required this.onRangeSelected,
  });

  @override
  State<CourierIncomeCalendarCard> createState() =>
      _CourierIncomeCalendarCardState();
}

class _CourierIncomeCalendarCardState extends State<CourierIncomeCalendarCard> {
  static const Color _primary = Color(0xFFFF5A00);
  static const Color _ink = Color(0xFF111827);
  static const Color _muted = Color(0xFF64748B);
  static const Color _green = Color(0xFF16A34A);

  late int _viewYear;
  late int _viewMonth;
  bool _rangeMode = false;
  DateTime? _rangeAnchor;

  @override
  void initState() {
    super.initState();
    final start = CourierIncomeCalculator.toWib(widget.selectedRange.start);
    final end = CourierIncomeCalculator.toWib(widget.selectedRange.end);
    _viewYear = start.year;
    _viewMonth = start.month;
    _rangeMode =
        !CourierIncomeCalculator.isSameWibDay(
          widget.selectedRange.start,
          widget.selectedRange.end,
        ) &&
        !(start.year == end.year && start.month == end.month && start.day == end.day);
  }

  void _changeMonth(int delta) {
    final next = DateTime.utc(_viewYear, _viewMonth + delta, 1);
    setState(() {
      _viewYear = next.year;
      _viewMonth = next.month;
    });
  }

  void _jumpToToday() {
    final t = widget.todayWib;
    setState(() {
      _viewYear = t.year;
      _viewMonth = t.month;
      _rangeAnchor = null;
    });
    final todayDay = DateTime(t.year, t.month, t.day);
    widget.onRangeSelected(DateTimeRange(start: todayDay, end: todayDay));
  }

  Future<void> _pickMonthYear() async {
    int tempYear = _viewYear;
    int tempMonth = _viewMonth;
    final picked = await showDialog<(int, int)>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text(
            'Pilih Bulan & Tahun',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          content: SizedBox(
            width: 300,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      onPressed: () => setDialogState(() => tempYear--),
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Text(
                      '$tempYear',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    IconButton(
                      onPressed: tempYear >= widget.todayWib.year + 1
                          ? null
                          : () => setDialogState(() => tempYear++),
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                GridView.builder(
                  shrinkWrap: true,
                  itemCount: 12,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    childAspectRatio: 2.1,
                    mainAxisSpacing: 6,
                    crossAxisSpacing: 6,
                  ),
                  itemBuilder: (_, idx) {
                    final m = idx + 1;
                    final selected = m == tempMonth;
                    return InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => Navigator.pop(ctx, (tempYear, m)),
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: selected ? _primary : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: selected
                                ? _primary
                                : const Color(0xFFE2E8F0),
                          ),
                        ),
                        child: Text(
                          CourierIncomeCalculator.shortMonthName(m),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: selected ? Colors.white : _ink,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (picked != null && mounted) {
      setState(() {
        _viewYear = picked.$1;
        _viewMonth = picked.$2;
      });
    }
  }

  void _onDayTap(DateTime tappedDate) {
    if (!_rangeMode) {
      setState(() => _rangeAnchor = null);
      widget.onRangeSelected(
        DateTimeRange(start: tappedDate, end: tappedDate),
      );
      return;
    }

    if (_rangeAnchor == null) {
      setState(() => _rangeAnchor = tappedDate);
      widget.onRangeSelected(
        DateTimeRange(start: tappedDate, end: tappedDate),
      );
    } else {
      final a = _rangeAnchor!;
      final start = tappedDate.isBefore(a) ? tappedDate : a;
      final end = tappedDate.isBefore(a) ? a : tappedDate;
      setState(() => _rangeAnchor = null);
      widget.onRangeSelected(DateTimeRange(start: start, end: end));
    }
  }

  @override
  Widget build(BuildContext context) {
    final firstOfMonth = DateTime.utc(_viewYear, _viewMonth, 1);
    final daysInMonth = DateTime.utc(_viewYear, _viewMonth + 1, 0).day;
    final leadingEmpty = firstOfMonth.weekday - 1; // Monday = 0
    final totalCells = ((leadingEmpty + daysInMonth + 6) ~/ 7) * 7;

    final selStartWib = CourierIncomeCalculator.toWib(
      widget.selectedRange.start,
    );
    final selEndWib = CourierIncomeCalculator.toWib(widget.selectedRange.end);
    final startDay = DateTime.utc(
      selStartWib.year,
      selStartWib.month,
      selStartWib.day,
    );
    final endDay = DateTime.utc(selEndWib.year, selEndWib.month, selEndWib.day);

    final isSingle = startDay == endDay;
    final selectedLabel = isSingle
        ? CourierIncomeCalculator.formatFullDateWib(widget.selectedRange.start)
        : '${CourierIncomeCalculator.formatShortDateWib(widget.selectedRange.start)} - ${CourierIncomeCalculator.formatShortDateWib(widget.selectedRange.end)}';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: _ink.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top header: Bulan/Tahun + Navigasi + Hari Ini
          Row(
            children: [
              InkWell(
                key: const Key('calendar_month_year_picker'),
                onTap: _pickMonthYear,
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        CourierIncomeCalculator.monthYearLabel(
                          _viewYear,
                          _viewMonth,
                        ),
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: _ink,
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 18,
                        color: _ink,
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              TextButton(
                key: const Key('calendar_today_button'),
                onPressed: _jumpToToday,
                style: TextButton.styleFrom(
                  foregroundColor: _primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  backgroundColor: const Color(0xFFFFF4ED),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  'Hari Ini',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 4),
              _navBtn(
                key: const Key('calendar_prev_month'),
                icon: Icons.chevron_left_rounded,
                onTap: () => _changeMonth(-1),
              ),
              const SizedBox(width: 2),
              _navBtn(
                key: const Key('calendar_next_month'),
                icon: Icons.chevron_right_rounded,
                onTap: () => _changeMonth(1),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Mode satu tanggal vs rentang tanggal
          Row(
            children: [
              _modeChip('Satu Tanggal', !_rangeMode, () {
                setState(() {
                  _rangeMode = false;
                  _rangeAnchor = null;
                });
                final single = DateTime(
                  selStartWib.year,
                  selStartWib.month,
                  selStartWib.day,
                );
                widget.onRangeSelected(
                  DateTimeRange(start: single, end: single),
                );
              }),
              const SizedBox(width: 8),
              _modeChip('Rentang Tanggal', _rangeMode, () {
                setState(() {
                  _rangeMode = true;
                  _rangeAnchor = null;
                });
              }),
            ],
          ),
          const SizedBox(height: 10),

          // Nama hari
          const Row(
            children: [
              _WeekdayLabel('Sen'),
              _WeekdayLabel('Sel'),
              _WeekdayLabel('Rab'),
              _WeekdayLabel('Kam'),
              _WeekdayLabel('Jum'),
              _WeekdayLabel('Sab'),
              _WeekdayLabel('Min'),
            ],
          ),
          const SizedBox(height: 6),

          // Grid Tanggal
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: totalCells,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              childAspectRatio: 0.92,
              mainAxisSpacing: 4,
              crossAxisSpacing: 3,
            ),
            itemBuilder: (_, idx) {
              final dayNum = idx - leadingEmpty + 1;
              if (dayNum < 1 || dayNum > daysInMonth) {
                return const SizedBox.shrink();
              }

              final cellUtc = DateTime.utc(_viewYear, _viewMonth, dayNum);
              final cellLocal = DateTime(_viewYear, _viewMonth, dayNum);
              final dateKey =
                  '$_viewYear-${_viewMonth.toString().padLeft(2, '0')}-${dayNum.toString().padLeft(2, '0')}';
              final dayData = widget.calendarDays[dateKey];
              final hasTx = dayData != null && dayData.ordersCount > 0;

              final isStart = cellUtc == startDay;
              final isEnd = cellUtc == endDay;
              final inRange = !cellUtc.isBefore(startDay) && !cellUtc.isAfter(endDay);
              final isEndpoint = isStart || isEnd;
              final isToday =
                  _viewYear == widget.todayWib.year &&
                  _viewMonth == widget.todayWib.month &&
                  dayNum == widget.todayWib.day;

              return InkWell(
                key: Key('calendar_day_$dateKey'),
                onTap: () => _onDayTap(cellLocal),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  decoration: BoxDecoration(
                    color: isEndpoint
                        ? _primary
                        : (inRange
                              ? const Color(0xFFFFF4ED)
                              : Colors.transparent),
                    borderRadius: BorderRadius.circular(10),
                    border: isToday && !isEndpoint
                        ? Border.all(color: _primary, width: 1.2)
                        : null,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$dayNum',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: isEndpoint || isToday
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: isEndpoint ? Colors.white : _ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      if (hasTx)
                        Text(
                          _compactDayAmount(dayData.netAmount),
                          maxLines: 1,
                          overflow: TextOverflow.clip,
                          style: TextStyle(
                            fontSize: 8.2,
                            fontWeight: FontWeight.w700,
                            color: isEndpoint ? Colors.white : _green,
                          ),
                        )
                      else
                        const SizedBox(height: 10),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 10),

          // Ringkasan tanggal yang dipilih
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.event_available_rounded,
                  size: 18,
                  color: _primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        selectedLabel,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _ink,
                        ),
                      ),
                      Text(
                        '${widget.selectedOrdersCount} Order Selesai',
                        style: const TextStyle(fontSize: 11, color: _muted),
                      ),
                    ],
                  ),
                ),
                Text(
                  formatRupiah(widget.selectedNetEarnings),
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: _green,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _navBtn({
    Key? key,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      key: key,
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Icon(icon, size: 18, color: _ink),
      ),
    );
  }

  Widget _modeChip(String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? const Color(0xFFFFF4ED) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: active ? _primary : const Color(0xFFE2E8F0),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: active ? _primary : _muted,
          ),
        ),
      ),
    );
  }

  static String _compactDayAmount(int amount) {
    if (amount >= 1000000) {
      return '${(amount / 1000000).toStringAsFixed(1)}jt';
    }
    if (amount >= 1000) {
      return '${(amount / 1000).round()}rb';
    }
    return '$amount';
  }
}

class _WeekdayLabel extends StatelessWidget {
  final String label;

  const _WeekdayLabel(this.label);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: Color(0xFF64748B),
        ),
      ),
    );
  }
}
