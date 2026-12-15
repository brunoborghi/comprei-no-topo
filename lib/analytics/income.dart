part of 'engine.dart';

typedef Cell = ({Asset asset, DateTime month});
typedef Payment = ({
  Asset asset,
  String day,
  String exDay,
  String type,
  bool paid,
  double? gross,
  double? net,
  double quantity,
  double unit,
});
typedef _Key = ({Asset asset, String day, String exDay, String type});

/// Months are UTC calendar labels (first day), not instants of settlement.
/// Certification applies only to the selected basis and status.
final class IncomeMatrix {
  final Context context;
  final bool gross, pending;
  final Map<Cell, Result> cells;
  final Map<Cell, List<Payment>> details;
  IncomeMatrix._(
    this.context,
    this.gross,
    this.pending,
    Map<Cell, Result> values,
    Map<Cell, List<Payment>> events,
  ) : cells = Map.unmodifiable(values),
      details = Map.unmodifiable({
        for (final e in events.entries)
          e.key: List<Payment>.unmodifiable(e.value),
      });

  factory IncomeMatrix(
    Context context,
    Iterable<Payment> payments, {
    required Set<Asset> assets,
    required DateTime firstMonth,
    required int months,
    bool gross = false,
    bool pending = false,
    Set<Cell> confirmed = const {},
    Map<String, double> usdByDay = const {},
  }) {
    if (months < 1 ||
        assets.isEmpty ||
        firstMonth != DateTime.utc(firstMonth.year, firstMonth.month)) {
      throw ArgumentError('Recorte inválido');
    }
    final events = <Cell, List<Payment>>{
      for (final asset in assets)
        for (var i = 0; i < months; i++)
          (
            asset: asset,
            month: DateTime.utc(firstMonth.year, firstMonth.month + i),
          ): <Payment>[],
    };
    final invalid = <Cell>{};
    final seen = <_Key, Payment>{};
    for (final p in payments) {
      if (!assets.contains(p.asset)) continue;
      final date = DateTime.tryParse('${p.day}T00:00:00Z');
      if (date == null || _day(date) != p.day) {
        invalid.addAll(events.keys.where((c) => c.asset == p.asset));
        continue;
      }
      final cell = (asset: p.asset, month: DateTime.utc(date.year, date.month));
      if (!events.containsKey(cell)) continue;
      final key = (asset: p.asset, day: p.day, exDay: p.exDay, type: p.type);
      final previous = seen[key];
      if (previous != null) {
        if (previous != p) invalid.add(cell);
        continue;
      }
      seen[key] = p;
      if (p.paid == pending) continue;
      if (p.paid && p.day.compareTo(_day(context.asOf)) > 0) {
        invalid.add(cell);
        continue;
      }
      events[cell]!.add(p);
    }
    final values = <Cell, Result>{};
    for (final entry in events.entries) {
      final c = entry.key;
      var sum = Amount.zero;
      for (final p in entry.value) {
        final usd = p.day.compareTo(_day(context.asOf)) <= 0
            ? usdByDay[p.day]
            : null;
        final rate = _rate(
          p.asset.currency,
          p.day,
          usd == null ? null : (day: p.day, usdBrl: usd),
        );
        final amount = Amount.read(gross ? p.gross : p.net);
        if (rate == null || amount == null) {
          invalid.add(c);
          break;
        }
        sum = sum + amount * rate;
      }
      final future = c.month.isAfter(
        DateTime.utc(context.asOf.year, context.asOf.month),
      );
      if (!pending && future) invalid.add(c);
      final complete = confirmed.contains(c) && !invalid.contains(c);
      final known =
          complete ||
          (!invalid.contains(c) &&
              entry.value.isNotEmpty &&
              sum != Amount.zero);
      values[c] = Result._(
        pending ? Metric.pending : Metric.inc,
        context,
        _day(c.month).substring(0, 7),
        gross ? 'Bruto' : 'Líquido',
        [c.asset.currency],
        known ? sum : null,
        (covered: complete ? 1 : 0, expected: 1),
        complete
            ? null
            : invalid.contains(c)
            ? 'Conflito, data, valor ou FX inválido'
            : 'Cobertura não confirmada',
      );
    }
    return IncomeMatrix._(context, gross, pending, values, events);
  }

  /// Restrict to an asset, month, or both. Totals of partial cells are
  /// explicitly subtotals, never inputs to shares, averages or growth.
  Result total({Asset? asset, DateTime? month}) {
    final selected = cells.keys
        .where(
          (c) =>
              (asset == null || c.asset == asset) &&
              (month == null || c.month == month),
        )
        .toList();
    final covered = selected
        .where((c) => cells[c]!.status == Status.valid)
        .length;
    final amounts = selected.map((c) => cells[c]!.value).whereType<Amount>();
    final full = selected.isNotEmpty && covered == selected.length;
    final sum = Amount.sum(amounts);
    return Result._(
      pending ? Metric.pending : Metric.inc,
      context,
      selected.isEmpty
          ? '—'
          : '${_day(selected.first.month).substring(0, 7)}…${_day(selected.last.month).substring(0, 7)}',
      gross ? 'Bruto' : 'Líquido',
      selected.map((c) => c.asset.currency),
      full || sum != Amount.zero ? sum : null,
      (covered: covered, expected: selected.length),
      full ? null : 'Subtotal incompleto',
    );
  }

  Result derive(Metric metric, {Asset? asset, IncomeMatrix? previous}) {
    final t = total();
    final months = cells.keys.map((c) => c.month).toSet();
    final closed = months.last.isBefore(
      DateTime.utc(context.asOf.year, context.asOf.month),
    );
    Amount? value;
    if (!pending && t.status == Status.valid) {
      if (metric == Metric.share && asset != null) {
        value = _percent(total(asset: asset).value, t.value);
      }
      if (closed && metric == Metric.average) {
        value = t.value!.over(Amount.of(months.length));
      }
      if (closed &&
          metric == Metric.growth &&
          previous != null &&
          !previous.pending &&
          gross == previous.gross &&
          context == previous.context &&
          cells.length == previous.cells.length) {
        final aligned = cells.keys.every(
          (c) => previous.cells.containsKey((
            asset: c.asset,
            month: DateTime.utc(c.month.year, c.month.month - months.length),
          )),
        );
        final base = previous.total();
        if (aligned && base.status == Status.valid && base.value!.positive) {
          value = _percent(t.value, base.value)! - Amount.hundred;
        }
      }
    }
    return Result._(
      metric,
      context,
      t.period,
      t.assumptions,
      t.currencies,
      value,
      t.coverage,
      value == null ? 'N/D · ${metric.requires}' : null,
    );
  }
}
