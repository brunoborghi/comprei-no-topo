import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'cnt_chart_container.dart';

class ProgressBar extends StatelessWidget {
  final double value;
  final Color color;
  final double height;
  final double? marker;
  const ProgressBar({
    super.key,
    required this.value,
    required this.color,
    this.height = 8,
    this.marker,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.cnt;
    final tone = t.tone(color);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.clamp(0, 1).toDouble()),
      duration: const Duration(milliseconds: 950),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => LayoutBuilder(
        builder: (context, c) {
          final w = c.maxWidth;
          return SizedBox(
            height: height + (marker != null ? 6 : 0),
            child: Stack(
              alignment: Alignment.centerLeft,
              clipBehavior: Clip.none,
              children: [
                Container(
                  height: height,
                  decoration: BoxDecoration(
                    color: t.borderSubtle,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                Container(
                  width: w * v,
                  height: height,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [tone.withValues(alpha: .75), tone],
                    ),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                if (marker != null)
                  Positioned(
                    left: (w * marker!.clamp(0, 1)) - 1.5,
                    child: Container(
                      width: 3,
                      height: height + 6,
                      decoration: BoxDecoration(
                        color: t.textPrimary,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Linha sem grade. Tooltip do tema e figuras tabulares.
class Sparkline extends StatelessWidget {
  final List<double> values;
  final Color color;
  final double height;
  final String Function(int i, double v)? label;
  const Sparkline(
    this.values, {
    super.key,
    required this.color,
    this.height = 38,
    this.label,
  });

  @override
  Widget build(BuildContext context) {
    if (values.length < 2) return SizedBox(height: height);
    final t = context.cnt;
    final tone = t.tone(color);
    final mn = values.reduce(math.min), mx = values.reduce(math.max);
    final pad = (mx - mn).abs() < 1e-9 ? 1.0 : (mx - mn) * .12;
    return SizedBox(
      height: height,
      child: LineChart(
        LineChartData(
          minY: mn - pad,
          maxY: mx + pad,
          gridData: const FlGridData(show: false),
          titlesData: const FlTitlesData(show: false),
          borderData: FlBorderData(show: false),
          lineTouchData: LineTouchData(
            enabled: label != null,
            handleBuiltInTouches: true,
            getTouchedSpotIndicator: (bar, idx) => idx
                .map(
                  (_) => TouchedSpotIndicatorData(
                    FlLine(
                      color: tone.withValues(alpha: .5),
                      strokeWidth: 1,
                      dashArray: [3, 3],
                    ),
                    FlDotData(
                      getDotPainter: (s, a, b, c) => FlDotCirclePainter(
                        radius: 3.5,
                        color: tone,
                        strokeWidth: 2,
                        strokeColor: t.surfaceCard,
                      ),
                    ),
                  ),
                )
                .toList(),
            touchTooltipData: CntChartContainer.line(
              theme: t,
              items: (spots) => spots
                  .map(
                    (s) => LineTooltipItem(
                      label!(s.x.toInt(), s.y),
                      CntChartContainer.style(t, size: 10.5),
                    ),
                  )
                  .toList(),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: [
                for (var i = 0; i < values.length; i++)
                  FlSpot(i.toDouble(), values[i]),
              ],
              isCurved: true,
              curveSmoothness: .3,
              preventCurveOverShooting: true,
              color: tone,
              barWidth: 2.2,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  colors: [
                    tone.withValues(alpha: .35),
                    tone.withValues(alpha: 0),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ],
        ),
        duration: const Duration(milliseconds: 400),
      ),
    );
  }
}
