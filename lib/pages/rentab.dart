import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../empty_copy.dart';
import '../bench.dart';
import '../format.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';

const benchNames = ['Carteira', 'CDI', 'IPCA', 'IBOV', 'IFIX', 'IVVB11'];

const _windows = [
  ('1M', 1),
  ('3M', 3),
  ('6M', 6),
  ('1A', 12),
  ('2A', 24),
  ('5A', 60),
  ('TUDO', 0),
];

/// Rentabilidade acumulada da carteira vs. CDI, IPCA, IBOV, IFIX e IVVB11 (fl_chart).
class RentabCard extends StatefulWidget {
  const RentabCard({super.key});
  @override
  State<RentabCard> createState() => _RentabCardState();
}

class _RentabCardState extends State<RentabCard> {
  int win = 0; // 0 = TUDO
  final visible = <String>{'Carteira', 'CDI', 'IPCA', 'IBOV', 'IFIX', 'IVVB11'};

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final p = context.cnt;
    final b = st.bench;
    if (b == null) {
      return CntSectionCard(
        child: Text(
          'Séries de benchmarks indisponíveis',
          style: TextStyle(color: p.muted),
        ),
      );
    }
    final n = b.length;
    final base = win == 0 ? 0 : math.max(0, n - 1 - win);
    final idx = [for (var i = base; i < n; i++) i];
    final keys = benchNames.where((k) => b.series.containsKey(k)).toList();
    double re(String k, int i) => b.ret(k, base, i);
    final finals = {for (final k in keys) k: re(k, n - 1)};
    final shown = keys.where(visible.contains).toList();
    var mn = 0.0, mx = 0.0;
    for (final k in shown) {
      for (final i in idx) {
        final v = re(k, i);
        mn = math.min(mn, v);
        mx = math.max(mx, v);
      }
    }
    final span = math.max(1.0, mx - mn);
    final step = _niceStep(span / 4);
    final minY = (mn / step).floorToDouble() * step;
    final maxY =
        (mx / step).ceilToDouble() * step + (mx % step == 0 ? step * .2 : 0);
    final carteira = finals['Carteira'] ?? 0;
    final cdi = finals['CDI'];
    final wide = MediaQuery.sizeOf(context).width >= 900;

