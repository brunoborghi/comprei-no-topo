import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import 'logo_manifest.dart';
import 'theme.dart';

/// O mercado explícito sempre restringe a busca. Chamadas legadas só
/// resolvem uma correspondência única e compatível com a classe informada.
LogoEntry? resolveLogo(String ticker, {String? market, String? assetClass}) {
  final symbol = ticker.trim().toUpperCase();
  final instrument = switch (symbol) {
    'BITCOIN' => 'BTC',
    'BRK.B' => 'BRK-B',
    'RDB-NU-2027' || 'RDB-NU-2029' => 'RDB-NU',
    _ => symbol,
  };
  final scope = market?.trim().toUpperCase();
  final category = assetClass?.trim().toLowerCase();
  LogoEntry? match;
  for (final entry in logoManifest) {
    if (entry.instrument != instrument ||
        (scope != null && entry.market != scope) ||
        (category != null && entry.assetClass != category)) {
      continue;
    }
    if (entry.status == LogoStatus.ambiguous || match != null) return null;
    match = entry;
  }
  return match;
}

String? logoKeyFor(String ticker, [String? assetClass]) =>
    resolveLogo(ticker, assetClass: assetClass)?.key;

bool hasLogo(String ticker, [String? assetClass]) =>
    logoKeyFor(ticker, assetClass) != null;

/// Logo da empresa/fundo/instituição num quadrado arredondado com borda sutil.
class AssetLogo extends StatelessWidget {
  final String ticker;
  final String? assetClass;
  final String? market;
  final double size;
  final Color color;
  const AssetLogo(
    this.ticker, {
    super.key,
    this.assetClass,
    this.market,
    this.size = 32,
    this.color = kSlate,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.cnt;
    final entry = resolveLogo(ticker, market: market, assetClass: assetClass);
    final fb = Monogram(ticker, color: color, size: size);
    if (entry == null) return fb;
    final path = 'assets/logos/${entry.file}';
    final isSvg = path.endsWith('.svg');
    final pad = (!isSvg || const {'NUBANK', 'BTC'}.contains(entry.key))
        ? size * .14
        : 0.0;
    final img = isSvg
        ? SvgPicture.asset(
            path,
            width: size,
            height: size,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => fb,
            placeholderBuilder: (_) => fb,
          )
        : Image.asset(
            path,
            width: size,
            height: size,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.high,
            errorBuilder: (_, _, _) => fb,
          );
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(CntTheme.controlRadius),
          border: Border.all(color: p.borderSubtle),
        ),
        clipBehavior: Clip.antiAlias,
        padding: EdgeInsets.all(pad),
        child: img,
      ),
    );
  }
}

/// Decorativo ao lado do ticker. A cor de classe legada não indica emissor.
class Monogram extends StatelessWidget {
  final String ticker;
  final Color color;
  final double size;
  const Monogram(this.ticker, {super.key, required this.color, this.size = 32});
  @override
  Widget build(BuildContext context) {
    final p = context.cnt;
    final letters = ticker.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    final label = letters.isEmpty
        ? '?'
        : letters.substring(0, letters.length.clamp(0, 4));
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: p.surfaceElevated,
          borderRadius: BorderRadius.circular(CntTheme.controlRadius),
          border: Border.all(color: p.borderSubtle),
        ),
        padding: EdgeInsets.all(size * .08),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            maxLines: 1,
            style: TextStyle(
              fontSize: size * .31,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
