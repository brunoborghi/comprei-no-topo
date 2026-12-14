import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// Séries mensais acumuladas (%) desde Fev/2020 (base) — assets/benchmarks_monthly.json.
class Bench {
  final List<String> months; // 'YYYY-MM'
  final Map<String, List<double>>
  series; // Carteira, CDI, IPCA, IFIX, IBOV, IVVB11
  final Map<String, String> sources;
  final double officialReturn;
  Bench(
    this.months,
    this.series,
    this.sources,
    this.officialReturn, [
    this.generatedAt,
  ]);
  final DateTime? generatedAt;

  static Future<Bench?> load() async {
    try {
      final j = jsonDecode(
        await rootBundle.loadString('assets/benchmarks_monthly.json'),
      ) as Map<String, dynamic>;
      final months = (j['months'] as List).map((e) => '$e').toList();
      final ser = <String, List<double>>{};
      (j['series'] as Map).forEach(
        (k, v) =>
            ser['$k'] = (v as List).map((e) => (e as num).toDouble()).toList(),
      );
      final src = <String, String>{};
      (j['sources'] as Map? ?? {}).forEach((k, v) => src['$k'] = '$v');
      return Bench(
        months,
        ser,
        src,
        (j['portfolioTotalReturnPercent'] as num?)?.toDouble() ??
            ser['Carteira']!.last,
        DateTime.tryParse(j['generatedAt']?.toString() ?? ''),
      );
    } catch (_) {
      return null;
    }
  }

  int get length => months.length;

  /// Retorno acumulado (%) entre os índices a e b com composição geométrica.
  double ret(String k, int a, int b) {
    final s = series[k]!;
    return ((1 + s[b] / 100) / (1 + s[a] / 100) - 1) * 100;
  }

  double get total => series['Carteira']!.last;
  double get r12 => ret('Carteira', length - 13, length - 1);

  String label(int i, {bool short = true}) {
    final m = months[i];
    const names = [
      'Jan',
      'Fev',
      'Mar',
      'Abr',
      'Mai',
      'Jun',
      'Jul',
      'Ago',
      'Set',
      'Out',
      'Nov',
      'Dez',
    ];
    final y = int.parse(m.substring(0, 4)), mo = int.parse(m.substring(5, 7));
    return short ? '${names[mo - 1]}/${y % 100}' : '${names[mo - 1]}/$y';
  }

  /// Rótulo do início efetivo da janela (mês seguinte à base).
  String startLabel(int baseIdx) =>
      label((baseIdx + 1).clamp(0, length - 1), short: false);
}
