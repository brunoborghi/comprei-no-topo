import '../bench.dart';
import '../format.dart';
import '../models.dart';
import 'record.dart';

const missing = 'Indisponível';
const indices = ['CDI', 'IPCA', 'IFIX', 'IBOV', 'IVVB11'];

String amount(num? n) => n == null ? missing : brl(n);
String percent(num? n) => n == null ? missing : pct(n);

List<Observation> period(
  List<Observation> records,
  int months,
  DateTime today,
) {
  if (months == 0) return records;
  final lastDay = DateTime(today.year, today.month - months + 1, 0);
  final start = isoDate(
    DateTime(lastDay.year, lastDay.month, today.day.clamp(1, lastDay.day)),
  );
  return records
      .where(
        (r) =>
            r.day.compareTo(start) >= 0 && r.day.compareTo(isoDate(today)) <= 0,
      )
      .toList();
}

double? benchmark(Bench? b, String key, Observation a, Observation z) {
  if (b == null ||
      a.demo != z.demo ||
      (b.generatedAt != null && isoDate(b.generatedAt!).compareTo(z.day) < 0) ||
      !indices.contains(key) ||
      !a.at.isBefore(z.at)) {
    return null;
  }
  int end(String day) {
    final date = DateTime.parse(day);
    if (date.day != DateTime(date.year, date.month + 1, 0).day) return -1;
    return b.months.indexOf(day.substring(0, 7));
  }

  final i = end(a.day), j = end(z.day);
  final values = b.series[key];
  if (i < 0 || j <= i || values == null || values.length <= j) return null;
  final base = DateTime.parse(a.day);
  for (var k = i; k <= j; k++) {
    if (b.months[k] !=
            isoDate(DateTime(base.year, base.month + k - i)).substring(0, 7) ||
        !values[k].isFinite ||
        values[k] <= -100) {
      return null;
    }
  }
  return b.ret(key, i, j);
}

double? change(Observation a, Observation b) {
  if (a.demo != b.demo ||
      a.total == null ||
      a.total! <= 0 ||
      b.total == null ||
      !a.at.isBefore(b.at)) {
    return null;
  }
  return (b.total! / a.total! - 1) * 100;
}

String comparison(Observation a, Observation b, Bench? bench) {
  return [
    '${a.label} até ${b.label}',
    'Patrimônio em BRL: ${amount(a.total)} até ${amount(b.total)}',
    'Variação calculada: ${percent(change(a, b))}. Inclui fluxos e efeito cambial. Retorno líquido de aportes indisponível.',
    'Índices · razão dos fatores acumulados entre fins de mês, sem interpolação',
    for (final key in indices) '$key  ${percent(benchmark(bench, key, a, b))}',
  ].join('\n');
}

String allocation(Observation r) {
  final j = r.toJson();
  final Json values = j['classesBRL'];
  return values.entries
      .map(
        (e) =>
            '${classMeta[e.key]?.label ?? e.key}  ${amount(e.value)} · ${percent(j['classPercent'][e.key])}',
      )
      .join('\n');
}

String income(Snapshot s) {
  final totals = <String, double>{};
  for (final d in s.dividends.where((d) => d.paid)) {
    totals.update(
      d.currency,
      (v) => v + d.netAmount,
      ifAbsent: () => d.netAmount,
    );
  }
  return totals.isEmpty
      ? missing
      : totals.entries.map((e) => '${e.key} ${dec(e.value)}').join(' · ');
}

String goal(double? total, double target) =>
    target > 0 && total != null ? amount(total - target) : missing;

List<String> contributions(Observation a, Observation b) {
  if (a.demo != b.demo ||
      b.total == null ||
      a.total == null ||
      a.total! <= 0 ||
      !a.at.isBefore(b.at)) {
    return [];
  }
  final start = a.snapshot, end = b.snapshot;
  final rows = <String>[];
  for (final p in start.positions) {
    bool matches(Position q) =>
        p.ticker == q.ticker &&
        p.assetClass == q.assetClass &&
        p.currency == q.currency;
    final next = end.positions.where(matches);
    if (next.length != 1 ||
        start.positions.where(matches).length != 1 ||
        p.balanceClass ||
        p.quantity == null ||
        p.quantity! <= 0 ||
        p.quantity != next.single.quantity ||
        p.currentPrice == null ||
        next.single.currentPrice == null) {
      continue;
    }
    if (end.transactions.any(
      (t) =>
          t.ticker == p.ticker &&
          t.date.compareTo(a.day) >= 0 &&
          t.date.compareTo(b.day) <= 0,
    )) {
      continue;
    }
    final delta = next.single.valueBrl(b.fx ?? 1) - p.valueBrl(a.fx ?? 1);
    rows.add(
      '${p.ticker} · ${brl(delta)} · ${dec(delta / a.total! * 100)} p.p.',
    );
  }
  return rows;
}
