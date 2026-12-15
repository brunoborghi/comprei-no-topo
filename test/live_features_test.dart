import 'dart:convert';
import 'dart:io';

import 'package:comprei_no_topo/events_projection.dart';
import 'package:comprei_no_topo/feed.dart';
import 'package:comprei_no_topo/fii_cvm.dart';
import 'package:comprei_no_topo/issuer_map.dart';
import 'package:comprei_no_topo/models.dart';
import 'package:comprei_no_topo/notice_job.dart';
import 'package:comprei_no_topo/notices.dart';
import 'package:comprei_no_topo/quotes.dart';
import 'package:comprei_no_topo/state.dart';
import 'package:comprei_no_topo/worker_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const hgru = Issuer(
    ticker: 'HGRU11',
    root: 'HGRU',
    cnpj: '00000000000191',
    cvmCode: '1',
    shortName: 'Renda Urbana',
  );
  const petr = Issuer(
    ticker: 'PETR4',
    root: 'PETR',
    cnpj: '33000167000101',
    cvmCode: '9512',
    shortName: 'Petrobras',
  );

  test('workerUrl sobrevive ao round-trip e o token não entra no JSON', () {
    final snap = _book([_position('PETR4', 'acoes_br')]);
    snap.workerUrl = 'https://cnt.workers.dev';
    final again = Snapshot.fromJson(snap.toJson());
    expect(again.workerUrl, 'https://cnt.workers.dev');
    expect(again.positions, hasLength(1));
    final encoded = jsonEncode(snap.toJson());
    expect(encoded, contains('https://cnt.workers.dev'));
    expect(encoded, isNot(contains('segredo-do-aparelho')));
  });

  test('snapshot embarcado não traz workerUrl e URL inválida some', () {
    final raw = File('assets/initial_snapshot.json').readAsStringSync();
    expect(raw.contains('workerUrl'), isFalse);
    final snap = Snapshot.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    expect(snap.workerUrl, isEmpty);
    expect(snap.toJson().containsKey('workerUrl'), isFalse);
    final bad = Snapshot.fromJson({
      'positions': [
        {'ticker': 'PETR4', 'assetClass': 'acoes_br', 'quantity': 1},
      ],
      'workerUrl': 'http://inseguro.example',
    });
    expect(bad.workerUrl, isEmpty);
    expect(acceptedWorkerUrl('https://user:senha@cnt.workers.dev'), isNull);
    expect(acceptedWorkerUrl('https://10.0.0.8'), isNull);
  });

  test('importação sem positions continua literal', () {
    expect(
      () => Snapshot.fromJson({'portfolio': {}}),
      throwsA(
        predicate(
          (Object error) =>
              '$error'.contains('não parece um snapshot do Comprei no Topo'),
        ),
      ),
    );
  });

  test(
    'cotação na Web sem URL não chama e com token pede um símbolo',
    () async {
      final calls = <Uri>[];
      Future<QuoteResponse> transport(
        Uri uri,
        Map<String, String> headers,
      ) async {
        calls.add(uri);
        expect(headers['Authorization'], 'Bearer segredo');
        expect(uri.toString(), isNot(contains('segredo')));
        return QuoteResponse(
          200,
          jsonEncode({
            'chart': {
              'result': [
                {
                  'meta': {'regularMarketPrice': 10, 'previousClose': 9},
                },
              ],
            },
          }),
        );
      }

      final blocked = await refreshQuoteBatch(
        positions: [_position('PETR4', 'acoes_br')],
        isWeb: true,
        workerUrl: '',
        workerToken: '',
        transport: transport,
      );
      expect(calls, isEmpty);
      expect(blocked.message, yahooCorsMessage);

      final missing = await refreshQuoteBatch(
        positions: [_position('PETR4', 'acoes_br')],
        isWeb: true,
        workerUrl: 'https://cnt.workers.dev',
        workerToken: '',
        transport: transport,
      );
      expect(calls, isEmpty);
      expect(missing.message, missingWorkerTokenMessage);

      final book = [
        _position('PETR4', 'acoes_br'),
        _position('BTC', 'cripto'),
        _position('CDB', 'renda_fixa'),
      ];
      final ok = await refreshQuoteBatch(
        positions: book,
        isWeb: true,
        workerUrl: 'https://cnt.workers.dev',
        workerToken: 'segredo',
        transport: transport,
      );
      expect(ok.ok, 2);
      final symbols = calls
          .map((uri) => uri.queryParameters['symbol'])
          .toList();
      expect(symbols, contains('PETR4.SA'));
      expect(symbols, contains('BTC-BRL'));
      expect(symbols, contains('BRL=X'));
      expect(calls.every((uri) => uri.path == '/v1/quote'), isTrue);
      expect(book.first.currentPrice, 10);

      calls.clear();
      await refreshQuoteBatch(
        positions: [_position('PETR4', 'acoes_br')],
        isWeb: false,
        workerUrl: 'https://cnt.workers.dev',
        workerToken: 'segredo',
        transport: (uri, _) async {
          calls.add(uri);
          return const QuoteResponse(500, '');
        },
      );
      expect(calls.first.host, contains('finance.yahoo.com'));
    },
  );

  test('401 mantém o preço e o status é literal', () async {
    final position = _position('PETR4', 'acoes_br')..currentPrice = 42;
    final result = await refreshQuoteBatch(
      positions: [position],
      isWeb: true,
      workerUrl: 'https://cnt.workers.dev',
      workerToken: 'segredo',
      transport: (_, _) async => const QuoteResponse(401, '{}'),
    );
    expect(position.currentPrice, 42);
    expect(result.message, quoteUnauthorizedMessage);
  });

  test('IPE pelo Worker não leva cnpj e cripto não entra no RSS', () async {
    final http = _Http();
    http.on = (uri, headers) async {
      expect(uri.query, isNot(contains('cnpj')));
      expect(uri.toString(), isNot(contains('positions')));
      if (uri.path == '/v1/ipe') {
        expect(headers['Authorization'], startsWith('Bearer '));
        return const FeedResponse(304, [], headers: {'etag': '"1"'});
      }
      if (uri.path == '/v1/fii-extract') {
        return FeedResponse(
          200,
          utf8.encode(
            jsonEncode({
              'version': 1,
              'trimestralIncluido': false,
              'documents': [],
              'informes': [],
            }),
          ),
        );
      }
      if (uri.path == '/v1/registro-fundo') {
        return const FeedResponse(404, []);
      }
      return FeedResponse(200, utf8.encode(jsonEncode({'items': []})));
    };
    final snap = _book([
      _position('PETR4', 'acoes_br'),
      _position('BTC', 'cripto', price: 100000),
      _position('HGRU11', 'fiis'),
    ]);
    snap.workerUrl = 'https://cnt.workers.dev';
    final feed = FeedController(
      persist: false,
      runtime: FeedRuntime.web,
      httpGet: http.call,
      now: () => DateTime.utc(2026, 12, 13, 15),
      useIsolate: false,
    );
    feed.bindPreview(snap, issuers: [petr, hgru]);
    await feed.refresh(
      snapshot: snap,
      isActive: _active,
      valueBrl: (position) => position.valueBrl(1),
      workerToken: 'segredo',
    );
    expect(http.uris.map((uri) => uri.path), contains('/v1/ipe'));
    expect(http.uris.any((uri) => uri.query.contains('cnpj')), isFalse);
    expect(http.uris.any((uri) => uri.toString().contains('BTC')), isFalse);
    expect(http.uris.any((uri) => uri.host == 'news.google.com'), isFalse);
  });

  test('Web sem Worker não baixa eventual_fi e a frase de CORS fica', () async {
    final http = _Http();
    final snap = _book([_position('HGRU11', 'fiis')]);
    final feed = FeedController(
      persist: false,
      runtime: FeedRuntime.web,
      httpGet: http.call,
      now: () => DateTime.utc(2026, 12, 13, 15),
    );
    feed.bindPreview(snap, issuers: [hgru]);
    final status = await feed.refresh(
      snapshot: snap,
      isActive: _active,
      valueBrl: (position) => position.valueBrl(1),
    );
    expect(http.uris, isEmpty);
    expect(status, webFeedBlockedMessage);
  });

  test('rede móvel não baixa eventual_fi e o Wi-Fi baixa', () async {
    final http = _Http();
    http.on = (_, _) async => FeedResponse(
      200,
      utf8.encode(
        'TP_FUNDO_CLASSE;CNPJ_FUNDO_CLASSE;DENOM_SOCIAL;DT_COMPTC;DT_RECEB;TP_DOC;LINK_ARQ\n',
      ),
    );
    final snap = _book([_position('HGRU11', 'fiis')]);
    final mobile = FeedController(
      persist: false,
      runtime: FeedRuntime.android,
      httpGet: http.call,
      now: () => DateTime.utc(2026, 12, 13, 15),
      useIsolate: false,
      unmeteredCheck: () async => false,
    );
    mobile.bindPreview(snap, issuers: [hgru]);
    await mobile.refresh(
      snapshot: snap,
      isActive: _active,
      valueBrl: (position) => position.valueBrl(1),
    );
    expect(
      http.uris.any((uri) => uri.toString().contains('eventual_fi')),
      isFalse,
    );

    http.uris.clear();
    final wifi = FeedController(
      persist: false,
      runtime: FeedRuntime.android,
      httpGet: http.call,
      now: () => DateTime.utc(2026, 12, 13, 15),
      useIsolate: false,
      unmeteredCheck: () async => true,
    );
    wifi.bindPreview(snap, issuers: [hgru]);
    await wifi.refresh(
      snapshot: snap,
      isActive: _active,
      valueBrl: (position) => position.valueBrl(1),
    );
    expect(
      http.uris.any((uri) => uri.toString().contains('eventual_fi')),
      isTrue,
    );
  });

  test('fato de FII, informe, edital, ata e regulamento', () {
    final csv = '''
TP_FUNDO_CLASSE;CNPJ_FUNDO_CLASSE;DENOM_SOCIAL;DT_COMPTC;DT_RECEB;TP_DOC;LINK_ARQ
FII;00.000.000/0001-91;FUNDO;2026-04-01;2026-03-02;FATO RELEV;https://fnet.example/fato
FII;00.000.000/0001-91;FUNDO;2026-03-01;2026-03-10;RELAT GERENCIAL;https://fnet.example/rel
FII;00.000.000/0001-91;FUNDO;2026-05-20;2026-03-01;EDITAL AGO;https://fnet.example/edital
FII;00.000.000/0001-91;FUNDO;2026-05-20;2026-05-21;AGO;https://fnet.example/ata
FII;00.000.000/0001-91;FUNDO;2026-01-01;2026-01-02;REGUL FDO;https://fnet.example/reg
''';
    final events = parseFiiEventualCsv(
      csv,
      issuers: [hgru],
      assetClassByTicker: {'HGRU11': 'fiis'},
      batch: 'cvm-2026',
    );
    final fato = events.singleWhere(
      (event) => event.eventType == 'fato_relevante',
    );
    expect(fato.impactTag, 'alto');
    expect(fato.source, 'cvm-fii');
    expect(fato.occursOn, '2026-03-02');
    final relatorio = events.singleWhere(
      (event) => event.eventType == 'relatorio_gerencial',
    );
    expect(relatorio.impactTag, 'medio');
    final edital = events.singleWhere(
      (event) => event.documentUrl.endsWith('edital'),
    );
    expect(edital.eventType, 'assembleia');
    expect(edital.impactTag, 'alto');
    expect(edital.occursOn, '2026-05-20');
    final ata = events.singleWhere(
      (event) => event.documentUrl.endsWith('ata'),
    );
    expect(ata.occursOn, '2026-05-21');
    expect(events.any((event) => event.documentUrl.endsWith('reg')), isFalse);

    final informes = parseInformeCsvs(
      complementoCsv:
          'CNPJ_Fundo_Classe;Data_Referencia;Versao;Patrimonio_Liquido\n'
          '00.000.000/0001-91;2026-02-01;1;10\n'
          '00.000.000/0001-91;2026-02-01;3;99\n',
      resultadoCsv: null,
      imovelCsv: null,
      trimestralLido: false,
      issuers: [hgru],
      assetClassByTicker: {'HGRU11': 'fiis'},
    );
    expect(informes, hasLength(1));
    expect(informes.single.impactTag, 'info');
    expect(informes.single.documentUrl, isEmpty);
    expect(informes.single.patrimonioLiquido, 99);
    expect(informes.single.vacanciaEstado, 'traco');
  });

  test('nome parecido não grava CNPJ e coluna ausente falha', () {
    final before = [
      const Issuer(
        ticker: 'OUTRO11',
        root: 'OUTR',
        cnpj: '',
        cvmCode: '',
        shortName: 'Outro',
      ),
    ];
    final csv =
        'CNPJ_Classe;Denominacao_Social;Situacao\n'
        '11.111.111/0001-11;RENDA URBANA I;EM FUNCIONAMENTO NORMAL\n'
        '22.222.222/0001-22;RENDA URBANA II;EM FUNCIONAMENTO NORMAL\n';
    final after = applyRegistroCsv(before, csv);
    expect(after.single.cnpj, isEmpty);
    expect(
      () => parseFiiEventualCsv(
        'TP_DOC\nFATO RELEV\n',
        issuers: [hgru],
        assetClassByTicker: {'HGRU11': 'fiis'},
      ),
      throwsFormatException,
    );
  });

  test(
    'data com de JCP não leva valor e dezesseis pagamentos viram quatro avisos',
    () {
      final now = DateTime.utc(2026, 12, 13, 15);
      final plan = planNotices(
        now: now,
        demo: true,
        prefs: const NoticePrefs(
          master: true,
          shaped: true,
          pagamento: true,
          dataCom: true,
        ),
        seen: {},
        events: [
          const CorporateEvent(
            ticker: 'PETR4',
            assetClass: 'acoes_br',
            eventType: 'data_com',
            title: 'Data com — JCP · R\$ 1.234,56',
            occursOn: '2026-12-13',
            source: 'snapshot',
          ),
          for (var i = 0; i < 16; i++)
            CorporateEvent(
              ticker: 'P${i.toString().padLeft(2, '0')}',
              eventType: 'pagamento',
              title: 'Pagamento — Dividendo · R\$ 9,00',
              occursOn: '2026-12-13',
              source: 'snapshot',
            ),
        ],
      );
      final data = plan.post.singleWhere(
        (draft) => draft.title.contains('Data com'),
      );
      expect(data.text, isNot(contains('R\$')));
      expect(data.text, isNot(contains('1.234')));
      expect(data.body, 'JCP');
      expect(data.title, startsWith('Demonstração'));
      final individuals = plan.post
          .where((draft) => draft.title.contains('Pagamento ·'))
          .toList();
      final summary = plan.post.singleWhere(
        (draft) => draft.title.contains('mais 13'),
      );
      expect(individuals, hasLength(3));
      expect(summary.title, contains('Demonstração'));
      expect(summary.title, contains('hoje'));
      expect(summary.payload, 'agenda');
    },
  );

  test('fato avisado uma vez e outros documentos viram um resumo', () {
    final now = DateTime.utc(2026, 12, 13, 15);
    final first = planNotices(
      now: now,
      demo: false,
      prefs: const NoticePrefs(
        master: true,
        shaped: true,
        fatos: true,
        outros: true,
      ),
      seen: {},
      events: [
        const CorporateEvent(
          ticker: 'PETR4',
          eventType: 'fato_relevante',
          title: 'Assunto curto',
          occursOn: '2026-12-12',
          source: 'cvm-ipe',
          documentUrl: 'https://www.rad.cvm.gov.br/a',
        ),
        for (final url in ['r1', 'r2', 'r3'])
          CorporateEvent(
            ticker: 'HGRU11',
            eventType: 'relatorio_gerencial',
            title: 'Relatório',
            occursOn: '2026-12-11',
            source: 'cvm-fii',
            documentUrl: 'https://fnet.example/$url',
          ),
      ],
    );
    expect(
      first.post.where((draft) => draft.channelId == noticeChannelFatos),
      hasLength(1),
    );
    final summary = first.post.singleWhere(
      (draft) => draft.channelId == noticeChannelDocs,
    );
    expect(summary.body, '3 documentos novos');
    expect(summary.text, isNot(contains('R\$')));
    final second = planNotices(
      now: now,
      demo: false,
      prefs: const NoticePrefs(
        master: true,
        shaped: true,
        fatos: true,
        primed: true,
      ),
      seen: first.markSeen,
      events: const [
        CorporateEvent(
          ticker: 'PETR4',
          eventType: 'fato_relevante',
          title: 'Assunto curto',
          occursOn: '2026-12-12',
          source: 'cvm-ipe',
          documentUrl: 'https://www.rad.cvm.gov.br/a',
        ),
      ],
    );
    expect(second.post, isEmpty);
  });

  test('importar apaga chaves de aviso e preserva interruptores e token', () {
    final state = AppState.preview(_book([_position('PETR4', 'acoes_br')]));
    state.workerToken = 'segredo-do-aparelho';
    state.noticePrefs = const NoticePrefs(
      master: true,
      shaped: true,
      outros: true,
    );
    state.seenNoticeKeys.add('PETR4|fato_relevante|2026-01-01|https://a');
    final imported = _book([_position('VALE3', 'acoes_br')]);
    imported.workerUrl = 'https://cnt.workers.dev';
    state.importJson(jsonEncode(imported.toJson()));
    expect(state.seenNoticeKeys, isEmpty);
    expect(state.noticePrefs.master, isTrue);
    expect(state.noticePrefs.outros, isTrue);
    expect(state.workerToken, 'segredo-do-aparelho');
    expect(state.s.workerUrl, 'https://cnt.workers.dev');
    expect(state.exportJson(), contains('https://cnt.workers.dev'));
    expect(state.exportJson(), isNot(contains('segredo-do-aparelho')));
    expect(state.exportJson(), isNot(contains('"notices"')));
  });

  test('trabalho agendado não chama RSS', () async {
    final http = _Http();
    final snap = _book([_position('PETR4', 'acoes_br')]);
    final feed = FeedController(
      persist: false,
      runtime: FeedRuntime.android,
      httpGet: http.call,
      now: () => DateTime.utc(2026, 12, 13, 15),
      useIsolate: false,
      unmeteredCheck: () async => false,
    );
    feed.bindPreview(snap, issuers: [petr]);
    await feed.refresh(
      snapshot: snap,
      isActive: _active,
      valueBrl: (position) => position.valueBrl(1),
      scheduled: true,
    );
    expect(http.uris.any((uri) => uri.host == 'news.google.com'), isFalse);
    expect(
      http.uris.any((uri) => uri.host == 'feeds.finance.yahoo.com'),
      isFalse,
    );
  });

  test('a primeira execução marca o histórico antigo como visto', () {
    final result = buildNoticeJob(
      snapshot: _book([_position('PETR4', 'acoes_br')]),
      prefs: const NoticePrefs(master: true),
      seen: {},
      cached: [
        const CorporateEvent(
          ticker: 'PETR4',
          eventType: 'fato_relevante',
          title: 'Antigo',
          occursOn: '2020-01-01',
          source: 'cvm-ipe',
          documentUrl: 'https://www.rad.cvm.gov.br/antigo',
        ),
      ],
      now: DateTime.utc(2026, 12, 13, 15),
      isActive: _active,
    );
    expect(result.plan.post, isEmpty);
    expect(result.plan.primed, isTrue);
    expect(
      result.plan.markSeen,
      contains(
        'PETR4|fato_relevante|2020-01-01|https://www.rad.cvm.gov.br/antigo',
      ),
    );
  });
}

Position _position(String ticker, String assetClass, {double price = 10}) =>
    Position(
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
  Future<FeedResponse> Function(Uri uri, Map<String, String> headers)? on;

  Future<FeedResponse> call(Uri uri, Map<String, String> headers) {
    uris.add(uri);
    final handler = on;
    if (handler == null) return Future.value(const FeedResponse(200, []));
    return handler(uri, headers);
  }
}
