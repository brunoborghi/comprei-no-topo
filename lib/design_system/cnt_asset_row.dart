import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'cnt_asset_logo.dart';
import 'cnt_section_card.dart';

class CntAssetRow extends StatelessWidget {
  const CntAssetRow({
    super.key,
    required this.ticker,
    required this.name,
    required this.balance,
    required this.performance,
    this.market,
    this.onTap,
    this.trailing,
  });
  final String ticker, name, balance, performance;
  final String? market;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = context.cnt;
    final identity = Row(
      children: [
        CntAssetLogo(ticker, market: market),
        const SizedBox(width: CntTheme.iconGap),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(ticker, style: Theme.of(context).textTheme.titleMedium),
              Text(name, style: TextStyle(color: t.textSecondary)),
            ],
          ),
        ),
      ],
    );
    final amounts = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(balance, style: numStyle(context, size: 19, w: FontWeight.w700)),
        Text(
          'Retorno: $performance',
          style: TextStyle(color: t.textSecondary, fontFeatures: tnum),
        ),
      ],
    );
    return CntSectionCard(
      onTap: onTap,
      child: LayoutBuilder(
        builder: (context, c) {
          if (c.maxWidth < MediaQuery.textScalerOf(context).scale(600)) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                identity,
                const SizedBox(height: CntTheme.sectionGap),
                amounts,
                ?trailing,
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: identity),
              const SizedBox(width: CntTheme.gridGap),
              Expanded(child: amounts),
              if (trailing != null) Flexible(child: trailing!),
            ],
          );
        },
      ),
    );
  }
}
