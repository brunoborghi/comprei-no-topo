import 'dart:async';

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../analytics/adapter.dart';
import '../analytics/engine.dart' as engine;
import '../bench.dart';
import '../design_system/cnt_navigation.dart';
import '../events_projection.dart';
import '../empty_copy.dart';
import '../format.dart';
import '../links.dart';
import '../market_data/market_data.dart';
import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'dashboard/editor.dart';
import 'dashboard/layout.dart';
import 'dashboard/history.dart';
import 'rentab.dart';
import 'intelligence.dart' show IntelligencePage;

// RentabCard assumes a common monthly base and rebases every point.
bool _comparable(Bench b) {
  if (b.length < 2 || !b.series.containsKey('Carteira')) return false;
  final start = DateTime.tryParse('${b.months.first}-01');
  if (start == null) return false;
  for (final (index, month) in b.months.indexed) {
    if (isoDate(DateTime(start.year, start.month + index)).substring(0, 7) !=
        month) {
      return false;
    }
  }
  return b.series.values.every(
    (series) =>
        series.length == b.length &&
        series.every((value) => value.isFinite && value > -100),
  );
}

class ResumoPage extends StatelessWidget {
  const ResumoPage({super.key, this.focus});
  // O integrador fornece o cache público. A página nunca inicia uma consulta.
  final FocusRepository? focus;
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return CntFinancialScope(
      masked: state.privacy.masked,
      builder: (context) => presentAnalytics<Widget>(
        state,
        neutral: const SizedBox.shrink(),
        asOf: DateTime.now(),
        financial: (input) => Material(
          type: MaterialType.transparency,
          child: _Dashboard(input.portfolio, focus),
        ),
      ),
    );
  }
}

class _Dashboard extends StatefulWidget {
  final engine.Portfolio portfolio;
  final FocusRepository? focus;
  const _Dashboard(this.portfolio, this.focus);
  @override
  State<_Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<_Dashboard> {
  late AppState owner;
  Layouts get layouts => owner.preferences.layouts;
  AppState? previous;
  bool busy = true;
  String? warning;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    owner = AppScope.of(context);
    if (previous == owner) return;
    previous = owner;
    load();
  }

  Future<void> load() async {
    try {
      await owner.ensureLayouts();
      if (mounted) {
        setState(() {
          busy = false;
          warning = null;
        });
      }
    } catch (_) {
      if (mounted) setState(() => warning = 'Não foi possível ler os layouts.');
    }
  }

