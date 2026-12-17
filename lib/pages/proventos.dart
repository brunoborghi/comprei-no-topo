import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../empty_copy.dart';
import '../format.dart';
import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';

import '../analytics/adapter.dart';
import '../analytics/engine.dart' as a;
import 'income/heatmap.dart';

class ProventosPage extends StatelessWidget {
  const ProventosPage({super.key});
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return presentAnalytics<Widget>(
      state,
      asOf: DateTime.now(),
      neutral: const _Protected(),
      financial: (input) => _Income(state, input),
    );
  }
}

class _Protected extends StatelessWidget {
  const _Protected();
  @override
  Widget build(BuildContext context) => ListView(
    padding: cntPagePadding(context),
    children: const [
      Text(
        'Histórico mensal oculto · Desative a máscara para ver os proventos.',
      ),
      _SearchEmpty(),
    ],
  );
}

// Only searches the empty, visible list. No access to the snapshot.
class _SearchEmpty extends StatefulWidget {
  const _SearchEmpty();
  @override
  State<_SearchEmpty> createState() => _SearchEmptyState();
}

class _SearchEmptyState extends State<_SearchEmpty> {
  bool filtered = false;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      TextField(
        decoration: const InputDecoration(labelText: 'Filtrar itens visíveis'),
        onChanged: (s) => setState(() => filtered = s.trim().isNotEmpty),
      ),
      _empty(filtered),
    ],
  );
}

Widget _empty(bool filtered) {
  final copy = filtered ? emptyProventosFiltro : emptyProventosVazio;
  return CntEmptyState(
    title: copy.title,
    subtitle: copy.subtitle,
    icon: Icons.payments_outlined,
  );
}

class _Income extends StatefulWidget {
  final AppState state;
  final AnalyticsInput input;
  const _Income(this.state, this.input);
  @override
  State<_Income> createState() => _IncomeState();
}

