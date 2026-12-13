import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'cnt_section_card.dart';

/// Moldura de gráfico: card, título e o tooltip do tema.
class CntChartContainer extends StatelessWidget {
  final String? title;
  final String? subtitle;
  final IconData? icon;
  final Color? accent;
  final Widget child;
  final EdgeInsetsGeometry padding;

  const CntChartContainer({
    super.key,
    this.title,
    this.subtitle,
    this.icon,
    this.accent,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  static const radius = BorderRadius.all(Radius.circular(8));
  static const paddingTooltip = EdgeInsets.symmetric(
    horizontal: 8,
    vertical: 4,
  );

  static Color background(CntTheme t) =>
      t.isDark ? const Color(0xF20B1220) : t.surfaceCard;

  static BorderSide border(CntTheme t) =>
      BorderSide(color: t.isDark ? const Color(0x00000000) : t.borderSubtle);

  static TextStyle style(
    CntTheme t, {
    double size = 11,
    FontWeight weight = FontWeight.w600,
    Color? color,
    double height = 1.2,
  }) => TextStyle(
    color: color ?? t.textPrimary,
    fontSize: size,
    fontWeight: weight,
    fontFeatures: tnum,
    height: height,
  );

  static LineTouchTooltipData line({
    required CntTheme theme,
    required List<LineTooltipItem?> Function(List<LineBarSpot>) items,
    EdgeInsets padding = paddingTooltip,
  }) => LineTouchTooltipData(
    getTooltipColor: (_) => background(theme),
    tooltipBorder: border(theme),
    tooltipBorderRadius: radius,
    tooltipPadding: padding,
    fitInsideHorizontally: true,
    fitInsideVertically: true,
    getTooltipItems: items,
  );

  static BarTouchTooltipData bar({
    required CntTheme theme,
    required BarTooltipItem? Function(
      BarChartGroupData,
      int,
      BarChartRodData,
      int,
    )
    item,
  }) => BarTouchTooltipData(
    getTooltipColor: (_) => background(theme),
    tooltipBorder: border(theme),
    tooltipBorderRadius: radius,
    tooltipPadding: paddingTooltip,
    fitInsideHorizontally: true,
    fitInsideVertically: true,
    getTooltipItem: item,
  );

  static FlLine grid(CntTheme t, {bool zero = false}) => FlLine(
    color: zero
        ? t.textSecondary.withValues(alpha: .5)
        : t.borderSubtle.withValues(alpha: .4),
    strokeWidth: zero ? 1.1 : 1,
    dashArray: zero ? null : const [4, 4],
  );

  @override
  Widget build(BuildContext context) {
    return CntSectionCard(
      accent: accent,
      padding: padding,
      title: title,
      subtitle: subtitle,
      icon: icon,
      child: child,
    );
  }
}
