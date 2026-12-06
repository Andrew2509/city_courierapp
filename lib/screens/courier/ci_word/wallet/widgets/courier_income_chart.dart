import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:city_courierapp/core/utils/currency_format.dart';
import 'package:city_courierapp/models/wallet/wallet_models.dart';

class CourierIncomeChartCard extends StatefulWidget {
  final String title;
  final List<CourierEarningsChartPoint> points;
  final bool hasData;
  final bool useAreaLineChart;

  const CourierIncomeChartCard({
    super.key,
    required this.title,
    required this.points,
    required this.hasData,
    this.useAreaLineChart = false,
  });

  @override
  State<CourierIncomeChartCard> createState() => _CourierIncomeChartCardState();
}

class _CourierIncomeChartCardState extends State<CourierIncomeChartCard> {
  static const Color _primary = Color(0xFFFF5A00);
  static const Color _ink = Color(0xFF111827);
  static const Color _muted = Color(0xFF64748B);
  static const Color _border = Color(0xFFE2E8F0);

  int? _selectedIndex;

  @override
  void didUpdateWidget(covariant CourierIncomeChartCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.points != widget.points || oldWidget.title != widget.title) {
      _selectedIndex = _defaultPeakIndex(widget.points);
    }
  }

  @override
  void initState() {
    super.initState();
    _selectedIndex = _defaultPeakIndex(widget.points);
  }

  static int? _defaultPeakIndex(List<CourierEarningsChartPoint> pts) {
    if (pts.isEmpty) return null;
    int? bestIdx;
    int bestVal = 0;
    for (int i = 0; i < pts.length; i++) {
      if (pts[i].netAmount > bestVal) {
        bestVal = pts[i].netAmount;
        bestIdx = i;
      }
    }
    return bestIdx;
  }

  List<CourierEarningsChartPoint> get _displayPoints {
    final pts = widget.points;
    if (pts.length != 24 || widget.useAreaLineChart) return pts;
    // Untuk grafik 24 jam ("Hari Ini"), tampilkan jendela jam aktif agar batang lebar & terbaca jelas.
    int firstNonZero = 23;
    int lastNonZero = 0;
    bool any = false;
    for (int i = 0; i < pts.length; i++) {
      if (pts[i].netAmount > 0 || pts[i].ordersCount > 0) {
        any = true;
        if (i < firstNonZero) firstNonZero = i;
        if (i > lastNonZero) lastNonZero = i;
      }
    }
    if (!any) return pts.sublist(8, 20);
    final start = math.min(8, firstNonZero).clamp(0, 12);
    final end = (math.max(19, lastNonZero) + 1).clamp(start + 8, 24);
    return pts.sublist(start, end);
  }

  @override
  Widget build(BuildContext context) {
    final display = _displayPoints;
    final hasValidData =
        widget.hasData &&
        display.any((p) => p.netAmount > 0 || p.ordersCount > 0);

    final activeIdx = (_selectedIndex != null &&
            _selectedIndex! >= 0 &&
            _selectedIndex! < display.length)
        ? _selectedIndex
        : _defaultPeakIndex(display);

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _border),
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
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.title,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: _ink,
                  ),
                ),
              ),
              if (hasValidData && activeIdx != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${display[activeIdx].label} • ${formatRupiah(display[activeIdx].netAmount)}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (!hasValidData)
            Container(
              key: const Key('income_chart_empty_state'),
              height: 128,
              width: double.infinity,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.bar_chart_rounded, size: 28, color: _muted),
                  SizedBox(height: 6),
                  Text(
                    'Belum ada transaksi pendapatan pada periode ini',
                    style: TextStyle(fontSize: 12, color: _muted),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          else
            _buildChartBody(display, activeIdx),
        ],
      ),
    );
  }

  Widget _buildChartBody(
    List<CourierEarningsChartPoint> display,
    int? activeIdx,
  ) {
    final maxVal = display.fold<int>(
      0,
      (prev, e) => math.max(prev, e.netAmount),
    );
    final safeMax = maxVal > 0 ? maxVal : 10000;

    return SizedBox(
      height: 158,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 36,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 22),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _yTick(_compactYLabel(safeMax)),
                  _yTick(_compactYLabel((safeMax * 0.66).round())),
                  _yTick(_compactYLabel((safeMax * 0.33).round())),
                  _yTick('0'),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: widget.useAreaLineChart
                ? _buildAreaLineChart(display, safeMax, activeIdx)
                : _buildBarChart(display, safeMax, activeIdx),
          ),
        ],
      ),
    );
  }

  Widget _buildBarChart(
    List<CourierEarningsChartPoint> display,
    int safeMax,
    int? activeIdx,
  ) {
    final showEveryNth = display.length <= 12 ? 1 : (display.length / 6).ceil();

    return LayoutBuilder(
      builder: (context, constraints) {
        return Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(
                        4,
                        (_) => const Divider(
                          height: 1,
                          thickness: 0.8,
                          color: Color(0xFFF1F5F9),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: List.generate(display.length, (i) {
                      final item = display[i];
                      final isSelected = activeIdx == i;
                      final ratio = (item.netAmount / safeMax).clamp(0.0, 1.0);
                      final barHeight = item.netAmount > 0
                          ? math.max(8.0, ratio * 112.0)
                          : 4.0;

                      return Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => setState(() => _selectedIndex = i),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2.5),
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                height: barHeight,
                                decoration: BoxDecoration(
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(6),
                                  ),
                                  gradient: item.netAmount <= 0
                                      ? null
                                      : LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: isSelected
                                              ? const [_primary, Color(0xFFFF8C42)]
                                              : const [
                                                  Color(0xFFFF9A52),
                                                  Color(0xFFFFC89E),
                                                ],
                                        ),
                                  color: item.netAmount <= 0
                                      ? const Color(0xFFE2E8F0)
                                      : null,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 16,
              child: Row(
                children: List.generate(display.length, (i) {
                  final showLabel = i % showEveryNth == 0 || i == activeIdx;
                  return Expanded(
                    child: Text(
                      showLabel ? display[i].label : '',
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.clip,
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: activeIdx == i
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: activeIdx == i ? _primary : _muted,
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildAreaLineChart(
    List<CourierEarningsChartPoint> display,
    int safeMax,
    int? activeIdx,
  ) {
    final step = math.max(1, (display.length / 6).floor());
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        void handleTouch(Offset localPos) {
          if (display.isEmpty || width <= 0) return;
          final idx = display.length == 1
              ? 0
              : ((localPos.dx / width) * (display.length - 1))
                    .round()
                    .clamp(0, display.length - 1);
          setState(() => _selectedIndex = idx);
        }

        return Column(
          children: [
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) => handleTouch(d.localPosition),
                onHorizontalDragUpdate: (d) => handleTouch(d.localPosition),
                child: CustomPaint(
                  size: Size(width, 130),
                  painter: _AreaLineChartPainter(
                    points: display,
                    maxVal: safeMax,
                    selectedIndex: activeIdx,
                    lineColor: _primary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 16,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (int i = 0; i < display.length; i += step)
                    Text(
                      display[i].label,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: activeIdx == i
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: activeIdx == i ? _primary : _muted,
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _yTick(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 9.5,
        color: _muted,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  static String _compactYLabel(int value) {
    if (value >= 1000000) {
      final m = value / 1000000;
      return m == m.roundToDouble()
          ? '${m.toStringAsFixed(0)}M'
          : '${m.toStringAsFixed(1)}M';
    }
    if (value >= 1000) {
      return '${(value / 1000).round()}K';
    }
    return '$value';
  }
}

class _AreaLineChartPainter extends CustomPainter {
  final List<CourierEarningsChartPoint> points;
  final int maxVal;
  final int? selectedIndex;
  final Color lineColor;

  _AreaLineChartPainter({
    required this.points,
    required this.maxVal,
    required this.selectedIndex,
    required this.lineColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    final gridPaint = Paint()
      ..color = const Color(0xFFF1F5F9)
      ..strokeWidth = 1;
    for (int g = 0; g < 4; g++) {
      final y = (size.height / 3) * g;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final coords = <Offset>[];
    final count = points.length;
    final topPad = 10.0;
    final usableHeight = math.max(10.0, size.height - topPad - 4);
    for (int i = 0; i < count; i++) {
      final x = count == 1 ? size.width / 2 : (i / (count - 1)) * size.width;
      final ratio = (points[i].netAmount / maxVal).clamp(0.0, 1.0);
      final y = topPad + (1.0 - ratio) * usableHeight;
      coords.add(Offset(x, y));
    }

    final linePath = Path()..moveTo(coords.first.dx, coords.first.dy);
    for (int i = 1; i < coords.length; i++) {
      final prev = coords[i - 1];
      final curr = coords[i];
      final midX = (prev.dx + curr.dx) / 2;
      linePath.cubicTo(midX, prev.dy, midX, curr.dy, curr.dx, curr.dy);
    }

    final fillPath = Path.from(linePath)
      ..lineTo(coords.last.dx, size.height)
      ..lineTo(coords.first.dx, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          lineColor.withValues(alpha: 0.28),
          lineColor.withValues(alpha: 0.02),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(fillPath, fillPaint);

    final linePaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(linePath, linePaint);

    if (selectedIndex != null &&
        selectedIndex! >= 0 &&
        selectedIndex! < coords.length) {
      final pt = coords[selectedIndex!];
      canvas.drawCircle(
        pt,
        6,
        Paint()..color = lineColor.withValues(alpha: 0.22),
      );
      canvas.drawCircle(pt, 4, Paint()..color = lineColor);
      canvas.drawCircle(pt, 2, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant _AreaLineChartPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.maxVal != maxVal ||
        oldDelegate.selectedIndex != selectedIndex;
  }
}
