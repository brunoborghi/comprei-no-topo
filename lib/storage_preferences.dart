import 'package:material_ui/material_ui.dart';

import 'pages/dashboard/layout.dart';
import 'privacy.dart';

enum PreferenceScope { appearance, analysis, accessibility, privacy, dashboard }

enum Density { standard, compact }

enum ReferenceIndex { cdi, ipca, ifix, ibov, ivvb11 }

enum IncomeBasis { net, gross }

enum MatrixScale { global, row }

enum AnalysisWindow {
  automatic(null),
  month(1),
  quarter(3),
  semester(6),
  year(12),
  all(0);

  final int? months;
  const AnalysisWindow(this.months);
}

typedef EffectivePreferences = ({
  LocalPreferences local,
  PrivacyGuard privacy,
  Layouts layouts,
});

/// Local settings only. Privacy and dashboard keep their dedicated codecs.
class LocalPreferences {
  static const version = 1;
  final ThemeMode theme;
  final Density density;
  final ReferenceIndex? benchmark;
  final AnalysisWindow window;
  final IncomeBasis income;
  final MatrixScale matrix;
  final bool reduceMotion;
  final double textScale;
  const LocalPreferences({
    this.theme = ThemeMode.system,
    this.density = Density.standard,
    this.benchmark,
    this.window = AnalysisWindow.automatic,
    this.income = IncomeBasis.net,
    this.matrix = MatrixScale.global,
    this.reduceMotion = false,
    this.textScale = 1,
  });

  LocalPreferences copyWith({
    ThemeMode? theme,
    Density? density,
    ReferenceIndex? benchmark,
    bool clearBenchmark = false,
    AnalysisWindow? window,
    IncomeBasis? income,
    MatrixScale? matrix,
    bool? reduceMotion,
    double? textScale,
  }) => LocalPreferences(
    theme: theme ?? this.theme,
    density: density ?? this.density,
    benchmark: clearBenchmark ? null : benchmark ?? this.benchmark,
    window: window ?? this.window,
    income: income ?? this.income,
    matrix: matrix ?? this.matrix,
    reduceMotion: reduceMotion ?? this.reduceMotion,
    textScale: textScale ?? this.textScale,
  );

  void validate() {
    if (!textScale.isFinite || textScale < 1 || textScale > 2) {
      throw ArgumentError.value(textScale, 'textScale');
    }
  }

  Map<String, Object?> toJson() => {
    'version': version,
    'theme': theme.name,
    'density': density.name,
    'benchmark': benchmark?.name,
    'window': window.name,
    'income': income.name,
    'matrix': matrix.name,
    'reduceMotion': reduceMotion,
    'textScale': textScale,
  };

  factory LocalPreferences.fromSettings(Map<String, dynamic> settings) {
    if (!settings.containsKey('preferences')) {
      return LocalPreferences(
        theme: switch (settings['theme']) {
          'light' => ThemeMode.light,
          'dark' => ThemeMode.dark,
          _ => ThemeMode.system,
        },
      );
    }
    final data = settings['preferences'] as Map;
    if (data['version'] is! int || data['version'] != version) {
      throw const FormatException('Versão de preferências desconhecida');
    }
    return LocalPreferences(
      theme: ThemeMode.values.byName(data['theme'] as String),
      density: Density.values.byName(data['density'] as String),
      benchmark: data['benchmark'] == null
          ? null
          : ReferenceIndex.values.byName(data['benchmark'] as String),
      window: AnalysisWindow.values.byName(data['window'] as String),
      income: IncomeBasis.values.byName(data['income'] as String),
      matrix: MatrixScale.values.byName(data['matrix'] as String),
      reduceMotion: data['reduceMotion'] as bool,
      textScale: (data['textScale'] as num).toDouble(),
    )..validate();
  }
}
