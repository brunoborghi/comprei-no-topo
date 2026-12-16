import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'cnt_metric_pill.dart';
import 'cnt_section_card.dart';

/// A formatação e a leitura dos dados pertencem exclusivamente ao builder.
class CntFinancialScope extends StatelessWidget {
  const CntFinancialScope({
    super.key,
    required this.masked,
    required this.builder,
  });
  final bool masked;
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) => masked
      ? CntSectionCard(
          child: Semantics(
            liveRegion: true,
            child: const Text('Dados protegidos'),
          ),
        )
      : builder(context);
}

enum CntFinancialStatus {
  confirmed('Confirmado'),
  zero('Zero comprovado'),
  partial('Parcial'),
  received('Recebido'),
  announced('Anunciado'),
  estimated('Estimado'),
  unavailable('N/D');

  const CntFinancialStatus(this.label);
  final String label;
}

/// Apresentação já autorizada, sem inferência de status pelo valor.
class CntFinancialValue extends StatelessWidget {
  const CntFinancialValue({
    super.key,
    required this.status,
    required String this.value,
    required this.currency,
    required this.period,
    required this.source,
    required this.coverage,
    required this.method,
  }) : reason = null,
       assert(status != CntFinancialStatus.unavailable);
  const CntFinancialValue.unavailable({
    super.key,
    required String this.reason,
    required this.currency,
    required this.period,
    required this.source,
    required this.coverage,
    required this.method,
  }) : status = CntFinancialStatus.unavailable,
       value = null;
  final CntFinancialStatus status;
  final String? value, reason;
  final String currency, period, source, coverage, method;

  @override
  Widget build(BuildContext context) {
    final t = context.cnt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (value != null)
          Text(value!, style: numStyle(context, size: 26, w: FontWeight.w700)),
        CntMetricPill.neutral(status.label, color: t.textPrimary),
        if (reason != null) Text(reason!),
        const SizedBox(height: CntTheme.iconGap),
        Text('$currency · $period', style: TextStyle(color: t.textPrimary)),
        Text(
          'Origem: $source · Cobertura: $coverage',
          style: TextStyle(color: t.textSecondary),
        ),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          minTileHeight: CntTheme.touchTarget,
          title: const Text('Metodologia'),
          expandedAlignment: Alignment.centerLeft,
          children: [Text(method)],
        ),
      ],
    );
  }
}
