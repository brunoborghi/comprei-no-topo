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

/// Tokens semânticos Dark e Light. Os comentários registram o contraste medido
/// (WCAG, luminância relativa) contra a superfície em que o token é usado.
class CntTheme extends ThemeExtension<CntTheme> {
  final Brightness brightness;

  /// Canvas. Escuro `#060B16` (texto `#E2E8F0` 15,96:1). Claro `#F4F7FB`.
  final Color surfaceCanvas;

  /// Card. Escuro `#0D1526` (`#E2E8F0` 14,78:1). Claro `#FFFFFF`.
  final Color surfaceCard;

  /// Elevado. Escuro `#131E35`. Claro `#F8FAFC`.
  final Color surfaceElevated;

  /// Sidebar e campo da marca, nos dois temas. `#080E1C`.
  final Color sidebarBg;

  /// Preenchimento esmeralda. `#10B981` nos dois temas. Não é cor de texto no claro (2,54:1 no branco).
  final Color brandEmerald;

  /// Só o ponto do pico e o brilho desse ponto. `#00E599`. Proibido em texto de UI.
  final Color brandEmeraldBright;

  /// Ícone, traço e preenchimento cobalto. `#2563EB` (3,53:1 no card escuro, 5,17:1 no branco).
  final Color brandCobalt;

  /// Texto e ícone de ganho. Escuro `#10B981` (7,18:1 no card). Claro `#047857` (5,48:1 no branco, 5,10:1 no canvas).
  final Color positive;

  /// Texto e ícone de perda. Escuro `#F43F5E` (4,96:1 no card). Claro `#BE123C` (5,85:1 no canvas, 6,29:1 no branco).
  final Color negative;

  /// Texto, ícone e linha de meta. Escuro `#F59E0B` (8,49:1 no card). Claro `#B45309` (4,67:1 no canvas, 5,02:1 no branco).
  final Color warning;

  /// Texto principal. Escuro `#E2E8F0`. Claro `#0B1220` (17,42:1 no canvas, 18,72:1 no branco).
  final Color textPrimary;

  /// Texto secundário. Escuro `#94A3B8` (7,11:1 no card, 7,67:1 no canvas). Claro `#334155` (9,64:1 no canvas).
  final Color textSecondary;

  /// Borda. Escuro `#1C2840`. Claro `#E2E8F0`.
  final Color borderSubtle;

  /// Rótulo sobre preenchimento `#10B981`. `#06281C` (6,23:1). Branco no mesmo verde é 2,54:1.
  final Color textOnEmerald;

  /// Texto da sidebar. `#FFFFFF` (19,27:1 em `#080E1C`).
  final Color sidebarText;

  /// Texto mudo da sidebar, MENU e status. `#94A3B8` (7,51:1 em `#080E1C`). Substitui `#52627F` (3,13:1).
  final Color sidebarMuted;

  /// Cobalto em texto pequeno. Escuro `#60A5FA` (7,17:1 no card). Claro `#1D4ED8` (6,70:1 no branco).
  final Color textCobalt;

  /// Preenchimento destrutivo. `#BE123C` nos dois temas: branco sobre ele é 6,29:1.
  /// Branco sobre `#F43F5E` fica em 3,67:1.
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
    if (isDark) return accent;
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
    final white = (1.05) / (fill.computeLuminance() + 0.05);
    return white >= 4.5 ? const Color(0xFFFFFFFF) : textOnEmerald;
  }

  /// Cores literais para contextos `const`. Os tokens da instância repetem estes valores.
  static const navy = Color(0xFF080E1C);
  static const navyMuted = Color(0xFF94A3B8);

  static const heroGradient = <Color>[
    Color(0xFF0A1630),
    Color(0xFF0F2A5F),
    Color(0xFF0B3B4A),
  ];

  static const sidebarWash = Color(0xFF0A1428);
  static const sidebarEdge = Color(0xFF16213A);
  static const sidebarPanelTop = Color(0xFF0F2148);
  static const sidebarPanelBottom = Color(0xFF0B2E3A);
  static const sidebarPanelBorder = Color(0xFF1E3A6B);
  static const sidebarTrack = Color(0xFF1B2A47);
  static const sidebarToggle = Color(0xFF0F182C);
  static const sidebarToggleBorder = Color(0xFF1B2741);
  static const sidebarToggleOn = Color(0xFF1C2A47);
  static const sidebarItem = Color(0xFFB4C1D8);

  static const dark = CntTheme(
    brightness: Brightness.dark,
    surfaceCanvas: Color(0xFF060B16),
    surfaceCard: Color(0xFF0D1526),
    surfaceElevated: Color(0xFF131E35),
    sidebarBg: Color(0xFF080E1C),
    brandEmerald: Color(0xFF10B981),
    brandEmeraldBright: Color(0xFF00E599),
    brandCobalt: Color(0xFF2563EB),
    positive: Color(0xFF10B981),
    negative: Color(0xFFF43F5E),
    warning: Color(0xFFF59E0B),
    textPrimary: Color(0xFFE2E8F0),
    textSecondary: Color(0xFF94A3B8),
    borderSubtle: Color(0xFF1C2840),
    textOnEmerald: Color(0xFF06281C),
    sidebarText: Color(0xFFFFFFFF),
    sidebarMuted: Color(0xFF94A3B8),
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
    surfaceCanvas: Color(0xFFF4F7FB),
    surfaceCard: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFF8FAFC),
    sidebarBg: Color(0xFF080E1C),
    brandEmerald: Color(0xFF10B981),
    brandEmeraldBright: Color(0xFF00E599),
    brandCobalt: Color(0xFF2563EB),
    positive: Color(0xFF047857),
    negative: Color(0xFFBE123C),
    warning: Color(0xFFB45309),
    textPrimary: Color(0xFF0B1220),
    textSecondary: Color(0xFF334155),
    borderSubtle: Color(0xFFE2E8F0),
    textOnEmerald: Color(0xFF06281C),
    sidebarText: Color(0xFFFFFFFF),
    sidebarMuted: Color(0xFF94A3B8),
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
