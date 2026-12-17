import '../history/record.dart';
import '../models.dart';
import '../state.dart';
import 'engine.dart';

/// The only presentation entry point. Do not retain the callback argument.
T presentAnalytics<T>(
  AppState state, {
  required T neutral,
  required DateTime asOf,
  required T Function(AnalyticsInput) financial,
}) => state.privacy.present(
  neutral: neutral,
  financial: () => financial(AnalyticsInput.snapshot(state.s, asOf)),
);

final class AnalyticsInput {
  final Portfolio portfolio;
  final List<Payment> payments;
  final List<Txn> externalFlows;
  AnalyticsInput._(
    this.portfolio,
    Iterable<Payment> payments,
    this.externalFlows,
  ) : payments = List.unmodifiable(payments);

  factory AnalyticsInput.snapshot(
    Snapshot s,
    DateTime asOf, {
    Rate? verifiedRate,
  }) => AnalyticsInput._read(
    s,
    (asOf: asOf, source: 'Snapshot'),
    verifiedRate,
    const {},
  );

  factory AnalyticsInput.history(Observation observation) {
    final json = observation.toJson();
    final stamp = json['quoteTimes']['BRL=X'] as int?;
    final fx = observation.fx;
    final elapsed = stamp == null
        ? null
        : observation.at.millisecondsSinceEpoch - stamp * 1000;
    final local = observation.at.add(Duration(minutes: observation.offset));
    return AnalyticsInput._read(
      observation.snapshot,
      (asOf: local, source: 'Observation · ${observation.origin}'),
      fx != null && elapsed != null && elapsed >= 0 && elapsed <= 900000
          ? (day: observation.day, usdBrl: fx)
          : null,
      {
        for (final (i, row) in (json['assets'] as List).indexed)
          if (row['valueBRL'] == null) i,
      },
    );
  }

  factory AnalyticsInput._read(
    Snapshot s,
    Context context,
    Rate? rate,
    Set<int> unavailable,
  ) {
    final positions = <Holding>[];
    for (final (i, p) in s.positions.indexed) {
      final h = holding(
        (ticker: p.ticker, group: p.assetClass, currency: p.currency),
        quantity: p.quantity,
        price: p.currentPrice,
        average: p.averagePrice,
        balance: p.balance,
        balanceOnly: p.balanceClass,
        marketValue: p.marketValue,
        target: p.idealPercent == 0 ? null : p.idealPercent,
        unavailable: unavailable.contains(i),
      );
      if (h != null) positions.add(h);
    }
    return AnalyticsInput._(
      Portfolio(context, positions, rate: rate),
      s.dividends.map(
        (d) => (
          asset: (ticker: d.ticker, group: d.assetClass, currency: d.currency),
          day: d.payDate,
          exDay: d.exDate,
          type: d.type,
          paid: d.paid,
          gross: d.grossAmount,
          net: d.netAmount,
          quantity: d.quantity,
          unit: d.unitAmount,
        ),
      ),
      List.unmodifiable(s.transactions.where((t) => t.external)),
    );
  }
}
