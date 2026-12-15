part of 'engine.dart';

typedef Rate = ({String day, double usdBrl});
typedef Holding = ({
  Asset asset,
  Amount? market,
  Amount? cost,
  Amount? quantity,
  Amount? target,
});

/// Market and cost are in the instrument's currency. The quantity and average
/// must already reflect corporate actions. Never replay trades over a snapshot.
Holding? holding(
  Asset asset, {
  double? quantity,
  double? price,
  double? average,
  double? balance,
  double? marketValue,
  bool balanceOnly = false,
  double? target,
  bool unavailable = false,
}) {
  if (quantity != null &&
      quantity.isFinite &&
      quantity >= 0 &&
      quantity <= 1e-9) {
    return null;
  }
  final q = Amount.read(quantity);
  final p = Amount.read(price);
  final a = Amount.read(average);
  final invalid = quantity != null && (q == null || !q.positive);
  final market = invalid || unavailable
      ? null
      : balanceOnly
      ? Amount.read(balance)
      : quantity != null && price != null
      ? (p != null && p.positive ? q! * p : null)
      : Amount.read(marketValue ?? balance);
  return (
    asset: asset,
    market: market != null && market.compareTo(Amount.zero) >= 0
        ? market
        : null,
    cost: !balanceOnly && !invalid && q != null && a != null && a.positive
        ? q * a
        : null,
    quantity: balanceOnly || invalid ? null : q,
    target: target != null && target >= 0 && target <= 100
        ? Amount.read(target)
        : null,
  );
}

String _day(DateTime date) => date.toIso8601String().split('T').first;
Amount? _rate(String currency, String day, Rate? rate) {
  if (currency == 'BRL') return Amount.one;
  if (currency == 'USD' && rate != null && rate.day == day && rate.usdBrl > 0) {
    return Amount.read(rate.usdBrl);
  }
  return null;
}

typedef _Row = ({Holding holding, Amount? nav, Amount? cost, Amount? income});

final class Portfolio {
  final Context context;
  final List<_Row> _rows;
  final bool _unique;
  Portfolio._(this.context, List<_Row> rows)
    : _rows = List.unmodifiable(rows),
      _unique = rows.map((r) => r.holding.asset).toSet().length == rows.length;

  /// adjusted12m is an independently certified trailing per-unit series in
  /// native currency ending on asOf. Snapshot dividends cannot certify it.
  factory Portfolio(
    Context context,
    Iterable<Holding> positions, {
    Rate? rate,
    Map<Asset, double> adjusted12m = const {},
  }) {
    final rows = <_Row>[];
    for (final h in positions) {
      final fx = _rate(h.asset.currency, _day(context.asOf), rate);
      Amount? convert(Amount? a) => fx == null || a == null ? null : a * fx;
      final nav = convert(h.market);
      if (nav != null && nav.compareTo(Amount.of(.009)) <= 0) continue;
      final unit = Amount.read(adjusted12m[h.asset]);
      rows.add((
        holding: h,
        nav: nav,
        cost: convert(h.cost),
        income: unit == null || h.quantity == null
            ? null
            : convert(h.quantity! * unit),
      ));
    }
    return Portfolio._(context, rows);
  }

  Iterable<Asset> get assets => _rows.map((r) => r.holding.asset);
  Result evaluate(Metric metric, {Asset? asset, String? currency, int? top}) {
    final single = asset != null;
    final selected = single
        ? _rows.where((r) => r.holding.asset == asset).toList()
        : _rows;
    final all = switch (metric) {
      Metric.weight ||
      Metric.target ||
      Metric.fx ||
      Metric.top ||
      Metric.hhi => true,
      _ => false,
    };
    final scope = all ? _rows : selected;
    final trailing = const {
      Metric.dy,
      Metric.yoc,
      Metric.dyPort,
      Metric.yocPort,
    }.contains(metric);
    final day = _day(context.asOf);
    final period = trailing ? '12M até $day' : day;
    Result output(Amount? value, int count, {String? reason}) => Result._(
      metric,
      context,
      period,
      'Posições abertas · FX da data${top == null ? '' : ' · N=$top'}${trailing ? ' · unidade ajustada' : ''}',
      scope.map((r) => r.holding.asset.currency),
      value,
      (covered: count, expected: scope.length),
      value == null
          ? reason ??
                'Cobertura insuficiente ou base inválida · ${metric.requires}'
          : null,
    );
    if (!_unique || selected.isEmpty) {
      return output(null, 0, reason: 'Universo ausente ou duplicado');
    }
    final row = selected.first;
    final needsCost = const {
      Metric.cost,
      Metric.pnlU,
      Metric.yoc,
      Metric.yocPort,
    }.contains(metric);
    final needsNav =
        metric != Metric.cost &&
        metric != Metric.yoc &&
        metric != Metric.yocPort;
    if (!const {
          Metric.nav,
          Metric.cost,
          Metric.pnlU,
          Metric.weight,
          Metric.target,
          Metric.fx,
          Metric.top,
          Metric.hhi,
        }.contains(metric) &&
        !trailing) {
      return Result.unavailable(metric, context);
    }
    final count = scope
        .where(
          (r) =>
              (!needsNav || r.nav != null) &&
              (!needsCost || r.cost != null) &&
              (!trailing || r.income != null),
        )
        .length;
    if (count != scope.length) return output(null, count);
    final nav = Amount.sum(scope.map((r) => r.nav).whereType<Amount>());
    final cost = Amount.sum(scope.map((r) => r.cost).whereType<Amount>());
    final income = Amount.sum(scope.map((r) => r.income).whereType<Amount>());
    final weight = _percent(row.nav, nav);
    switch (metric) {
      case Metric.nav:
        return output(nav, count);
      case Metric.cost:
        return output(cost, count);
      case Metric.pnlU:
        return output(nav - cost, count);
      case Metric.weight:
        return output(single ? weight : null, count);
      case Metric.target:
        final target = row.holding.target;
        return output(
          single && weight != null && target != null ? weight - target : null,
          target == null ? 0 : count,
        );
      case Metric.fx:
        final matching = scope.where(
          (r) => r.holding.asset.currency == currency,
        );
        return output(
          matching.isEmpty
              ? null
              : _percent(Amount.sum(matching.map((r) => r.nav!)), nav),
          count,
        );
      case Metric.top:
        if (top == null || top < 1) return output(null, 0);
        final sorted = scope.map((r) => r.nav!).toList()
          ..sort((a, b) => b.compareTo(a));
        return output(_percent(Amount.sum(sorted.take(top)), nav), count);
      case Metric.hhi:
        return output(
          Amount.sum(scope.map((r) => r.nav! * r.nav!)).over(nav * nav),
          count,
        );
      case Metric.dy:
      case Metric.yoc:
      case Metric.dyPort:
      case Metric.yocPort:
        return output(
          single == (metric == Metric.dy || metric == Metric.yoc)
              ? _percent(income, needsCost ? cost : nav)
              : null,
          count,
        );
      default:
        return Result.unavailable(metric, context);
    }
  }
}