class _IncomeState extends State<_Income> {
  static const tabs = [
    'Visão geral',
    'Matrizes',
    'Eficiência',
    'Calendário',
    'Projeções',
    'Histórico',
  ];
  int tab = 0;
  int? year;
  String? group;
  bool pending = false;
  bool? grossOverride;
  bool get gross =>
      grossOverride ??
      (widget.state.preferences.local.income == IncomeBasis.gross);
  String query = '';
  int status = 0;
  int? month;
  int? day;
  final search = TextEditingController();

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Widget choices(List<String> labels, int selected, ValueChanged<int> change) =>
      Wrap(
        spacing: 6,
        children: [
          for (final (i, label) in labels.indexed)
            ChoiceChip(
              label: Text(label),
              selected: i == selected,
              onSelected: (_) => setState(() => change(i)),
            ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final st = widget.state;
    final input = widget.input;
    final cut = input.portfolio.context;
    final years = {
      ...st.years,
      for (final p in input.payments)
        if (DateTime.tryParse(p.day) case final date?) date.year,
    }.toList()..sort();
    if (years.isEmpty) years.add(cut.asOf.year);
    final y = years.contains(year) ? year! : years.last;
    final groups = input.payments.map((p) => p.asset.group).toSet().toList()
      ..sort();
    final selected = groups.contains(group) ? group : null;
    final payments = input.payments
        .where((p) => selected == null || p.asset.group == selected)
        .toList();
    final assets = payments.map((p) => p.asset).toSet();
    a.IncomeMatrix? matrix(bool announced) => assets.isEmpty
        ? null
        : a.IncomeMatrix(
            cut,
            payments,
            assets: assets,
            firstMonth: DateTime.utc(y),
            months: 12,
            gross: gross,
            pending: announced,
          );
    final paid = tab < 3 ? matrix(false) : null,
        announced = tab < 3 ? matrix(true) : null;
    final active = pending ? announced : paid;
    final target = st.s.portfolio.targetMonthlyDividends;
    final rows =
        st.s.dividends.where((d) {
          final date = DateTime.tryParse(d.payDate);
          return (date == null || date.year == y) &&
              (selected == null || d.assetClass == selected) &&
              (tab == 0 || status == 0 || d.paid == (status == 1)) &&
              (tab != 3 || month == null || date?.month == month) &&
              (tab != 5 ||
                  '${d.ticker} ${d.typeLabel}'.toLowerCase().contains(query));
        }).toList()..sort(
          (x, z) => tab == 3
              ? x.payDate.compareTo(z.payDate)
              : z.payDate.compareTo(x.payDate),
        );

    final visible = tab == 3 && day != null
        ? rows.where((d) => DateTime.tryParse(d.payDate)?.day == day).toList()
        : rows;
    return ListView(
      padding: cntPagePadding(context),
      children: [
        Text(
          'Proventos · Histórico mensal',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        choices(tabs, tab, (i) => tab = i),
        const Divider(),
        choices(years.map((n) => '$n').toList(), years.indexOf(y), (i) {
          year = years[i];
          day = null;
        }),
        choices(
          ['Todas as classes', ...groups],
          selected == null ? 0 : groups.indexOf(selected) + 1,
          (i) => group = i == 0 ? null : groups[i - 1],
        ),
        if (tab < 3)
          choices(
            ['Líquido', 'Bruto'],
            gross ? 1 : 0,
            (i) => grossOverride = i == 1,
          ),
        Text(
          'Snapshot local · corte ${cut.asOf.toIso8601String().substring(0, 10)} · pagamento em $y',
        ),
        const SizedBox(height: 12),
        if (tab < 3) ...[
          CntSectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Recebido · ${incomeValue(paid?.total())}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Text('Anunciado pendente · ${incomeValue(announced?.total())}'),
                Text(
                  'Cobertura confirmada · ${paid?.total().coverage.covered ?? 0}/${paid?.cells.length ?? 0} células recebidas',
                ),
                const Text(
                  'Valores parciais em BRL. Sem atestado de completude, zero fica N/D. Moeda estrangeira exige câmbio do pagamento.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (tab == 0) ...[
          if (st.s.monthly.isNotEmpty && selected == null) ...[
            Text(
              'Série mensal de origem · todas as classes · pode incluir pendências · independente da base bruto/líquido',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              'Acumulado ${brl(st.divAll)} · Últimos 12 meses ${brl(st.div12)} · Média ${brl(st.divAvg)}',
            ),
            Text(
              'Meta ${brl(target)}/mês · ${target > 0 ? pct(st.divProgress * 100) : "N/D"} · Faltam ${brl(math.max(0, target - st.divAvg))}/mês',
            ),
            if (st.years.contains(y)) ...[
              Text('Total de $y · ${brl(st.yearTotal(y))}'),
              if (st.s.monthly
                      .where((m) => m.year == y)
                      .map((m) => m.month)
                      .toSet()
                      .length ==
                  12)
                SizedBox(height: 220, child: _bar(context, st, y, target)),
              Wrap(
                spacing: 16,
                children: [
                  for (final m
                      in (st.s.monthly.where((m) => m.year == y).toList()
                        ..sort((a, b) => a.month.compareTo(b.month))))
                    Text('${monthsShort[m.month - 1]} · ${brl(m.total)}'),
                ],
              ),
            ] else
              const Text('Série mensal N/D neste ano'),
          ] else
            const Text('Série de origem N/D para este recorte.'),
          if (rows.isEmpty) _empty(selected != null),
        ],
        if (tab == 1) ...[
          choices(
            ['Recebido', 'Anunciado'],
            pending ? 1 : 0,
            (i) => pending = i == 1,
          ),
          if (active == null)
            _empty(false)
          else
            IncomeHeatmap(
              active,
              payments,
              byRow: st.preferences.local.matrix == MatrixScale.row,
              key: ValueKey((
                y,
                selected,
                pending,
                gross,
                st.preferences.local.matrix,
              )),
            ),
        ],
        if (tab == 2) ...[
          const Text(
            'Média mensal e crescimento YoY · N/D sem janelas fechadas e completas.',
          ),
          const Text(
            'DY e YoC 12M por ativo e carteira · N/D sem série unitária ajustada e denominadores elegíveis.',
          ),
          const Text(
            'Regularidade, sazonalidade, CAGR, renda real e recuperação de capital · N/D sem metodologia validada.',
          ),
          for (final asset in assets)
            Text(
              '${asset.ticker} · participação ${paid!.derive(a.Metric.share, asset: asset).reason ?? "N/D"}',
            ),
        ],
        if (tab == 4)
          const CntSectionCard(
            child: Text(
              'Estimado · N/D\nCenários conservador, base e otimista sem premissas aprovadas. Anúncios ficam no calendário e não entram nas estimativas.',
            ),
          ),
        if (tab == 3 || tab == 5) ...[
          if (tab == 3)
            choices(['Ano inteiro', ...monthsShort], month ?? 0, (i) {
              month = i == 0 ? null : i;
              day = null;
            }),
          if (tab == 5)
            TextField(
              controller: search,
              onChanged: (s) => setState(() => query = s.trim().toLowerCase()),
              decoration: const InputDecoration(labelText: 'Ticker ou tipo'),
            ),
          choices(
            ['Todos', 'Recebido', 'Anunciado'],
            status,
            (i) => status = i,
          ),
          if (tab == 3 && month != null)
            _Calendar(
              year: y,
              month: month!,
              selected: day,
              events: {for (final row in rows) DateTime.parse(row.payDate).day},
              onDay: (v) => setState(() => day = day == v ? null : v),
            ),
          const Text(
            'Registros de origem · valores na moeda original, antes da conciliação',
          ),
          if (visible.isEmpty)
            _empty(
              status != 0 ||
                  (tab == 5 && query.isNotEmpty) ||
                  selected != null ||
                  (tab == 3 && month != null),
            ),
          for (final (i, d) in visible.indexed) ...[
            if (i == 0 || visible[i - 1].payDate != d.payDate)
              Text(
                DateTime.tryParse(d.payDate) == null
                    ? 'Data inválida · N/D'
                    : d.payDate,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            _Record(d),
          ],
        ],
      ],
    );
  }

  Widget _bar(BuildContext context, AppState st, int y, double target) {
    final p = context.cnt;
    final vals = [for (var m = 1; m <= 12; m++) st.monthTotal(y, m)];
    final maxY = math.max(1.0, math.max(vals.reduce(math.max), target)) * 1.18;
    return BarChart(
      BarChartData(
        maxY: maxY,
        alignment: BarChartAlignment.spaceAround,
        borderData: FlBorderData(show: false),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: maxY / 4,
          getDrawingHorizontalLine: (_) => CntChartContainer.grid(p),
        ),
        extraLinesData: ExtraLinesData(
          horizontalLines: [
            HorizontalLine(
              y: target,
              color: p.warning,
              strokeWidth: 1.6,
              dashArray: [6, 4],
            ),
          ],
        ),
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
              reservedSize: 38,
              interval: maxY / 4,
              getTitlesWidget: (v, meta) => Text(
                v >= 1000 ? '${dec(v / 1000, 1)}k' : v.toStringAsFixed(0),
                style: TextStyle(
                  fontSize: 10,
                  color: p.faint,
                  fontFeatures: tnum,
                ),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              getTitlesWidget: (v, meta) => Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  monthsShort[v.toInt()].substring(0, 3),
                  style: TextStyle(fontSize: 10, color: p.faint),
                ),
              ),
            ),
          ),
        ),
        barTouchData: BarTouchData(
          touchTooltipData: CntChartContainer.bar(
            theme: p,
            item: (g, gi, rod, ri) => BarTooltipItem(
              '${monthsShort[g.x.toInt()]}/$y\n',
              CntChartContainer.style(p, weight: FontWeight.w500),
              children: [
                TextSpan(
                  text: brl(rod.toY),
                  style: CntChartContainer.style(
                    p,
                    size: 12.5,
                    weight: FontWeight.w800,
                    color: rod.toY >= target ? p.positive : p.textPrimary,
                  ),
                ),
                TextSpan(
                  text:
                      '\n${pct(target > 0 ? rod.toY / target * 100 : 0, d: 0)} da meta',
                  style: CntChartContainer.style(
                    p,
                    size: 11,
                    weight: FontWeight.w500,
                    color: p.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < 12; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: vals[i],
                  width: 14,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(5),
                  ),
                  gradient: LinearGradient(
                    colors: p.dividendBar(vals[i] >= target),
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                  ),
                  backDrawRodData: BackgroundBarChartRodData(
                    show: true,
                    toY: maxY,
                    color: p.border.withValues(alpha: .35),
                  ),
                ),
              ],
            ),
        ],
      ),
      duration: Duration.zero,
    );
  }
}

class _Record extends StatelessWidget {
  final Dividend d;
  const _Record(this.d);
  @override
  Widget build(BuildContext context) => CntSectionCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          children: [
            CntAssetLogo(
              d.ticker,
              color: context.cnt.classColor(d.assetClass),
              size: 32,
              assetClass: d.assetClass,
            ),
            Text(
              '${d.ticker} · ${d.assetClass} · ${d.typeLabel} · ${d.status}',
            ),
          ],
        ),
        Text(
          'Data ex ${d.exDate} · ${d.quantity} × ${d.unitAmount} ${d.currency}',
        ),
        Text(
          'Bruto ${dec(d.grossAmount)} · Líquido ${dec(d.netAmount)} ${d.currency}',
        ),
      ],
    ),
  );
}

