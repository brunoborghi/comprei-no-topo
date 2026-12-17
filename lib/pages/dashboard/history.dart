import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../analytics/adapter.dart';
import '../../analytics/engine.dart' as engine;
import '../../format.dart';
import '../../state.dart';
import '../../widgets.dart';

class DashboardHistory extends StatefulWidget {
  const DashboardHistory({super.key});
  @override
  State<DashboardHistory> createState() => _HistoryState();
}

class _HistoryState extends State<DashboardHistory> {
  int? selectedMonths;
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return state.privacy.present<Widget>(
      neutral: const SizedBox.shrink(),
      financial: () => ListenableBuilder(
        listenable: state.history,
        builder: (context, _) => _visible(context, state),
      ),
    );
  }

  Widget _visible(BuildContext context, AppState state) {
    final months =
        selectedMonths ?? state.preferences.local.window.months ?? 12;
    final now = DateTime.now();
    final start = DateTime(now.year, now.month - months);
    final cutoff = DateTime(
      start.year,
      start.month,
      now.day.clamp(1, DateTime(start.year, start.month + 1, 0).day),
    );
    final records =
        state.history.records
            .where(
              (r) =>
                  r.demo == (state.s.source['kind'] == 'demo') &&
                  (months == 0 || !DateTime.parse(r.day).isBefore(cutoff)) &&
                  !r.at.isAfter(now),
            )
            .toList()
          ..sort((a, b) => a.at.compareTo(b.at));
    final points = [
      for (final r in records)
        (
          label: r.label,
          x: r.at.millisecondsSinceEpoch.toDouble(),
          nav: AnalyticsInput.history(r).portfolio
              .evaluate(engine.Metric.nav)
              .value,
        ),
    ];
    final spots = [
      for (final point in points)
        if (point.nav != null)
          FlSpot(
            point.x,
            point.nav!.numerator.toDouble() / point.nav!.denominator.toDouble(),
          ),
    ];
    return CntChartContainer(
      title: 'Evolução patrimonial',
      subtitle: 'BRL · inclui aportes e retiradas',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CntTabs<int>.periods(
            options: {
              1: '1M',
              3: '3M',
              6: '6M',
              12: '1A',
              if (state.preferences.local.window.months == 0) 0: 'Tudo',
            },
            value: months,
            onChanged: (m) => setState(() => selectedMonths = m),
          ),
          const SizedBox(height: 12),
          if (spots.length < 2)
            const CntEmptyState(
              title: 'Histórico · N/D',
              subtitle: 'São necessárias duas observações com cobertura.',
            )
          else ...[
            Text('${brl(spots.first.y)} → ${brl(spots.last.y)}'),
            SizedBox(
              height: 150,
              child: LineChart(
                LineChartData(
                  lineTouchData: LineTouchData(
                    touchTooltipData: CntChartContainer.line(
                      theme: context.cnt,
                      items: (touched) => [
                        for (final spot in touched)
                          LineTooltipItem(
                            '${points.firstWhere((p) => p.x == spot.x).label} · ${brl(spot.y)}',
                            CntChartContainer.style(context.cnt),
                          ),
                      ],
                    ),
                  ),
                  gridData: FlGridData(
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (v) =>
                        CntChartContainer.grid(context.cnt, zero: v == 0),
                  ),
                  titlesData: const FlTitlesData(show: false),
                  borderData: FlBorderData(show: false),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      showingIndicators: const [],
                      color: Colors.transparent,
                      dotData: FlDotData(
                        getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                          radius: 4,
                          color: Theme.of(context).colorScheme.primary,
                          strokeWidth: 0,
                        ),
                      ),
                    ),
                  ],
                ),
                duration: Duration.zero,
              ),
            ),
          ],
          if (points.isNotEmpty)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              minTileHeight: CntTheme.touchTarget,
              title: Text(
                'Capturas · ${spots.length}/${points.length} válidas',
              ),
              children: [
                const Text(
                  'Capturas locais independentes. A origem pode mudar entre importações.',
                ),
                for (final p in points)
                  Text(
                    '${p.label} · ${p.nav == null ? 'N/D' : brl(p.nav!.numerator.toDouble() / p.nav!.denominator.toDouble())}',
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