  Future<void> commit(Layouts next) async {
    setState(() => busy = true);
    try {
      await owner.setLayouts(next);
      if (mounted) {
        setState(() {
          warning = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => warning = 'Falha ao salvar. Layout anterior mantido.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> selectLayout() async {
    final result = await showDialog<String>(
      context: context,
      builder: (_) => _LayoutPicker(layouts),
    );
    if (mounted && result != null && result != layouts.active) {
      await commit(Layouts(result, layouts.custom));
    }
  }

  Future<void> edit({bool copy = false}) async {
    final result = await Navigator.push<Layouts>(
      context,
      MaterialPageRoute(builder: (_) => DashboardEditor(layouts, copy: copy)),
    );
    if (mounted && result != null) await commit(result);
  }

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final padding = cntPagePadding(context);
    return RefreshIndicator(
      onRefresh: st.refreshQuotes,
      child: LayoutBuilder(
        builder: (context, c) {
          final width = c.maxWidth - padding.horizontal;
          final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
          const gap = CntTheme.gridGap;
          final half = (width - gap) / 2;
          final third = (width - gap * 2) / 3;
          final items = layouts.current;
          final order = items.keys.toList();
          // Somente a composição visual do preset. O editor e os layouts
          // personalizados continuam usando a ordem persistida.
          if (layouts.active == 'Executivo') {
            order.remove(Tile.allocation);
            order.insert(order.indexOf(Tile.history) + 1, Tile.allocation);
          }
          final triple =
              order.length >= 3 &&
              order.take(3).every((t) => t.index < 3 && !items[t]!);
          double size(Tile t) {
            if (items[t]!) return width;
            if (t.index < 3 && triple) {
              if (third >= 245 * scale) return third;
              if (t == Tile.nav) return width;
              if (half >= 220 * scale) return half;
            }
            return half >= 360 * scale ? half : width;
          }

          return ListView(
            padding: padding,
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Visão geral',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ),
              Text(
                "${st.s.source['kind'] == 'demo' ? 'Dados de demonstração' : 'Carteira local'} · ${st.quoteMsg}",
                style: TextStyle(color: context.cnt.textSecondary),
              ),
              const SizedBox(height: 12),
              CntActions(
                children: [
                  Tooltip(
                    message: "Selecionar layout",
                    child: OutlinedButton(
                      onPressed: busy ? null : selectLayout,
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(layouts.active),
                          const Icon(Icons.arrow_drop_down),
                        ],
                      ),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: busy ? null : () => edit(),
                    icon: const Icon(Icons.tune),
                    label: const Text('Personalizar'),
                  ),
                  IconButton(
                    tooltip: layouts.custom.containsKey(layouts.active)
                        ? 'Duplicar'
                        : 'Criar layout',
                    onPressed: busy ? null : () => edit(copy: true),
                    icon: const Icon(Icons.copy_outlined),
                  ),
                ],
              ),
              if (warning != null)
                Wrap(
                  children: [
                    Text(warning!),
                    if (busy)
                      TextButton(
                        onPressed: load,
                        child: const Text('Tentar novamente'),
                      ),
                  ],
                ),
              const SizedBox(height: 16),
              Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final t in order)
                    SizedBox(
                      key: ValueKey(t),
                      width: size(t),
                      child: card(t, st),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget card(Tile t, AppState st) {
    final p = widget.portfolio;
    late final nav = p.evaluate(engine.Metric.nav);
    late final assets = p.assets.toList();
    late final n = assets.length.clamp(0, 5);
    late final missing =
        'N/D · ${nav.reason} (${nav.coverage.covered}/${nav.coverage.expected})';
    Widget panel(List<Widget> children) => CntSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              t.label,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
    Widget method(String explanation) => ExpansionTile(
      title: const Text('Metodologia'),
      minTileHeight: CntTheme.touchTarget,
      tilePadding: EdgeInsets.zero,
      expandedAlignment: Alignment.centerLeft,
      children: [Text(explanation)],
    );
    String percent(engine.Result result) =>
        result.value == null ? 'N/D' : pct(_number(result.value!), d: 2);
    switch (t) {
      case Tile.nav:
        final target = st.s.portfolio.targetPatrimony;
        final value = nav.value;
        final coverage = nav.coverage;
        return CntKpiCard(
          featured: true,
          title: 'Patrimônio Total',
          icon: Icons.account_balance_wallet_outlined,
          color: context.cnt.primary,
          value: value == null ? 'N/D' : brl(_number(value)),
          sub: value == null
              ? "${coverage.covered > 0 ? 'Parcial · ' : ''}${nav.reason} (${coverage.covered}/${coverage.expected})"
              : 'BRL · ${dateBr(nav.period)} · ${assets.length == 1 ? '1 ativo' : '${assets.length} ativos'}',
          progress: target > 0 && value != null
              ? (_number(value) / target).clamp(0, 1).toDouble()
              : null,
          details: target > 0
              ? Semantics(
                  value: value == null
                      ? null
                      : 'Progresso da meta · ${pct(_number(value) / target * 100)}',
                  child: Text('Meta de patrimônio · ${brl(target)}'),
                )
              : null,
        );
      case Tile.returns:
        final b = st.bench;
        final separate = layouts.current.containsKey(Tile.benchmarks);
        return CntKpiCard(
          title: 'Retorno pessoal',
          icon: Icons.timeline,
          color: context.cnt.textCobalt,
          value: 'N/D',
          sub: 'Fluxos sem conciliação',
          details: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (b != null && !_comparable(b))
                const Text('Referência · N/D por lacuna na série')
              else if (!separate)
                Text(
                  b == null
                      ? 'Referência · N/D'
                      : 'Referência desde ${b.startLabel(0)} · ${pct(b.ret("Carteira", 0, b.length - 1))}',
                ),
              method(
                'O retorno pessoal e a composição do resultado exigem fluxos reconciliados. A série Carteira é uma referência mensal.',
              ),
            ],
          ),
        );
      case Tile.income:
        final months = st.last12;
        String month(MonthTotal m) => '${m.month}/${m.year}';
        return CntKpiCard(
          title: 'Proventos · agregado',
          icon: Icons.payments_outlined,
          color: context.cnt.positive,
          value: months.isEmpty ? 'N/D' : brl(st.div12),
          sub: months.isEmpty
              ? 'Sem agregados mensais'
              : '${months.length == 1 ? month(months.first) : "${month(months.first)} – ${month(months.last)}"} · ${months.length}/12 registros',
          details: method(
            'O agregado mensal pode incluir pendências. Recebido líquido · N/D sem conciliação.',
          ),
        );
      case Tile.events:
        return const ProximosEventosCard();
      case Tile.history:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const DashboardHistory(),
            TextButton.icon(
              onPressed:
                  CntShellScope.maybeOf(context)?.openIntelligence ??
                  () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const IntelligencePage(),
                    ),
                  ),
              icon: const Icon(Icons.timeline),
              label: const Text('Analisar histórico'),
            ),
          ],
        );
      case Tile.benchmarks:
        final b = st.bench;
        return panel([
          const Text('Referências de mercado · sem retorno pessoal'),
          if (b == null)
            const RentabCard()
          else if (!_comparable(b))
            const Text('N/D · Série insuficiente.')
          else
            _References(b, st.preferences.local.benchmark?.name.toUpperCase()),
          const Divider(),
          _FocusPanel(widget.focus),
        ]);
      case Tile.targets:
        return panel([
          if (st.s.portfolio.targetMonthlyDividends > 0)
            Text(
              'Meta de renda mensal · ${brl(st.s.portfolio.targetMonthlyDividends)}',
            ),
          if (st.s.portfolio.monthlyContribution > 0)
            Text(
              'Aporte mensal configurado · ${brl(st.s.portfolio.monthlyContribution)}',
            ),
          if (st.s.classTargets.isEmpty)
            const CntEmptyState(
              title: 'Metas por classe · N/D',
              subtitle: 'Defina metas por classe.',
            ),
          for (final target in st.s.classTargets) ...[
            Text(
              '${metaOf(target.assetClass).label} · ${pct(target.targetPercent)}',
            ),
            ProgressBar(
              value: target.targetPercent / 100,
              color: context.cnt.classColor(target.assetClass),
            ),
            const SizedBox(height: 12),
          ],
        ]);
      case Tile.news:
        final news = st.feed.newsFor(st.active.map((x) => x.ticker).toSet());
        return panel([
          if (news.isEmpty)
            const CntEmptyState(title: 'Sem notícias disponíveis.'),
          for (final item in news.take(3))
            Text(
              '${item.ticker} · ${item.publishedAt.split('T').first}\n${item.title}',
            ),
          TextButton(
            onPressed: () => openEventosScreen(context),
            child: const Text('Eventos e notícias'),
          ),
        ]);
      case Tile.concentration:
        if (nav.value == null) return panel([Text(missing)]);
        final top = p.evaluate(engine.Metric.top, top: n);
        if (top.value == null) return panel([Text(top.reason ?? 'N/D')]);
        final hhi = p.evaluate(engine.Metric.hhi).value;
        return panel([
          CntFinancialValue(
            value: 'Top $n · ${percent(top)}',
            status: CntFinancialStatus.confirmed,
            currency: '% do patrimônio em BRL',
            period: dateBr(nav.period),
            source: nav.context.source,
            coverage:
                '${nav.coverage.covered}/${nav.coverage.expected} posições',
            method:
                'Top $n reúne os maiores pesos. O HHI mede a concentração dos pesos de todas as posições.',
          ),
          Text('HHI · ${hhi == null ? 'N/D' : dec(_number(hhi), 4)}'),
          for (final currency in assets.map((a) => a.currency).toSet())
            Text(
              'Denominação $currency · ${percent(p.evaluate(engine.Metric.fx, currency: currency))}',
            ),
        ]);
      case Tile.positions:
      case Tile.allocation:
        if (nav.value == null) return panel([Text(missing)]);
        final weights = {
          for (final asset in assets)
            asset: p.evaluate(engine.Metric.weight, asset: asset).value,
        };
        if (weights.values.contains(null)) {
          return panel([const Text('N/D · Base de pesos inválida.')]);
        }
        assets.sort((a, b) => weights[b]!.compareTo(weights[a]!));
        if (t == Tile.positions) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  t.label,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              for (final a in assets.take(n)) ...[
                const SizedBox(height: CntTheme.iconGap),
                CntAssetRow(
                  ticker: a.ticker,
                  name:
                      "${metaOf(a.group).label} · ${pct(_number(weights[a]!), d: 2)}",
                  balance: brl(
                    _number(p.evaluate(engine.Metric.nav, asset: a).value!),
                  ),
                  performance: 'N/D',
                ),
              ],
            ],
          );
        }
        final groups = <String, engine.Amount>{};
        for (final a in assets) {
          groups[a.group] =
              (groups[a.group] ?? engine.Amount.zero) + weights[a]!;
        }
        return panel([
          for (final entry in groups.entries) ...[
            Text(
              '${metaOf(entry.key).label} · ${pct(_number(entry.value), d: 2)}',
            ),
            ProgressBar(
              value: _number(entry.value) / 100,
              color: context.cnt.classColor(entry.key),
              height: 8,
            ),
            const SizedBox(height: 12),
          ],
        ]);
    }
  }
}

