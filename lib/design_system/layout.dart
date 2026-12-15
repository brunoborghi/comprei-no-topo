import 'package:material_ui/material_ui.dart';

/// Breakpoint interno das páginas, independente da navegação.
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
