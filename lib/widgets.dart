import 'package:material_ui/material_ui.dart';

import 'design_system/design_system.dart';
import 'empty_copy.dart';
import 'format.dart';
import 'models.dart';
import 'state.dart';
import 'theme.dart';

export 'design_system/design_system.dart';

class TickerBadge extends StatelessWidget {
  final String ticker;
  final Color color;
  final double size;
  final String? assetClass;
  const TickerBadge(
    this.ticker, {
    super.key,
    required this.color,
    this.size = 42,
    this.assetClass,
  });

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    return CntAssetLogo(
      ticker,
      assetClass: assetClass ?? st.classOfTicker(ticker),
      size: size,
      color: color,
    );
  }
}

class TxnTile extends StatelessWidget {
  final Txn t;
  final bool showTicker;
  const TxnTile(this.t, {super.key, this.showTicker = true});

  @override
  Widget build(BuildContext context) {
    final theme = context.cnt;
    final m = metaOf(t.assetClass);
    final accent = theme.classColor(t.assetClass);
    final buy = t.isBuy ? theme.positive : theme.negative;
    final balance = isBalanceClass(t.assetClass);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          if (showTicker)
            CntAssetLogo(
              t.ticker,
              assetClass: t.assetClass,
              size: 38,
              color: accent,
            )
          else
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: buy.withValues(alpha: .14),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                t.isBuy ? Icons.add_rounded : Icons.remove_rounded,
                color: buy,
                size: 20,
              ),
            ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (showTicker)
                      Flexible(
                        child: Text(
                          t.ticker,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: theme.textPrimary,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    if (showTicker) const SizedBox(width: 8),
                    Pill(
                      t.isBuy ? 'Compra' : 'Venda',
                      color: buy,
                      fontSize: 11,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  balance
                      ? '${dateBr(t.date)} · ${m.label}'
                      : '${dateBr(t.date)} · ${qty(t.quantity)} × ${money(t.unitPrice, t.currency)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.textSecondary,
                    fontFeatures: tnum,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${t.isBuy ? '' : '−'}${money(t.total, t.currency)}',
            style: numStyle(
              context,
              size: 14,
              w: FontWeight.w700,
              color: t.isBuy ? theme.textPrimary : theme.negative,
            ),
          ),
        ],
      ),
    );
  }
}

/// Folha de detalhes de um ativo + histórico de lançamentos.
void showAssetSheet(BuildContext context, Position pos) {
  final st = AppScope.of(context);
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: context.cnt.surfaceCard,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: .86,
      maxChildSize: .96,
      minChildSize: .4,
      builder: (ctx, sc) {
        final theme = ctx.cnt;
        final m = metaOf(pos.assetClass);
        final accent = theme.classColor(pos.assetClass);
        final txns = st.txnsOf(pos.ticker);
        final divs = st.divsOf(pos.ticker);
        final divSum = divs.fold(0.0, (a, d) => a + d.netAmount);
        final cur = pos.currency;
        final tiles = <(String, String, Color?)>[
          if (!pos.balanceClass && pos.quantity != null)
            ('Quantidade', qty(pos.quantity!), null),
          if (pos.averagePrice != null)
            ('Preço médio', money(pos.averagePrice!, cur), null),
          if (pos.currentPrice != null)
            ('Preço atual', money(pos.currentPrice!, cur), null),
          if (pos.dayChangePct != null)
            (
              'Variação do dia',
              pct(pos.dayChangePct!, d: 2, sign: true),
              pos.dayChangePct! >= 0 ? theme.positive : theme.negative,
            ),
          ('Custo', brl(pos.costBrl(st.fx)), null),
          ('% Carteira', pct(st.assetPct(pos), d: 2), null),
          ('% Ideal', pct(pos.idealPercent, d: 2), null),
          ('Nota', pos.note == null ? '—' : dec(pos.note!, 0), theme.warning),
          if (pos.indexer != null) ('Indexador', pos.indexer!, null),
          if (pos.institution != null) ('Instituição', pos.institution!, null),
          if (cur == 'USD') ('Saldo em US\$', usd(pos.nativeValue()), null),
        ];
        return ListView(
          controller: sc,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.borderSubtle,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                CntAssetLogo(
                  pos.ticker,
                  assetClass: pos.assetClass,
                  color: accent,
                  size: 52,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pos.ticker,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: theme.textPrimary,
                        ),
                      ),
                      if (pos.name != pos.ticker)
                        Text(
                          pos.name,
                          maxLines: 2,
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.textSecondary,
                          ),
                        ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          Pill(m.label, color: accent, icon: m.icon),
                          st.shouldBuy(pos)
                              ? Pill(
                                  'Comprar',
                                  color: theme.brandEmerald,
                                  filled: true,
                                )
                              : Pill('Aguardar', color: theme.textSecondary),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Saldo atual',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: theme.textSecondary,
              ),
            ),
            Text(
              brl(st.value(pos)),
              style: numStyle(ctx, size: 32, w: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                CntMetricPill.variation(pos.variation, fullLabel: true),
                CntMetricPill.rentability(
                  pos.totalReturn,
                  fullLabel: true,
                  complement: 'com proventos',
                ),
              ],
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (c, cons) {
                final w = (cons.maxWidth - 8) / 2;
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final tile in tiles)
                      Container(
                        width: w,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: theme.surfaceElevated,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: theme.borderSubtle),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tile.$1,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: theme.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              tile.$2,
                              maxLines: 2,
                              style: numStyle(
                                ctx,
                                size: 14,
                                w: FontWeight.w700,
                                color: tile.$3,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
            if (divs.isNotEmpty) ...[
              const SizedBox(height: 20),
              SectionHeader(
                'Proventos 2026',
                subtitle: '${divs.length} pagamentos · ${brl(divSum)}',
                icon: Icons.payments_rounded,
              ),
              const SizedBox(height: 8),
              for (final d in divs.take(12))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${d.typeLabel} · pagto ${dateBr(d.payDate)}',
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.textSecondary,
                          ),
                        ),
                      ),
                      Text(brl(d.netAmount), style: numStyle(ctx, size: 13)),
                      const SizedBox(width: 8),
                      Pill(
                        d.paid ? 'Pago' : 'A receber',
                        color: d.paid ? theme.positive : theme.warning,
                        fontSize: 11,
                      ),
                    ],
                  ),
                ),
            ],
            const SizedBox(height: 20),
            SectionHeader(
              'Histórico de lançamentos',
              subtitle: '${txns.length} lançamentos',
              icon: Icons.receipt_long_rounded,
              color: theme.brandCobalt,
            ),
            const SizedBox(height: 8),
            if (txns.isEmpty)
              CntEmptyState(
                title: emptyFolhaLancamentos.title,
                subtitle: emptyFolhaLancamentos.subtitle,
                icon: Icons.receipt_long_outlined,
              ),
            for (final txn in txns.take(300)) ...[
              TxnTile(txn, showTicker: false),
              Divider(height: 1, color: theme.borderSubtle),
            ],
          ],
        );
      },
    ),
  );
}
