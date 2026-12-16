import 'package:comprei_no_topo/empty_copy.dart';
import 'package:comprei_no_topo/format.dart';
import 'package:comprei_no_topo/models.dart';
import 'package:comprei_no_topo/pages/carteira.dart';
import 'package:comprei_no_topo/state.dart';
import 'package:comprei_no_topo/theme.dart';
import 'package:comprei_no_topo/widgets.dart';
import 'package:flutter/services.dart';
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
  Future<AppState> mount(
    WidgetTester tester, {
    bool masked = false,
    bool usdRow = false,
    bool empty = false,
    bool dark = false,
    double width = 420,
    double height = 1800,
    double scale = 1,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = Size(width, height);
    addTearDown(tester.view.reset);
    final state = AppState.preview(
      Snapshot.fromJson({
        'positions': [
          if (!empty)
            {
              'ticker': 'PETR4',
              'name': 'Empresa sintética',
              'assetClass': 'acoes_br',
              'quantity': 2,
              'averagePrice': 10,
              'currentPrice': 15,
              'idealPercent': 40,
            },
          if (usdRow)
            {
              'ticker': 'TEST',
              'assetClass': 'stocks_eua',
              'currency': 'USD',
              'quantity': 3,
              'averagePrice': 5,
              'currentPrice': 12,
            },
        ],
      }),
    );
    if (!masked) await state.setMasked(false);
    await tester.pumpWidget(
      AppScope(
        state: state,
        child: MaterialApp(
          theme: buildTheme(dark ? CntTheme.dark : CntTheme.light),
          home: Scaffold(
            body: MediaQuery(
              data: MediaQueryData(
                size: Size(width, height),
                textScaler: TextScaler.linear(scale),
              ),
              child: const CarteiraPage(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return state;
  }

  for (final width in [420.0, 800.0, 1100.0]) {
    testWidgets('HFP-03 $width', (tester) async {
      await mount(
        tester,
        width: width,
        height: 900,
        dark: width == 800,
        usdRow: true,
      );
      await expectLater(
        find.byType(Scaffold),
        matchesGoldenFile('goldens/portfolio_${width.toInt()}.png'),
      );
    });
  }

  testWidgets('Teclado move foco da busca até o filtro', (tester) async {
    await mount(tester, usdRow: true);
    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(Focus.of(tester.element(find.text('Todas'))).hasFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(
      find.byWidgetPredicate((w) => w is CntAssetLogo && w.ticker == 'TEST'),
      findsNothing,
    );
  });

  testWidgets('T01 busca por nome e filtro de classe', (tester) async {
    await mount(tester, usdRow: true, width: 800);
    expect(
      find.byWidgetPredicate((w) => w is CntAssetLogo && w.ticker == 'TEST'),
      findsOneWidget,
    );
    await tester.tap(find.text('Ações BR').first);
    await tester.pumpAndSettle();
    expect(
      find.byWidgetPredicate((w) => w is CntAssetLogo && w.ticker == 'TEST'),
      findsNothing,
    );
    await tester.enterText(find.byType(TextField), ' sinté ');
    await tester.pump();
    expect(find.text('PETR4'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'ausente');
    await tester.pump();
    expect(find.text(emptyCarteiraBusca.title), findsOneWidget);
  });

  testWidgets('T02 inclusão, atualização e encerramento pelos lançamentos', (
    tester,
  ) async {
    final state = await mount(tester, empty: true);
    expect(find.text(emptyCarteiraVazia.title), findsOneWidget);
    Future<void> trade(String type, double units) async {
      state.addTransaction(
        Txn(
          date: '2026-12-15',
          ticker: 'TEST3',
          assetClass: 'acoes_br',
          type: type,
          quantity: units,
          unitPrice: 10,
        ),
      );
      await tester.pumpAndSettle();
    }

    await trade('compra', 1);
    expect(find.text('TEST3'), findsOneWidget);
    await trade('compra', 2);
    expect(find.text(brl(30)), findsWidgets);
    await trade('venda', 3);
    expect(find.text('TEST3'), findsNothing);
    expect(find.text(emptyCarteiraVazia.title), findsOneWidget);
  });

  testWidgets('T03 colunas persistem entre montagens', (tester) async {
    await mount(tester, width: 1100);
    expect(find.byType(Table), findsWidgets);
    await tester.tap(find.text('Colunas'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, 'Custo'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    await mount(tester);
    expect(find.text('Custo'), findsNothing);
    expect(find.text('Saldo'), findsOneWidget);
  });

  testWidgets('T04 T06 T07 preços, retorno, logo, meta e série ausente', (
    tester,
  ) async {
    await mount(tester, dark: true);
    expect(
      tester.widget<CntAssetLogo>(find.byType(CntAssetLogo)).ticker,
      'PETR4',
    );
    expect(find.text('+50,00%'), findsOneWidget);
    expect(find.text('40,00%'), findsOneWidget);
    await tester.tap(find.text('PETR4'));
    await tester.pumpAndSettle();
    expect(find.text('60,00 pp'), findsOneWidget);
    for (final (label, value) in [
      ('Preço médio', brl(10)),
      ('Cotação', brl(15)),
      ('DY 12M', 'N/D'),
      ('YoC 12M', 'N/D'),
    ]) {
      expect(
        find.descendant(
          of: find
              .ancestor(of: find.text(label), matching: find.byType(Column))
              .first,
          matching: find.text(value),
        ),
        findsWidgets,
      );
    }
  });

  testWidgets('T05 USD mantém moeda nativa e bloqueia peso sem FX', (
    tester,
  ) async {
    await mount(tester, usdRow: true);
    expect(find.textContaining('Cobertura 1/2'), findsOneWidget);
    expect(find.text('Exposição USD · N/D'), findsOneWidget);
    await tester.tap(
      find.byWidgetPredicate((w) => w is CntAssetLogo && w.ticker == 'TEST'),
    );
    await tester.pumpAndSettle();
    expect(find.text(usd(12)), findsOneWidget);
    expect(find.text(usd(5)), findsOneWidget);
  });

  testWidgets('Máscara descarta detalhe, busca, logo e semântica', (
    tester,
  ) async {
    final state = await mount(tester, masked: true);
    void check() {
      expect(find.textContaining('PETR4'), findsNothing);
      expect(find.bySemanticsLabel(RegExp('PETR4|30,00')), findsNothing);
      expect(find.byType(CntAssetLogo), findsNothing);
      expect(find.textContaining('30,00'), findsNothing);
    }

    check();
    await state.setMasked(false);
    await tester.pumpAndSettle();
    await tester.tap(find.text('PETR4'));
    await tester.pumpAndSettle();
    expect(find.text('Preço médio'), findsOneWidget);
    await state.setMasked(true);
    await tester.pump();
    check();
  });

  testWidgets('Preferência inválida mantém padrões e avisa', (tester) async {
    SharedPreferences.setMockInitialValues({'cnt_portfolio_columns_v1': 123});
    await mount(tester);
    expect(
      find.textContaining('Preferências de colunas indisponíveis'),
      findsOneWidget,
    );
    expect(find.text('Saldo'), findsOneWidget);
  });

  for (final width in [420.0, 800.0, 1100.0]) {
    for (final dark in [true, false]) {
      testWidgets('Texto 200% $width escuro=$dark', (tester) async {
        await mount(tester, width: width, dark: dark, scale: 2);
        await tester.tap(find.text('PETR4'));
        await tester.pumpAndSettle();
        expect(find.text('Preço médio'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
