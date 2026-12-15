import 'dart:convert';

import 'package:comprei_no_topo/models.dart';
import 'package:comprei_no_topo/pages/config.dart';
import 'package:comprei_no_topo/state.dart';
import 'package:comprei_no_topo/theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

Txn trade(
  String type,
  double quantity,
  double price, {
  String assetClass = 'acoes_br',
}) => Txn(
  date: '2026-01-02',
  ticker: 'TEST',
  assetClass: assetClass,
  type: type,
  quantity: quantity,
  unitPrice: price,
);

AppState emptyPortfolio() =>
    AppState.preview(Snapshot.fromJson({'positions': []}));

void main() {
  test('compra ponderada, venda parcial e piso zero invalidam o cache', () {
    final state = emptyPortfolio();
    expect(state.total, 0);
    state.addTransaction(trade('compra', 3, 20));
    expect(state.total, 60);
    state.active.single.marketValue = 60;
    state.addTransaction(trade('compra', 1, 40));
    expect(state.active.single.marketValue, 80);
    final p = state.active.single;
    expect(p.averagePrice, 25);
    expect(p.currentPrice, 20);
    expect(p.variation, closeTo(-20, 1e-8));
    expect(state.totalCost, 100);
    state.addTransaction(trade('venda', 2, 30));
    expect(p.quantity, 2);
    expect(p.averagePrice, 25);
    expect(state.total, 40);
    state.addTransaction(trade('venda', 5, 30));
    expect(p.quantity, 0);
    expect(state.active, isEmpty);
    expect(state.total, 0);
  });

  for (final kind in ['renda_fixa', 'previdencia']) {
    test('$kind usa saldo e preserva o histórico de operações no JSON', () {
      final state = emptyPortfolio();
      state.addTransaction(trade('compra', 1, 100, assetClass: kind));
      state.addTransaction(trade('venda', 1, 25, assetClass: kind));
      final saved = Snapshot.fromJson(jsonDecode(state.exportJson()));
      expect(saved.positions.single.quantity, isNull);
      expect(saved.positions.single.balance, 75);
      expect(saved.transactions.map((t) => t.total), [100, 25]);
      state.addTransaction(trade('venda', 1, 90, assetClass: kind));
      expect(state.total, 0);
      expect(saved.positions.single.balance, 75);
    });
  }

  test('USD usa o câmbio para valor e custo, sem alterar preço original', () {
    final state = AppState.preview(
      Snapshot.fromJson({
        'positions': [
          {
            'ticker': 'XYZ',
            'assetClass': 'stocks_eua',
            'currency': 'USD',
            'quantity': 2,
            'averagePrice': 10,
            'currentPrice': 12,
          },
        ],
      }),
    )..fx = 5;
    expect(state.total, 120);
    expect(state.totalCost, 100);
    expect(state.active.single.currentPrice, 12);
    expect(state.classPct('stocks_eua'), 100);
  });

  testWidgets('Config mantém dados ao cancelar e importa apenas JSON válido', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1100, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final state = emptyPortfolio();
    state.addTransaction(trade('compra', 1, 15));
    final original = state.exportJson();
    await tester.pumpWidget(
      AppScope(
        state: state,
        child: MaterialApp(
          theme: buildTheme(CntTheme.light),
          home: const Scaffold(body: ConfigPage()),
        ),
      ),
    );
    Future<void> tap(String text) async {
      await tester.ensureVisible(find.text(text));
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }

    await tap('Restaurar Snapshot Inicial');
    await tap('Cancelar');
    expect(state.exportJson(), original);
    for (final raw in ['{}', '{"positions":[]}']) {
      await tap('Colar JSON');
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        ),
        raw,
      );
      await tap('Importar');
      if (raw == '{}') {
        expect(state.exportJson(), original);
        expect(find.textContaining('JSON inválido'), findsOneWidget);
      }
    }
    expect(state.s.positions, isEmpty);
    expect(state.s.transactions, isEmpty);
  });
}
