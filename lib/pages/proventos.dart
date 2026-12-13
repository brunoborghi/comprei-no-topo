import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../empty_copy.dart';
import '../format.dart';
import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';

class ProventosPage extends StatefulWidget {
  const ProventosPage({super.key});
  @override
  State<ProventosPage> createState() => _ProventosPageState();
}

class _ProventosPageState extends State<ProventosPage> {
  int? year;
  String q = '';
  String status = 'todos';

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final p = context.cnt;
    final s = st.s;
    final years = st.years;
    final y = year ?? (years.isEmpty ? DateTime.now().year : years.last);
    final target = s.portfolio.targetMonthlyDividends;
    final query = q.trim().toUpperCase();
    final divs =
        s.dividends
            .where(
              (d) =>
                  query.isEmpty ||
                  d.ticker.toUpperCase().contains(query) ||
                  d.typeLabel.toUpperCase().contains(query),
            )
            .where(
              (d) => status == 'todos' || (status == 'pago' ? d.paid : !d.paid),
            )
            .toList()
          ..sort((a, b) => b.payDate.compareTo(a.payDate));
    final paid = s.dividends
        .where((d) => d.paid)
        .fold(0.0, (a, d) => a + d.netAmount);
    final toRecv = s.dividends
        .where((d) => !d.paid)
        .fold(0.0, (a, d) => a + d.netAmount);

