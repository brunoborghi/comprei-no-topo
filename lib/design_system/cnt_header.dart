import 'dart:math' show max;

import 'package:material_ui/material_ui.dart';

import '../state.dart';
import '../theme.dart';
import 'brand_mark.dart';
import 'cnt_icons.dart';

PreferredSizeWidget cntHeader(
  BuildContext context,
  String title, {
  bool back = false,
}) {
  final st = AppScope.of(context);
  final masked = st.privacy.masked;
  final theme = context.cnt;
  final media = MediaQuery.of(context);
  final style = CntTheme.pageTitle.copyWith(color: theme.textPrimary);
  final available =
      media.size.width - media.padding.horizontal - 2 * CntTheme.iconGap;
  final rowWidth =
      available -
      CntTheme.iconGap -
      CntTheme.sectionGap -
      CntTheme.headerMark * BrandMark.viewBoxWidth / BrandMark.viewBoxHeight -
      CntTheme.touchTarget * (back ? 2 : 1);
  final painter = TextPainter(
    text: TextSpan(text: title, style: style),
    textDirection: Directionality.of(context),
    textScaler: media.textScaler,
  )..layout();
  final stacked = painter.width > rowWidth;
  if (stacked) painter.layout(maxWidth: max(1.0, available));
  final height = stacked
      ? CntTheme.touchTarget + painter.height
      : max(CntTheme.touchTarget, painter.height);
  painter.dispose();
  final label = masked ? 'Mostrar carteira' : 'Ocultar dados financeiros';
  final heading = Semantics(
    header: true,
    child: Text(title, key: const Key('cnt-title'), style: style),
  );
  return PreferredSize(
    preferredSize: Size.fromHeight(
      height.ceilToDouble() + 2 * CntTheme.iconGap,
    ),
    child: Material(
      color: theme.surfaceCard,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: CntTheme.iconGap,
            vertical: CntTheme.iconGap,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (back)
                    const SizedBox.square(
                      dimension: CntTheme.touchTarget,
                      child: BackButton(),
                    ),
                  const SizedBox(width: CntTheme.iconGap),
                  BrandMark(
                    height: CntTheme.headerMark,
                    variant: Theme.of(context).brightness == Brightness.light
                        ? BrandMarkVariant.onLight
                        : BrandMarkVariant.simple,
                  ),
                  const SizedBox(width: CntTheme.sectionGap),
                  if (stacked) const Spacer() else Expanded(child: heading),
                  Semantics(
                    toggled: masked,
                    child: IconButton(
                      key: const Key('cnt-mask'),
                      tooltip: label,
                      style: IconButton.styleFrom(
                        minimumSize: const Size.square(CntTheme.touchTarget),
                        foregroundColor: theme.textPrimary,
                      ),
                      icon: CntGlyph(masked ? CntIcon.eyeOff : CntIcon.eye),
                      onPressed:
                          st.changingPrivacy || st.error != null || st.loading
                          ? null
                          : () => st.setMasked(!masked),
                    ),
                  ),
                ],
              ),
              if (stacked) heading,
            ],
          ),
        ),
      ),
    ),
  );
}
