import 'package:comprei_no_topo/analytics/engine.dart' as a;
import 'package:comprei_no_topo/models.dart';
import 'package:comprei_no_topo/pages/income/heatmap.dart';
import 'package:comprei_no_topo/pages/proventos.dart';
import 'package:comprei_no_topo/state.dart';
import 'package:comprei_no_topo/theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const asset = (ticker: 'TEST11', group: 'fii', currency: 'BRL');
final jan = DateTime.utc(2024);
a.Payment payment(int month, {bool paid = true, double? net}) => (
  asset: asset,
  day: '2024-0$month-02',
  exDay: '2023-12-15',
  type: 'DIV',
  paid: paid,
  gross: 10.0,
  net: net ?? month.toDouble(),
  quantity: 1.0,
  unit: 10.0,
);
a.IncomeMatrix matrix(
  List<a.Payment> events, {
  bool gross = false,
  bool pending = false,
  bool certified = false,
}) => a.IncomeMatrix(
  (asOf: DateTime.utc(2025), source: 'teste'),
  events,
  assets: {asset},
  firstMonth: jan,
  months: 6,
  gross: gross,
  pending: pending,
  confirmed: certified ? {(asset: asset, month: jan)} : {},
);

void main() {
  test('011-T01/T03 cinco faixas sem totais', () {
    final m = matrix([for (var i = 1; i <= 5; i++) payment(i)]);
    final max = peak(m.cells.values);
    expect(m.total().value, a.Amount.of(15));
    expect(max, a.Amount.of(5));
    expect(m.cells.values.map((r) => band(r.value, max)), [
      1,
      2,
      3,
      4,
      5,
      null,
    ]);
    expect(band(a.Amount.of(-1), max), isNull);
  });
  test('011-T02 zero certificado e N/D', () {
    expect(matrix([], certified: true).cells.values.first.value, a.Amount.zero);
    expect(incomeValue(matrix([]).cells.values.first), 'N/D');
    expect(band(a.Amount.zero, a.Amount.one), isNull);
  });
  test('011-T04 duplicata e conflito', () {
    expect(matrix([payment(1), payment(1)]).total().value, a.Amount.one);
    expect(
      matrix([payment(1), payment(1, net: 2)]).cells.values.first.reason,
      contains('Conflito'),
    );
  });
  test('011-T05/T06 bases e situações independentes', () {
    final items = [payment(1), payment(2, paid: false)];
    expect(matrix(items).total().value, a.Amount.one);
    expect(matrix(items, gross: true).total().value, a.Amount.of(10));
    expect(matrix(items, pending: true).total().value, a.Amount.of(2));
  });
  for (final theme in [CntTheme.dark, CntTheme.light]) {
    for (final width in [420, 800, 1100]) {
      testWidgets('011-T07 ${theme.brightness} $width 200%', (tester) async {
        tester.view.physicalSize = Size(width.toDouble(), 5000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final state = AppState.preview(
          Snapshot.fromJson({
            'positions': [],
            'dividends': [
              for (var i = 1; i <= 5; i++)
                {
                  'ticker': 'TEST11',
                  'assetClass': 'fii',
                  'payDate': '2024-0$i-02',
                  'type': 'DIV',
                  'grossAmount': 10,
                  'netAmount': i,
                  'currency': 'BRL',
                  'status': 'Pago',
                },
            ],
          }),
        );
        await tester.pumpWidget(
          AppScope(
            state: state,
            child: MaterialApp(
              theme: buildTheme(theme),
              home: MediaQuery(
                data: MediaQueryData(
                  size: Size(width.toDouble(), 5000),
                  textScaler: const TextScaler.linear(2),
                ),
                child: const Scaffold(body: ProventosPage()),
              ),
            ),
          ),
        );
        expect(find.textContaining('TEST11'), findsNothing);
        expect(find.byType(IncomeHeatmap), findsNothing);
        await state.setMasked(false);
        await tester.pumpAndSettle();
        Future<void> tap(String label) async {
          await tester.tap(find.text(label).first);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }

        await tap('Calendário');
        await tap('Jan');
        await tap('2•');
        expect(find.text('2024-01-02'), findsOneWidget);
        expect(find.text('2024-02-02'), findsNothing);
        await tap('Histórico');
        expect(find.text('2024-02-02'), findsOneWidget);
        await tap('Eficiência');
        await tap('Projeções');
        expect(find.textContaining('Estimado · N/D'), findsOneWidget);
        await tap('Matrizes');
        expect(find.textContaining('Escala global'), findsOneWidget);
        final colors = tester
            .widgetList<TextButton>(find.byType(TextButton))
            .take(5)
            .map((b) => b.style!.backgroundColor!.resolve({})!.toARGB32());
        expect(
          colors,
          theme == CntTheme.dark
              ? [0xff30263f, 0xff413063, 0xff6243a0, 0xff8155d0, 0xffb294ff]
              : [0xffeee7fc, 0xffded0ff, 0xffbca3f6, 0xff9166df, 0xff6335c9],
        );
        for (var i = 1; i <= 5; i++) {
          expect(find.text(' ≤${20 * i}%'), findsOneWidget);
        }
        await tap('Por linha');
        expect(find.textContaining('não comparáveis'), findsOneWidget);
        await tap('Por classe');
        await tap('Por classe');
        final button = find.byType(TextButton).first;
        Focus.of(
          tester.element(
            find.descendant(of: button, matching: find.byType(Text)).first,
          ),
        ).requestFocus();
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(find.textContaining('2024-01-02 · DIV'), findsOneWidget);
        await state.setMasked(true);
        await tester.pump();
        expect(find.byType(IncomeHeatmap), findsNothing);
        expect(find.textContaining('TEST11'), findsNothing);
        expect(
          find.bySemanticsLabel(RegExp('TEST11|2024-01-02')),
          findsNothing,
        );
      });
    }
  }
}