double _number(engine.Amount value) =>
    value.numerator.toDouble() / value.denominator.toDouble();

class ProximosEventosCard extends StatelessWidget {
  const ProximosEventosCard({super.key});

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    return st.privacy.present<Widget>(
      neutral: const SizedBox.shrink(),
      financial: () => _visible(context, st),
    );
  }

  Widget _visible(BuildContext context, AppState st) {
    final theme = context.cnt;
    final active = st.active.map((position) => position.ticker).toSet();
    final rows = upcomingPreview(st.feed.agendaFor(active), st.feed.clock);
    final demo = st.s.source['kind'] == 'demo';
    return CntSectionCard(
      key: const Key('proximos-eventos'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      'Próximos eventos',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  Text(demo ? 'Demonstração' : 'Agenda da carteira'),
                ],
              ),
              TextButton(
                key: const Key('ver-agenda'),
                onPressed: () => openEventosScreen(context),
                child: const Text('Ver agenda'),
              ),
            ],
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
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${formatCalendarDate(rows[i].occursOn)} · ${rows[i].ticker}',
                      style: numStyle(context, size: 13, w: FontWeight.w700),
                    ),
                    Text(
                      rows[i].title,
                      style: TextStyle(color: theme.textSecondary),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class _References extends StatefulWidget {
  const _References(this.bench, this.preferred);
  final Bench bench;
  final String? preferred;
  @override
  State<_References> createState() => _ReferencesState();
}

class _ReferencesState extends State<_References> {
  int window = 0;
  Set<String> selected = {};
  bool table = false;

  @override
  Widget build(BuildContext context) {
    final b = widget.bench;
    final theme = context.cnt;
    final end = b.length - 1;
    final base = window == 0 ? 0 : (end - window).clamp(0, end).toInt();
    final keys = <String>{
      if (widget.preferred case final key? when b.series.containsKey(key)) key,
      ...b.series.keys,
    };
    final visible = keys
        .where((key) => selected.isEmpty || selected.contains(key))
        .toList();
    final reference = b.ret('Carteira', base, end);
    final cdi = b.series.containsKey('CDI') ? b.ret('CDI', base, end) : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        CntTabs<int>.periods(
          options: const {
            1: '1M',
            3: '3M',
            6: '6M',
            12: '1A',
            24: '2A',
            60: '5A',
            0: 'Tudo',
          },
          value: window,
          onChanged: (v) => setState(() => window = v),
        ),
        const SizedBox(height: 8),
        Text('${b.startLabel(base)} – ${b.label(end, short: false)}'),
        CntFilters<String>(
          options: {for (final k in keys) k: k},
          value: selected,
          onChanged: (v) => setState(() => selected = v),
        ),
        CntTabs<bool>(
          label: 'Visualização de referências',
          options: const {false: 'Gráfico', true: 'Dados'},
          value: table,
          onChanged: (v) => setState(() => table = v),
        ),
        const SizedBox(height: 12),
        if (table)
          for (var i = end; i >= base; i--) ...[
            Text(
              b.label(i, short: false),
              style: Theme.of(context).textTheme.titleSmall,
            ),
            for (final k in visible)
              Text('$k · ${pct(b.ret(k, base, i), d: 2, sign: true)}'),
            const Divider(),
          ]
        else if (visible.isNotEmpty) ...[
          for (final k in visible)
            Row(
              children: [
                Icon(Icons.circle, size: 12, color: theme.series(k)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '$k · ${pct(b.ret(k, base, end), d: 2, sign: true)}',
                    style: numStyle(context, size: 16, w: FontWeight.w600),
                  ),
                ),
              ],
            ),
          const SizedBox(height: 16),
          Semantics(
            label: 'Evolução das referências. Todos os pontos na aba Dados.',
            child: SizedBox(
              height: 200,
              child: LineChart(
                LineChartData(
                  titlesData: const FlTitlesData(show: false),
                  borderData: FlBorderData(show: false),
                  gridData: FlGridData(
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (v) =>
                        CntChartContainer.grid(theme, zero: v == 0),
                  ),
                  lineTouchData: LineTouchData(
                    touchTooltipData: CntChartContainer.line(
                      theme: theme,
                      items: (spots) => [
                        for (final spot in spots)
                          LineTooltipItem(
                            '${b.label(spot.x.toInt())} · ${visible[spot.barIndex]} ${pct(spot.y, d: 2)}',
                            CntChartContainer.style(theme),
                          ),
                      ],
                    ),
                  ),
                  lineBarsData: [
                    for (final k in visible)
                      LineChartBarData(
                        spots: [
                          for (var i = base; i <= end; i++)
                            FlSpot(i.toDouble(), b.ret(k, base, i)),
                        ],
                        color: theme.series(k),
                        barWidth: k == 'Carteira' ? 3 : 2,
                        dashArray: k == 'IPCA' ? [5, 4] : null,
                        dotData: const FlDotData(show: false),
                      ),
                  ],
                ),
                duration: Duration.zero,
              ),
            ),
          ),
        ],
        if (cdi != null &&
            visible.contains('Carteira') &&
            visible.contains('CDI'))
          Text(
            '${pct(reference - cdi, d: 2, sign: true)} vs CDI${cdi.abs() > .01 ? ' · ${dec(reference / cdi * 100, 0)}% do CDI' : ''}',
          ),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          minTileHeight: CntTheme.touchTarget,
          title: const Text('Fontes e método'),
          children: [
            const Text(
              'Composição geométrica mensal. Carteira é uma série calibrada de referência.',
            ),
            for (final k in visible)
              Text('$k · ${b.sources[k] ?? "Série mensal local"}'),
          ],
        ),
      ],
    );
  }
}

