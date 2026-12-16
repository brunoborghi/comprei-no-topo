import 'package:material_ui/material_ui.dart';

import 'cnt_icons.dart';
import 'cnt_theme.dart';

/// A preferência e o brilho efetivo podem ser diferentes em modo sistema.
class CntThemeSelector extends StatelessWidget {
  const CntThemeSelector({
    super.key,
    required this.mode,
    required this.onChanged,
    this.onBrandField = false,
  });

  final ThemeMode mode;
  final ValueChanged<ThemeMode> onChanged;
  final bool onBrandField;

  @override
  Widget build(BuildContext context) {
    final t = onBrandField ? CntTheme.dark : context.cnt;
    final brightness = context.cnt.isDark ? 'escuro' : 'claro';
    return Wrap(
      spacing: 4,
      runSpacing: CntTheme.iconGap,
      children: [
        for (final (value, label, icon) in [
          (
            ThemeMode.system,
            mode == ThemeMode.system ? 'Sistema ($brightness)' : 'Sistema',
            CntIcon.monitor,
          ),
          (ThemeMode.light, 'Claro', CntIcon.sun),
          (ThemeMode.dark, 'Escuro', CntIcon.moon),
        ])
          IconButton(
            tooltip: 'Tema · $label',
            isSelected: mode == value,
            onPressed: () => onChanged(value),
            style: IconButton.styleFrom(
              backgroundColor: mode == value ? t.primary : t.surfaceElevated,
              minimumSize: const Size.square(CntTheme.touchTarget),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(CntTheme.controlRadius),
              ),
            ),
            icon: CntGlyph(
              icon,
              color: mode == value ? t.onPrimary : t.textPrimary,
            ),
          ),
      ],
    );
  }
}
