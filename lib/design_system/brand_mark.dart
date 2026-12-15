import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// Variantes vetoriais locais para cada superfície.
enum BrandMarkVariant { canonical, onLight, monoLight, monoDark, simple }

/// Topo em Destaque.
class BrandMark extends StatelessWidget {
  final double height;
  final BrandMarkVariant variant;

  const BrandMark({
    super.key,
    this.height = 40,
    this.variant = BrandMarkVariant.canonical,
  });

  static const viewBoxWidth = 164.0;
  static const viewBoxHeight = 128.0;

  String get _asset => switch (variant) {
    BrandMarkVariant.canonical =>
      height < 48
          ? 'assets/brand/v2/logo-mark-simple.svg'
          : 'assets/brand/v2/logo-mark.svg',
    BrandMarkVariant.onLight => 'assets/brand/v2/logo-mark-on-light.svg',
    BrandMarkVariant.monoLight => 'assets/brand/v2/logo-mark-mono-light.svg',
    BrandMarkVariant.monoDark => 'assets/brand/v2/logo-mark-mono-dark.svg',
    BrandMarkVariant.simple => 'assets/brand/v2/logo-mark-simple.svg',
  };

  @override
  Widget build(BuildContext context) {
    final width = height * viewBoxWidth / viewBoxHeight;
    return Semantics(
      label: 'Comprei no Topo · Topo em Destaque',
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
