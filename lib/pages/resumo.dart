import 'package:material_ui/material_ui.dart';

import '../analytics/adapter.dart';
import '../analytics/engine.dart' as engine;
import '../bench.dart';
import '../design_system/cnt_navigation.dart';
import '../events_projection.dart';
import '../empty_copy.dart';
import '../format.dart';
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
  const ResumoPage({super.key});
  @override
  Widget build(BuildContext context) => presentAnalytics<Widget>(
    AppScope.of(context),
    neutral: const Center(child: Text('Valores ocultos')),
    asOf: DateTime.now(),
    financial: (input) => Material(
      type: MaterialType.transparency,
      child: _Dashboard(input.portfolio),
    ),
  );
}

class _Dashboard extends StatefulWidget {
  final engine.Portfolio portfolio;
  const _Dashboard(this.portfolio);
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
          final gap = 16.0;
          final half = (width - gap) / 2;
          final third = (width - gap * 2) / 3;
          final items = layouts.current;
          final order = items.keys.toList();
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
              Text(
                'Visão geral',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              Text(
                '${st.s.source['kind'] == 'demo' ? 'Dados de demonstração' : 'Carteira local'} · ${st.quoteMsg}',
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  PopupMenuButton<String>(
                    enabled: !busy,
                    tooltip: 'Selecionar layout',
                    onSelected: (s) => commit(Layouts(s, layouts.custom)),
                    itemBuilder: (_) => [
                      for (final n in layouts.names)
                        CheckedPopupMenuItem(
                          checked: n == layouts.active,
                          value: n,
                          child: Text(n),
                        ),
                    ],
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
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
                  TextButton(
                    onPressed: busy ? null : () => edit(copy: true),
                    child: Text(
                      layouts.custom.containsKey(layouts.active)
                          ? 'Duplicar'
                          : 'Criar layout',
                    ),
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
          Text(t.label, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
    Widget metric(String value) =>
        Text(value, style: numStyle(context, size: 24, w: FontWeight.w700));
    String percent(engine.Result result) =>
        result.value == null ? 'N/D' : pct(_number(result.value!), d: 2);
    switch (t) {
      case Tile.nav:
        final target = st.s.portfolio.targetPatrimony;
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: CntTheme.heroGradient,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(CntTheme.cardRadius),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: DefaultTextStyle(
              style: Theme.of(context).textTheme.bodyMedium!
                  .copyWith(color: CntTheme.navyMuted),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Patrimônio Total',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (nav.value == null)
                    Text(missing)
                  else ...[
                    Text(
                      brl(_number(nav.value!)),
                      style: numStyle(
                        context,
                        size: 30,
                        w: FontWeight.w700,
                      ).copyWith(color: Colors.white),
                    ),
                    Text(
                      'NAV · ${dateBr(nav.period)} · ${assets.length == 1 ? '1 ativo' : '${assets.length} ativos'}',
                    ),
                    if (target > 0) ...[
                      const SizedBox(height: 12),
                      LinearProgressIndicator(
                        value: (_number(nav.value!) / target).clamp(0, 1),
                        backgroundColor: CntTheme.sidebarTrack,
                        color: kEmerald,
                        semanticsLabel: 'Progresso da meta',
                      ),
                    ],
                  ],
                  if (target > 0) ...[
                    const SizedBox(height: 8),
                    Text('Meta de patrimônio · ${brl(target)}'),
                  ],
                ],
              ),
            ),
          ),
        );
      case Tile.returns:
        final b = st.bench;
        return panel([
          metric('N/D'),
          const Text(
            'Retorno pessoal e composição do resultado exigem fluxos reconciliados.',
          ),
          Text(
            b == null
                ? 'Referência desde Mar/2020 · N/D'
                : _comparable(b)
                ? 'Referência desde ${b.startLabel(0)} · ${pct(b.ret('Carteira', 0, b.length - 1))}'
                : 'Referência · N/D por lacuna na série',
          ),
        ]);
      case Tile.income:
        final months = st.last12;
        String month(MonthTotal m) => '${m.month}/${m.year}';
        return panel([
          if (months.isEmpty)
            const Text('N/D · Sem agregados mensais.')
          else ...[
            metric(brl(st.div12)),
            Text(
              '${month(months.first)} – ${month(months.last)} · ${months.length} registros mensais',
            ),
            const Text('Agregado legado, pode incluir pendências.'),
          ],
          const Text('Recebido líquido · N/D sem conciliação'),
        ]);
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
          const Text(
            'Séries de referência, sem comparação com o retorno pessoal.',
          ),
          if (b == null)
            const RentabCard()
          else if (!_comparable(b))
            const Text('N/D · Série insuficiente.')
          else ...[
            Text('${b.months.first} – ${b.months.last}'),
            for (final k in <String>{
              if (st.preferences.local.benchmark case final index?
                  when b.series.containsKey(index.name.toUpperCase()))
                index.name.toUpperCase(),
              ...b.series.keys,
            })
              Text('$k · ${pct(b.ret(k, 0, b.length - 1), d: 2)}'),
            if (MediaQuery.textScalerOf(context).scale(16) <= 18)
              const RentabCard(),
          ],
          const Divider(),
          const Text('Focus · N/D até validação da fonte pública do BCB.'),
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
            const Text('N/D · Defina metas por classe.'),
          for (final target in st.s.classTargets)
            Text(
              '${metaOf(target.assetClass).label} · ${pct(target.targetPercent)}',
            ),
        ]);
      case Tile.news:
        final news = st.feed.newsFor(st.active.map((x) => x.ticker).toSet());
        return panel([
          if (news.isEmpty) const Text('Sem notícias disponíveis.'),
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
        final hhi = p.evaluate(engine.Metric.hhi).value;
        return panel([
          metric('Top $n · ${percent(p.evaluate(engine.Metric.top, top: n))}'),
          Text('HHI · ${hhi == null ? 'N/D' : dec(_number(hhi), 4)}'),
          Text(
            '${assets.length == 1 ? '1 posição aberta' : '${assets.length} posições abertas'} · ${dateBr(nav.period)}',
          ),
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
          return panel([
            for (final a in assets.take(n))
              Row(
                children: [
                  TickerBadge(
                    a.ticker,
                    color: context.cnt.textCobalt,
                    size: 36,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${a.ticker} · ${pct(_number(weights[a]!), d: 2)}',
                    ),
                  ),
                ],
              ),
          ]);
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
                  Text(
                    'Próximos eventos',
                    style: Theme.of(context).textTheme.titleMedium,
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
                padding: const EdgeInsets.symmetric(vertical: 6),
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
