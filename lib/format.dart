import 'package:intl/intl.dart';

final _brl = NumberFormat.currency(
  locale: 'pt_BR',
  symbol: 'R\$',
  decimalDigits: 2,
);
final _usd = NumberFormat.currency(
  locale: 'pt_BR',
  symbol: 'US\$',
  decimalDigits: 2,
);

String brl(num v) => _brl.format(v);
String usd(num v) => _usd.format(v);
String money(num v, String cur) => cur == 'USD' ? usd(v) : brl(v);

String dec(num v, [int d = 2]) => NumberFormat.decimalPatternDigits(
  locale: 'pt_BR',
  decimalDigits: d,
).format(v);

String brlCompact(num v) {
  final a = v.abs();
  if (a >= 1e6) return 'R\$ ${dec(v / 1e6, 2)} mi';
  if (a >= 1e4) return 'R\$ ${dec(v / 1e3, 1)} mil';
  return brl(v);
}

String pct(num v, {int d = 1, bool sign = false}) =>
    '${sign && v > 0 ? '+' : ''}${dec(v, d)}%';

String qty(num v) {
  if (v == v.roundToDouble()) return NumberFormat('#,##0', 'pt_BR').format(v);
  return NumberFormat('#,##0.########', 'pt_BR').format(v);
}

String cellK(double v) {
  if (v <= 0) return '–';
  if (v >= 1000) return '${dec(v / 1000, 1)}k';
  return v.toStringAsFixed(0);
}

String dateBr(String iso) {
  if (iso.length < 10) return iso;
  return '${iso.substring(8, 10)}/${iso.substring(5, 7)}/${iso.substring(0, 4)}';
}

String isoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String hhmm(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

double? parseNum(String s) {
  var t = s
      .replaceAll('R\$', '')
      .replaceAll('US\$', '')
      .replaceAll(' ', '')
      .trim();
  if (t.isEmpty) return null;
  if (t.contains(',')) {
    t = t.replaceAll('.', '').replaceAll(',', '.');
  }
  return double.tryParse(t);
}

const monthsShort = [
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
