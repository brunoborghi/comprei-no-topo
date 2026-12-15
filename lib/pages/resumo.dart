import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../design_system/cnt_navigation.dart';
import '../events_projection.dart';
import '../empty_copy.dart';
import '../format.dart';
import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'rentab.dart';
import 'intelligence.dart';

class ResumoPage extends StatelessWidget {
  const ResumoPage({super.key});
  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    return RefreshIndicator(
      color: context.cnt.positive,
      onRefresh: st.refreshQuotes,
      child: LayoutBuilder(
        builder: (context, c) {
          final wide = c.maxWidth >= kCntBreakpoint;
          Widget row(List<Widget> kids, [List<int>? flex]) => Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < kids.length; i++) ...[
                if (i > 0) const SizedBox(width: 16),
                Expanded(flex: flex?[i] ?? 1, child: kids[i]),
              ],
            ],
          );
          final children = wide
              ? <Widget>[
                  const _Hero(),
                  const SizedBox(height: 16),
                  const _KpiGrid(),
                  const SizedBox(height: 16),
                  const IntelligenceCard(),
                  const SizedBox(height: 16),
                  const ProximosEventosCard(),
                  const SizedBox(height: 16),
                  row(const [RentabCard(), _Top5Card()], const [3, 2]),
                  const SizedBox(height: 16),
                  row(const [_EvolucaoCard(), _AlocacaoCard()]),
                  const SizedBox(height: 16),
                  row(const [_MetasCard(), _AporteCard()]),
                ]
              : const <Widget>[
                  _Hero(),
                  SizedBox(height: 16),
                  _KpiGrid(),
                  SizedBox(height: 16),
                  IntelligenceCard(),
                  SizedBox(height: 16),
                  ProximosEventosCard(),
                  SizedBox(height: 16),
                  RentabCard(),
                  SizedBox(height: 16),
                  _Top5Card(),
                  SizedBox(height: 16),
                  _MetasCard(),
                  SizedBox(height: 16),
                  _EvolucaoCard(),
                  SizedBox(height: 16),
                  _AlocacaoCard(),
                  SizedBox(height: 16),
                  _AporteCard(),
                ];
          return ListView(padding: cntPagePadding(context), children: children);
        },
      ),
    );
  }
}

