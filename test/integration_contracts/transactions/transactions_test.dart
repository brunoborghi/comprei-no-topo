import 'dart:async';
import 'dart:convert';

import 'package:comprei_no_topo/analytics/adapter.dart';
import 'package:comprei_no_topo/models.dart';
import 'package:comprei_no_topo/state.dart';
import 'package:flutter_test/flutter_test.dart';

Txn trade(double n, {String type = 'compra', double price = 10}) => Txn(
  date: '2026-02-28',
  ticker: 'XYZ',
  assetClass: 'acoes_br',
  type: type,
  quantity: n,
  unitPrice: price,
);

Snapshot book() => Snapshot.fromJson({'positions': []});

void main() {
  test('migração determinística preserva repetições, posições e campos desconhecidos', () {
    final raw = {
      'positions': [
        {
          'ticker': 'XYZ',
          'assetClass': 'acoes_br',
          'quantity': 9,
          'averagePrice': 12,
        },
      ],
      'transactions': [
        for (var i = 0; i < 2; i++) {'type': 'compra', 'ticker': 'XYZ'},
      ],
    };
    final s = Snapshot.fromJson(raw);
    expect(s.positions.single.quantity, 9);
    expect(s.transactions.map((t) => t.id).toSet(), hasLength(2));
    expect(s.transactions.first.units, isNull);
    expect(Snapshot.fromJson(s.toJson()).toJson(), s.toJson());
    expect(Snapshot.fromJson(raw).toJson(), s.toJson());
  });

  test(
    'reconcilia posição inicial, média, venda, edição e exclusão após reinício',
    () async {
      final s = AppState.preview(
        Snapshot.fromJson({
          'positions': [
            {
              'ticker': 'XYZ',
              'assetClass': 'acoes_br',
              'currency': 'BRL',
              'quantity': 2,
              'averagePrice': 20,
              'currentPrice': 30,
            },
          ],
        }),
      );
      await s.createTransaction(trade(2));
      final id = s.s.transactions.single.id;
      await s.createTransaction(trade(1, type: 'venda'));
      expect(s.total, 90);
      expect(s.s.positions.single.averagePrice, 15);
      expect(s.investedSeries, isEmpty);
      final resumed = AppState.preview(
        Snapshot.fromJson(jsonDecode(s.exportJson())),
      );
      await resumed.editTransaction(id, trade(3, price: 30));
      expect(resumed.s.positions.single.averagePrice, 26);
      expect(resumed.total, 120);
      await resumed.deleteTransaction(id);
      expect(resumed.total, 30);
      expect(resumed.s.positions.single.averagePrice, 20);
      await resumed.deleteTransaction(resumed.s.transactions.single.id);
      expect(resumed.total, 60);
    },
  );

  test(
    'fluxo externo usa FX datado, não cotação atual, nem custos ou trades',
    () async {
      final s = AppState.preview(book());
      await s.createTransaction(trade(2));
      await s.createTransaction(trade(1, type: 'venda'));
      await s.createTransaction(
        const Txn(
          date: '2026-01-01',
          type: 'aporte',
          currency: 'USD',
          totalAmount: 10,
        ),
      );
      expect(s.investedSeries, isEmpty);
      await s.editTransaction(
        s.s.transactions.last.id,
        const Txn(
          date: '2026-01-01',
          type: 'aporte',
          currency: 'USD',
          totalAmount: 10,
          usdBrl: 5,
        ),
      );
      await s.createTransaction(
        const Txn(date: '2026-01-02', type: 'retirada', totalAmount: 15),
      );
      await s.createTransaction(
        const Txn(date: '2026-01-02', type: 'custo', totalAmount: 1, fees: 0),
      );
      expect(s.investedSeries.last.value, 35);
      expect(s.txnsDesc, hasLength(2));
      expect(s.s.transactions.first.fees, isNull);
      expect(s.s.transactions.last.fees, 0);
      expect(
        AnalyticsInput.snapshot(s.s, DateTime(2026, 3)).externalFlows,
        hasLength(2),
      );
      expect(
        presentAnalytics(
          s,
          neutral: 0,
          asOf: DateTime(2026, 3),
          financial: (i) => i.externalFlows.length,
        ),
        0,
      );
    },
  );

  test(
    'rejeita duplicata, venda descoberta, data inválida e renda de Dividend',
    () async {
      final s = AppState.preview(
        Snapshot.fromJson({
          'positions': [],
          'dividends': [
            {'payDate': '2026-01-01', 'currency': 'BRL', 'ticker': 'XYZ'},
          ],
        }),
      );
      await s.createTransaction(trade(2));
      final before = s.exportJson();
      await expectLater(s.createTransaction(trade(2)), throwsStateError);
      await expectLater(
        s.createTransaction(trade(3, type: 'venda')),
        throwsStateError,
      );
      await expectLater(
        s.createTransaction(
          const Txn(type: 'aporte', date: '2026-02-29', totalAmount: 1),
        ),
        throwsFormatException,
      );
      await expectLater(
        s.createTransaction(
          const Txn(
            type: 'renda',
            ticker: 'XYZ',
            date: '2026-01-01',
            totalAmount: 1,
          ),
        ),
        throwsStateError,
      );
      expect(s.exportJson(), before);
    },
  );

  test('gravação concorrente e falha não publicam rascunho', () async {
    final gate = Completer<void>();
    final s = AppState.preview(book(), transactionWriter: (raw) => gate.future);
    final before = s.exportJson();
    final pending = s.createTransaction(trade(1));
    await expectLater(s.createTransaction(trade(2)), throwsStateError);
    expect(s.exportJson(), before);
    gate.completeError(StateError('synthetic'));
    await expectLater(pending, throwsStateError);
    expect(s.exportJson(), before);
    expect(s.savedAt, isNull);
  });

  test(
    'grava saldo e identidade juntos, rejeita conflito sem regravar',
    () async {
      final writes = <String>[];
      final s = AppState.preview(
        book(),
        transactionWriter: (raw) async {
          writes.add(raw);
        },
      );
      await s.createTransaction(
        const Txn(
          id: 'b',
          date: '2026-01-01',
          ticker: 'ABC',
          assetClass: 'renda_fixa',
          type: 'compra',
          totalAmount: 25,
        ),
      );
      final disk = Snapshot.fromJson(jsonDecode(writes.single)['snapshot']);
      expect(disk.positions.single.balance, 25);
      expect(disk.transactions.single.id, 'b');
      await expectLater(
        s.createTransaction(
          const Txn(
            id: 'b',
            date: '2026-01-02',
            type: 'aporte',
            totalAmount: 10,
          ),
        ),
        throwsStateError,
      );
      expect(writes, hasLength(1));
      await s.deleteTransaction('b');
      expect(s.s.positions, isEmpty);
      expect(writes, hasLength(2));
    },
  );

  test('importação conflitante preserva carteira e histórico', () async {
    final s = AppState.preview(book());
    await s.createTransaction(trade(1));
    final before = s.exportJson();
    final raw = jsonDecode(before);
    final rows = raw['transactions'] as List;
    rows.add({...rows.single as Map, 'id': 'outro'});
    expect(() => s.importJson(jsonEncode(raw)), throwsFormatException);
    rows.removeLast();
    raw['positions'][0]['quantity'] = 100;
    expect(() => s.importJson(jsonEncode(raw)), throwsFormatException);
    expect(s.exportJson(), before);
  });
}
