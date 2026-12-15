import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../empty_copy.dart';
import '../format.dart';
import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';

class CarteiraPage extends StatefulWidget {
  const CarteiraPage({super.key});
  @override
  State<CarteiraPage> createState() => _CarteiraPageState();
}

class _CarteiraPageState extends State<CarteiraPage> {
  String q = '';
  String? filter;
  final collapsed = <String>{};

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final p = context.cnt;
    final query = q.trim().toUpperCase();
    bool match(Position x) =>
        query.isEmpty ||
        x.ticker.toUpperCase().contains(query) ||
        x.name.toUpperCase().contains(query);
    final cls = st.classes.where((c) => filter == null || c == filter).toList();
    final sections = <Widget>[];
    for (final c in cls) {
      final items = st.inClass(c).where(match).toList();
      if (items.isEmpty) continue;
      sections.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: _section(context, st, c, items),
        ),
      );
    }
    return ListView(
      padding: cntPagePadding(context),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Carteira',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: p.text,
                    ),
                  ),
                  Text(
                    '${st.active.length} posições ativas · ${brl(st.total)}',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: p.muted,
                      fontFeatures: tnum,
                    ),
                  ),
                ],
              ),
            ),
            CntMetricPill.reference(st.officialReturn),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search_rounded),
            hintText: 'Buscar ativo (ex.: PETR4, HGRU11)',
          ),
          onChanged: (v) => setState(() => q = v),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _chip(context, null, 'Todas', context.cnt.textSecondary),
              for (final c in st.classes)
                if (st.classTotal(c) > 0)
                  _chip(context, c, metaOf(c).label, context.cnt.classColor(c)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (sections.isEmpty)
          CntEmptyState(
            title: (query.isEmpty && filter == null && st.active.isEmpty)
                ? emptyCarteiraVazia.title
                : emptyCarteiraBusca.title,
            subtitle: (query.isEmpty && filter == null && st.active.isEmpty)
                ? emptyCarteiraVazia.subtitle
                : emptyCarteiraBusca.subtitle,
            icon: Icons.search_off_rounded,
          ),
        ...sections,
      ],
    );
  }

  Widget _chip(BuildContext context, String? c, String label, Color color) {
    final sel = filter == c;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(label),
        selected: sel,
        showCheckmark: false,
        selectedColor: color.withValues(alpha: .2),
        side: BorderSide(color: sel ? color : context.cnt.border),
        labelStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: sel ? color : context.cnt.muted,
        ),
        onSelected: (_) => setState(() => filter = c),
      ),
    );
  }

  Widget _section(
    BuildContext context,
    AppState st,
    String c,
    List<Position> items,
  ) {
    final p = context.cnt;
    final m = metaOf(c);
    final accent = context.cnt.classColor(c);
    final open = !collapsed.contains(c);
    final atual = st.classPct(c), ideal = st.classTarget(c);
    final scale = math.max(atual, ideal) * 1.2;
    return CntSectionCard(
      padding: EdgeInsets.zero,
      accent: accent,
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () =>
                setState(() => open ? collapsed.add(c) : collapsed.remove(c)),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 10, 12),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: .16),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(m.icon, size: 18, color: accent),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              m.label,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: p.text,
                              ),
                            ),
                            Text(
                              '${items.length} ativo${items.length == 1 ? '' : 's'}',
                              style: TextStyle(fontSize: 11.5, color: p.muted),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            brl(st.classTotal(c)),
                            style: numStyle(
                              context,
                              size: 14.5,
                              w: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '${pct(atual)} atual · ${pct(ideal, d: 0)} ideal',
                            style: TextStyle(
                              fontSize: 11,
                              color: p.muted,
                              fontFeatures: tnum,
                            ),
                          ),
                        ],
                      ),
                      Icon(
                        open
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                        color: p.muted,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ProgressBar(
                    value: scale > 0 ? atual / scale : 0,
                    marker: scale > 0 ? ideal / scale : null,
                    color: accent,
                    height: 6,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      CntMetricPill.variation(
                        st.classVariation(c),
                        fullLabel: true,
                      ),
                      CntMetricPill.rentability(
                        st.classReturn(c),
                        fullLabel: true,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (open && cntWide(context)) ...[
            Divider(height: 1, color: p.border),
            Container(
              color: p.cardHi.withValues(alpha: .6),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              child: Row(
                children: [
                  for (final h in const [
                    ('Ativo', 34),
                    ('Preço', 13),
                    ('Saldo', 15),
                    ('Variação', 10),
                    ('Rentabilidade', 12),
                    ('% Cart / Ideal', 14),
                    ('Nota', 6),
                  ])
                    Expanded(
                      flex: h.$2,
                      child: Text(
                        h.$1.toUpperCase(),
                        textAlign: h.$1 == 'Ativo'
                            ? TextAlign.left
                            : TextAlign.right,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: p.faint,
                          letterSpacing: .8,
                        ),
                      ),
                    ),
                  const SizedBox(width: 92),
                ],
              ),
            ),
          ],
          if (open)
            for (final x in items) ...[
              Divider(height: 1, color: p.border),
              _AssetRow(x),
            ],
        ],
      ),
    );
  }
}

