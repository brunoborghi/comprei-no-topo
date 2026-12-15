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
  test('A08 A09 A16 agregado de origem inclui pendência e não fecha caixa', () {
    final s = Snapshot.fromJson({
      'positions': [],
      'monthlyDividendsHistory': [
        {'year': 2026, 'month': 1, 'total': 15},
      ],
      'dividends': [
        for (final paid in [true, false])
          {
            'ticker': 'TEST',
            'assetClass': 'fiis',
            'payDate': '2026-01-20',
            'exDate': '2025-12-27',
            'type': paid ? 'DIV' : 'JCP',
            'status': paid ? 'PAGO' : 'A receber',
            'quantity': 10,
            'unitAmount': paid ? 1 : 0.5,
            'grossAmount': paid ? 12 : 6,
            'netAmount': paid ? 10 : 5,
          },
      ],
    });
    final input = AnalyticsInput.snapshot(s, date);
    s.dividends.clear();
    final asset = input.payments.first.asset;
    final jan = DateTime.utc(2026, 1);
    IncomeMatrix matrix(bool pending) => IncomeMatrix(
      input.portfolio.context,
      input.payments,
      assets: {asset},
      firstMonth: jan,
      months: 1,
      pending: pending,
    );
    expect(s.monthly.single.total, 15);
    expect(matrix(false).total().value, Amount.of(10));
    expect(matrix(true).total().value, Amount.of(5));
    expect(matrix(false).total().status, Status.partial);
    expect(matrix(false).total().base, 'BRL');
    expect(() => input.payments.clear(), throwsUnsupportedError);
  });

  test('A16 saldos, Tesouro e fallback sem custo inferido', () {
    final s = Snapshot.fromJson({
      'positions': [
        {'ticker': 'FIX', 'assetClass': 'renda_fixa', 'balance': 100},
        {'ticker': 'PREV', 'assetClass': 'previdencia', 'balance': 200},
        {
          'ticker': 'T',
          'assetClass': 'tesouro',
          'quantity': 0.25,
          'currentPrice': 1000,
        },
        {'ticker': 'M', 'marketValue': 50, 'variationPercent': 25},
        {'ticker': 'Z', 'quantity': 0, 'marketValue': 100},
      ],
    });
    final state = AppState.preview(s);
    final p = AnalyticsInput.snapshot(s, date).portfolio;
    expect(p.assets, hasLength(4));
    expect(state.total, 600);
    expect(p.evaluate(Metric.nav).value, Amount.of(600));
    expect(state.totalCost, 590);
    expect(p.evaluate(Metric.cost).status, Status.unavailable);
  });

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