    LineChartBarData bar(String k) {
      final c = p.series(k);
      final isC = k == 'Carteira';
      return LineChartBarData(
        spots: [
          for (var j = 0; j < idx.length; j++)
            FlSpot(j.toDouble(), re(k, idx[j])),
        ],
        isCurved: true,
        curveSmoothness: .22,
        preventCurveOverShooting: true,
        color: c,
        barWidth: isC ? 3.2 : 1.8,
        isStrokeCapRound: true,
        dashArray: k == 'IPCA' ? [5, 4] : null,
        dotData: FlDotData(
          show: true,
          checkToShowDot: (s, d) => s.x == (idx.length - 1).toDouble(),
          getDotPainter: (s, a, bb, i) => FlDotCirclePainter(
            radius: isC ? 4.5 : 3,
            color: c,
            strokeWidth: 2,
            strokeColor: p.card,
          ),
        ),
        shadow: isC
            ? Shadow(color: c.withValues(alpha: .35), blurRadius: 8)
            : const Shadow(color: Colors.transparent),
        belowBarData: BarAreaData(
          show: isC,
          gradient: LinearGradient(
            colors: [c.withValues(alpha: .28), c.withValues(alpha: 0)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
      );
    }

    // Carteira por último para ficar por cima.
    final order = [
      ...shown.where((k) => k != 'Carteira'),
      if (shown.contains('Carteira')) 'Carteira',
    ];
    final labelEvery = math.max(1, (idx.length / (wide ? 7 : 4)).ceil());

    return CntSectionCard(
      accent: kEmerald,
      glow: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SectionHeader(
                  'Rentabilidade Acumulada vs Benchmarks',
                  subtitle:
                      'Desde ${b.startLabel(base)} · composição geométrica mensal',
                  icon: Icons.insights_rounded,
                  color: kEmerald,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 14,
            runSpacing: 8,
            children: [
              Text(
                pct(carteira, d: 2, sign: true),
                style: numStyle(
                  context,
                  size: 32,
                  w: FontWeight.w800,
                  color: carteira >= 0 ? p.positive : p.negative,
                ),
              ),
              if (cdi != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Text(
                    '${pct(carteira - cdi, d: 2, sign: true)} vs CDI · ${cdi.abs() > 0.01 ? '${dec(carteira / cdi * 100, 0)}% do CDI' : ''}',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: p.muted,
                      fontFeatures: tnum,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: p.surfaceElevated,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: p.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final w in _windows)
                    GestureDetector(
                      onTap: () => setState(() => win = w.$2),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: win == w.$2 ? p.brandCobalt : null,
                          borderRadius: BorderRadius.circular(9),
                          boxShadow: win == w.$2
                              ? [
                                  BoxShadow(
                                    color: p.brandCobalt.withValues(alpha: .35),
                                    blurRadius: 10,
                                  ),
                                ]
                              : null,
                        ),
                        child: Text(
                          w.$1,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: win == w.$2
                                ? p.onFill(p.brandCobalt)
                                : p.muted,
                            letterSpacing: .2,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [for (final k in keys) _chip(context, k, finals[k]!)],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: wide ? 300 : 240,
            child: shown.isEmpty
                ? CntEmptyState(
                    title: emptySerieGrafico.title,
                    subtitle: emptySerieGrafico.subtitle,
                    actionLabel: emptySerieGrafico.action,
                    onAction: () => setState(() => visible.addAll(keys)),
                    icon: Icons.show_chart_rounded,
                  )
                : LineChart(
                    LineChartData(
                      minX: 0,
                      maxX: (idx.length - 1) + math.max(.15, idx.length * .012),
                      minY: minY,
                      maxY: maxY,
                      clipData: const FlClipData.none(),
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: step,
                        getDrawingHorizontalLine: (v) =>
                            CntChartContainer.grid(p, zero: v == 0),
                      ),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 46,
                            interval: step,
                            getTitlesWidget: (v, m) =>
                                (v - m.min).abs() < 1e-9 &&
                                    v != 0 &&
                                    m.max - m.min > step * 2
                                ? const SizedBox()
                                : Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: Text(
                                      '${dec(v, step < 1 ? 1 : 0)}%',
                                      textAlign: TextAlign.right,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        color: p.faint,
                                        fontFeatures: tnum,
                                      ),
                                    ),
                                  ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 26,
                            interval: 1,
                            getTitlesWidget: (v, m) {
                              final j = v.toInt();
                              if (v != v.roundToDouble() ||
                                  j < 0 ||
                                  j >= idx.length) {
                                return const SizedBox();
                              }
                              final last = idx.length - 1;
                              if (j != last && (last - j) % labelEvery != 0) {
                                return const SizedBox();
                              }
                              if (j != last && last - j < labelEvery * .6) {
                                return const SizedBox();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  b.label(idx[j]),
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: p.faint,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      lineTouchData: LineTouchData(
                        handleBuiltInTouches: true,
                        getTouchedSpotIndicator: (bar, ids) => ids
                            .map(
                              (_) => TouchedSpotIndicatorData(
                                FlLine(
                                  color: p.muted.withValues(alpha: .45),
                                  strokeWidth: 1,
                                  dashArray: [3, 3],
                                ),
                                FlDotData(
                                  getDotPainter: (s, a, bb, i) =>
                                      FlDotCirclePainter(
                                        radius: 4,
                                        color: bb.color ?? p.positive,
                                        strokeWidth: 2,
                                        strokeColor: p.surfaceCard,
                                      ),
                                ),
                              ),
                            )
                            .toList(),
                        touchTooltipData: CntChartContainer.line(
                          theme: p,
                          items: (spots) {
                            if (spots.isEmpty) return [];
                            final j = spots.first.x.toInt();
                            final rows = [
                              for (final s in spots) (order[s.barIndex], s.y),
                            ]..sort((a, c) => c.$2.compareTo(a.$2));
                            final head = LineTooltipItem(
                              '${b.label(idx[j], short: false)}\n',
                              CntChartContainer.style(
                                p,
                                weight: FontWeight.w700,
                                color: p.textSecondary,
                                height: 1.6,
                              ),
                              textAlign: TextAlign.left,
                              children: [
                                for (final r in rows)
                                  TextSpan(
                                    text:
                                        '● ${r.$1.padRight(9)} ${pct(r.$2, d: 2, sign: true)}\n',
                                    style: CntChartContainer.style(
                                      p,
                                      size: 12,
                                      weight: r.$1 == 'Carteira'
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                      color: p.series(r.$1),
                                      height: 1.5,
                                    ),
                                  ),
                              ],
                            );
                            return [
                              head,
                              for (var i = 1; i < spots.length; i++) null,
                            ];
                          },
                        ),
                      ),
                      lineBarsData: [for (final k in order) bar(k)],
                    ),
                    duration: const Duration(milliseconds: 450),
                  ),
          ),
          const SizedBox(height: 10),
          Text(
            'Fontes: CDI ${b.sources['CDI']?.split(' ').take(3).join(' ') ?? ''} · IPCA ${b.sources['IPCA']?.split(' ').take(3).join(' ') ?? ''} · IFIX B3 · IBOV/IVVB11 Yahoo Finance · Carteira calibrada em +${dec(b.officialReturn, 2)}% (série de referência)',
            style: TextStyle(fontSize: 10.5, color: p.faint),
          ),
        ],
      ),
    );
  }

  Widget _chip(BuildContext context, String k, double v) {
    final p = context.cnt;
    final c = p.series(k);
    final on = visible.contains(k);
    return GestureDetector(
      onTap: () => setState(() => on ? visible.remove(k) : visible.add(k)),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: on
              ? c.withValues(alpha: p.isDark ? .14 : .10)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: on ? c.withValues(alpha: .55) : p.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: on ? c : p.faint,
                shape: BoxShape.circle,
                boxShadow: on
                    ? [BoxShadow(color: c.withValues(alpha: .6), blurRadius: 6)]
                    : null,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              k,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: on ? p.text : p.faint,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              pct(v, d: 2, sign: true),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                fontFeatures: tnum,
                color: !on ? p.faint : (v >= 0 ? c : p.negative),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static double _niceStep(double raw) {
    if (raw <= 0) return 1;
    final e = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
    final f = raw / e;
    final m = f < 1.5 ? 1 : (f < 3 ? 2 : (f < 7 ? 5 : 10));
    return m * e;
  }
}

/// Bench helper exposto para sparklines.
List<double> carteiraCurve(Bench b, {int last = 0}) {
  final s = b.series['Carteira']!;
  return last <= 0 || s.length <= last ? s : s.sublist(s.length - last);
}
