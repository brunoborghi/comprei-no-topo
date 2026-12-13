import 'package:material_ui/material_ui.dart';

/// Único breakpoint de layout do app: sidebar acima, navegação inferior abaixo.
const double kCntBreakpoint = 900;

bool cntWide(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= kCntBreakpoint;

/// Gutter da página: 28 px a partir de 900 px de janela, 16 px abaixo.
EdgeInsets cntPagePadding(BuildContext context) {
  final wide = cntWide(context);
  return EdgeInsets.fromLTRB(
    wide ? 28 : 16,
    wide ? 24 : 12,
    wide ? 28 : 16,
    wide ? 36 : 28,
  );
}

double cntGutter(BuildContext context) => cntWide(context) ? 28 : 16;
