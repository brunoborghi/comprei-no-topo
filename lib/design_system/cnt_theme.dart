import 'package:material_ui/material_ui.dart';

/// Acentos históricos. O texto e o ícone de estado leem [CntTheme.positive],
/// [CntTheme.negative] e [CntTheme.warning], não estes hex soltos.
const kEmerald = Color(0xFF10B981);
const kCobalt = Color(0xFF2563EB);
const kGold = Color(0xFFF59E0B);
const kRose = Color(0xFFF43F5E);
const kViolet = Color(0xFF8B5CF6);
const kCyan = Color(0xFF06B6D4);
const kOrange = Color(0xFFF97316);
const kSlate = Color(0xFF64748B);
const kAmber = Color(0xFFEAB308);

const _classDark = <String, Color>{
  'fiis': Color(0xFF2563EB),
  'acoes_br': Color(0xFF10B981),
  'renda_fixa': Color(0xFFF59E0B),
  'previdencia': Color(0xFF8B5CF6),
  'stocks_eua': Color(0xFF06B6D4),
  'tesouro': Color(0xFFF97316),
  'bdrs': Color(0xFFF43F5E),
  'cripto': Color(0xFFEAB308),
};

/// Degrau escuro: ícone e barra passam de 3:1 (a maior parte, de 4,5:1) no canvas claro.
const _classLight = <String, Color>{
  'fiis': Color(0xFF1D4ED8),
  'acoes_br': Color(0xFF047857),
  'renda_fixa': Color(0xFFB45309),
  'previdencia': Color(0xFF6D28D9),
  'stocks_eua': Color(0xFF0E7490),
  'tesouro': Color(0xFFC2410C),
  'bdrs': Color(0xFFBE123C),
  'cripto': Color(0xFFA16207),
};

