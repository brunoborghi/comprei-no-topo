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
    return CntSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Evolução patrimonial',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const Text(
            'Observações locais · BRL · inclui efeitos de aportes e retiradas',
          ),
          Wrap(
            spacing: 8,
            children: [
              for (final m in [
                1,
                3,
                6,
                12,
                if (state.preferences.local.window.months == 0) 0,
              ])
                ChoiceChip(
                  label: Text(
                    m == 0
                        ? 'Tudo'
                        : m == 12
                        ? '1A'
                        : '${m}M',
                  ),
                  selected: m == months,
                  onSelected: (_) => setState(() => selectedMonths = m),
                ),
            ],
          ),
          if (spots.length < 2)
            const Text('N/D · São necessárias duas observações com cobertura.')
          else ...[
            Text('${brl(spots.first.y)} → ${brl(spots.last.y)}'),
            const Text(
              'Cada ponto representa uma captura independente. A origem da carteira pode variar entre importações.',
            ),
            SizedBox(
              height: 150,
              child: LineChart(
                LineChartData(
                  lineTouchData: const LineTouchData(enabled: false),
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
              title: Text(
                'Capturas · ${spots.length}/${points.length} válidas',
              ),
              children: [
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
