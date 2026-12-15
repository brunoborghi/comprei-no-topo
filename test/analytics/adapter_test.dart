import 'dart:convert';

import 'package:comprei_no_topo/analytics/adapter.dart';
import 'package:comprei_no_topo/analytics/engine.dart';
import 'package:comprei_no_topo/history/record.dart';
import 'package:comprei_no_topo/models.dart';
import 'package:comprei_no_topo/state.dart';
import 'package:flutter_test/flutter_test.dart';

final date = DateTime.utc(2026, 2, 1);
Snapshot fixture() => Snapshot.fromJson({
  'positions': [
    {'ticker': 'TEST', 'quantity': 100, 'currentPrice': 25, 'averagePrice': 20},
  ],
});

void main() {
  test('A02 A03 A16 negociações internas e paridade de posição', () {
    final state = AppState.preview(fixture());
    state.addTransaction(
      const Txn(
        date: '2026-01-15',
        ticker: 'TEST',
        assetClass: 'acoes_br',
        type: 'venda',
        quantity: 40,
        unitPrice: 30,
      ),
    );
    final before = jsonEncode(state.s.toJson());
    final p = AnalyticsInput.snapshot(state.s, date).portfolio;
    expect(state.total, 1500);
    expect(state.totalCost, 1200);
    expect(p.evaluate(Metric.nav).value, Amount.of(state.total));
    expect(p.evaluate(Metric.cost).value, Amount.of(state.totalCost));
    expect(p.evaluate(Metric.pnlU).value, Amount.of(300));
    expect(p.evaluate(Metric.flow).status, Status.unavailable);
    expect(p.evaluate(Metric.pnlR).status, Status.unavailable);
    expect(jsonEncode(state.s.toJson()), before);
  });
  test('A05 A16 histórico preserva indisponibilidade e FX da captura', () {
    final s = fixture();
    s.positions.single.currency = 'USD';
    Observation capture(Set<int> missing) => Observation.capture(
      s,
      date,
      manual: true,
      fx: 5,
      exceptions: [],
      quotes: {'BRL=X': date.millisecondsSinceEpoch ~/ 1000},
      unavailable: missing,
    );
    expect(
      AnalyticsInput.snapshot(s, date).portfolio.evaluate(Metric.nav).value,
      isNull,
    );
    expect(
      AnalyticsInput.history(capture({})).portfolio.evaluate(Metric.nav).value,
      Amount.of(12500),
    );
    expect(
      AnalyticsInput.history(capture({0})).portfolio.evaluate(Metric.nav).value,
      isNull,
    );
  });
  test(
    'A17 máscara impede construir o modelo e descarta apresentação',
    () async {
      final state = AppState.preview(fixture());
      var calls = 0;
      Result? build() => presentAnalytics<Result?>(
        state,
        neutral: null,
        asOf: date,
        financial: (input) {
          calls++;
          return input.portfolio.evaluate(Metric.nav);
        },
      );
      expect(build(), isNull);
      expect(calls, 0);
      await state.setMasked(false);
      expect(build()!.value, Amount.of(2500));
      await state.setMasked(true);
      expect(build(), isNull);
      expect(calls, 1);
    },
  );
}