/// Tokens do conceito C, verificados contra assets/brand/v2/tokens.json.
class CntTheme extends ThemeExtension<CntTheme> {
  static const fontFamily = 'IBM Plex Sans';
  static const controlRadius = 8.0;
  static const cardRadius = 12.0;
  static const dialogRadius = 16.0;
  static const cardPadding = 16.0;
  static const pagePadding = 24.0;
  static const iconGap = 8.0;
  static const sectionGap = 12.0;
  static const gridGap = 16.0;
  static const navigationIcon = 24.0;
  static const headerMark = 36.0;
  static const pageTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 26,
    height: 34 / 26,
    fontWeight: FontWeight.w700,
  );
  static const touchTarget = 48.0;

  static Duration transition(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : const Duration(milliseconds: 150);

  final Brightness brightness;
  final Color primary;
  final Color onPrimary;
  final Color accent;
  final Color info;
  final Color surfaceCanvas;
  final Color surfaceCard;
  final Color surfaceElevated;
  final Color sidebarBg;
  final Color brandEmerald;
  final Color brandEmeraldBright;
  final Color brandCobalt;
  final Color positive;
  final Color negative;
  final Color warning;
  final Color textPrimary;
  final Color textSecondary;
  final Color borderSubtle;
  final Color textOnEmerald;
  final Color sidebarText;
  final Color sidebarMuted;
  final Color textCobalt;

  final Color dangerFill;
  final Color ibov;
  final Color ifix;
  final Color ivvb;
  final Color dividendHighStart;
  final Color dividendHighEnd;
  final Color dividendLowStart;
  final Color dividendLowEnd;
  final Map<String, Color> classColors;

  const CntTheme({
    required this.brightness,
    required this.primary,
    required this.onPrimary,
    required this.accent,
    required this.info,
    required this.surfaceCanvas,
    required this.surfaceCard,
    required this.surfaceElevated,
    required this.sidebarBg,
    required this.brandEmerald,
    required this.brandEmeraldBright,
    required this.brandCobalt,
    required this.positive,
    required this.negative,
    required this.warning,
    required this.textPrimary,
    required this.textSecondary,
    required this.borderSubtle,
    required this.textOnEmerald,
    required this.sidebarText,
    required this.sidebarMuted,
    required this.textCobalt,
    required this.dangerFill,
    required this.ibov,
    required this.ifix,
    required this.ivvb,
    required this.dividendHighStart,
    required this.dividendHighEnd,
    required this.dividendLowStart,
    required this.dividendLowEnd,
    required this.classColors,
  });

  bool get isDark => brightness == Brightness.dark;

  /// Aliases usados pelas telas que já liam o antigo `Pal`.
  Color get bg => surfaceCanvas;
  Color get card => surfaceCard;
  Color get cardHi => surfaceElevated;
  Color get border => borderSubtle;
  Color get text => textPrimary;
  Color get muted => textSecondary;

  /// O cinza antigo abaixo de 4,5:1 saiu do texto ativo. Inativo usa o secundário.
  Color get faint => textSecondary;

  Color classColor(String key) => classColors[key] ?? textSecondary;

  Color series(String name) => switch (name) {
    'Carteira' => positive,
    'CDI' => warning,
    'IPCA' => negative,
    'IBOV' => ibov,
    'IFIX' => ifix,
    'IVVB11' => ivvb,
    _ => textSecondary,
  };

  List<Color> dividendBar(bool atOrAboveTarget) => atOrAboveTarget
      ? [dividendHighStart, dividendHighEnd]
      : [dividendLowStart, dividendLowEnd];

  /// Acento de ícone/traço no tema claro, quando a tela ainda passa o hex escuro.
  Color tone(Color accent) {
    if (isDark) {
      if (accent == kEmerald) return positive;
      if (accent == kRose) return negative;
      if (accent == kGold) return warning;
      return accent;
    }
    const map = <int, int>{
      0xFF10B981: 0xFF047857,
      0xFFF43F5E: 0xFFBE123C,
      0xFFF59E0B: 0xFFB45309,
      0xFF8B5CF6: 0xFF6D28D9,
      0xFF06B6D4: 0xFF0E7490,
      0xFFF97316: 0xFFC2410C,
      0xFFEAB308: 0xFFA16207,
      0xFF2563EB: 0xFF1D4ED8,
      0xFF38BDF8: 0xFF0369A1,
      0xFF64748B: 0xFF334155,
      0xFF94A3B8: 0xFF334155,
    };
    final next = map[accent.toARGB32()];
    return next == null ? accent : Color(next);
  }

  /// Texto sobre um preenchimento. Branco só quando o par passa de 4,5:1.
  Color onFill(Color fill) {
    if (fill == primary) return onPrimary;
    final white = (1.05) / (fill.computeLuminance() + 0.05);
    return white >= 4.5 ? const Color(0xFFFFFFFF) : textOnEmerald;
  }

  /// Cores literais para contextos `const`. Os tokens da instância repetem estes valores.
  static const navy = Color(0xFF151126);
  static const navyMuted = Color(0xFFBEB5D2);

  static const heroGradient = <Color>[
    Color(0xFF201536),
    Color(0xFF2C1D50),
    Color(0xFF261D3D),
  ];

  static const sidebarWash = Color(0xFF211833);
  static const sidebarEdge = Color(0xFF392B51);
  static const sidebarPanelTop = Color(0xFF332353);
  static const sidebarPanelBottom = Color(0xFF251C3F);
  static const sidebarPanelBorder = Color(0xFF554076);
  static const sidebarTrack = Color(0xFF48375F);
  static const sidebarToggle = Color(0xFF211931);
  static const sidebarToggleBorder = Color(0xFF483764);
  static const sidebarToggleOn = Color(0xFF443461);
  static const sidebarItem = Color(0xFFDBD3F0);

  static const dark = CntTheme(
    brightness: Brightness.dark,
    primary: Color(0xFF9D7BFF),
    onPrimary: Color(0xFF151126),
    accent: Color(0xFFC4B5FD),
    info: Color(0xFF38BDF8),
    surfaceCanvas: Color(0xFF151126),
    surfaceCard: Color(0xFF231B38),
    surfaceElevated: Color(0xFF281F3E),
    sidebarBg: Color(0xFF151126),
    brandEmerald: Color(0xFF10B981),
    brandEmeraldBright: Color(0xFF00E599),
    brandCobalt: Color(0xFF2563EB),
    positive: Color(0xFF34D399),
    negative: Color(0xFFFB7185),
    warning: Color(0xFFFBBF24),
    textPrimary: Color(0xFFF5F3FF),
    textSecondary: Color(0xFFBEB5D2),
    borderSubtle: Color(0xFF43365B),
    textOnEmerald: Color(0xFF06281C),
    sidebarText: Color(0xFFFFFFFF),
    sidebarMuted: navyMuted,
    textCobalt: Color(0xFF60A5FA),
    dangerFill: Color(0xFFBE123C),
    ibov: Color(0xFF38BDF8),
    ifix: Color(0xFF8B5CF6),
    ivvb: Color(0xFFF97316),
    dividendHighStart: Color(0xFF059669),
    dividendHighEnd: Color(0xFF10B981),
    dividendLowStart: Color(0xFF1D4ED8),
    dividendLowEnd: Color(0xFF2563EB),
    classColors: _classDark,
  );

  static const light = CntTheme(
    brightness: Brightness.light,
    primary: Color(0xFF6335C9),
    onPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFF5933A6),
    info: Color(0xFF0369A1),
    surfaceCanvas: Color(0xFFF5F3FF),
    surfaceCard: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFF9F8FF),
    sidebarBg: Color(0xFF151126),
    brandEmerald: Color(0xFF10B981),
    brandEmeraldBright: Color(0xFF00E599),
    brandCobalt: Color(0xFF2563EB),
    positive: Color(0xFF047857),
    negative: Color(0xFFBE123C),
    warning: Color(0xFF92400E),
    textPrimary: Color(0xFF151126),
    textSecondary: Color(0xFF334155),
    borderSubtle: Color(0xFFDFD8F3),
    textOnEmerald: Color(0xFF06281C),
    sidebarText: Color(0xFFFFFFFF),
    sidebarMuted: navyMuted,
    textCobalt: Color(0xFF1D4ED8),
    dangerFill: Color(0xFFBE123C),
    ibov: Color(0xFF0369A1),
    ifix: Color(0xFF6D28D9),
    ivvb: Color(0xFFC2410C),
    dividendHighStart: Color(0xFF047857),
    dividendHighEnd: Color(0xFF059669),
    dividendLowStart: Color(0xFF1D4ED8),
    dividendLowEnd: Color(0xFF2563EB),
    classColors: _classLight,
  );

  @override
  CntTheme copyWith() => this;

  @override
  CntTheme lerp(ThemeExtension<CntTheme>? other, double t) {
    if (other is! CntTheme) return this;
    return t < .5 ? this : other;
  }
}

extension CntThemeX on BuildContext {
  CntTheme get cnt => Theme.of(this).extension<CntTheme>()!;
}
