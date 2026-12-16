import 'dart:convert';
import 'dart:io';

import 'package:comprei_no_topo/design_system/cnt_app_shell.dart';
import 'package:comprei_no_topo/feed.dart';
import 'package:comprei_no_topo/links.dart';
import 'package:comprei_no_topo/models.dart';
import 'package:comprei_no_topo/pages/eventos.dart';
import 'package:comprei_no_topo/pages/rentab.dart';
import 'package:comprei_no_topo/pages/resumo.dart';
import 'package:comprei_no_topo/state.dart';
import 'package:comprei_no_topo/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final clock = DateTime.utc(2026, 12, 13, 15);
  final demoJson = jsonDecode(
    File('assets/initial_snapshot.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final demoEvents = eventsFromJson(
    jsonDecode(File('assets/events_demo.json').readAsStringSync()),
  );
  final demoNews = newsFromJson(
    jsonDecode(File('assets/news_demo.json').readAsStringSync()),
  );

  Snapshot demo({String? kind}) {
    final json = jsonDecode(jsonEncode(demoJson)) as Map<String, dynamic>;
    if (kind != null) (json['source'] as Map)['kind'] = kind;
    return Snapshot.fromJson(json);
  }

  Future<AppState> pumpPage(
    WidgetTester tester, {
    required Snapshot snap,
    required Widget home,
    ThemeMode mode = ThemeMode.dark,
    Size size = const Size(1100, 1600),
    List<CorporateEvent>? events,
    List<PortfolioNewsItem>? news,
    FeedGet? http,
    void Function(Uri uri)? onOpen,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final state = AppState.preview(
      snap,
      mode: mode,
      now: () => clock,
      feedRuntime: FeedRuntime.web,
      feedHttp: http,
      demoEvents: events ?? demoEvents,
      demoNews: news ?? demoNews,
    );
    if (home is ResumoPage) await state.setMasked(false);
    await tester.pumpWidget(
      AppScope(
        state: state,
        child: ExternalLinks(
          open: (uri) async => onOpen?.call(uri),
          child: MaterialApp(
            key: ValueKey(mode),
            theme: buildTheme(
              mode == ThemeMode.light ? CntTheme.light : CntTheme.dark,
            ),
            home: Scaffold(body: home),
          ),
        ),
      ),
    );
    await tester.pump();
    return state;
  }

  testWidgets(
    'card fica depois dos KPIs, mostra três linhas e a demonstração',
    (tester) async {
      for (final size in const [Size(420, 3600), Size(1100, 2800)]) {
        await pumpPage(
          tester,
          snap: demo(),
          home: const ResumoPage(),
          size: size,
        );
        expect(find.text('Próximos eventos'), findsOneWidget);
        expect(find.text('Demonstração'), findsOneWidget);
        expect(find.byKey(const Key('ver-agenda')), findsOneWidget);
        expect(
          find.byKey(const ValueKey('proximos-eventos-row-0')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('proximos-eventos-row-1')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('proximos-eventos-row-2')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('proximos-eventos-row-3')),
          findsNothing,
        );
        final kpi = tester.getTopLeft(find.text('Patrimônio Total')).dy;
        final card = tester.getTopLeft(find.text('Próximos eventos')).dy;
        final rentab = tester.getTopLeft(find.byType(RentabCard)).dy;
        expect(kpi, lessThan(card));
        expect(card, lessThan(rentab));
      }
    },
  );

  testWidgets(
    'sem evento futuro o atalho continua, e ticker inativo não entra',
    (tester) async {
      final local = Snapshot.fromJson({
        'positions': [
          {
            'ticker': 'PETR4',
            'assetClass': 'acoes_br',
            'quantity': 1,
            'currentPrice': 10,
          },
        ],
        'dividends': [
          {
            'ticker': 'PETR4',
            'assetClass': 'acoes_br',
            'exDate': '2020-01-02',
            'payDate': '2020-01-10',
            'type': 'dividendo',
            'typeLabel': 'Dividendo',
            'status': 'Pago',
            'quantity': 1,
            'unitAmount': 1,
            'grossAmount': 1,
            'netAmount': 1,
            'currency': 'BRL',
          },
        ],
        'source': {'kind': 'local'},
      });
      final state = await pumpPage(
        tester,
        snap: local,
        home: const ResumoPage(),
        events: const [],
        news: const [],
        size: const Size(800, 1400),
      );
      state.feed.cachedEvents = [
        const CorporateEvent(
          ticker: 'ZZZZ',
          eventType: 'fato_relevante',
          title: 'Evento de quem saiu',
          occursOn: '2031-01-01',
          source: 'cvm-ipe',
        ),
      ];
      await tester.pump();
      expect(find.text('Nenhum evento futuro na carteira.'), findsOneWidget);
      expect(
        find.text(
          'A agenda está mais quieta que o grupo. Ver agenda continua aí.',
        ),
        findsOneWidget,
      );
      expect(find.text('ZZZZ'), findsNothing);
      expect(find.byKey(const Key('ver-agenda')), findsOneWidget);
      expect(find.text('Demonstração'), findsNothing);
    },
  );

  testWidgets(
    'agenda, documentos, notícias, filtro vazio e classe sem protocolo',
    (tester) async {
      final opened = <Uri>[];
      await pumpPage(
        tester,
        snap: demo(),
        home: const EventosPage(),
        size: const Size(900, 1400),
        onOpen: opened.add,
        news: [
          ...demoNews,
          const PortfolioNewsItem(
            ticker: 'PETR4',
            title: 'PETR4 com leitura fictícia',
            summary: 'PETR4',
            source: 'Demonstração',
            publishedAt: '2026-12-13T12:00:00-03:00',
            url: 'https://news.google.com/rss/articles/sentimento',
            category: 'mercado',
            sentiment: 'positivo',
          ),
        ],
      );
      expect(find.text('Agenda'), findsOneWidget);
      expect(find.text('Documentos'), findsOneWidget);
      expect(find.text('Notícias'), findsOneWidget);
      expect(find.textContaining('Demonstração fictícia'), findsOneWidget);

      final date = tester.widget<Text>(
        find
            .byWidgetPredicate(
              (widget) =>
                  widget.key is ValueKey<String> &&
                  '${widget.key}'.contains('event-date-'),
            )
            .first,
      );
      expect(date.data, '15/12/2026');
      expect(
        date.style!.fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );

      await tester.enterText(find.byKey(const Key('eventos-search')), 'ZZZZ9');
      await tester.pump();
      expect(find.text('Nenhum evento com esse filtro.'), findsOneWidget);
      expect(
        find.text(
          'O recorte ficou exigente. As datas dos proventos locais continuam na agenda quando o filtro deixa.',
        ),
        findsOneWidget,
      );
      await tester.enterText(find.byKey(const Key('eventos-search')), 'PETR4');
      await tester.pump();
      expect(find.text('VALE3'), findsNothing);
      expect(find.text('PETR4'), findsWidgets);

      await tester.enterText(find.byKey(const Key('eventos-search')), '');
      await tester.pump();
      await tester.tap(find.byKey(const Key('eventos-class-renda_fixa')));
      await tester.pump();
      expect(find.byKey(const Key('eventos-class-note')), findsOneWidget);
      expect(
        find.text('O topo não insiste. Essa classe fica de fora da CVM.'),
        findsOneWidget,
      );
      expect(find.text('Ver outras classes'), findsOneWidget);
      expect(find.textContaining('CORS'), findsNothing);
      expect(find.textContaining('erro de rede'), findsNothing);
      await tester.tap(find.text('Ver outras classes'));
      await tester.pump();
      expect(find.byKey(const Key('eventos-class-note')), findsNothing);

      await tester.tap(find.byKey(const Key('eventos-class-todas')));
      await tester.pump();
      await tester.tap(find.text('Documentos'));
      await tester.pump();
      expect(
        find.text(
          'Fato relevante fictício da plataforma Petrobras (demonstração)',
        ),
        findsOneWidget,
      );
      await tester.tap(
        find.text(
          'Fato relevante fictício da plataforma Petrobras (demonstração)',
        ),
      );
      await tester.pump();
      expect(opened, hasLength(1));
      expect(opened.single.host, 'www.rad.cvm.gov.br');

      await tester.tap(find.text('Agenda'));
      await tester.pump();
      await tester.tap(find.byKey(const Key('eventos-type-data_com')));
      await tester.pump();
      await tester.tap(find.textContaining('Data com —').first);
      await tester.pump();
      expect(opened, hasLength(1));

      await tester.tap(find.text('Notícias'));
      await tester.pump();
      expect(find.text('positivo'), findsOneWidget);
      expect(
        find.text('PETR4 anuncia plataforma fictícia em demonstração'),
        findsOneWidget,
      );
    },
  );

  testWidgets('tema claro e escuro usam o texto do CntTheme', (tester) async {
    for (final mode in [ThemeMode.dark, ThemeMode.light]) {
      await pumpPage(
        tester,
        snap: demo(),
        home: const EventosPage(),
        mode: mode,
        size: const Size(800, 900),
      );
      final theme = mode == ThemeMode.dark ? CntTheme.dark : CntTheme.light;
      final title = tester.widget<Text>(find.text('Eventos'));
      expect(title.style!.color, theme.textPrimary);
      expect(find.text('CNT'), findsNothing);
    }
  });

  testWidgets('celular tem cinco destinos e o desktop mostra Eventos', (
    tester,
  ) async {
    Future<void> shell(Size size, {Uri? uri}) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final state = AppState.preview(
        demo(),
        now: () => clock,
        demoEvents: demoEvents,
        demoNews: demoNews,
      );
      await state.setMasked(false);
      await tester.pumpWidget(
        AppScope(
          state: state,
          child: MaterialApp(
            key: UniqueKey(),
            theme: buildTheme(CntTheme.dark),
            home: CntAppShell(initialUri: uri),
          ),
        ),
      );
      await tester.pump();
    }

    await shell(const Size(420, 1400));
    final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(bar.destinations, hasLength(5));
    expect(bar.selectedIndex, inInclusiveRange(0, 4));
    expect(
      find.descendant(
        of: find.byKey(const Key('cnt-bottom-nav')),
        matching: find.text('Eventos'),
      ),
      findsNothing,
    );
    expect(find.text('Início'), findsWidgets);
    expect(find.text('Carteira'), findsWidgets);
    expect(find.text('Proventos'), findsWidgets);
    expect(find.text('Análises'), findsWidgets);
    expect(find.text('Mais'), findsWidgets);

    await tester.scrollUntilVisible(find.byKey(const Key('ver-agenda')), 300);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ver-agenda')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('eventos-page')), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('cnt-bottom-nav')), findsOneWidget);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).destinations,
      hasLength(5),
    );
    expect(find.byKey(const Key('proximos-eventos')), findsOneWidget);

    await shell(const Size(1100, 900));
    expect(tester.getSize(find.byKey(const Key('cnt-sidebar'))).width, 240);
    final sidebar = find.byKey(const Key('cnt-sidebar'));
    final proventos = tester
        .getTopLeft(
          find.descendant(of: sidebar, matching: find.text('Proventos')),
        )
        .dy;
    final eventos = tester
        .getTopLeft(
          find.descendant(of: sidebar, matching: find.text('Eventos')),
        )
        .dy;
    final lancamentos = tester
        .getTopLeft(
          find.descendant(of: sidebar, matching: find.text('Lançamentos')),
        )
        .dy;
    expect(proventos, lessThan(eventos));
    expect(eventos, lessThan(lancamentos));
    await tester.tap(find.byKey(const Key('cnt-nav-eventos')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('cnt-nav-eventos-active')), findsOneWidget);
    expect(find.byKey(const Key('eventos-page')), findsOneWidget);
    expect(find.text('Agenda'), findsWidgets);
    expect(find.text('Documentos'), findsWidgets);
    expect(find.text('Notícias'), findsWidgets);

    await shell(
      const Size(1100, 900),
      uri: Uri.parse('http://localhost/?tab=2'),
    );
    expect(find.textContaining('Histórico mensal'), findsOneWidget);
    expect(find.text('Agenda'), findsNothing);

    await shell(
      const Size(1100, 900),
      uri: Uri.parse('http://localhost/?view=eventos'),
    );
    await tester.pump();
    expect(find.text('Agenda'), findsOneWidget);

    await shell(
      const Size(420, 1400),
      uri: Uri.parse('http://localhost/?tab=2&view=eventos'),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Agenda'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('Histórico mensal'), findsOneWidget);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      3,
    );
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).destinations,
      hasLength(5),
    );
  });

  testWidgets('abrir a tela não dispara rede', (tester) async {
    var calls = 0;
    await pumpPage(
      tester,
      snap: demo(),
      home: const EventosPage(),
      http: (_, _) async {
        calls++;
        return const FeedResponse(200, []);
      },
    );
    expect(calls, 0);
  });
}
