import 'package:material_ui/material_ui.dart';

import 'cnt_theme.dart';

/// Breakpoint interno das páginas, independente da navegação.
const double kCntBreakpoint = 900;

bool cntWide(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= kCntBreakpoint;

/// Gutter da página: 28 px a partir de 900 px de janela, 16 px abaixo.
EdgeInsets cntPagePadding(BuildContext context) {
  final wide = cntWide(context);
  return EdgeInsets.fromLTRB(
    cntGutter(context),
    wide ? CntTheme.pagePadding : CntTheme.sectionGap,
    cntGutter(context),
    wide ? 36 : 28,
  );
}

double cntGutter(BuildContext context) =>
    cntWide(context) ? 28 : CntTheme.cardPadding;

enum CntViewport {
  compact,
  intermediate,
  expanded;

  static CntViewport of(BuildContext context) =>
      switch (MediaQuery.sizeOf(context).width) {
        < 600 => compact,
        < 1024 => intermediate,
        _ => expanded,
      };
}

/// Reserve extra room for long navigation labels at accessibility scales.
double cntSidebarWidth(BuildContext context) {
  final scale = MediaQuery.textScalerOf(context).scale(13.5) / 13.5;
  return 240 + 112 * (scale.clamp(1.0, 2.0) - 1);
}
