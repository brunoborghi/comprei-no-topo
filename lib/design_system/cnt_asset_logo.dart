import 'package:material_ui/material_ui.dart';

import '../logos.dart';
import '../theme.dart';

/// Logo do ativo no quadrado branco, ou monograma local. Não pede rede.
class CntAssetLogo extends StatelessWidget {
  final String ticker;
  final String? assetClass;
  final String? market;
  final double size;
  final Color color;
  const CntAssetLogo(
    this.ticker, {
    super.key,
    this.assetClass,
    this.market,
    this.size = 32,
    this.color = kSlate,
  });

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: AssetLogo(
      ticker,
      market: market,
      assetClass: assetClass,
      size: size,
      color: color,
    ),
  );
}