    return ListView(
      padding: cntPagePadding(context),
      children: [
        Text(
          'Proventos',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: p.text,
          ),
        ),
        Text(
          'Histórico mensal ${years.isEmpty ? '' : '${years.first}–${years.last}'} · dados locais',
          style: TextStyle(fontSize: 12.5, color: p.muted),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: CntKpiCard(
                title: 'Total Acumulado',
                value: brl(st.divAll),
                sub: years.isEmpty ? null : '${years.first}–${years.last}',
                icon: Icons.savings_rounded,
                color: kGold,
                spark: st.yearlyCumulative,
                sparkLabel: (i, v) => 'Até ${years[i]} · ${brlCompact(v)}',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: CntKpiCard(
                title: 'Últimos 12m',
                value: brl(st.div12),
                sub: st.last12.isEmpty
                    ? null
                    : '${monthsShort[st.last12.first.month - 1]}/${st.last12.first.year % 100} – ${monthsShort[st.last12.last.month - 1]}/${st.last12.last.year % 100}',
                icon: Icons.calendar_month_rounded,
                color: kEmerald,
                spark: st.last12.map((m) => m.total).toList(),
                sparkLabel: (i, v) =>
                    '${monthsShort[st.last12[i].month - 1]}/${st.last12[i].year % 100} · ${brl(v)}',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: CntKpiCard(
                title: 'Média Mensal (12m)',
                value: brl(st.divAvg),
                sub: 'Média anual por ano no gráfico',
                icon: Icons.stacked_line_chart_rounded,
                color: kCobalt,
                spark: [for (final yy in years) st.yearTotal(yy) / 12],
                sparkLabel: (i, v) => '${years[i]} · ${brl(v)}/mês',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: CntKpiCard(
                title: 'Meta ${brl(target)}/mês',
                value: pct(st.divProgress * 100),
                sub: 'Faltam ${brl(math.max(0, target - st.divAvg))}/mês',
                icon: Icons.flag_rounded,
                color: kViolet,
                progress: st.divProgress,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        CntSectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                'Proventos mensais',
                subtitle: 'Total em $y: ${brl(st.yearTotal(y))}',
                icon: Icons.bar_chart_rounded,
                color: kEmerald,
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final yy in years)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text('$yy'),
                          selected: yy == y,
                          showCheckmark: false,
                          visualDensity: VisualDensity.compact,
                          selectedColor: p.positive.withValues(alpha: .16),
                          side: BorderSide(
                            color: yy == y ? p.positive : p.border,
                          ),
                          labelStyle: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                            color: yy == y ? p.positive : p.muted,
                          ),
                          onSelected: (_) => setState(() => year = yy),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(height: 230, child: _bar(context, st, y, target)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Container(width: 16, height: 2, color: p.warning),
                  const SizedBox(width: 6),
                  Text(
                    'Meta ${brl(target)}/mês',
                    style: TextStyle(fontSize: 11, color: p.muted),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        CntSectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader(
                'Matriz histórica',
                subtitle: 'Ano × mês · intensidade = valor recebido',
                icon: Icons.grid_on_rounded,
                color: kGold,
              ),
              const SizedBox(height: 12),
              _matrix(context, st, years),
            ],
          ),
        ),
        const SizedBox(height: 16),
        CntSectionCard(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionHeader(
                      'Pagamentos 2026',
                      subtitle: 'Pago ${brl(paid)} · A receber ${brl(toRecv)}',
                      icon: Icons.receipt_rounded,
                      color: kCobalt,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.search_rounded),
                        hintText: 'Buscar ticker ou tipo',
                      ),
                      onChanged: (v) => setState(() => q = v),
                    ),
                    const SizedBox(height: 10),
                    SegmentedButton<String>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(value: 'todos', label: Text('Todos')),
                        ButtonSegment(value: 'pago', label: Text('Pago')),
                        ButtonSegment(
                          value: 'receber',
                          label: Text('A receber'),
                        ),
                      ],
                      selected: {status},
                      onSelectionChanged: (v) =>
                          setState(() => status = v.first),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${divs.length} pagamentos',
                      style: TextStyle(fontSize: 11.5, color: p.faint),
                    ),
                  ],
                ),
              ),
              if (divs.isEmpty)
                CntEmptyState(
                  title: (q.trim().isNotEmpty || status != 'todos')
                      ? emptyProventosFiltro.title
                      : emptyProventosVazio.title,
                  subtitle: (q.trim().isNotEmpty || status != 'todos')
                      ? emptyProventosFiltro.subtitle
                      : emptyProventosVazio.subtitle,
                  icon: Icons.payments_outlined,
                )
              else
                for (final d in divs) ...[
                  Divider(height: 1, color: p.border),
                  _DivTile(d),
                ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _bar(BuildContext context, AppState st, int y, double target) {
    final p = context.cnt;
    final vals = [for (var m = 1; m <= 12; m++) st.monthTotal(y, m)];
    final maxY = math.max(vals.reduce(math.max), target) * 1.18;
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
      duration: const Duration(milliseconds: 450),
    );
  }

  Widget _matrix(BuildContext context, AppState st, List<int> years) {
    final p = context.cnt;
    final mx = st.maxMonth <= 0 ? 1.0 : st.maxMonth;
    const cw = 50.0, ch = 34.0;
    Widget cell(
      String t, {
      Color? bg,
      bool bold = false,
      double w = cw,
      Color? fg,
    }) => Container(
      width: w,
      height: ch,
      margin: const EdgeInsets.all(1.5),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        t,
        style: TextStyle(
          fontSize: 11,
          fontFeatures: tnum,
          fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
          color: fg ?? p.text,
        ),
      ),
    );
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              cell('Ano', bold: true, w: 46, fg: p.muted),
              for (final m in monthsShort) cell(m, bold: true, fg: p.muted),
              cell('Total', bold: true, w: 72, fg: p.muted),
            ],
          ),
          for (final y in years.reversed)
            Row(
              children: [
                cell('$y', bold: true, w: 46),
                for (var m = 1; m <= 12; m++)
                  () {
                    final v = st.monthTotal(y, m);
                    final a = v <= 0
                        ? 0.0
                        : .18 + .72 * (v / mx).clamp(0.0, 1.0);
                    final bg = v <= 0
                        ? p.cardHi
                        : p.positive.withValues(alpha: a);
                    return cell(
                      cellK(v),
                      bg: bg,
                      fg: v <= 0 ? p.textSecondary : p.onFill(bg),
                    );
                  }(),
                cell(
                  brlCompact(st.yearTotal(y)).replaceAll('R\$ ', ''),
                  bold: true,
                  w: 72,
                  bg: p.warning.withValues(alpha: .14),
                  fg: p.warning,
                ),
              ],
            ),
          Row(
            children: [
              cell('Σ', bold: true, w: 46, fg: p.muted),
              for (var m = 1; m <= 12; m++) cell('', w: cw),
              cell(
                brlCompact(st.divAll).replaceAll('R\$ ', ''),
                bold: true,
                w: 72,
                bg: p.warning.withValues(alpha: .18),
                fg: p.warning,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DivTile extends StatelessWidget {
  final Dividend d;
  const _DivTile(this.d);
  @override
  Widget build(BuildContext context) {
    final p = context.cnt;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          CntAssetLogo(
            d.ticker,
            color: context.cnt.classColor(d.assetClass),
            size: 38,
            assetClass: d.assetClass,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      d.ticker,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: p.text,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Pill(d.typeLabel, color: kSlate, fontSize: 10),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  'Data com ${dateBr(d.exDate)} · Pagto ${dateBr(d.payDate)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: p.muted,
                    fontFeatures: tnum,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                brl(d.netAmount),
                style: numStyle(context, size: 13.5, w: FontWeight.w800),
              ),
              const SizedBox(height: 3),
              Pill(
                d.paid ? 'Pago' : 'A receber',
                color: d.paid ? p.positive : p.warning,
                fontSize: 11,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