class _Top5Card extends StatelessWidget {
  const _Top5Card();
  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final p = context.cnt;
    final top = st.active.take(5).toList();
    final maxV = top.isEmpty ? 1.0 : st.value(top.first);
    final share = top.fold(0.0, (a, x) => a + st.assetPct(x));
    return CntSectionCard(
      accent: kCobalt,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            'Top 5 Maiores Posições',
            subtitle: '${pct(share)} do patrimônio concentrado',
            icon: Icons.leaderboard_rounded,
            color: kCobalt,
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < top.length; i++) ...[
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => showAssetSheet(context, top[i]),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 2),
                child: Row(
                  children: [
                    SizedBox(
                      width: 18,
                      child: Text(
                        '${i + 1}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: p.faint,
                          fontFeatures: tnum,
                        ),
                      ),
                    ),
                    TickerBadge(
                      top[i].ticker,
                      color: context.cnt.classColor(top[i].assetClass),
                      size: 40,
                      assetClass: top[i].assetClass,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  top[i].ticker,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                    color: p.text,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  metaOf(top[i].assetClass).label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: p.muted,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  brl(st.value(top[i])),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.right,
                                  style: numStyle(
                                    context,
                                    size: 13.5,
                                    w: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Expanded(
                                child: ProgressBar(
                                  value: maxV > 0 ? st.value(top[i]) / maxV : 0,
                                  color: context.cnt.classColor(
                                    top[i].assetClass,
                                  ),
                                  height: 5,
                                ),
                              ),
                              const SizedBox(width: 10),
                              SizedBox(
                                width: 54,
                                child: Text(
                                  pct(st.assetPct(top[i]), d: 2),
                                  textAlign: TextAlign.right,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: p.muted,
                                    fontFeatures: tnum,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero();
  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final s = st.s;
    final remaining = math.max(0.0, s.portfolio.targetPatrimony - st.total);
    const white = Colors.white;
    const muted = CntTheme.navyMuted;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: CntTheme.heroGradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: CntTheme.sidebarPanelBorder),
        boxShadow: [
          BoxShadow(
            color: kCobalt.withValues(alpha: .25),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const BrandMark(height: 48),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.portfolio.name,
                      style: const TextStyle(
                        color: white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -.3,
                      ),
                    ),
                    Text(
                      portfolioSubtitle(s.source),
                      style: const TextStyle(
                        color: muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Material(
                color: Colors.white.withValues(alpha: .10),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: st.refreshing ? null : () => st.refreshQuotes(),
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: st.refreshing
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: kEmerald,
                            ),
                          )
                        : const Icon(
                            Icons.refresh_rounded,
                            color: white,
                            size: 22,
                          ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Text(
            'Patrimônio total',
            style: TextStyle(color: muted, fontSize: 12.5),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              brl(st.total),
              style: const TextStyle(
                color: white,
                fontSize: 32,
                fontWeight: FontWeight.w800,
                fontFeatures: tnum,
                letterSpacing: -.8,
                fontFamily: CntTheme.fontFamily,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              Pill(
                '${pct(st.patProgress * 100)} da meta',
                color: kEmerald,
                filled: true,
                icon: Icons.flag_rounded,
              ),
              CntMetricPill.reference(st.officialReturn, onBrandField: true),
              CntMetricPill.variation(
                st.totalVariation,
                fullLabel: true,
                onBrandField: true,
              ),
            ],
          ),
          const SizedBox(height: 14),
          ProgressBar(value: st.patProgress, color: kEmerald, height: 8),
          const SizedBox(height: 8),
          Row(
            children: [
              Flexible(
                child: Text(
                  'Faltam ${brl(remaining)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: muted,
                    fontSize: 12,
                    fontFeatures: tnum,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Meta ${brlCompact(s.portfolio.targetPatrimony)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    color: muted,
                    fontSize: 12,
                    fontFeatures: tnum,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: .22),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  st.quotesAt != null
                      ? Icons.bolt_rounded
                      : Icons.cloud_done_outlined,
                  size: 16,
                  color: st.quotesAt != null ? kEmerald : kGold,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    st.quoteMsg,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: muted, fontSize: 11.5),
                  ),
                ),
                Text(
                  'USD/BRL ${dec(st.fx, 3)}',
                  style: const TextStyle(
                    color: white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    fontFeatures: tnum,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _KpiGrid extends StatelessWidget {
  const _KpiGrid();
  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final inv = st.investedSeries;
    final invTail = inv.length > 24 ? inv.sublist(inv.length - 24) : inv;
    final l12 = st.last12;
    final years = st.years;
    final yc = st.yearlyCumulative;
    final b = st.bench;
    final curve = b == null ? <double>[] : b.series['Carteira']!;
    final r12 = st.return12m;
    final cards = <Widget>[
      CntKpiCard(
        title: 'Patrimônio Total',
        value: brl(st.total),
        sub:
            '${st.active.length} ativos · ${pct(st.patProgress * 100)} da meta',
        icon: Icons.account_balance_wallet_rounded,
        color: kCobalt,
        spark: [...invTail.map((e) => e.value), st.total],
        sparkLabel: (i, v) => i < invTail.length
            ? '${monthsShort[invTail[i].key.month - 1]}/${invTail[i].key.year % 100} · aportado ${brlCompact(v)}'
            : 'Hoje · patrimônio ${brlCompact(v)}',
      ),
      CntKpiCard(
        title: 'Rentabilidade',
        value: pct(st.officialReturn, d: 2, sign: true),
        sub:
            'desde Mar/2020${r12 == null ? '' : ' · 12M ${pct(r12, d: 2, sign: true)}'}',
        subLines: 2,
        icon: Icons.trending_up_rounded,
        color: kEmerald,
        spark: curve,
        sparkLabel: b == null
            ? null
            : (i, v) => '${b.label(i)} · ${pct(v, d: 2, sign: true)}',
      ),
      CntKpiCard(
        title: 'Proventos 12m',
        value: brl(st.div12),
        sub: 'Média ${brl(st.divAvg)}/mês',
        icon: Icons.payments_rounded,
        color: kGold,
        spark: l12.map((m) => m.total).toList(),
        sparkLabel: (i, v) =>
            '${monthsShort[l12[i].month - 1]}/${l12[i].year % 100} · ${brl(v)}',
      ),
      CntKpiCard(
        title: 'Proventos Acumulados',
        value: brl(st.divAll),
        sub: years.isEmpty
            ? null
            : '${years.first}–${years.last} · ${years.length} anos',
        icon: Icons.savings_rounded,
        color: kViolet,
        spark: yc,
        sparkLabel: (i, v) => 'Até ${years[i]} · ${brlCompact(v)}',
      ),
    ];
    return LayoutBuilder(
      builder: (context, c) {
        final cols = c.maxWidth >= kCntBreakpoint ? 4 : 2;
        const gap = 12.0;
        final w = (c.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [for (final k in cards) SizedBox(width: w, child: k)],
        );
      },
    );
  }
}

class _MetasCard extends StatelessWidget {
  const _MetasCard();
  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final s = st.s;
    final p = context.cnt;
    final est = (s.source['exportedSummary'] is Map)
        ? s.source['exportedSummary']['estimatedCompletion']
        : null;
    Widget goal(
      String label,
      IconData icon,
      Color c,
      double cur,
      double target,
      String curTxt,
      String targetTxt,
      String foot,
    ) {
      final prog = target > 0 ? cur / target : 0.0;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: c),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(fontWeight: FontWeight.w700, color: p.text),
                ),
              ),
              Text(
                pct(prog * 100),
                style: numStyle(
                  context,
                  size: 15,
                  w: FontWeight.w800,
                  color: c,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ProgressBar(value: prog, color: c, height: 11),
          const SizedBox(height: 7),
          Row(
            children: [
              Flexible(
                child: Text(
                  curTxt,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: numStyle(context, size: 12.5, w: FontWeight.w700),
                ),
              ),
              Flexible(
                child: Text(
                  ' de $targetTxt',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: p.muted,
                    fontFeatures: tnum,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  foot,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: p.muted,
                    fontFeatures: tnum,
                  ),
                ),
              ),
            ],
          ),
        ],
      );
    }

    return CntSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            'Metas',
            subtitle: est != null
                ? 'Previsão: $est'
                : 'Acompanhe seu progresso',
            icon: Icons.emoji_events_rounded,
            color: kGold,
          ),
          const SizedBox(height: 18),
          goal(
            'Patrimônio',
            Icons.trending_up_rounded,
            context.cnt.positive,
            st.total,
            s.portfolio.targetPatrimony,
            brlCompact(st.total),
            brlCompact(s.portfolio.targetPatrimony),
            'faltam ${brlCompact(math.max(0, s.portfolio.targetPatrimony - st.total))}',
          ),
          const SizedBox(height: 20),
          goal(
            'Proventos mensais (média 12m)',
            Icons.payments_rounded,
            context.cnt.warning,
            st.divAvg,
            s.portfolio.targetMonthlyDividends,
            brl(st.divAvg),
            '${brl(s.portfolio.targetMonthlyDividends)}/mês',
            'faltam ${brl(math.max(0, s.portfolio.targetMonthlyDividends - st.divAvg))}',
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: p.cardHi,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.border),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_month_rounded,
                  size: 18,
                  color: kCobalt,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Aporte mensal de ${brl(s.portfolio.monthlyContribution)} · ~${(math.max(0, s.portfolio.targetPatrimony - st.total) / math.max(1, s.portfolio.monthlyContribution)).ceil()} meses só com aportes',
                    style: TextStyle(
                      fontSize: 12,
                      color: p.muted,
                      fontFeatures: tnum,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EvolucaoCard extends StatefulWidget {
  const _EvolucaoCard();
  @override
  State<_EvolucaoCard> createState() => _EvolucaoCardState();
}

class _EvolucaoCardState extends State<_EvolucaoCard> {
  int range = 36; // meses; 0 = tudo
  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final p = context.cnt;
    final all = st.investedSeries;
    final ser = (range == 0 || all.length <= range)
        ? all
        : all.sublist(all.length - range);
    final spots = <FlSpot>[
      for (var i = 0; i < ser.length; i++) FlSpot(i.toDouble(), ser[i].value),
    ];
    final patSpots = spots.isEmpty
        ? <FlSpot>[]
        : [FlSpot((spots.length - 1).toDouble(), st.total)];
    final vals = [...ser.map((e) => e.value), st.total];
    final mn = vals.isEmpty ? 0.0 : vals.reduce(math.min);
    final mx = vals.isEmpty ? 1.0 : vals.reduce(math.max);
    final pad = (mx - mn) * .12 + 1;
    final minY = math.max(0.0, mn - pad), maxY = mx + pad;
    final interval = math.max(1.0, (maxY - minY) / 4);
    final last = ser.isEmpty ? 0.0 : ser.last.value;
    final gain = st.total - last;
    return CntSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            'Evolução Patrimonial',
            subtitle: 'Capital aportado líquido (compras − vendas) vs. patrimônio atual',
            icon: Icons.show_chart_rounded,
            color: kCobalt,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final r in const [
                (12, '1A'),
                (36, '3A'),
                (60, '5A'),
                (0, 'Tudo'),
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(r.$2),
                    selected: range == r.$1,
                    showCheckmark: false,
                    visualDensity: VisualDensity.compact,
                    selectedColor: p.textCobalt.withValues(alpha: .16),
                    side: BorderSide(
                      color: range == r.$1 ? p.textCobalt : p.border,
                    ),
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                      color: range == r.$1 ? p.textCobalt : p.muted,
                    ),
                    onSelected: (_) => setState(() => range = r.$1),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              _legend(context, p.tone(kCobalt), 'Aportado ${brlCompact(last)}'),
              _legend(
                context,
                p.positive,
                'Patrimônio ${brlCompact(st.total)}',
              ),
              _legend(
                context,
                gain >= 0 ? p.positive : p.negative,
                'Diferença ${gain >= 0 ? '+' : ''}${brlCompact(gain)}',
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 210,
            child: spots.length < 2
                ? Center(
                    child: Text(
                      'Sem histórico suficiente',
                      style: TextStyle(color: p.muted),
                    ),
                  )
                : LineChart(
                    LineChartData(
                      minY: minY,
                      maxY: maxY,
                      minX: 0,
                      maxX: (spots.length - 1).toDouble(),
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: interval,
                        getDrawingHorizontalLine: (_) =>
                            CntChartContainer.grid(p),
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
                            interval: interval,
                            getTitlesWidget: (v, meta) => Text(
                              v >= 1e6
                                  ? '${dec(v / 1e6, 1)}M'
                                  : '${(v / 1000).round()}k',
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
                            interval: math.max(
                              1,
                              (spots.length / 4).floorToDouble(),
                            ),
                            getTitlesWidget: (v, meta) {
                              final i = v.toInt();
                              if (i < 0 ||
                                  i >= ser.length ||
                                  v != v.roundToDouble()) {
                                return const SizedBox();
                              }
                              final d = ser[i].key;
                              return Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  '${monthsShort[d.month - 1]}/${d.year % 100}',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: p.faint,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      extraLinesData: ExtraLinesData(
                        horizontalLines: [
                          HorizontalLine(
                            y: st.total,
                            color: p.positive.withValues(alpha: .7),
                            strokeWidth: 1.2,
                            dashArray: [6, 4],
                          ),
                        ],
                      ),
                      lineTouchData: LineTouchData(
                        touchTooltipData: CntChartContainer.line(
                          theme: p,
                          items: (spots) => spots.map((s) {
                            final i = s.x.toInt();
                            final d = ser[i.clamp(0, ser.length - 1)].key;
                            final isPat = s.barIndex == 1;
                            return LineTooltipItem(
                              isPat
                                  ? 'Patrimônio hoje\n'
                                  : '${monthsShort[d.month - 1]}/${d.year}\n',
                              CntChartContainer.style(
                                p,
                                weight: FontWeight.w500,
                              ),
                              children: [
                                TextSpan(
                                  text: brl(s.y),
                                  style: CntChartContainer.style(
                                    p,
                                    size: 12.5,
                                    weight: FontWeight.w800,
                                    color: isPat ? p.positive : p.textPrimary,
                                  ),
                                ),
                              ],
                            );
                          }).toList(),
                        ),
                      ),
                      lineBarsData: [
                        LineChartBarData(
                          spots: spots,
                          isCurved: true,
                          curveSmoothness: .25,
                          preventCurveOverShooting: true,
                          gradient: LinearGradient(
                            colors: [p.tone(kCobalt), p.tone(kCyan)],
                          ),
                          barWidth: 2.6,
                          dotData: const FlDotData(show: false),
                          belowBarData: BarAreaData(
                            show: true,
                            gradient: LinearGradient(
                              colors: [
                                p.tone(kCobalt).withValues(alpha: .32),
                                p.tone(kCobalt).withValues(alpha: 0),
                              ],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                          ),
                        ),
                        LineChartBarData(
                          spots: patSpots,
                          color: p.positive,
                          barWidth: 0,
                          dotData: FlDotData(
                            show: true,
                            getDotPainter: (s, a, b, c) => FlDotCirclePainter(
                              radius: 5,
                              color: p.positive,
                              strokeWidth: 2.5,
                              strokeColor: p.surfaceCard,
                            ),
                          ),
                        ),
                      ],
                    ),
                    duration: const Duration(milliseconds: 500),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _legend(BuildContext context, Color c, String t) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: c,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
      const SizedBox(width: 6),
      Text(
        t,
        style: TextStyle(
          fontSize: 11.5,
          color: context.cnt.muted,
          fontFeatures: tnum,
        ),
      ),
    ],
  );
}

class _AlocacaoCard extends StatefulWidget {
  const _AlocacaoCard();
  @override
  State<_AlocacaoCard> createState() => _AlocacaoCardState();
}

class _AlocacaoCardState extends State<_AlocacaoCard> {
  int touched = -1;
  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final p = context.cnt;
    final cls = st.classes
        .where((c) => st.classTotal(c) > 0 || st.classTarget(c) > 0)
        .toList();
    final withValue = cls.where((c) => st.classTotal(c) > 0).toList();
    final sel = (touched >= 0 && touched < withValue.length)
        ? withValue[touched]
        : null;
    final scaleMax =
        cls.fold(
          0.0,
          (a, c) => math.max(a, math.max(st.classPct(c), st.classTarget(c))),
        ) *
        1.15;
    return CntSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            'Alocação por Classe',
            subtitle: 'Atual vs. % ideal · toque para detalhar',
            icon: Icons.donut_large_rounded,
            color: kViolet,
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 220,
            child: Stack(
              alignment: Alignment.center,
              children: [
                PieChart(
                  PieChartData(
                    sectionsSpace: 2.5,
                    centerSpaceRadius: 64,
                    startDegreeOffset: -90,
                    pieTouchData: PieTouchData(
                      touchCallback: (e, r) {
                        if (!e.isInterestedForInteractions ||
                            r?.touchedSection == null) {
                          if (e is FlTapUpEvent ||
                              e is FlPanEndEvent ||
                              e is FlLongPressEnd) {
                            return;
                          }
                          return;
                        }
                        final i = r!.touchedSection!.touchedSectionIndex;
                        if (i != touched) setState(() => touched = i);
                      },
                    ),
                    sections: [
                      for (var i = 0; i < withValue.length; i++)
                        () {
                          final slice = p.classColor(withValue[i]);
                          return PieChartSectionData(
                            value: st.classTotal(withValue[i]),
                            color: slice,
                            radius: i == touched ? 40 : 30,
                            showTitle:
                                i == touched || st.classPct(withValue[i]) >= 6,
                            title: pct(st.classPct(withValue[i]), d: 0),
                            titleStyle: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: p.onFill(slice),
                              fontFeatures: tnum,
                            ),
                            titlePositionPercentageOffset: .55,
                            borderSide: i == touched
                                ? BorderSide(color: p.card, width: 2)
                                : const BorderSide(
                                    width: 0,
                                    color: Colors.transparent,
                                  ),
                          );
                        }(),
                    ],
                  ),
                  duration: const Duration(milliseconds: 350),
                ),
                IgnorePointer(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        sel == null ? 'Total' : metaOf(sel).label,
                        style: TextStyle(
                          fontSize: 12,
                          color: p.text,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        brlCompact(sel == null ? st.total : st.classTotal(sel)),
                        style: numStyle(context, size: 16, w: FontWeight.w800),
                      ),
                      if (sel != null)
                        Text(
                          '${pct(st.classPct(sel))} · ideal ${pct(st.classTarget(sel), d: 0)}',
                          style: TextStyle(
                            fontSize: 11,
                            color: p.muted,
                            fontFeatures: tnum,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          for (final c in cls) ...[
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => setState(() => touched = withValue.indexOf(c)),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: p.classColor(c),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            metaOf(c).label,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: sel == c
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: p.text,
                            ),
                          ),
                        ),
                        Text(
                          pct(st.classPct(c), d: 0),
                          style: numStyle(
                            context,
                            size: 13,
                            w: FontWeight.w800,
                          ),
                        ),
                        Text(
                          ' / ${pct(st.classTarget(c), d: 0)}',
                          style: TextStyle(
                            fontSize: 12,
                            color: p.muted,
                            fontFeatures: tnum,
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 58,
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: _gapPill(st.classPct(c) - st.classTarget(c)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ProgressBar(
                      value: scaleMax > 0 ? st.classPct(c) / scaleMax : 0,
                      marker: scaleMax > 0
                          ? st.classTarget(c) / scaleMax
                          : null,
                      color: p.classColor(c),
                      height: 6,
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 4),
          Row(
            children: [
              Container(width: 3, height: 12, color: p.text),
              const SizedBox(width: 6),
              Text(
                'marcador = % ideal da classe',
                style: TextStyle(fontSize: 11, color: p.faint),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _gapPill(double gap) {
    final t = context.cnt;
    if (gap.abs() < .5) return Pill('ok', color: t.textSecondary, fontSize: 10);
    return Pill(
      '${gap > 0 ? '+' : ''}${dec(gap, 0)}pp',
      color: gap > 0 ? t.warning : t.textCobalt,
      fontSize: 10,
    );
  }
}

class _AporteCard extends StatefulWidget {
  const _AporteCard();
  @override
  State<_AporteCard> createState() => _AporteCardState();
}

class _AporteCardState extends State<_AporteCard> {
  TextEditingController? ctl;
  double amount = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ctl == null) {
      final st = AppScope.of(context);
      amount = st.s.portfolio.monthlyContribution;
      ctl = TextEditingController(text: dec(amount, 2));
    }
  }

  @override
  void dispose() {
    ctl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final p = context.cnt;
    final items = st.aporte(amount);
    final used = items.fold(0.0, (a, i) => a + i.amount);
    return CntSectionCard(
      accent: kEmerald,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            'Aporte Inteligente',
            subtitle:
                'Distribui nos ativos mais abaixo do % ideal (Comprar? Sim)',
            icon: Icons.auto_awesome_rounded,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: ctl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: numStyle(context, size: 16, w: FontWeight.w700),
                  decoration: const InputDecoration(
                    prefixText: 'R\$ ',
                    labelText: 'Valor do aporte',
                  ),
                  onChanged: (v) => setState(() => amount = parseNum(v) ?? 0),
                ),
              ),
              const SizedBox(width: 8),
              for (final q in const [3000.0, 6000.0, 10000.0])
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: ActionChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      '${(q / 1000).round()}k',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onPressed: () => setState(() {
                      amount = q;
                      ctl!.text = dec(q, 2);
                    }),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (items.isEmpty)
            CntEmptyState(
              title: emptyAporte.title,
              subtitle: emptyAporte.subtitle,
              icon: Icons.auto_awesome_outlined,
            )
          else
            for (final i in items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    TickerBadge(
                      i.p.ticker,
                      color: context.cnt.classColor(i.p.assetClass),
                      size: 36,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            i.p.balanceClass ? i.p.name : i.p.ticker,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: p.text,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            '${metaOf(i.p.assetClass).label} · ${dec(i.gapPct, 2)}pp abaixo do ideal',
                            style: TextStyle(
                              fontSize: 11,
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
                          brl(i.amount),
                          style: numStyle(
                            context,
                            size: 13.5,
                            w: FontWeight.w800,
                            color: context.cnt.positive,
                          ),
                        ),
                        if (i.shares != null)
                          Text(
                            '${i.p.currency == 'USD' || i.p.assetClass == 'cripto' ? dec(i.shares!, 4) : qty(i.shares!)} cotas',
                            style: TextStyle(
                              fontSize: 11,
                              color: p.muted,
                              fontFeatures: tnum,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
          if (items.isNotEmpty) ...[
            Divider(color: p.border, height: 22),
            Row(
              children: [
                Text(
                  'Distribuído',
                  style: TextStyle(color: p.muted, fontSize: 12.5),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${brl(used)}  ·  sobra ${brl(math.max(0, amount - used))}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: numStyle(context, size: 13, w: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class ProximosEventosCard extends StatelessWidget {
  const ProximosEventosCard({super.key});

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final theme = context.cnt;
    final active = st.active.map((position) => position.ticker).toSet();
    final rows = upcomingPreview(st.feed.agendaFor(active), st.feed.clock);
    final demo = st.s.source['kind'] == 'demo';
    return CntSectionCard(
      key: const Key('proximos-eventos'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            'Próximos eventos',
            subtitle: demo ? 'Demonstração' : 'Agenda da carteira',
            icon: Icons.calendar_month_rounded,
            color: kCobalt,
            trailing: TextButton(
              key: const Key('ver-agenda'),
              onPressed: () => openEventosScreen(context),
              child: const Text('Ver agenda'),
            ),
          ),
          const SizedBox(height: 8),
          if (rows.isEmpty)
            CntEmptyState(
              title: emptyResumoEventos.title,
              subtitle: emptyResumoEventos.subtitle,
              icon: Icons.event_busy_outlined,
            )
          else
            for (var i = 0; i < rows.length; i++)
              Padding(
                key: ValueKey('proximos-eventos-row-$i'),
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    SizedBox(
                      width: 52,
                      child: Text(
                        formatCalendarDate(rows[i].occursOn).substring(0, 5),
                        style: numStyle(context, size: 13, w: FontWeight.w700),
                      ),
                    ),
                    Text(
                      rows[i].ticker,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: theme.textPrimary,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        rows[i].title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: theme.textSecondary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}
