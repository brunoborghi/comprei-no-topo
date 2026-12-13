import 'package:material_ui/material_ui.dart';

const kEmerald = Color(0xFF10B981);
const kCobalt = Color(0xFF2563EB);
const kGold = Color(0xFFF59E0B);
const kRose = Color(0xFFF43F5E);
const kViolet = Color(0xFF8B5CF6);
const kCyan = Color(0xFF06B6D4);
const kOrange = Color(0xFFF97316);
const kSlate = Color(0xFF64748B);
const kAmber = Color(0xFFEAB308);

const tnum = [FontFeature.tabularFigures()];

class Pal extends ThemeExtension<Pal> {
  final Color bg, card, cardHi, border, text, muted, faint;
  final bool dark;
  const Pal({
    required this.bg,
    required this.card,
    required this.cardHi,
    required this.border,
    required this.text,
    required this.muted,
    required this.faint,
    required this.dark,
  });

  static const darkPal = Pal(
    bg: Color(0xFF060B16),
    card: Color(0xFF0D1526),
    cardHi: Color(0xFF131E35),
    border: Color(0xFF1C2840),
    text: Color(0xFFE2E8F0),
    muted: Color(0xFF94A3B8),
    faint: Color(0xFF64748B),
    dark: true,
  );
  static const lightPal = Pal(
    bg: Color(0xFFF2F5FA),
    card: Color(0xFFFFFFFF),
    cardHi: Color(0xFFF6F8FC),
    border: Color(0xFFE2E8F0),
    text: Color(0xFF0F172A),
    muted: Color(0xFF475569),
    faint: Color(0xFF94A3B8),
    dark: false,
  );

  @override
  Pal copyWith() => this;
  @override
  Pal lerp(ThemeExtension<Pal>? other, double t) => t < .5 ? this : (other as Pal? ?? this);
}

extension PalX on BuildContext {
  Pal get pal => Theme.of(this).extension<Pal>()!;
}

TextStyle numStyle(BuildContext c, {double size = 14, FontWeight w = FontWeight.w600, Color? color}) =>
    TextStyle(fontSize: size, fontWeight: w, color: color ?? c.pal.text, fontFeatures: tnum, letterSpacing: -0.2);

ThemeData buildTheme(Pal p) {
  final b = p.dark ? Brightness.dark : Brightness.light;
  final cs = ColorScheme.fromSeed(seedColor: kCobalt, brightness: b).copyWith(
    primary: kEmerald,
    onPrimary: Colors.white,
    secondary: kCobalt,
    surface: p.card,
    onSurface: p.text,
    outline: p.border,
    outlineVariant: p.border,
    error: kRose,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: cs, brightness: b, fontFamily: 'PlusJakartaSans');
  return base.copyWith(
    scaffoldBackgroundColor: p.bg,
    canvasColor: p.bg,
    dividerColor: p.border,
    extensions: [p],
    textTheme: base.textTheme.apply(bodyColor: p.text, displayColor: p.text),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: p.card,
      indicatorColor: kEmerald.withValues(alpha: .16),
      surfaceTintColor: Colors.transparent,
      height: 68,
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
          color: s.contains(WidgetState.selected) ? kEmerald : p.muted, size: 24)),
      labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
          fontSize: 10.5,
          letterSpacing: -.1,
          fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          color: s.contains(WidgetState.selected) ? p.text : p.muted)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.cardHi,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      hintStyle: TextStyle(color: p.faint),
      labelStyle: TextStyle(color: p.muted),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.border)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.border)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: kEmerald, width: 1.4)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: p.dark ? const Color(0xFF1E293B) : const Color(0xFF0F172A),
      contentTextStyle: const TextStyle(color: Colors.white),
    ),
  );
}
