import 'dart:convert';

import 'package:comprei_no_topo/design_system/design_system.dart';
import 'package:comprei_no_topo/market_data/market_data.dart';
import 'package:http/testing.dart';
import 'package:comprei_no_topo/bench.dart';
import 'package:comprei_no_topo/history/history.dart';
import 'package:comprei_no_topo/models.dart';
import 'package:comprei_no_topo/pages/dashboard/layout.dart';
import 'package:comprei_no_topo/pages/resumo.dart';
import 'package:comprei_no_topo/state.dart';
import 'package:comprei_no_topo/theme.dart';
import 'package:flutter/services.dart'
    show LogicalKeyboardKey, FontLoader, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final plex = FontLoader(CntTheme.fontFamily);
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      plex.addFont(
        rootBundle.load('assets/fonts/plex/IBMPlexSans-$weight.ttf'),
      );
    }
    await plex.load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('008-T01 catálogo completo', () {
    expect(Tile.values.map((e) => e.label), [
      'Patrimônio',
      'Rentabilidade',
      'Proventos',
      'Evolução patrimonial',
      'Alocação por classe',
      'Comparativo de benchmarks',
      'Metas de alocação',
      'Principais posições',
      'Próximos eventos',
      'Concentração',
      'Notícias',
    ]);
  });
  test('008-T02 presets imutáveis', () {
    expect(presets.keys, ['Executivo', 'Renda Passiva', 'Analítico']);
    expect(presets['Analítico']!.keys.toSet(), Tile.values.toSet());
    expect(presets['Renda Passiva']!.keys.first, Tile.income);
    expect(() => presets['Executivo']!.clear(), throwsUnsupportedError);
  });
  test('008-T03 migração, duplicação, ordem, tamanho e renomeação', () async {
    final first = Layouts.decode(
      '{"version":1,"custom":{"A":["events","nav"]},"active":"A"}',
    );
    expect(first.current.keys, [Tile.events, Tile.nav]);
    final second = first.save('B', first.current).save('C', {
      Tile.news: true,
    }, replacing: 'B');
    await second.persist();
    final saved = await Layouts.read();
    expect(saved.custom['A'], first.current);
    expect(saved.current, {Tile.news: true});
    expect(saved.custom.containsKey('B'), false);
    expect(() => saved.save('Executivo', first.current), throwsArgumentError);
    expect(() => Layouts.decode('{"version":3}'), throwsFormatException);
  });
  Future<AppState> pump(
    WidgetTester tester, {
    double width = 420,
    double scale = 1,
    bool dark = false,
    bool masked = false,
    String currency = 'BRL',
    bool empty = false,
    FocusRepository? focus,
  }) async {
    tester.view.physicalSize = Size(width, 1700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final history = History(
      read: () async => null,
      write: (_, _) async {},
      capacity: (_) async => false,
    );
    await history.load();
    final state = AppState.preview(
      Snapshot.fromJson({
        'positions': [
          if (!empty)
            {
              'ticker': 'TEST3',
              'assetClass': 'acoes_br',
              'currency': currency,
              'quantity': 2,
              'currentPrice': 51,
            },
        ],
      }),
      localHistory: history,
    );
    state.bench = Bench(
      ['2020-02', '2020-03', '2020-04'],
      {
        'Carteira': [0, 1, 2],
        'CDI': [0, 0.2, 0.4],
      },
      {},
      2,
    );
    if (!masked) await state.setMasked(false);
    await tester.pumpWidget(
      AppScope(
        state: state,
        child: MaterialApp(
          theme: buildTheme(dark ? CntTheme.dark : CntTheme.light),
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: Scaffold(body: ResumoPage(focus: focus)),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return state;
  }

  Future<void> tap(WidgetTester t, String label) async {
    await t.tap(find.text(label));
    await t.pumpAndSettle();
  }

  testWidgets('008-T04 cancelar descarta a remoção', (t) async {
    await pump(t);
    await tap(t, 'Personalizar');
    await t.tap(find.byTooltip('Remover · Patrimônio'));
    await t.pumpAndSettle();
    expect(find.byTooltip('Remover · Patrimônio'), findsNothing);
    await tap(t, 'Cancelar');
    expect(find.text('Patrimônio Total'), findsOneWidget);
    expect((await Layouts.read()).custom, isEmpty);
  });
  testWidgets('008-T05 reset e exclusão com confirmação', (t) async {
    await const Layouts().save('A', {Tile.news: true}).persist();
    await pump(t);
    await tap(t, 'Personalizar');
    await tap(t, 'Restaurar padrão');
    await tap(t, 'Confirmar');
    expect(find.byTooltip('Remover · Patrimônio'), findsOneWidget);
    expect((await Layouts.read()).current, {Tile.news: true});
    await tap(t, 'Excluir layout');
    await tap(t, 'Confirmar');
    expect((await Layouts.read()).custom, isEmpty);
  });
  testWidgets('008-T06 teclado, ordem e tamanho salvos', (t) async {
    await pump(t, width: 1100);
    await tap(t, 'Personalizar');
    final down = find.byTooltip('Descer · Patrimônio');
    Focus.of(
      t.element(
        find
            .descendant(of: down, matching: find.byIcon(Icons.arrow_downward))
            .first,
      ),
    ).requestFocus();
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Expandir · Patrimônio'));
    await t.pumpAndSettle();
    await tap(t, 'Salvar');
    final saved = await Layouts.read();
    expect(saved.current.keys.first, Tile.returns);
    expect(saved.current[Tile.nav], true);
    await t.pumpWidget(const SizedBox.shrink());
    await (await SharedPreferences.getInstance()).reload();
    await pump(t, width: 1100);
    expect(t.getSize(find.byKey(const ValueKey(Tile.nav))).width, 1044);
    expect(
      t.getTopLeft(find.byKey(const ValueKey(Tile.returns))).dy,
      lessThan(t.getTopLeft(find.byKey(const ValueKey(Tile.nav))).dy),
    );
  });
  for (final width in [420.0, 800.0, 1100.0]) {
    for (final dark in [false, true]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('008-T06 reflow $width dark=$dark escala=$scale', (
          t,
        ) async {
          await const Layouts('Analítico').persist();
          await pump(t, width: width, dark: dark, scale: scale);
          expect(t.takeException(), isNull);
          for (final tile in Tile.values) {
            expect(find.byKey(ValueKey(tile)), findsOneWidget);
          }
          final left = t.getTopLeft(find.byKey(const ValueKey(Tile.nav)));
          final right = t.getTopLeft(find.byKey(const ValueKey(Tile.returns)));
          if (width == 420 || scale == 2) {
            expect(right.dy, greaterThan(left.dy));
          }
          if (width == 1100 && scale == 1) {
            expect(right.dy, left.dy);
          }
        });
      }
    }
  }
  testWidgets('008-T07 NAV, concentração e máscara antes e depois', (t) async {
    await const Layouts('Analítico').persist();
    final state = await pump(t, masked: true);
    expect(find.text('Dados protegidos'), findsOneWidget);
    expect(find.byType(ListView), findsNothing);
    await state.setMasked(false);
    await t.pumpAndSettle();
    expect(find.textContaining('102,00'), findsWidgets);
    expect(find.textContaining('HHI · 1,0000'), findsOneWidget);
    expect(find.textContaining('Denominação BRL · 100,00'), findsOneWidget);
    expect(find.textContaining('Focus · N/D'), findsOneWidget);
    await state.setMasked(true);
    await t.pumpAndSettle();
    expect(find.textContaining('102,00'), findsNothing);
    expect(find.bySemanticsLabel(RegExp('TEST3|102,00')), findsNothing);
    expect(find.byType(ListView), findsNothing);
  });
  testWidgets('008-T07 FX ausente', (t) async {
    await pump(t, currency: 'USD');
    expect(find.textContaining('Cobertura insuficiente'), findsWidgets);
    expect(find.textContaining('102,00'), findsNothing);
  });
  testWidgets('008-T07 vazio e erro de leitura preservam dados', (t) async {
    SharedPreferences.setMockInitialValues({Layouts.key: 'inválido'});
    await pump(t, empty: true);
    expect(find.textContaining('Universo ausente'), findsWidgets);
    expect(find.textContaining('Não foi possível ler'), findsOneWidget);
  });

  testWidgets('008-T07 capturas reais da fixture respeitam janela e máscara', (
    t,
  ) async {
    final state = await pump(t);
    final now = DateTime.now();
    final snapshot = Snapshot.fromJson({
      'positions': [
        {'ticker': 'FICTICIO', 'assetClass': 'renda_fixa', 'balance': 100},
      ],
    });
    await state.history.capture(
      snapshot,
      now.subtract(const Duration(days: 50)),
    );
    await state.history.capture(
      snapshot,
      now.subtract(const Duration(days: 2)),
    );
    await t.pumpAndSettle();
    expect(find.textContaining('2/2 válidas'), findsOneWidget);
    await t.ensureVisible(
      find.descendant(
        of: find.byKey(const ValueKey(Tile.history)),
        matching: find.text('1M'),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(
      find.descendant(
        of: find.byKey(const ValueKey(Tile.history)),
        matching: find.text('1M'),
      ),
    );
    await t.pumpAndSettle();
    expect(find.textContaining('1/1 válidas'), findsOneWidget);
    await state.setMasked(true);
    await t.pumpAndSettle();
    expect(find.textContaining('Capturas'), findsNothing);
  });

  testWidgets('008-T06 arrastar e adicionar mantêm o rascunho isolado', (
    t,
  ) async {
    await pump(t);
    await tap(t, 'Personalizar');
    final handle = find.byIcon(Icons.drag_handle);
    final dy = t.getCenter(handle.at(1)).dy - t.getCenter(handle.first).dy;
    await t.timedDrag(
      handle.first,
      Offset(0, dy * 1.3),
      const Duration(milliseconds: 650),
    );
    await t.pumpAndSettle();
    expect(
      t.getCenter(find.byTooltip('Expandir · Patrimônio')).dy,
      greaterThan(t.getCenter(find.byTooltip('Expandir · Rentabilidade')).dy),
    );
    await tap(t, '+ Adicionar widget');
    await tap(t, 'Concentração');
    await tap(t, 'Salvar');
    final saved = await Layouts.read();
    expect(saved.current.keys.last, Tile.concentration);
    expect(saved.current.keys.first, Tile.returns);
    expect(presets['Executivo']!.keys.first, Tile.nav);
  });

  testWidgets('008-T07 séries não alinhadas ficam indisponíveis', (t) async {
    final state = await pump(t, masked: true);
    state.bench = Bench(
      ['2020-02', '2020-04'],
      {
        'Carteira': [0, 3],
        'CDI': [0],
      },
      {},
      3,
    );
    await state.setMasked(false);
    await t.pumpAndSettle();
    expect(find.text('N/D · Série insuficiente.'), findsOneWidget);
    expect(find.textContaining('lacuna na série'), findsOneWidget);
  });

  test('AA dos textos, ações e seleções', () {
    for (final theme in [CntTheme.light, CntTheme.dark]) {
      for (final (foreground, background) in [
        (theme.textPrimary, theme.surfaceCard),
        (theme.textSecondary, theme.surfaceCard),
        (theme.textSecondary, theme.surfaceCanvas),
        (theme.primary, theme.surfaceCard),
        (theme.onPrimary, theme.primary),
      ]) {
        final a = foreground.computeLuminance() + .05;
        final b = background.computeLuminance() + .05;
        expect(a > b ? a / b : b / a, greaterThanOrEqualTo(4.5));
      }
    }
  });

  testWidgets('Busca de layouts preserva a ordem personalizada', (t) async {
    await const Layouts().save('Meus ativos', {
      Tile.positions: true,
      Tile.nav: false,
    }).persist();
    await pump(t, width: 390, scale: 2);
    await tap(t, 'Meus ativos');
    await t.enterText(find.byType(TextField), 'exec');
    await t.pumpAndSettle();
    expect(find.text('Analítico'), findsNothing);
    await tap(t, 'Executivo');
    expect(
      t.getTopLeft(find.byKey(const ValueKey(Tile.allocation))).dy,
      lessThan(t.getTopLeft(find.byKey(const ValueKey(Tile.events))).dy),
    );
    await tap(t, 'Executivo');
    await tap(t, 'Meus ativos');
    expect(
      t.getTopLeft(find.byKey(const ValueKey(Tile.positions))).dy,
      lessThan(t.getTopLeft(find.byKey(const ValueKey(Tile.nav))).dy),
    );
    expect(find.byType(CntAssetRow), findsOneWidget);
    expect(find.byType(CntAssetLogo), findsOneWidget);
  });

  testWidgets(
    'Referências e teclado, sem atribuir a série ao retorno pessoal',
    (t) async {
      await pump(t, width: 390);
      final returns = find.byKey(const ValueKey(Tile.returns));
      expect(
        find.descendant(of: returns, matching: find.text('N/D')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: returns, matching: find.textContaining('%')),
        findsNothing,
      );
      final data = find.text('Dados');
      await t.ensureVisible(data);
      await t.pumpAndSettle();
      expect(
        t.getSize(find.widgetWithText(OutlinedButton, 'Dados')).shortestSide,
        greaterThanOrEqualTo(48),
      );
      Focus.of(t.element(data)).requestFocus();
      await t.pump();
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(find.text('Carteira · +2,00%'), findsOneWidget);
      expect(find.text('Carteira · +1,00%'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Dados')), findsWidgets);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'Focus usa o cache INT-004, preserva zero e sinaliza vencimento sem rede',
    (t) async {
      final at = DateTime.utc(2032, 4, 10, 9);
      var now = at;
      final client = MockClient((_) async => fail('Consulta automática'));
      addTearDown(client.close);
      final repo = FocusRepository(client, clock: () => now);
      expect(
        repo.restore({
          'at': at.toIso8601String(),
          'body': jsonEncode({
            'value': [
              {
                'Data': '2032-04-09',
                'DataReferencia': '2033',
                'Indicador': 'IPCA',
                'Mediana': 0,
                'numeroRespondentes': 4,
                'baseCalculo': 0,
              },
            ],
          }),
        }),
        isTrue,
      );
      final state = await pump(t, focus: repo);
      final title = find.text('Focus · expectativas diárias');
      await t.ensureVisible(title);
      await t.pumpAndSettle();
      await tap(t, 'Focus · expectativas diárias');
      expect(find.textContaining('IPCA · 2033 · 0,00'), findsOneWidget);
      await state.setMasked(true);
      await t.pumpAndSettle();
      expect(find.textContaining('IPCA'), findsNothing);
      now = at.add(const Duration(days: 1));
      await state.setMasked(false);
      await t.pumpAndSettle();
      expect(find.textContaining('desatualizadas'), findsOneWidget);
    },
  );
}
