import 'package:material_ui/material_ui.dart';

import 'design_system/cnt_theme.dart';

export 'design_system/cnt_theme.dart';

const tnum = [FontFeature.tabularFigures()];

TextStyle numStyle(
  BuildContext c, {
  double size = 14,
  FontWeight w = FontWeight.w600,
  Color? color,
}) => TextStyle(
  fontSize: size,
  fontWeight: w,
  color: color ?? c.cnt.textPrimary,
  fontFeatures: tnum,
  letterSpacing: -0.2,
);

ThemeData buildTheme(CntTheme t) {
  final b = t.brightness;
  final cs = ColorScheme.fromSeed(seedColor: t.brandCobalt, brightness: b)
      .copyWith(
        primary: t.brandEmerald,
        onPrimary: t.textOnEmerald,
        secondary: t.brandCobalt,
        surface: t.surfaceCard,
        onSurface: t.textPrimary,
        outline: t.borderSubtle,
        outlineVariant: t.borderSubtle,
        error: t.negative,
        onError: const Color(0xFFFFFFFF),
      );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: cs,
    brightness: b,
    fontFamily: 'PlusJakartaSans',
  );
  final controlRadius = BorderRadius.circular(12);
  return base.copyWith(
    scaffoldBackgroundColor: t.surfaceCanvas,
    canvasColor: t.surfaceCanvas,
    dividerColor: t.borderSubtle,
    extensions: [t],
    textTheme: base.textTheme.apply(
      bodyColor: t.textPrimary,
      displayColor: t.textPrimary,
      fontFamily: 'PlusJakartaSans',
    ),
    primaryTextTheme: base.primaryTextTheme.apply(
      fontFamily: 'PlusJakartaSans',
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: t.brandEmerald,
        foregroundColor: t.textOnEmerald,
        textStyle: const TextStyle(
          fontWeight: FontWeight.w800,
          fontFamily: 'PlusJakartaSans',
        ),
        shape: RoundedRectangleBorder(borderRadius: controlRadius),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: t.brandEmerald,
      foregroundColor: t.textOnEmerald,
      extendedTextStyle: const TextStyle(
        fontWeight: FontWeight.w700,
        fontFamily: 'PlusJakartaSans',
        color: Color(0xFF06281C),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: t.surfaceCard,
      indicatorColor: t.positive.withValues(alpha: .16),
      surfaceTintColor: Colors.transparent,
      height: 68,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          color: s.contains(WidgetState.selected)
              ? t.positive
              : t.textSecondary,
          size: 24,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontSize: 10.5,
          letterSpacing: -.1,
          fontFamily: 'PlusJakartaSans',
          fontWeight: s.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          color: s.contains(WidgetState.selected)
              ? t.textPrimary
              : t.textSecondary,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: t.surfaceElevated,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      hintStyle: TextStyle(color: t.textSecondary),
      labelStyle: TextStyle(color: t.textSecondary),
      border: OutlineInputBorder(
        borderRadius: controlRadius,
        borderSide: BorderSide(color: t.borderSubtle),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: controlRadius,
        borderSide: BorderSide(color: t.borderSubtle),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: controlRadius,
        borderSide: BorderSide(color: t.positive, width: 1.4),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: t.isDark
          ? const Color(0xFF1E293B)
          : const Color(0xFF0B1220),
      contentTextStyle: const TextStyle(
        color: Colors.white,
        fontFamily: 'PlusJakartaSans',
      ),
    ),
  );
}
