import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:comprei_no_topo/cvm_ipe.dart';
import 'package:comprei_no_topo/events_projection.dart';
import 'package:comprei_no_topo/feed.dart';
import 'package:comprei_no_topo/issuer_map.dart';
import 'package:comprei_no_topo/models.dart';
import 'package:comprei_no_topo/news_rss.dart';
import 'package:comprei_no_topo/state.dart';
import 'package:comprei_no_topo/text_fold.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final clock = DateTime.utc(2026, 12, 13, 15);

  group('modelos e calendário', () {
    test('parse tolera URL ausente e tipo desconhecido', () {
      final events = eventsFromJson([
        {
          'ticker': 'PETR4',
          'assetClass': 'acoes_br',
          'eventType': 'pagamento',
          'title': 'Pagamento — JCP',
          'occursOn': '2026-03-15',
          'source': 'snapshot',
        },
        {
          'ticker': 'VALE3',
          'eventType': 'inesperado',
          'title': 'Fora da lista',
          'occursOn': '2026-04-01',
          'source': 'demo',
        },
      ]);
      expect(events.first.documentUrl, isEmpty);
      expect(events.first.eventType, 'pagamento');
      expect(events.last.eventType, 'outro');
      expect(events.last.impactTag, 'medio');
    });

    test('impacto vem do tipo e a data 2026-03-15 não vira 14/03', () {
      final parsed = CorporateEvent.fromJson({
        'ticker': 'PETR4',
        'eventType': 'fato_relevante',
        'title': 'Fato',
        'occursOn': '2026-03-15',
        'source': 'cvm-ipe',
        'impactTag': 'info',
      });
      expect(parsed.impactTag, 'alto');
      expect(parsed.toJson().containsKey('impactTag'), isFalse);
      expect(formatCalendarDate('2026-03-15'), '15/03/2026');
      expect(parsed.isUpcoming(DateTime.utc(2026, 3, 15, 15)), isTrue);
      expect(parsed.impactTag == 'info', isFalse);

      final dataCom = CorporateEvent(
        ticker: 'ITSA4',
        eventType: 'data_com',
        title: 'Data com — JCP',
        occursOn: '2026-03-15',
        source: 'snapshot',
      );
      expect(dataCom.isUpcoming(DateTime.utc(2026, 3, 15, 15)), isTrue);
      expect(dataCom.impactTag, 'info');
      // 16/03 02:00 UTC ainda é 15/03 em São Paulo.
      expect(dataCom.isUpcoming(DateTime.utc(2026, 3, 16, 2)), isTrue);
      expect(dataCom.isUpcoming(DateTime.utc(2026, 3, 16, 4)), isFalse);
    });

    test('fixtures da demo são fictícios e o mapa não tem quantidade', () {
      final events = eventsFromJson(
        jsonDecode(File('assets/events_demo.json').readAsStringSync()),
      );
      final news = newsFromJson(
        jsonDecode(File('assets/news_demo.json').readAsStringSync()),
      );
      final snap = Snapshot.fromJson(
        jsonDecode(File('assets/initial_snapshot.json').readAsStringSync())
            as Map<String, dynamic>,
      );
      final tickers = snap.positions.map((position) => position.ticker).toSet();
      expect(events, isNotEmpty);
      expect(news, isNotEmpty);
      for (final event in events) {
        expect(tickers, contains(event.ticker));
        expect(event.source, 'demo');
        expect(
          event.title.toLowerCase(),
          anyOf(contains('fict'), contains('demonstra')),
        );
        expect(
          CorporateEvent.fromJson({...event.toJson(), 'impactTag': 'info'})
              .impactTag,
          event.impactTag,
        );
      }
      final fato = events.firstWhere(
        (event) => event.eventType == 'fato_relevante',
      );
      expect(fato.impactTag, 'alto');
      for (final item in news) {
        expect(tickers, contains(item.ticker));
        expect(item.sentiment, isEmpty);
        expect(item.title, contains(item.ticker));
        expect(item.ticker, isNot('BTC'));
      }

      final map = jsonDecode(
        File('assets/issuer_map.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final issuers = issuersFromJson(map);
      final equity = snap.positions
          .where((position) => position.assetClass == 'acoes_br')
          .map((position) => position.ticker)
          .toSet();
      expect(
        issuers.map((issuer) => issuer.ticker).toSet(),
        containsAll(equity),
      );
      expect(jsonEncode(map), isNot(contains('quantity')));
      expect(jsonEncode(map), isNot(contains('currentPrice')));
      for (final issuer in issuers) {
        expect(issuer.cnpj.length, 14);
        expect(issuer.cvmCode, isNotEmpty);
        expect(issuer.shortName, isNotEmpty);
      }
      final klabin = issuers.where((issuer) => issuer.root == 'KLBN').toList();
      expect(klabin.map((issuer) => issuer.cnpj).toSet(), hasLength(1));
    });

    test(
      'provento a receber gera duas linhas e o snapshot não ganha o feed',
      () {
        final dividend = Dividend(
          ticker: 'HGRU11',
          assetClass: 'fiis',
          exDate: '2027-01-05',
          payDate: '2027-01-12',
          type: 'rendimento',
          typeLabel: 'Rendimento',
          status: 'A receber',
          quantity: 10,
          unitAmount: 1,
          grossAmount: 10,
          netAmount: 10,
          currency: 'BRL',
        );
        final events = projectDividends([dividend, dividend]);
        expect(events, hasLength(2));
        expect(
          events.map((event) => event.eventType),
          containsAll(['data_com', 'pagamento']),
        );
        expect(
          events.every((event) => event.title.contains('Rendimento')),
          isTrue,
        );
        expect(events.every((event) => event.source == 'snapshot'), isTrue);
        expect(events.every((event) => event.isUpcoming(clock)), isTrue);

        final paid = Dividend(
          ticker: 'PETR4',
          assetClass: 'acoes_br',
          exDate: '2026-01-02',
          payDate: '2026-01-09',
          type: 'dividendo',
          typeLabel: 'Dividendo',
          status: 'Pago',
          quantity: 1,
          unitAmount: 1,
          grossAmount: 1,
          netAmount: 1,
          currency: 'BRL',
        );
        final upcoming = groupAgenda(
          projectDividends([paid]),
          clock,
          recorte: AgendaRecorte.proximos,
        );
        expect(upcoming.upcoming, isEmpty);
        expect(
          groupAgenda(
            projectDividends([paid]),
            clock,
            recorte: AgendaRecorte.todos,
          ).recent,
          isNotEmpty,
        );

        final raw = jsonDecode(
          File('assets/initial_snapshot.json').readAsStringSync(),
        ) as Map<String, dynamic>;
        final snap = Snapshot.fromJson(raw);
        final json = snap.toJson();
        expect(json.containsKey('events'), isFalse);
        expect(json.containsKey('news'), isFalse);
        final again = Snapshot.fromJson(json);
        expect(again.positions.length, snap.positions.length);
        expect(again.transactions.length, snap.transactions.length);
        expect(again.dividends.length, snap.dividends.length);
      },
    );
  });

  group('IPE', () {
    const header =
        'CNPJ_Companhia;Nome_Companhia;Codigo_CVM;Data_Referencia;Categoria;Tipo;Especie;Assunto;Data_Entrega;Tipo_Apresentacao;Protocolo_Entrega;Versao;Link_Download';
    final petro = Issuer(
      ticker: 'PETR4',
      root: 'PETR',
      cnpj: '33000167000101',
      cvmCode: '9512',
      shortName: 'Petrobras',
    );
    final klabin4 = Issuer(
      ticker: 'KLBN4',
      root: 'KLBN',
      cnpj: '89637490000145',
      cvmCode: '12653',
      shortName: 'Klabin',
    );
    final klabin11 = Issuer(
      ticker: 'KLBN11',
      root: 'KLBN',
      cnpj: '89637490000145',
      cvmCode: '12653',
      shortName: 'Klabin',
    );

    String csv(List<String> rows) => [header, ...rows].join('\n');

    test('fato relevante entra, art. 11 não, e coluna ausente falha', () {
      final parsed = parseIpeCsv(
        csv([
          '33.000.167/0001-01;PETROBRAS;9512;2026-03-20;Fato Relevante;Fato Relevante;;Plataforma fictícia;2026-03-18;AP;1;1;https://www.rad.cvm.gov.br/ENET/frmDownloadDocumento.aspx?teste=1',
          '33.000.167/0001-01;PETROBRAS;9512;2026-01-01;Valores Mobiliários negociados e detidos (art. 11);Posição;;Posição;2026-01-02;AP;2;1;https://www.rad.cvm.gov.br/ENET/x',
        ]),
        issuers: [petro],
        assetClassByTicker: {'PETR4': 'acoes_br'},
        batch: 'cvm-2026',
      );
      expect(parsed, hasLength(1));
      expect(parsed.single.eventType, 'fato_relevante');
      expect(parsed.single.impactTag, 'alto');
      expect(parsed.single.source, 'cvm-ipe');
      expect(parsed.single.occursOn, '2026-03-18');
      expect(parsed.single.documentUrl, contains('rad.cvm.gov.br'));

      expect(
        () => parseIpeCsv(
          'CNPJ_Companhia;Nome_Companhia;Codigo_CVM;Data_Referencia;Tipo;Especie;Assunto;Data_Entrega;Link_Download\n1;A;2;2026-01-01;T;;A;2026-01-02;https://x',
          issuers: [petro],
          assetClassByTicker: {'PETR4': 'acoes_br'},
        ),
        throwsFormatException,
      );
    });

    test('edital usa Data_Referencia e ata usa Data_Entrega', () {
      final parsed = parseIpeCsv(
        csv([
          '33000167000101;PETROBRAS;9512;2027-05-20;Assembleia;AGE;Edital de convocação;Convocação;2026-04-01;AP;1;1;https://www.rad.cvm.gov.br/ENET/edital',
          '33000167000101;PETROBRAS;9512;2027-05-20;Assembleia;AGE;Ata;Ata da reunião;2026-05-21;AP;2;1;https://www.rad.cvm.gov.br/ENET/ata',
        ]),
        issuers: [petro],
        assetClassByTicker: {'PETR4': 'acoes_br'},
      );
      final edital = parsed.singleWhere(
        (event) => event.documentUrl.endsWith('edital'),
      );
      final ata = parsed.singleWhere(
        (event) => event.documentUrl.endsWith('ata'),
      );
      expect(edital.occursOn, '2027-05-20');
      expect(edital.isUpcoming(clock), isTrue);
      expect(ata.occursOn, '2026-05-21');
      expect(ata.isUpcoming(clock), isFalse);
    });

    test('o mesmo fato da Klabin entra em KLBN4 e KLBN11', () {
      final parsed = parseIpeCsv(
        csv([
          '89637490000145;KLABIN;12653;2026-02-01;Comunicado ao Mercado;Comunicado;;Desdobramento fictício;2026-02-02;AP;1;1;https://www.rad.cvm.gov.br/ENET/klbn',
        ]),
        issuers: [klabin4, klabin11],
        assetClassByTicker: {'KLBN4': 'acoes_br', 'KLBN11': 'acoes_br'},
      );
      expect(
        parsed.map((event) => event.ticker),
        containsAll(['KLBN4', 'KLBN11']),
      );
      expect(
        parsed.every((event) => event.eventType == 'desdobramento'),
        isTrue,
      );
      expect(
        eventMatchesQuery(
          parsed.firstWhere((event) => event.ticker == 'KLBN11'),
          'KLBN4',
          [klabin4, klabin11],
        ),
        isTrue,
      );
    });

    test('ZIP e isolate leem o CSV em Latin-1', () async {
      final text = csv([
        '33000167000101;PETROBRAS;9512;2026-03-20;Fato Relevante;Fato Relevante;;Ação fictícia;2026-03-18;AP;1;1;https://www.rad.cvm.gov.br/ENET/z',
      ]);
      final bytes = _zip(latin1.encode(text));
      final direct = parseIpeZip(
        bytes,
        issuers: [petro],
        assetClassByTicker: {'PETR4': 'acoes_br'},
        batch: 'cvm-2026',
      );
      expect(direct.single.title, contains('fict'));
      final isolated = await compute(parseIpeZipEntry, {
        'bytes': bytes,
        'issuers': [petro.toJson()],
        'classes': {'PETR4': 'acoes_br'},
        'year': 2026,
      });
      expect(isolated, hasLength(1));
      expect(isolated.single['source'], 'cvm-ipe');
    });

    test('a URL do IPE não aponta para eventuais de fundos', () {
      expect(ipeZipUri(2026).toString(), isNot(contains('eventual_fi')));
      expect(ipeZipUri(2026).toString(), isNot(contains('inf_mensal')));
      expect(ipeZipUri(2026).host, 'dados.cvm.gov.br');
    });
  });

  group('RSS', () {
    test(
      'descarta manchete sem o ticker, categoriza e deixa sentimento vazio',
      () {
        expect(foldAscii('Itaúsa'), 'itausa');
        expect(foldAscii('Convocação'), 'convocacao');
        const xml = '''
<?xml version="1.0"?>
<rss><channel>
  <item>
    <title>PETR4 sobe no pregão fictício - InfoMoney</title>
    <link>https://news.google.com/rss/articles/abc</link>
    <pubDate>Fri, 12 Dec 2026 15:00:00 GMT</pubDate>
    <description>&lt;p&gt;Resumo sobre PETR4 &amp; sócios&lt;/p&gt;</description>
    <source url="https://www.infomoney.com.br">InfoMoney</source>
  </item>
  <item>
    <title>Mercado fecha em alta - Valor</title>
    <link>https://news.google.com/rss/articles/noise</link>
    <description>Sem o papel citado</description>
  </item>
  <item>
    <title>VALE3 publica balanço do trimestre - Valor</title>
    <link>https://news.google.com/rss/articles/vale</link>
    <pubDate>Fri, 12 Dec 2026 12:00:00 GMT</pubDate>
    <description>Resultado</description>
  </item>
</channel></rss>
''';
        final kept = filterRssEntries(
          entries: parseRss(xml),
          ticker: 'PETR4',
          shortName: 'Petrobras',
        );
        expect(kept, hasLength(1));
        expect(kept.single.sentiment, isEmpty);
        expect(kept.single.source, 'InfoMoney');
        expect(kept.single.summary, contains('PETR4 & sócios'));
        expect(kept.single.category, 'mercado');
        expect(kept.single.publishedAt, contains('-03:00'));
        expect(
          categorizeHeadline('VALE3 publica balanço do trimestre'),
          'resultado',
        );
        expect(
          categorizeHeadline('ITSA4 paga dividendo depois do resultado'),
          'resultado',
        );
        expect(categorizeHeadline('HGRU11 anuncia rendimento'), 'provento');
        expect(categorizeHeadline('Assembleia aprova a fusão'), 'societario');
        expect(
          googleNewsUri(googleNewsQuery('PETR4', 'Petrobras'))
              .queryParameters['hl'],
          'pt-BR',
        );
        expect(googleNewsUri('PETR4').queryParameters['ceid'], 'BR:pt-419');
      },
    );

    test('oito maiores, sem cripto e sem o nono', () {
      final positions = [
        for (var i = 1; i <= 9; i++)
          _position('AAA$i', 'acoes_br', (10 - i) * 100),
        _position('BTC', 'cripto', 999999),
        _position('HGRU11', 'fiis', 50),
        _position('CDB1', 'renda_fixa', 800000),
      ];
      bool active(Position position) =>
          (position.quantity == null || position.quantity! > 0) &&
          position.valueBrl(1) > 0.009;
      final ranked = rankedNewsPositions(
        positions: positions,
        isActive: active,
        valueBrl: (position) => position.valueBrl(1),
      );
      expect(ranked.map((position) => position.ticker), isNot(contains('BTC')));
      expect(
        ranked.map((position) => position.ticker),
        isNot(contains('CDB1')),
      );
      expect(
        newsBatch(ranked, rest: false).map((position) => position.ticker),
        ['AAA1', 'AAA2', 'AAA3', 'AAA4', 'AAA5', 'AAA6', 'AAA7', 'AAA8'],
      );
      expect(
        newsBatch(ranked, rest: true).map((position) => position.ticker),
        isNot(contains('AAA1')),
      );
      expect(
        newsBatch(ranked, rest: true).map((position) => position.ticker),
        contains('AAA9'),
      );
    });

    test('ticker inativo some do feed', () {
      final snap = Snapshot.fromJson({
        'positions': [
          {
            'ticker': 'PETR4',
            'assetClass': 'acoes_br',
            'quantity': 0,
            'currentPrice': 10,
          },
          {
            'ticker': 'VALE3',
            'assetClass': 'acoes_br',
            'quantity': 2,
            'currentPrice': 10,
          },
        ],
        'source': {'kind': 'local'},
      });
      final feed = FeedController(persist: false, now: () => clock);
      feed.bindPreview(snap);
      feed.cachedNews = const [
        PortfolioNewsItem(
          ticker: 'PETR4',
          title: 'PETR4 saiu',
          url: 'https://news.google.com/a',
          publishedAt: '2026-12-12T10:00:00-03:00',
        ),
        PortfolioNewsItem(
          ticker: 'VALE3',
          title: 'VALE3 ficou',
          url: 'https://news.google.com/b',
          publishedAt: '2026-12-11T10:00:00-03:00',
        ),
      ];
      final visible = feed.newsFor({'VALE3'});
      expect(visible.map((item) => item.ticker), ['VALE3']);
    });
  });

  group('atualização', () {
    test('abrir não busca, a Web não chama a rede e o Android mantém o lote anterior', () async {
      final http = _Http();
      final snap = _book([
        _position('PETR4', 'acoes_br', 100),
        _position('HGRU11', 'fiis', 80),
      ]);
      final web = FeedController(
        persist: false,
        runtime: FeedRuntime.web,
        httpGet: http.call,
        now: () => clock,
      );
      web.bindPreview(snap);
      web.cachedEvents = [
        const CorporateEvent(
          ticker: 'PETR4',
          eventType: 'fato_relevante',
          title: 'Demo',
          occursOn: '2027-03-15',
          source: 'demo',
        ),
      ];
      await web.attach(snap);
      expect(http.uris, isEmpty);
      final status = await web.refresh(
        snapshot: snap,
        isActive: _active,
        valueBrl: (position) => position.valueBrl(1),
      );
      expect(http.uris, isEmpty);
      expect(status, webFeedBlockedMessage);
      expect(
        web.agendaFor({'PETR4'}).any((event) => event.title == 'Demo'),
        isTrue,
      );

      http.on = (uri, _) async {
        if (uri.host == 'dados.cvm.gov.br') throw StateError('rede');
        return FeedResponse(200, utf8.encode('<rss></rss>'));
      };
      final previous = CorporateEvent(
        ticker: 'PETR4',
        eventType: 'fato_relevante',
        title: 'Lote anterior',
        occursOn: '2026-02-01',
        source: 'cvm-ipe',
        documentUrl: 'https://www.rad.cvm.gov.br/ENET/antes',
        batch: 'cvm-2026',
      );
      final android = FeedController(
        persist: false,
        runtime: FeedRuntime.android,
        httpGet: http.call,
        now: () => clock,
        useIsolate: false,
      );
      android.bindPreview(
        snap,
        issuers: [
          Issuer(
            ticker: 'PETR4',
            root: 'PETR',
            cnpj: '33000167000101',
            cvmCode: '9512',
            shortName: 'Petrobras',
          ),
        ],
      );
      android.cachedEvents = [previous];
      final failed = await android.refresh(
        snapshot: snap,
        isActive: _active,
        valueBrl: (position) => position.valueBrl(1),
      );
      expect(failed, contains('agenda anterior foi mantida'));
      expect(android.cachedEvents.single.title, 'Lote anterior');
      expect(
        http.uris.where((uri) => uri.toString().contains('eventual_fi')),
        isEmpty,
      );
      expect(http.headers.first['User-Agent'], feedUserAgent);
    });

    test('FII não baixa eventuais e a primeira busca pede só oito tickers', () async {
      final http = _Http();
      final onlyFiis = _book([_position('HGRU11', 'fiis', 100)]);
      final feed = FeedController(
        persist: false,
        runtime: FeedRuntime.android,
        httpGet: http.call,
        now: () => clock,
        useIsolate: false,
      );
      feed.bindPreview(onlyFiis);
      await feed.refresh(
        snapshot: onlyFiis,
        isActive: _active,
        valueBrl: (position) => position.valueBrl(1),
      );
      expect(
        http.uris.any((uri) => uri.toString().contains('eventual_fi')),
        isFalse,
      );
      expect(
        http.uris.any((uri) => uri.toString().contains('inf_mensal')),
        isFalse,
      );
      expect(http.uris.any((uri) => uri.host == 'dados.cvm.gov.br'), isFalse);

      http.uris.clear();
      final many = _book([
        for (var i = 1; i <= 9; i++)
          _position('AAA$i', 'acoes_br', (10 - i) * 100),
        _position('BTC', 'cripto', 999999),
      ]);
      final issuers = [
        for (var i = 1; i <= 9; i++)
          Issuer(
            ticker: 'AAA$i',
            root: 'AAA',
            cnpj: '3300016700010$i'.padLeft(14, '0'),
            cvmCode: '$i',
            shortName: 'Nome$i',
          ),
      ];
      http.on = (uri, _) async {
        if (uri.host == 'dados.cvm.gov.br') {
          return FeedResponse(
            200,
            _zip(
              latin1.encode(
                'CNPJ_Companhia;Nome_Companhia;Codigo_CVM;Data_Referencia;Categoria;Tipo;Especie;Assunto;Data_Entrega;Link_Download\n',
              ),
            ),
          );
        }
        final symbol =
            uri.queryParameters['q'] ?? uri.queryParameters['s'] ?? '';
        return FeedResponse(
          200,
          utf8.encode(
            '<rss><channel><item><title>$symbol segue</title><link>https://news.google.com/rss/articles/$symbol</link><pubDate>Fri, 12 Dec 2026 15:00:00 GMT</pubDate><description>$symbol</description></item></channel></rss>',
          ),
        );
      };
      final news = FeedController(
        persist: false,
        runtime: FeedRuntime.android,
        httpGet: http.call,
        now: () => clock,
        useIsolate: false,
      );
      news.bindPreview(many, issuers: issuers);
      await news.refresh(
        snapshot: many,
        isActive: _active,
        valueBrl: (position) => position.valueBrl(1),
      );
      final asked = http.uris.map((uri) => uri.toString()).join('\n');
      expect(asked, isNot(contains('AAA9')));
      expect(asked, isNot(contains('BTC')));
      expect(asked, contains('AAA1'));
      expect(
        http.uris.where((uri) => uri.host == 'dados.cvm.gov.br'),
        hasLength(1),
      );

      http.uris.clear();
      await news.refresh(
        snapshot: many,
        isActive: _active,
        valueBrl: (position) => position.valueBrl(1),
        rest: true,
      );
      final rest = http.uris
          .map((uri) => uri.queryParameters['q'] ?? '')
          .join(' ');
      expect(rest, contains('AAA9'));
      expect(rest, isNot(contains('AAA1')));
    });

    test(
      'falha de um ticker preserva a notícia anterior e o botão ignora o TTL',
      () async {
        final http = _Http();
        final snap = _book([
          _position('PETR4', 'acoes_br', 200),
          _position('VALE3', 'acoes_br', 100),
        ]);
        final issuers = [
          Issuer(
            ticker: 'PETR4',
            root: 'PETR',
            cnpj: '33000167000101',
            cvmCode: '9512',
            shortName: 'Petrobras',
          ),
          Issuer(
            ticker: 'VALE3',
            root: 'VALE',
            cnpj: '33592510000154',
            cvmCode: '4170',
            shortName: 'Vale',
          ),
        ];
        http.on = (uri, _) async {
          if (uri.host == 'dados.cvm.gov.br') throw StateError('cvm');
          final query =
              uri.queryParameters['q'] ?? uri.queryParameters['s'] ?? '';
          if (query.contains('VALE3')) throw StateError('rss');
          return FeedResponse(
            200,
            utf8.encode(
              '<rss><channel><item><title>PETR4 no Google</title><link>https://news.google.com/rss/articles/petr4</link><pubDate>Fri, 12 Dec 2026 15:00:00 GMT</pubDate><description>PETR4</description><source>InfoMoney</source></item></channel></rss>',
            ),
          );
        };
        final feed = FeedController(
          persist: false,
          runtime: FeedRuntime.android,
          httpGet: http.call,
          now: () => clock,
          useIsolate: false,
        );
        feed.bindPreview(snap, issuers: issuers);
        feed.cachedNews = [
          const PortfolioNewsItem(
            ticker: 'VALE3',
            title: 'VALE3 anterior',
            url: 'https://news.google.com/old',
            publishedAt: '2026-12-01T10:00:00-03:00',
          ),
        ];
        final status = await feed.refresh(
          snapshot: snap,
          isActive: _active,
          valueBrl: (position) => position.valueBrl(1),
        );
        expect(status, contains('1 ticker ficou de fora'));
        expect(
          feed.cachedNews.map((item) => item.ticker),
          containsAll(['PETR4', 'VALE3']),
        );
        expect(
          feed.cachedNews.firstWhere((item) => item.ticker == 'VALE3').title,
          'VALE3 anterior',
        );
        expect(feed.cachedNews.every((item) => item.sentiment.isEmpty), isTrue);
        expect(
          http.uris.where(
            (uri) =>
                uri.host == yahooHeadlineHost &&
                '${uri.queryParameters['s']}'.startsWith('PETR'),
          ),
          isEmpty,
        );

        feed.cvmFetchedAt = clock.subtract(const Duration(hours: 1));
        feed.newsFetchedAt['PETR4'] = clock.subtract(
          const Duration(minutes: 10),
        );
        feed.newsFetchedAt['VALE3'] = clock.subtract(
          const Duration(minutes: 10),
        );
        http.uris.clear();
        await feed.refresh(
          snapshot: snap,
          isActive: _active,
          valueBrl: (position) => position.valueBrl(1),
          manual: false,
        );
        expect(http.uris, isEmpty);
        await feed.refresh(
          snapshot: snap,
          isActive: _active,
          valueBrl: (position) => position.valueBrl(1),
        );
        expect(http.uris, isNotEmpty);
      },
    );

    test('importar apaga o cache e o JSON exportado não traz o feed', () async {
      final store = MemoryFeedStore()..raw = '{"version":1}';
      final demo = Snapshot.fromJson(
        jsonDecode(File('assets/initial_snapshot.json').readAsStringSync())
            as Map<String, dynamic>,
      );
      final localJson =
          jsonDecode(jsonEncode(demo.toJson())) as Map<String, dynamic>;
      (localJson['source'] as Map)['kind'] = 'local';
      final state = AppState.preview(
        demo,
        now: () => clock,
        feedStore: store,
        demoEvents: [
          const CorporateEvent(
            ticker: 'PETR4',
            eventType: 'fato_relevante',
            title: 'CACHE-DEMO',
            occursOn: '2027-03-15',
            source: 'demo',
          ),
        ],
      );
      state.feed.cachedEvents = [
        const CorporateEvent(
          ticker: 'PETR4',
          eventType: 'fato_relevante',
          title: 'CACHE-ONLY',
          occursOn: '2026-02-01',
          source: 'cvm-ipe',
          documentUrl: 'https://www.rad.cvm.gov.br/ENET/x',
        ),
      ];
      expect(state.exportJson(), isNot(contains('CACHE-ONLY')));
      expect(
        (jsonDecode(state.exportJson()) as Map).containsKey('events'),
        isFalse,
      );
      state.importJson(jsonEncode(localJson));
      expect(state.feed.cachedEvents, isEmpty);
      expect(state.feed.demoEvents, isEmpty);
      expect(state.s.source['kind'], 'local');
      await state.feed.settled;
      expect(store.raw, isNull);
      expect(state.s.dividends.length, demo.dividends.length);
    });

    test('cache ilegível é apagado e a carteira continua', () async {
      final store = MemoryFeedStore()..raw = '{nao e json';
      final snap = _book([_position('PETR4', 'acoes_br', 10)]);
      final feed = FeedController(
        persist: false,
        store: store,
        now: () => clock,
      );
      await feed.attach(snap);
      expect(store.raw, isNull);
      expect(feed.agendaFor({'PETR4'}), isA<List<CorporateEvent>>());
    });
  });
}

List<int> _zip(List<int> csv) {
  final archive = Archive();
  archive.addFile(ArchiveFile('ipe_cia_aberta_2026.csv', csv.length, csv));
  return ZipEncoder().encode(archive)!;
}

Position _position(String ticker, String assetClass, double price) => Position(
  ticker: ticker,
  assetClass: assetClass,
  quantity: 1,
  currentPrice: price,
);

Snapshot _book(List<Position> positions) => Snapshot(
  portfolio: PortfolioInfo('Carteira', 1000000, 1000, 1000),
  classTargets: const [],
  positions: positions,
  transactions: const [],
  dividends: const [],
  monthly: const [],
  source: {'kind': 'local'},
);

bool _active(Position position) =>
    (position.quantity == null || position.quantity! > 0) &&
    position.valueBrl(1) > 0.009;

class _Http {
  final uris = <Uri>[];
  final headers = <Map<String, String>>[];
  Future<FeedResponse> Function(Uri uri, Map<String, String> headers)? on;

  Future<FeedResponse> call(Uri uri, Map<String, String> headers) {
    uris.add(uri);
    this.headers.add(headers);
    final handler = on;
    if (handler == null) {
      return Future.value(FeedResponse(200, utf8.encode('<rss></rss>')));
    }
    return handler(uri, headers);
  }
}