class _FocusPanel extends StatefulWidget {
  const _FocusPanel(this.repository);
  final FocusRepository? repository;

  @override
  State<_FocusPanel> createState() => _FocusPanelState();
}

class _FocusPanelState extends State<_FocusPanel> with WidgetsBindingObserver {
  Timer? expiry;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && widget.repository != null) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    expiry?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = widget.repository?.read();
    expiry?.cancel();
    if (snapshot != null && snapshot.freshness == Freshness.fresh) {
      final remaining = snapshot.observations.first.validUntil.difference(
        DateTime.now(),
      );
      if (remaining > Duration.zero) {
        expiry = Timer(remaining, () => setState(() {}));
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (snapshot == null || snapshot.freshness == Freshness.missing)
          const Text('Focus · N/D · sem pesquisa diária em cache')
        else
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            minTileHeight: CntTheme.touchTarget,
            title: Text(
              'Focus · expectativas diárias${snapshot.freshness == Freshness.stale ? " · desatualizadas" : ""}',
            ),
            subtitle: const Text('BCB · cobertura parcial'),
            children: [
              for (final row in snapshot.observations)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    '${row.series} · ${row.horizon} · ${dec(row.value)} ${row.unit}',
                  ),
                  subtitle: Text(
                    'Referência ${dateBr(isoDate(row.reference))} · coleta ${hhmm(row.collectedAt)} UTC · ${row.respondents ?? "N/D"} respondentes · ${row.source.host}',
                  ),
                ),
            ],
          ),
        CntActions(
          children: [
            TextButton(
              onPressed: () => openExternal(context, weeklyFocusReport),
              child: const Text('Boletim semanal do BCB'),
            ),
          ],
        ),
      ],
    );
  }
}

class _LayoutPicker extends StatefulWidget {
  const _LayoutPicker(this.layouts);
  final Layouts layouts;

  @override
  State<_LayoutPicker> createState() => _LayoutPickerState();
}

class _LayoutPickerState extends State<_LayoutPicker> {
  final search = TextEditingController();
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final names = widget.layouts.names.where(
      (n) => n.toLowerCase().contains(search.text.trim().toLowerCase()),
    );
    return AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.all(CntTheme.cardPadding),
      title: const Text('Selecionar layout'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.layouts.custom.isNotEmpty)
            CntSearch(
              controller: search,
              label: 'Buscar layout',
              onChanged: (_) => setState(() {}),
            ),
          if (names.isEmpty)
            const CntEmptyState(title: 'Nenhum layout encontrado'),
          for (final name in names)
            ListTile(
              contentPadding: EdgeInsets.zero,
              selected: name == widget.layouts.active,
              title: Text(name),
              trailing: name == widget.layouts.active
                  ? const CntGlyph(CntIcon.check)
                  : null,
              onTap: () => Navigator.pop(context, name),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
      ],
    );
  }
}
