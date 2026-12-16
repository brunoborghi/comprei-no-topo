import 'package:material_ui/material_ui.dart';

import '../../analytics/engine.dart' show Metric;
import '../../format.dart';
import '../../models.dart';
import '../../widgets.dart';

/// Analytics v1 has no external cash-flow records. Never use trades or goals
/// to infer monthly coverage, including in months with no trades.
class ContributionMatrix extends StatelessWidget {
  const ContributionMatrix({super.key});

  @override
  Widget build(BuildContext context) {
    final year = DateTime.now().year;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 12),
      child: ExpansionTile(
        title: const Text('Fluxos externos · N/D'),
        subtitle: const Text('Compras e vendas não são aportes.'),
        childrenPadding: const EdgeInsets.all(16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Matriz de aportes · $year'),
          const Text(
            'Sem registros de entradas e saídas externas. N/D indica cobertura insuficiente.',
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 840
                  ? 12
                  : constraints.maxWidth >= 420
                  ? 6
                  : 3;
              return Wrap(
                children: [
                  for (final month in monthsShort)
                    SizedBox(
                      width: constraints.maxWidth / columns,
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            '$month\nN/D',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          const Text(
            'Taxas · N/D     Tributos · N/D     Resultado realizado · N/D',
          ),
          Text(
            'Dados necessários: ${Metric.fees.requires}, ${Metric.pnlR.requires}.',
          ),
        ],
      ),
    );
  }
}

class TradeRow extends StatelessWidget {
  final Txn? trade;
  const TradeRow({super.key, this.trade});

  @override
  Widget build(BuildContext context) {
    final t = trade;
    final p = context.cnt;
    final balance = t != null && isBalanceClass(t.assetClass);
    Widget cell(String label, {bool numeric = false}) => Expanded(
      child: Text(
        label,
        textAlign: numeric ? TextAlign.end : TextAlign.start,
        style: TextStyle(
          color: t == null ? p.muted : p.text,
          fontWeight: t == null ? FontWeight.w600 : null,
        ),
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: p.border)),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: cntGutter(context),
          vertical: 12,
        ),
        child: Row(
          children: [
            cell(t == null ? 'Data' : dateBr(t.date)),
            Expanded(
              flex: 2,
              child: t == null
                  ? const Text('Ativo')
                  : Row(
                      children: [
                        CntAssetLogo(
                          t.ticker,
                          assetClass: t.assetClass,
                          size: 32,
                          color: p.classColor(t.assetClass),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                t.ticker,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                metaOf(t.assetClass).label,
                                style: TextStyle(color: p.muted),
                              ),
                              if (t.notes?.isNotEmpty == true) Text(t.notes!),
                            ],
                          ),
                        ),
                      ],
                    ),
            ),
            cell(
              t == null
                  ? 'Operação'
                  : t.isBuy
                  ? 'Compra'
                  : 'Venda',
            ),
            cell(
              t == null
                  ? 'Quantidade'
                  : balance
                  ? '—'
                  : qty(t.quantity),
              numeric: true,
            ),
            cell(
              t == null
                  ? 'Preço unitário'
                  : balance
                  ? '—'
                  : money(t.unitPrice, t.currency),
              numeric: true,
            ),
            cell(
              t == null ? 'Total' : money(t.total, t.currency),
              numeric: true,
            ),
          ],
        ),
      ),
    );
  }
}
