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
  letterSpacing: 0,
);

ThemeData buildTheme(CntTheme t) {
  final b = t.brightness;
  final cs = ColorScheme.fromSeed(seedColor: t.primary, brightness: b).copyWith(
    primary: t.primary,
    onPrimary: t.onPrimary,
    secondary: t.accent,
    surface: t.surfaceCard,
    onSurface: t.textPrimary,
    outline: t.borderSubtle,
    outlineVariant: t.borderSubtle,
    error: t.negative,
    onError: t.isDark ? t.surfaceCanvas : Colors.white,
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: cs,
    brightness: b,
    fontFamily: CntTheme.fontFamily,
  );
  final controlRadius = BorderRadius.circular(CntTheme.controlRadius);
  final typography = base.textTheme.apply(
    bodyColor: t.textPrimary,
    displayColor: t.textPrimary,
    fontFamily: CntTheme.fontFamily,
  );
  return base.copyWith(
    scaffoldBackgroundColor: t.surfaceCanvas,
    canvasColor: t.surfaceCanvas,
    dividerColor: t.borderSubtle,
    extensions: [t],
    textTheme: typography.copyWith(
      bodySmall: typography.bodySmall!.copyWith(fontSize: 12, height: 18 / 12),
      bodyMedium: typography.bodyMedium!.copyWith(
        fontSize: 14,
        height: 20 / 14,
      ),
      headlineSmall: typography.headlineSmall!.copyWith(
        fontSize: 26,
        height: 34 / 26,
        fontWeight: FontWeight.w700,
      ),
      displaySmall: typography.displaySmall!.copyWith(
        fontSize: 30,
        height: 40 / 30,
        fontWeight: FontWeight.w700,
        fontFeatures: tnum,
      ),
    ),
    dialogTheme: DialogThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(CntTheme.dialogRadius),
      ),
    ),
    primaryTextTheme: base.primaryTextTheme.apply(
      fontFamily: CntTheme.fontFamily,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: t.primary,
        foregroundColor: t.onPrimary,
        minimumSize: const Size(64, CntTheme.touchTarget),
        textStyle: const TextStyle(
          fontWeight: FontWeight.w700,
          fontFamily: CntTheme.fontFamily,
        ),
        shape: RoundedRectangleBorder(borderRadius: controlRadius),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: t.primary,
        minimumSize: const Size(64, CntTheme.touchTarget),
        shape: RoundedRectangleBorder(borderRadius: controlRadius),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: t.primary,
      foregroundColor: t.onPrimary,
      extendedTextStyle: TextStyle(
        fontWeight: FontWeight.w700,
        fontFamily: CntTheme.fontFamily,
        color: t.onPrimary,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: t.surfaceCard,
      indicatorColor: t.primary.withValues(alpha: .16),
      surfaceTintColor: Colors.transparent,
      height: 68,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          color: s.contains(WidgetState.selected) ? t.primary : t.textSecondary,
          size: 24,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontSize: 10.5,
          letterSpacing: -.1,
          fontFamily: CntTheme.fontFamily,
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
        borderSide: BorderSide(color: t.textSecondary),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: controlRadius,
        borderSide: BorderSide(color: t.textSecondary),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: controlRadius,
        borderSide: BorderSide(color: t.primary, width: 1.4),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: t.isDark
          ? const Color(0xFF1E293B)
          : const Color(0xFF0B1220),
      contentTextStyle: const TextStyle(
        color: Colors.white,
        fontFamily: CntTheme.fontFamily,
      ),
    ),
  );
}
