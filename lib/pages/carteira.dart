import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../analytics/adapter.dart';
import '../analytics/engine.dart' as analytics;
import '../empty_copy.dart';
import '../format.dart';
import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'portfolio/metrics.dart';

class CarteiraPage extends StatefulWidget {
  const CarteiraPage({super.key});
  @override
  State<CarteiraPage> createState() => _CarteiraPageState();
}

class _CarteiraPageState extends State<CarteiraPage> {
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return presentAnalytics<Widget>(
      state,
      neutral: const _Protected(),
      asOf: DateTime.now(),
      financial: (input) => _Holdings(input.portfolio),
    );
  }
}

// Keep search input independent of any portfolio, including its scroll extent.
class _Protected extends StatefulWidget {
  const _Protected();
  @override
  State<_Protected> createState() => _ProtectedState();
}

class _ProtectedState extends State<_Protected> {
  bool searching = false;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => ListView(
      padding: cntPagePadding(context),
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: box.maxHeight + kMinInteractiveDimension,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Carteira',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              TextField(
                decoration: const InputDecoration(
                  labelText: 'Buscar ativo',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (s) =>
                    setState(() => searching = s.trim().isNotEmpty),
              ),
              const SizedBox(height: 16),
              const Text(
                'Valores ocultos. Desative a máscara para consultar as posições.',
              ),
              if (searching) ...[
                Text(emptyCarteiraBusca.title),
                Text(emptyCarteiraBusca.subtitle),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

class _Holdings extends StatefulWidget {
  const _Holdings(this.book);
  final analytics.Portfolio book;
  @override
  State<_Holdings> createState() => _HoldingsState();
}

class _HoldingsState extends State<_Holdings> {
  static const keyName = 'cnt_portfolio_columns_v1';
  Set<Field> columns = {
    Field.balance,
    Field.cost,
    Field.priceReturn,
    Field.weight,
    Field.goal,
  };
  final collapsed = <String>{};
  analytics.Asset? detail;
  String query = '';
  String? group;
  bool choosing = false, storageError = false, edited = false;
  Future<void> writes = Future.value();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final names = (await SharedPreferences.getInstance()).getStringList(
        keyName,
      );
      if (!mounted || edited || names == null) return;
      final saved = Field.values.where((f) => names.contains(f.name)).toSet();
      if (saved.isNotEmpty) setState(() => columns = saved);
    } catch (_) {
      if (mounted) setState(() => storageError = true);
    }
  }

  void _toggle(Field f) {
    setState(() {
      edited = true;
      if (!columns.remove(f)) columns.add(f);
    });
    final names = columns.map((f) => f.name).toList();
    writes = writes.then((_) async {
      try {
        final ok = await (await SharedPreferences.getInstance()).setStringList(
          keyName,
          names,
        );
        if (mounted) setState(() => storageError = !ok);
      } catch (_) {
        if (mounted) setState(() => storageError = true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final book = widget.book;
    final assets = book.assets.toSet();
    final groups = <String, List<Position>>{};
    for (final p in st.s.positions) {
      if (assets.contains(identityOf(p)) &&
          (p.quantity == null || p.quantity! > 1e-9)) {
        (groups[p.assetClass] ??= []).add(p);
      }
    }
    final classes = st.classes.where(groups.containsKey);
    final nav = book.evaluate(analytics.Metric.nav);
    final sections = <Widget>[];
    for (final c in classes) {
      if (group != null && group != c) continue;
      final rows = groups[c]!
          .where(
            (p) =>
                p.ticker.toUpperCase().contains(query) ||
                p.name.toUpperCase().contains(query),
          )
          .toList();
      if (rows.isNotEmpty)
        sections.add(_section(st, c, rows, nav.value != null));
    }
    final empty = assets.isEmpty ? emptyCarteiraVazia : emptyCarteiraBusca;
    return ListView(
      padding: cntPagePadding(context),
      children: [
        Text('Carteira', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 12),
        TextField(
          decoration: const InputDecoration(
            labelText: 'Buscar ativo',
            prefixIcon: Icon(Icons.search),
          ),
          onChanged: (s) => setState(() => query = s.trim().toUpperCase()),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final c in <String?>[null, ...classes])
              ChoiceChip(
                label: Text(c == null ? 'Todas' : metaOf(c).label),
                selected: c == group,
                onSelected: (_) => setState(() => group = c),
              ),
            TextButton.icon(
              icon: const Icon(Icons.view_column),
              label: const Text('Colunas'),
              onPressed: () => setState(() => choosing = !choosing),
            ),
          ],
        ),
        if (choosing)
          Wrap(
            spacing: 8,
            children: [
              for (final f in Field.values)
                FilterChip(
                  label: Text(f.label),
                  selected: columns.contains(f),
                  onSelected: columns.length == 1 && columns.contains(f)
                      ? null
                      : (_) => _toggle(f),
                ),
            ],
          ),
        if (storageError)
          const Text(
            'Preferências de colunas indisponíveis neste dispositivo.',
          ),
        if (sections.isEmpty)
          CntEmptyState(
            title: empty.title,
            subtitle: empty.subtitle,
            icon: Icons.search_off_rounded,
          ),
        if (assets.isNotEmpty) ...[
          const SizedBox(height: 12),
          CntSectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Saldo da carteira · ${display(nav)}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  'Cobertura ${nav.coverage.covered}/${nav.coverage.expected} · ${dateBr(nav.period)} · Snapshot',
                ),
                if (nav.reason != null) Text(nav.reason!),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 16,
                  children: [
                    for (final cur in assets.map((a) => a.currency).toSet())
                      Text(
                        'Exposição $cur · ${display(book.evaluate(analytics.Metric.fx, currency: cur))}',
                      ),
                  ],
                ),
                if (assets.any((a) => a.currency == 'USD'))
                  const Text(
                    'Conversão indisponível sem câmbio verificado do dia.',
                  ),
              ],
            ),
          ),
        ],
        ...sections,
      ],
    );
  }

  Widget _section(AppState st, String c, List<Position> rows, bool complete) {
    final open = !collapsed.contains(c);
    final accent = context.cnt.classColor(c);
    final target = st.s.classTargets.any((t) => t.assetClass == c)
        ? pct(st.classTarget(c))
        : 'N/D';
    // Legacy class weights depend on the full portfolio denominator.
    final allocation = complete
        ? '${brl(st.classTotal(c))} · ${pct(st.classPct(c))} atual'
        : 'Saldo e peso N/D';
    final fields = Field.values.where(columns.contains).toList();
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: CntSectionCard(
        accent: accent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: () =>
                  setState(() => open ? collapsed.add(c) : collapsed.remove(c)),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          metaOf(c).label,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text('Classe · $allocation · $target ideal'),
                      ],
                    ),
                  ),
                  Icon(
                    open ? Icons.expand_less : Icons.expand_more,
                    color: accent,
                  ),
                ],
              ),
            ),
            if (open)
              LayoutBuilder(
                builder: (context, box) {
                  final wide =
                      box.maxWidth >= 680 &&
                      MediaQuery.textScalerOf(context).scale(14) <= 18;
                  Widget table() => Table(
                    columnWidths: const {0: FixedColumnWidth(184)},
                    defaultColumnWidth: const FixedColumnWidth(142),
                    defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                    children: [
                      TableRow(
                        children: [
                          _cell('Ativo', start: true),
                          for (final f in fields) _cell(f.label),
                        ],
                      ),
                      for (final p in rows)
                        TableRow(
                          children: [
                            _name(p),
                            for (final f in fields)
                              _cell(fieldValue(widget.book, p, f)),
                          ],
                        ),
                    ],
                  );
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (wide)
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: table(),
                        ),
                      for (final p in rows) ...[
                        if (!wide) ...[
                          const Divider(),
                          _name(p),
                          _facts(p, fields),
                        ],
                        if (detail == identityOf(p)) _detail(st, p),
                      ],
                    ],
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _cell(String label, {bool start = false}) => Padding(
    padding: const EdgeInsets.all(8),
    child: Text(
      label,
      textAlign: start ? TextAlign.start : TextAlign.end,
      style: const TextStyle(fontFeatures: tnum),
    ),
  );

  Widget _name(Position p) => TextButton(
    onPressed: () =>
        setState(() => detail = detail == identityOf(p) ? null : identityOf(p)),
    child: Row(
      children: [
        CntAssetLogo(
          p.ticker,
          assetClass: p.assetClass,
          color: context.cnt.classColor(p.assetClass),
          size: 32,
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(p.ticker)),
        Icon(detail == identityOf(p) ? Icons.expand_less : Icons.expand_more),
      ],
    ),
  );

  Widget _facts(Position p, Iterable<Field> fields) => Wrap(
    spacing: 18,
    runSpacing: 10,
    children: [
      for (final f in fields)
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(f.label, style: Theme.of(context).textTheme.labelMedium),
            Text(
              fieldValue(widget.book, p, f),
              style: const TextStyle(
                fontFeatures: tnum,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
    ],
  );

  Widget _detail(AppState st, Position p) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${p.name} · ${p.currency}',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        if (p.institution != null) Text(p.institution!),
        if (p.indexer != null) Text(p.indexer!),
        const SizedBox(height: 12),
        _facts(p, Field.values),
        const SizedBox(height: 12),
        const Text(
          'DY e YoC exigem série ajustada de 12 meses. Meta zero ou ausente é N/D.',
        ),
        for (final d
            in st
                .divsOf(p.ticker)
                .where(
                  (d) =>
                      d.assetClass == p.assetClass && d.currency == p.currency,
                )
                .take(12))
          Text(
            '${d.typeLabel} · ${dateBr(d.payDate)} · ${money(d.netAmount, d.currency)} · ${d.paid ? "Pago" : "A receber"}',
          ),
        for (final t
            in st
                .txnsOf(p.ticker)
                .where(
                  (t) =>
                      t.assetClass == p.assetClass && t.currency == p.currency,
                )
                .take(300))
          Text(
            '${dateBr(t.date)} · ${t.isBuy ? "Compra" : "Venda"} · ${qty(t.quantity)} × ${money(t.unitPrice, t.currency)}',
          ),
      ],
    ),
  );
}