class _Calendar extends StatelessWidget {
  final int year, month;
  final int? selected;
  final Set<int> events;
  final ValueChanged<int> onDay;
  const _Calendar({
    required this.year,
    required this.month,
    required this.selected,
    required this.events,
    required this.onDay,
  });
  @override
  Widget build(BuildContext context) {
    final offset = DateTime.utc(year, month).weekday - 1;
    final last = DateTime.utc(year, month + 1, 0).day;
    final size = math.max(48.0, MediaQuery.textScalerOf(context).scale(36));
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SizedBox(
        width: 7 * size,
        child: Wrap(
          children: [
            for (final label in [
              'Seg',
              'Ter',
              'Qua',
              'Qui',
              'Sex',
              'Sáb',
              'Dom',
            ])
              SizedBox(
                width: size,
                child: Center(child: Text(label)),
              ),
            for (var i = 0; i < offset; i++) SizedBox.square(dimension: size),
            for (var n = 1; n <= last; n++)
              SizedBox.square(
                dimension: size,
                child: TextButton(
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    backgroundColor: selected == n
                        ? Theme.of(context).colorScheme.primaryContainer
                        : null,
                  ),
                  onPressed: () => onDay(n),
                  child: Text(
                    '$n${events.contains(n) ? "•" : ""}',
                    semanticsLabel:
                        '$n de ${monthsShort[month - 1]}${events.contains(n) ? ", com registros" : ""}',
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
