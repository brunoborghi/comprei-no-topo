import 'dart:convert';
import 'dart:io';

import 'package:comprei_no_topo/feed.dart';
import 'package:comprei_no_topo/models.dart';
import 'package:comprei_no_topo/notice_router.dart';
import 'package:comprei_no_topo/pages/eventos.dart';
import 'package:comprei_no_topo/pages/events/focus.dart';
import 'package:comprei_no_topo/state.dart';
import 'package:comprei_no_topo/theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
// In-memory backend supplied by the existing shared_preferences plugin.
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  final clock = DateTime.utc(2026, 12, 13, 15);
  final body = jsonEncode({
    'value': [
      {
        'Data': '2026-12-11',
        'Indicador': 'IPCA',
        'DataReferencia': '2027',
        'Mediana': 4.25,
        'numeroRespondentes': 123,
        'baseCalculo': 0,
      },
    ],
  });
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  tearDown(() => NoticeRouter.events.value = null);

  test('Rejeita referência futura, duplicidade e mediana ausente', () {
    expect(
      () => Expectations.parse(body, DateTime.utc(2026, 12, 10)),
      throwsFormatException,
    );
    final rows = jsonDecode(body)['value'];
    expect(
      () => Expectations.parse(
        jsonEncode({
          'value': [...rows, ...rows],
        }),
        clock,
      ),
      throwsFormatException,
    );
    expect(
      () => Expectations.parse(body.replaceFirst('4.25', 'null'), clock),
      throwsA(anything),
    );
    expect(
      Expectations.parse(body, clock).stale(clock.add(const Duration(days: 1))),
      isTrue,
    );
  });

  testWidgets(
    'Focus só consulta a série pública sob demanda e preserva o cache offline',
    (tester) async {
      final requests = <Uri>[];
      Future<void> open() async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ListView(
                children: [
                  FocusPanel(
                    now: () => clock,
                    get: (uri) async {
                      requests.add(uri);
                      return requests.length == 1
                          ? http.Response(body, 200)
                          : http.Response('', 503);
                    },
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await open();
      expect(requests, isEmpty);
      expect(find.textContaining('Indisponível'), findsOneWidget);
      for (final status in ['Cache válido', 'Cache desatualizado']) {
        await tester.tap(find.text('Atualizar Focus'));
        await tester.pumpAndSettle();
        expect(find.textContaining(status), findsOneWidget);
        expect(find.textContaining('4,25'), findsOneWidget);
        expect(
          requests.last.toString(),
          r'https://olinda.bcb.gov.br/olinda/servico/Expectativas/versao/v1/odata/ExpectativasMercadoAnuais?$orderby=Data%20desc&$top=600&$format=json',
        );
      }
      await tester.pumpWidget(const SizedBox());
      await open();
      expect(find.textContaining('Cache desatualizado'), findsOneWidget);
      expect(requests, hasLength(2));
    },
  );

  for (final width in [390, 800, 1440]) {
    for (final dark in [true, false]) {
      testWidgets('Agenda $width dp, escuro=$dark', (tester) async {
        tester.view.physicalSize = Size(width.toDouble(), 1600);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final state = AppState.preview(
          Snapshot.fromJson(
              jsonDecode(
                File('assets/initial_snapshot.json').readAsStringSync(),
              ),
            )
            ..dividends.removeWhere(
              (d) => d.ticker != 'HGRU11' || d.payDate != '2026-12-15',
            ),
          now: () => clock,
          feedRuntime: FeedRuntime.web,
          demoEvents: eventsFromJson(
            jsonDecode(File('assets/events_demo.json').readAsStringSync()),
          ).take(2).toList(),
        );
        Future<void> settle() async {
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          await tester.pump();
        }

        Future<void> open() async {
          await tester.pumpWidget(
            AppScope(
              state: state,
              child: MaterialApp(
                theme: buildTheme(dark ? CntTheme.dark : CntTheme.light),
                home: const Scaffold(body: EventosPage()),
              ),
            ),
          );
          await settle();
        }

        await open();
        expect(find.textContaining('191,11'), findsNothing);
        expect(
          find.textContaining('Pagamento — Rendimento · •••'),
          findsOneWidget,
        );
        await tester.tap(find.byTooltip('Acompanhar HGRU11').first);
        await settle();
        await tester.tap(find.text('Acompanhando'));
        await settle();
        expect(find.text('PETR4'), findsNothing);
        await tester.tap(find.text('Limpar'));
        await settle();
        await tester.enterText(
          find.byKey(const Key('eventos-search')),
          'PETR4',
        );
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await settle();
        expect(find.text('Filtros (1)'), findsOneWidget);
        await tester.tap(find.text('Limpar'));
        await settle();
        expect(find.text('Filtros (0)'), findsOneWidget);
        await tester.tap(find.text('Lista'));
        await settle();
        await tester.tap(find.byTooltip('Por que aparece?').first);
        await settle();
        expect(
          find.textContaining('Peso atual na carteira: •••'),
          findsOneWidget,
        );
        await tester.tap(find.text('Fechar'));
        await settle();
        await tester.tap(find.byTooltip('Favoritar').first);
        await settle();
        await tester.pumpWidget(const SizedBox());
        await open();
        expect(find.byTooltip('Remover favorito'), findsWidgets);
        await tester.tap(find.text('Focus'));
        await settle();
        expect(find.text('Atualizar Focus'), findsOneWidget);
        NoticeRouter.request('documentos');
        await settle();
        expect(find.textContaining('BCB · Boletim'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
