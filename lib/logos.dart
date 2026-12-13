import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// Logos oficiais empacotados em assets/logos (sem CORS / sem rede).
const _logoFiles = <String, String>{
  'AMR': 'AMR.png',
  'ANT': 'ANT.png',
  'AURE3': 'AURE3.svg',
  'B3SA3': 'B3SA3.svg',
  'BBAS3': 'BBAS3.svg',
  'BBSE3': 'BBSE3.svg',
  'BRK-B': 'BRK-B.png',
  'BTC': 'BTC.svg',
  'BTLG11': 'BTLG11.svg',
  'CROX': 'CROX.png',
  'GARE11': 'GARE11.svg',
  'GOOG': 'GOOG.png',
  'HGRU11': 'HGRU11.svg',
  'IRS': 'IRS.png',
  'ITSA4': 'ITSA4.svg',
  'KLBN11': 'KLBN11.svg',
  'KLBN4': 'KLBN4.svg',
  'MCCI11': 'MCCI11.svg',
  'META': 'META.png',
  'NUBANK': 'NUBANK.svg',
  'NVDA': 'NVDA.png',
  'PAM': 'PAM.png',
  'PETR4': 'PETR4.svg',
  'PMLL11': 'PMLL11.svg',
  'PREVIDENCIA': 'PREVIDENCIA.svg',
  'RECR11': 'RECR11.svg',
  'ROXO34': 'ROXO34.svg',
  'SIRI': 'SIRI.png',
  'TESOURO': 'TESOURO.svg',
  'TRXF11': 'TRXF11.svg',
  'UNIP6': 'UNIP6.svg',
  'VALE3': 'VALE3.svg',
  'VAMO3': 'VAMO3.svg',
  'VGIP11': 'VGIP11.svg',
  'VISC11': 'VISC11.svg',
  'VNOM': 'VNOM.png',
  'XPLG11': 'XPLG11.svg',
};

/// Logos que são marcas "soltas" (fundo transparente) e precisam de respiro interno.
const _padded = {'NUBANK', 'BTC', 'MCCI11'};

String? logoKeyFor(String ticker, [String? assetClass]) {
  final t = ticker.toUpperCase();
  if (_logoFiles.containsKey(t)) return t;
  if (t.startsWith('RDB-NU') || assetClass == 'renda_fixa') return 'NUBANK';
  if (t.startsWith('TESOURO') || assetClass == 'tesouro') return 'TESOURO';
  if (t.startsWith('PREV') || assetClass == 'previdencia') return 'PREVIDENCIA';
  if (t == 'BITCOIN' || assetClass == 'cripto') return 'BTC';
  return null;
}

bool hasLogo(String ticker, [String? assetClass]) =>
    logoKeyFor(ticker, assetClass) != null;

/// Logo da empresa/fundo/instituição num quadrado arredondado com borda sutil.
class AssetLogo extends StatelessWidget {
  final String ticker;
  final String? assetClass;
  final double size;
  final Color color;
  const AssetLogo(
    this.ticker, {
    super.key,
    this.assetClass,
    this.size = 36,
    this.color = kSlate,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.cnt;
    final key = logoKeyFor(ticker, assetClass);
    if (key == null) return Monogram(ticker, color: color, size: size);
    final file = _logoFiles[key]!;
    final path = 'assets/logos/$file';
    final isSvg = file.endsWith('.svg');
    final pad = (!isSvg || _padded.contains(key)) ? size * .14 : 0.0;
    final r = BorderRadius.circular(size * .28);
    final fb = Monogram(ticker, color: color, size: size);
    final img = isSvg
        ? SvgPicture.asset(
            path,
            width: size,
            height: size,
            fit: BoxFit.contain,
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
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: r,
        border: Border.all(
          color: p.isDark
              ? Colors.white.withValues(alpha: .10)
              : const Color(0x1A0F172A),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: p.isDark ? .35 : .08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * .28 - 1),
        child: Padding(
          padding: EdgeInsets.all(pad),
          child: Center(child: img),
        ),
      ),
    );
  }
}

/// Monograma com gradiente — usado só quando não existe logo oficial.
class Monogram extends StatelessWidget {
  final String ticker;
  final Color color;
  final double size;
  const Monogram(this.ticker, {super.key, required this.color, this.size = 36});
  @override
  Widget build(BuildContext context) {
    var t = ticker.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
    if (t.length > 4) t = t.substring(0, 4);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            color.withValues(alpha: .95),
            Color.lerp(color, Colors.black, .35)!,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(size * .28),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: .35),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        t.toUpperCase(),
        style: TextStyle(
          fontSize: size * .25,
          fontWeight: FontWeight.w800,
          color: Colors.white,
          letterSpacing: -.3,
        ),
      ),
    );
  }
}
