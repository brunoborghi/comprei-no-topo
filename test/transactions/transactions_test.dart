import 'dart:convert';

import 'package:comprei_no_topo/format.dart';
import 'package:comprei_no_topo/history/history.dart';
import 'package:comprei_no_topo/models.dart';
import 'package:comprei_no_topo/pages/lancamentos.dart';
import 'package:comprei_no_topo/pages/transactions/history_review.dart';
import 'package:comprei_no_topo/state.dart';
import 'package:comprei_no_topo/theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Snapshot fixture() => Snapshot.fromJson({
  'positions': [
    {
      'ticker': 'TEST3',
      'assetClass': 'acoes_br',
      'quantity': 2,
      'averagePrice': 10,
      'currentPrice': 12,
    },
  ],
  'transactions': [
    {
      'ticker': 'TEST3',
      'assetClass': 'acoes_br',
      'date': '2026-01-02',
      'type': 'compra',
      'quantity': 2,
      'unitPrice': 10,
      'notes': 'lote',
    },
    {
      'ticker': 'XYZ4',
      'assetClass': 'acoes_br',
      'date': '2026-02-01',
      'type': 'venda',
      'quantity': 1,
      'unitPrice': 13,
    },
  ],
});

Future<void> pump(
  WidgetTester tester,
  AppState state,
  double width, {
  bool dark = false,
}) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    AppScope(
      state: state,
      child: MaterialApp(
        theme: buildTheme(dark ? CntTheme.dark : CntTheme.light),
        home: const LancamentosPage(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Venda excedente, saldo e câmbio ficam fora de aportes', (
    tester,
  ) async {
    final state = AppState.preview(fixture())..fx = 5;
    await state.setMasked(false);
    state.addTransaction(
      const Txn(
        date: '2026-02-03',
        ticker: 'TEST3',
        assetClass: 'acoes_br',
        type: 'venda',
        quantity: 4,
        unitPrice: 12,
      ),
    );
    expect(state.s.positions.single.quantity, 0);
    state.addTransaction(
      const Txn(
        date: '2026-02-04',
        ticker: 'CDB',
        assetClass: 'renda_fixa',
        type: 'compra',
        quantity: 100,
        unitPrice: 1,
      ),
    );
    expect(state.s.positions.last.balance, 100);
    state.addTransaction(
      const Txn(
        date: '2026-02-05',
        ticker: 'ABC',
        assetClass: 'stocks_eua',
        type: 'compra',
        quantity: 2,
        unitPrice: 3,
        currency: 'USD',
      ),
    );
    await pump(tester, state, 1440);
    expect(find.text('Compras ${brlCompact(150)}'), findsOneWidget);
    expect(find.text('Vendas ${brlCompact(61)}'), findsOneWidget);
    await tester.tap(find.text(metaOf('stocks_eua').label).first);
    await tester.pumpAndSettle();
    expect(find.text('Compras ${brlCompact(30)}'), findsOneWidget);
    expect(find.text('Fluxos externos · N/D'), findsOneWidget);
  });

  for (final width in [390.0, 800.0, 1440.0]) {
    for (final dark in [false, true]) {
      testWidgets('Operações, cobertura e filtros $width escuro=$dark', (
        tester,
      ) async {
        final state = AppState.preview(fixture());
        await state.setMasked(false);
        await pump(tester, state, width, dark: dark);
        expect(
          tester.getTopLeft(find.text('XYZ4').last).dy,
          lessThan(tester.getTopLeft(find.text('TEST3').last).dy),
        );
        expect(find.text('Compras ${brlCompact(20)}'), findsOneWidget);
        expect(find.text('Vendas ${brlCompact(13)}'), findsOneWidget);
        expect(
          find.text('Quantidade'),
          width >= 1024 ? findsOneWidget : findsNothing,
        );
        await tester.tap(find.text('Fluxos externos · N/D'));
        await tester.pumpAndSettle();
        expect(find.text('Jan\nN/D'), findsOneWidget);
        expect(find.text('Dez\nN/D'), findsOneWidget);
        await tester.tap(find.text('Fluxos externos · N/D'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).first, 'LOTE');
        await tester.pumpAndSettle();
        expect(find.text('XYZ4'), findsNothing);
        expect(find.text('TEST3'), findsWidgets);
        await tester.tap(find.text('Vendas'));
        await tester.pumpAndSettle();
        expect(find.text('TEST3'), findsNothing);
        await tester.tap(find.text('Novo Lançamento'));
        await tester.pumpAndSettle();
        expect(find.byType(width < 600 ? BottomSheet : Dialog), findsOneWidget);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(state.s.transactions, hasLength(2));
      });
    }
  }

  testWidgets('Máscara impede valores, ações e semântica financeira', (
    tester,
  ) async {
    await pump(tester, AppState.preview(fixture()), 390);
    expect(find.text('TEST3'), findsNothing);
    expect(find.bySemanticsLabel(RegExp('TEST3|XYZ4|lote')), findsNothing);
    expect(find.text('Novo Lançamento'), findsNothing);
    expect(find.byType(ExpansionTile), findsNothing);
  });

  testWidgets('Cadastro valida preço e atualiza posição pela API local', (
    tester,
  ) async {
    final state = AppState.preview(fixture());
    await state.setMasked(false);
    await pump(tester, state, 800);
    await tester.tap(find.text('Novo Lançamento'));
    await tester.pumpAndSettle();
    final fields = find.descendant(
      of: find.byType(Dialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(fields.at(0), 'TEST3');
    await tester.enterText(fields.at(1), '2');
    await tester.enterText(fields.at(2), 'NaN');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar lançamento'));
    await tester.pumpAndSettle();
    expect(state.s.transactions, hasLength(2));
    await tester.enterText(fields.at(2), '20');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar lançamento'));
    await tester.pumpAndSettle();
    expect(state.s.positions.single.quantity, 4);
    expect(state.s.positions.single.averagePrice, 15);
    expect(state.s.transactions.last.source, 'App Comprei no Topo');
  });

  testWidgets(
    'JSON inválido, cancelamento e mesclagem preservam carteira e preferências',
    (tester) async {
      final history = History(
        read: () async => null,
        write: (_, _) async {},
        capacity: (_) async => false,
      );
      await history.load();
      final state = AppState.preview(fixture(), localHistory: history);
      await state.setMasked(false);
      final historical = Snapshot.fromJson({
        'positions': [
          {'ticker': 'CDB', 'assetClass': 'renda_fixa', 'balance': 100},
        ],
      });
      await history.capture(historical, DateTime(2026, 2, 2));
      await history.capture(historical, DateTime(2026, 2, 3));
      final snapshot = jsonEncode(state.s.toJson());
      final backup = history.backup();
      final mode = state.themeMode;
      await pump(tester, state, 390);
      final context = tester.element(find.byType(LancamentosPage));
      await reviewHistory(context, read: () async => '{');
      await tester.pumpAndSettle();
      expect(find.textContaining('Confira o JSON'), findsOneWidget);
      expect(history.backup(), backup);
      final raw = jsonEncode({
        'version': 1,
        'records': [
          history.records.first.toJson(),
          history.records.last.toJson()..['zone'] = 'other',
          history.records.last.toJson()..['id'] = 'new',
        ],
      });
      for (final action in ['Cancelar', 'Mesclar']) {
        final future = reviewHistory(context, read: () async => raw);
        await tester.pumpAndSettle();
        expect(find.text('Idênticos (1)'), findsOneWidget);
        expect(find.text('Conflitos · manter locais (1)'), findsOneWidget);
        expect(find.text('Adicionar (1)'), findsOneWidget);
        await tester.tap(find.text(action));
        await tester.pumpAndSettle();
        await future;
        if (action == 'Cancelar') expect(history.backup(), backup);
        expect(jsonEncode(state.s.toJson()), snapshot);
        expect(state.themeMode, mode);
        expect(state.privacy.masked, isFalse);
      }
      expect(history.records, hasLength(3));
      expect(history.preview(backup).same, hasLength(2));
    },
  );
}
