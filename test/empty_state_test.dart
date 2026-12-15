import 'dart:convert';
import 'dart:io';

import 'package:comprei_no_topo/bench.dart';
import 'package:comprei_no_topo/empty_copy.dart';
import 'package:comprei_no_topo/models.dart';
import 'package:comprei_no_topo/notices.dart';
import 'package:comprei_no_topo/pages/carteira.dart';
import 'package:comprei_no_topo/pages/config_live.dart';
import 'package:comprei_no_topo/pages/lancamentos.dart';
import 'package:comprei_no_topo/pages/proventos.dart';
import 'package:comprei_no_topo/pages/rentab.dart';
import 'package:comprei_no_topo/state.dart';
import 'package:comprei_no_topo/theme.dart';
import 'package:comprei_no_topo/worker_config.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final demo = Snapshot.fromJson(
    jsonDecode(File('assets/initial_snapshot.json').readAsStringSync())
        as Map<String, dynamic>,
  );

  Future<void> pump(WidgetTester tester, Snapshot snap, Widget home) async {
    tester.view.physicalSize = const Size(1200, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final state = AppState.preview(snap);
    await tester.pumpWidget(
      AppScope(
        state: state,
        child: MaterialApp(
          theme: buildTheme(CntTheme.dark),
          home: Scaffold(body: home),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('busca da Carteira sem resultado usa a segunda linha de humor', (
    tester,
  ) async {
    await pump(tester, demo, const CarteiraPage());
    await tester.enterText(find.byType(TextField).first, 'ZZZZ9');
    await tester.pump();
    expect(find.text(emptyCarteiraBusca.title), findsOneWidget);
    expect(find.text(emptyCarteiraBusca.subtitle), findsOneWidget);
  });

  testWidgets('lançamentos e proventos separam filtro de lista vazia', (
    tester,
  ) async {
    final empty = Snapshot.fromJson({
      'positions': [
        {
          'ticker': 'PETR4',
          'assetClass': 'acoes_br',
          'quantity': 1,
          'currentPrice': 10,
          'averagePrice': 10,
        },
      ],
      'transactions': <Map<String, dynamic>>[],
      'dividends': <Map<String, dynamic>>[],
      'source': {'kind': 'local'},
    });
    await pump(tester, empty, const LancamentosPage());
    expect(find.text(emptyLancamentosVazio.title), findsOneWidget);
    expect(find.text(emptyLancamentosVazio.subtitle), findsOneWidget);
    expect(find.text(emptyLancamentosFiltro.title), findsNothing);

    await tester.enterText(find.byType(TextField).first, 'ZZZZ9');
    await tester.pump();
    expect(find.text(emptyLancamentosFiltro.title), findsOneWidget);
    expect(find.text(emptyLancamentosFiltro.subtitle), findsOneWidget);
    expect(find.text(emptyLancamentosVazio.subtitle), findsNothing);

    await pump(tester, empty, const ProventosPage());
    expect(find.text(emptyProventosVazio.title), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'ZZZZ9');
    await tester.pump();
    expect(find.text(emptyProventosFiltro.title), findsOneWidget);
    expect(find.text(emptyProventosFiltro.subtitle), findsOneWidget);
  });

  testWidgets('permissão negada devolve o mestre para desligado', (
    tester,
  ) async {
    NoticeHooks.android = true;
    NoticeHooks.request = () async => false;
    addTearDown(() => NoticeHooks.android = false);
    await pump(tester, demo, const NoticesCard(android: true));
    expect(find.byKey(const Key('notices-web')), findsNothing);
    await tester.tap(find.byKey(const Key('notices-master')));
    await tester.pumpAndSettle();
    expect(find.text(noticeExplainText), findsOneWidget);
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    final master = tester.widget<SwitchListTile>(
      find.byKey(const Key('notices-master')),
    );
    expect(master.value, isFalse);
    expect(
      find.textContaining('Permissão de notificação negada'),
      findsOneWidget,
    );
  });

  testWidgets('na Web a seção de avisos não pede permissão', (tester) async {
    var asked = false;
    NoticeHooks.request = () async {
      asked = true;
      return true;
    };
    await pump(tester, demo, const NoticesCard(android: false));
    expect(find.byKey(const Key('notices-web')), findsOneWidget);
    expect(find.byKey(const Key('notices-master')), findsNothing);
    expect(asked, isFalse);
    expect(find.text(yahooCorsMessage), findsNothing);
  });

  testWidgets('série desligada oferece mostrar todas', (tester) async {
    tester.view.physicalSize = const Size(1200, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final state = AppState.preview(demo);
    state.bench = await Bench.load();
    await tester.pumpWidget(
      AppScope(
        state: state,
        child: MaterialApp(
          theme: buildTheme(CntTheme.dark),
          home: const Scaffold(body: RentabCard()),
        ),
      ),
    );
    await tester.pump();
    for (final name in ['Carteira', 'CDI', 'IPCA', 'IBOV', 'IFIX', 'IVVB11']) {
      final chip = find.text(name);
      if (chip.evaluate().isEmpty) continue;
      await tester.tap(chip);
      await tester.pump();
    }
    expect(find.text(emptySerieGrafico.title), findsOneWidget);
    expect(find.text(emptySerieGrafico.subtitle), findsOneWidget);
    await tester.tap(find.text(emptySerieGrafico.action!));
    await tester.pump();
    expect(find.text(emptySerieGrafico.title), findsNothing);
  });
}
