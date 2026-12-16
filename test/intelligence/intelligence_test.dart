import 'dart:convert';

import 'package:comprei_no_topo/bench.dart';
import 'package:comprei_no_topo/history/history.dart';
import 'package:comprei_no_topo/history/record.dart';
import 'package:comprei_no_topo/models.dart';
import 'package:comprei_no_topo/pages/intelligence.dart';
import 'package:comprei_no_topo/state.dart';
import 'package:comprei_no_topo/theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Snapshot fixture([String currency = 'BRL']) => Snapshot.fromJson({
  'positions': [
    {
      'ticker': 'SYNTH',
      'assetClass': 'renda_fixa',
      'balance': 12345,
      'currency': currency,
    },
  ],
});

Observation capture(Snapshot s, int month, {bool missing = false}) =>
    Observation.capture(
      s,
      DateTime(2024, month + 1, 0),
      manual: true,
      fx: null,
      quotes: {},
      exceptions: [],
      unavailable: {if (missing) 0},
    );

Future<AppState> mount(
  WidgetTester t,
  Snapshot s, {
  List<Observation> records = const [],
  bool masked = false,
  bool corrupt = false,
  double width = 420,
  bool dark = false,
  double scale = 1,
}) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = Size(width, 2600);
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  final h = History(
    read: () async => corrupt
        ? "invalid"
        : jsonEncode({'version': 1, 'records': records, 'automaticDays': []}),
    write: (_, _) async {},
    capacity: (_) async => false,
  );
  await h.load();
  expect(h.records, hasLength(records.length));
  final st = AppState.preview(s, localHistory: h)
    ..bench = Bench(
      ['2024-01', '2024-02'],
      {
        'CDI': [0, 2],
      },
      {},
      0,
    );
  if (!masked) await st.setMasked(false);
  await t.pumpWidget(
    AppScope(
      state: st,
      child: MaterialApp(
        theme: buildTheme(dark ? CntTheme.dark : CntTheme.light),
        home: MediaQuery(
          data: MediaQueryData(
            size: t.view.physicalSize,
            textScaler: TextScaler.linear(scale),
          ),
          child: const IntelligencePage(),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
  return st;
}

Future<void> select(WidgetTester t, String label) async {
  await t.tap(find.text(label));
  await t.pumpAndSettle();
  expect(t.takeException(), isNull);
}

void main() {
  for (final dark in [false, true]) {
    for (final width in [420.0, 800.0, 1100.0]) {
      testWidgets('010-T01/T05/T06 · $width dark=$dark 200%', (t) async {
        final s = fixture();
        await mount(
          t,
          s,
          width: width,
          dark: dark,
          scale: 2,
          records: [capture(s, 1), capture(s, 2)],
        );
        expect(find.byType(ChoiceChip), findsNWidgets(9));
        await t.sendKeyEvent(LogicalKeyboardKey.tab);
        expect(FocusManager.instance.primaryFocus, isNotNull);
        await select(t, 'Exposição');
        expect(find.text('BRL · 100,00%'), findsOneWidget);
        await select(t, 'Estratégia');
        expect(find.textContaining('Focus · N/D'), findsOneWidget);
        await select(t, 'Desempenho');
        final scroll = t
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position;
        scroll.jumpTo(scroll.maxScrollExtent);
        await t.pumpAndSettle();
        for (final label in ['TWR', 'XIRR', 'Volatilidade', 'Contribuição']) {
          expect(find.textContaining('$label · N/D'), findsOneWidget);
        }
        scroll.jumpTo(0);
        await t.pumpAndSettle();
        await select(t, 'Histórico');
        expect(find.textContaining('Variação calculada'), findsOneWidget);
      });
    }
  }
  testWidgets('010-T02/T04 · imutabilidade e fins de mês alinhados', (t) async {
    final s = fixture();
    final st = await mount(t, s, records: [capture(s, 1), capture(s, 2)]);
    final backup = st.history.backup();
    await select(t, 'Desempenho');
    expect(find.text('CDI · 2,00%'), findsOneWidget);
    expect(find.text('IPCA · N/D'), findsOneWidget);
    st.bench = Bench(
      ['2024-01', '2024-03'],
      {
        'CDI': [0, 2],
      },
      {},
      0,
    );
    await select(t, 'Histórico');
    await select(t, 'Desempenho');
    expect(find.text('CDI · N/D'), findsOneWidget);
    expect(st.history.backup(), backup);
  });
  testWidgets('010-T03 · lacuna não vira ponto nem comparação', (t) async {
    final s = fixture();
    await mount(t, s, records: [capture(s, 1), capture(s, 2, missing: true)]);
    expect(find.textContaining('Lacunas'), findsOneWidget);
    expect(find.byIcon(Icons.circle), findsOneWidget);
    expect(find.textContaining('Comparação N/D'), findsOneWidget);
  });
  testWidgets('010-T03 · snapshots diferentes ficam separados', (t) async {
    final s = fixture();
    final other = fixture()..portfolio.name = 'Outra';
    await mount(t, s, records: [capture(s, 1), capture(other, 2)]);
    expect(find.textContaining('Série N/D'), findsOneWidget);
    expect(find.textContaining('Variação calculada'), findsNothing);
  });
  testWidgets('010-T06 · USD sem taxa verificada', (t) async {
    await mount(t, fixture('USD'));
    await select(t, 'Exposição');
    expect(find.text('USD · N/D'), findsOneWidget);
    expect(find.textContaining('cobertura 0/1'), findsOneWidget);
  });
  testWidgets('010-T07 · máscara, semântica e confirmação de exportação', (
    t,
  ) async {
    final s = fixture();
    final st = await mount(t, s, masked: true, records: [capture(s, 1)]);
    void neutral() {
      expect(find.textContaining('Valores ocultos'), findsOneWidget);
      expect(find.byType(ExpansionTile), findsNothing);
      expect(find.byIcon(Icons.circle), findsNothing);
      expect(find.bySemanticsLabel(RegExp('SYNTH|12.345|2024')), findsNothing);
      expect(find.text('CSV'), findsNothing);
    }

    neutral();
    await st.setMasked(false);
    await t.pumpAndSettle();
    await select(t, 'CSV');
    expect(find.text('Confirmar dados reais'), findsOneWidget);
    await select(t, 'Cancelar');
    await st.setMasked(true);
    await t.pumpAndSettle();
    neutral();
  });

  testWidgets('010-T01 · estado vazio', (t) async {
    await mount(t, Snapshot.fromJson({'positions': []}));
    expect(find.textContaining('Histórico indisponível'), findsOneWidget);
    await select(t, 'Exposição');
    expect(find.textContaining('sem posições abertas'), findsOneWidget);
  });
  testWidgets('010-T07 · histórico ilegível bloqueia captura', (t) async {
    await mount(t, fixture(), corrupt: true);
    expect(find.textContaining('Falha ao ler histórico'), findsOneWidget);
    expect(
      t
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Atualizar e capturar'),
          )
          .onPressed,
      isNull,
    );
  });
}
