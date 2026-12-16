import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// Geometria local Lucide. O botão ou o texto adjacente fornece o nome da ação.
enum CntIcon {
  monitor,
  sun,
  moon,
  search,
  plus,
  check,
  eye,
  eyeOff,
  layoutDashboard,
  wallet,
  chartNoAxesCombined,
  banknote,
  calendarDays,
  receiptText,
  settings,
  ellipsis,
  panelLeftClose,
  panelLeftOpen,
}

class CntGlyph extends StatelessWidget {
  const CntGlyph(this.icon, {super.key, this.color, this.size = 20});

  final CntIcon icon;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/icons/lucide/${icon.name}.svg',
    width: size,
    height: size,
    excludeFromSemantics: true,
    theme: SvgTheme(
      currentColor:
          color ??
          IconTheme.of(context).color ??
          Theme.of(context).colorScheme.onSurface,
    ),
  );
}