class _AssetRow extends StatelessWidget {
  final Position x;
  const _AssetRow(this.x);
  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final p = context.cnt;
    final accent = p.classColor(x.assetClass);
    final cur = x.currency;
    final buy = st.shouldBuy(x);
    final sub = x.balanceClass
        ? [x.indexer, x.institution].whereType<String>().join(' · ')
        : 'Qtd ${qty(x.quantity ?? 0)}${x.averagePrice != null ? ' · PM ${money(x.averagePrice!, cur)}' : ''}';
    if (cntWide(context)) {
      return _wideRow(context, st, p, accent, cur, buy, sub);
    }
    return InkWell(
      onTap: () => showAssetSheet(context, x),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CntAssetLogo(
                  x.ticker,
                  color: accent,
                  size: 40,
                  assetClass: x.assetClass,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        x.balanceClass ? x.name : x.ticker,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: p.text,
                          fontSize: x.balanceClass ? 12.5 : 14.5,
                        ),
                      ),
                      if (sub.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            sub,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: p.muted,
                              fontFeatures: tnum,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      brl(st.value(x)),
                      style: numStyle(context, size: 14, w: FontWeight.w800),
                    ),
                    if (x.currentPrice != null && !x.balanceClass)
                      Text(
                        '${money(x.currentPrice!, cur)}${x.dayChangePct != null ? '  ${pct(x.dayChangePct!, d: 2, sign: true)}' : ''}',
                        style: TextStyle(
                          fontSize: 11,
                          fontFeatures: tnum,
                          color: x.dayChangePct == null
                              ? p.muted
                              : (x.dayChangePct! >= 0
                                    ? p.positive
                                    : p.negative),
                        ),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 9),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                CntMetricPill.variation(x.variation),
                CntMetricPill.rentability(x.totalReturn),
                Pill(
                  '★ ${x.note == null ? '–' : dec(x.note!, 0)}',
                  color: p.warning,
                ),
                Pill(
                  '${pct(st.assetPct(x), d: 2)} / ${pct(x.idealPercent, d: 2)}',
                  color: p.textSecondary,
                ),
                buy
                    ? Pill('Comprar', color: p.brandEmerald, filled: true)
                    : Pill('Aguardar', color: p.textSecondary),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _wideRow(
    BuildContext context,
    AppState st,
    CntTheme p,
    Color accent,
    String cur,
    bool buy,
    String sub,
  ) {
    Widget cell(
      String t, {
      Color? color,
      double flex = 1,
      FontWeight w = FontWeight.w600,
    }) => Expanded(
      flex: (flex * 10).round(),
      child: Text(
        t,
        textAlign: TextAlign.right,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: numStyle(context, size: 13, w: w, color: color ?? p.text),
      ),
    );
    Color sc(double? v) =>
        v == null ? p.muted : (v >= 0 ? p.positive : p.negative);
    return InkWell(
      onTap: () => showAssetSheet(context, x),
      hoverColor: accent.withValues(alpha: .05),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
        child: Row(
          children: [
            Expanded(
              flex: 34,
              child: Row(
                children: [
                  CntAssetLogo(
                    x.ticker,
                    color: accent,
                    size: 36,
                    assetClass: x.assetClass,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          x.balanceClass ? x.name : x.ticker,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: p.text,
                            fontSize: x.balanceClass ? 12.5 : 14,
                          ),
                        ),
                        if (sub.isNotEmpty)
                          Text(
                            sub,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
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
            cell(
              x.currentPrice != null && !x.balanceClass
                  ? money(x.currentPrice!, cur)
                  : '—',
              flex: 1.3,
            ),
            cell(brl(st.value(x)), flex: 1.5, w: FontWeight.w800),
            cell(
              x.variation == null ? '—' : pct(x.variation!, sign: true),
              color: sc(x.variation),
              w: FontWeight.w600,
            ),
            cell(
              x.totalReturn == null ? '—' : pct(x.totalReturn!, sign: true),
              color: sc(x.totalReturn),
              w: FontWeight.w800,
            ),
            cell(
              '${pct(st.assetPct(x), d: 2)} / ${pct(x.idealPercent, d: 1)}',
              flex: 1.4,
              color: p.muted,
            ),
            cell(
              '★ ${x.note == null ? '–' : dec(x.note!, 0)}',
              flex: .6,
              color: p.warning,
            ),
            SizedBox(
              width: 92,
              child: Align(
                alignment: Alignment.centerRight,
                child: buy
                    ? Pill('Comprar', color: p.brandEmerald, filled: true)
                    : Pill('Aguardar', color: p.textSecondary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
