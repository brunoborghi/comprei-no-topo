import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// Variantes do mesmo desenho. Dentro do app a canônica é a única.
enum BrandMarkVariant { canonical, onLight, monoLight, monoDark, simple }

/// Símbolo Pico + Ponto no Topo. A geometria mora nos SVG de `assets/brand/`.
class BrandMark extends StatelessWidget {
  final double height;
  final BrandMarkVariant variant;

  const BrandMark({
    super.key,
    this.height = 40,
    this.variant = BrandMarkVariant.canonical,
  });

  static const viewBoxWidth = 788.0;
  static const viewBoxHeight = 514.0;

  String get _asset => switch (variant) {
    BrandMarkVariant.canonical => 'assets/brand/logo-mark.svg',
    BrandMarkVariant.onLight => 'assets/brand/logo-mark-on-light.svg',
    BrandMarkVariant.monoLight => 'assets/brand/logo-mark-mono-light.svg',
    BrandMarkVariant.monoDark => 'assets/brand/logo-mark-mono-dark.svg',
    BrandMarkVariant.simple => 'assets/brand/logo-mark-simple.svg',
  };

  @override
  Widget build(BuildContext context) {
    final wide =
        variant == BrandMarkVariant.monoLight ||
        variant == BrandMarkVariant.monoDark;
    final width = wide ? height : height * viewBoxWidth / viewBoxHeight;
    return Semantics(
      label: 'Pico + Ponto no Topo',
      image: true,
      excludeSemantics: true,
      child: SvgPicture.asset(
        _asset,
        height: height,
        width: width,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
      ),
    );
  }
}

/// Mesma regra do hero: demo rotulada como demo, o resto como carteira local.
String portfolioSubtitle(Map<dynamic, dynamic> source) =>
    source['kind'] == 'demo'
    ? 'Carteira demo · dados fictícios'
    : 'Carteira local · só neste aparelho';
