import 'dart:async';
import 'dart:convert';

import 'package:comprei_no_topo/market_data/market_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final at = DateTime.utc(2032, 4, 10, 9);
  const row = {
    'Data': '2032-04-09',
    'DataReferencia': '2033',
    'Indicador': 'IPCA',
    'Mediana': 0,
    'numeroRespondentes': 4,
    'baseCalculo': 0,
  };
  final body = jsonEncode({
    'value': [
      row,
      {...row, 'baseCalculo': 1},
    ],
  });
  final envelope = {'body': body, 'at': at.toIso8601String()};
  test(
    '008/010/013 share public daily data, no automatic or portfolio request',
    () async {
      var now = at;
      var calls = 0;
      final repo = FocusRepository(
        MockClient((request) async {
          calls++;
          expect(request.method, 'GET');
          expect(
            request.url.toString(),
            r'https://olinda.bcb.gov.br/olinda/servico/Expectativas/versao/v1/odata/ExpectativasMercadoAnuais?$orderby=Data%20desc&$top=600&$format=json',
          );
          expect(request.bodyBytes, isEmpty);
          expect(request.headers, isEmpty);
          return http.Response(body, 200);
        }),
        clock: () => now,
      );
      expect(repo.read().freshness, Freshness.missing);
      expect(calls, 0);
      await Future.wait([repo.refresh(), repo.refresh()]);
      expect(calls, 1);
      final daily = repo.read().observations.single;
      expect(daily.source.host, 'olinda.bcb.gov.br');
      expect(daily.publication, Publication.dailySurvey);
      expect(daily.measure, Measure.marketExpectation);
      expect(daily.horizon, '2033');
      expect(daily.value, 0);
      expect(daily.respondents, 4);
      expect(daily.reference, DateTime.utc(2032, 4, 9));
      expect(daily.publishedAt, isNull);
      expect(daily.coverage, Coverage.partial);
      expect(repo.read().freshness, Freshness.fresh);
      now = at.add(const Duration(days: 1));
      expect(repo.read().freshness, Freshness.stale);
      expect(calls, 1);
    },
  );

  test('weekly survey is distinct from realized data and BCB forecasts', () {
    PublicObservation observation(Publication publication, Measure measure) =>
        PublicObservation(
          source: weeklyFocusReport,
          series: 'Exemplo',
          unit: '%',
          horizon: '2033',
          publication: publication,
          measure: measure,
          reference: at,
          collectedAt: at,
          publishedAt: at,
          validUntil: at.add(const Duration(days: 7)),
          coverage: Coverage.complete,
          value: 1,
        );
    expect(
      observation(
        Publication.weeklyBulletin,
        Measure.marketExpectation,
      ).publishedAt,
      at,
    );
    for (final kind in [Measure.actual, Measure.centralBankProjection]) {
      expect(
        () => observation(Publication.weeklyBulletin, kind),
        throwsArgumentError,
      );
      expect(observation(Publication.macroRelease, kind).measure, kind);
    }
  });

  test(
    'offline, timeout, HTTP, malformed and regressive data preserve cache',
    () async {
      var attempt = 0;
      final repo = FocusRepository(
        MockClient(
          (_) async => switch (attempt++) {
            0 || 1 => throw http.ClientException('offline'),
            2 => Completer<http.Response>().future,
            3 => http.Response('', 503),
            4 => http.Response('bad', 200),
            5 => http.Response(body.replaceAll('04-09', '04-08'), 200),
            _ => http.Response(body, 200),
          },
        ),
        clock: () => at,
        timeout: const Duration(milliseconds: 50),
      );
      expect((await repo.refresh()).freshness, Freshness.missing);
      expect(repo.restore(envelope), isTrue);
      final original = repo.read().observations;
      for (final reason in [
        FocusFailure.offline,
        FocusFailure.timeout,
        FocusFailure.unavailable,
        FocusFailure.invalid,
        FocusFailure.invalid,
      ]) {
        final result = await repo.refresh();
        expect(result.failure, reason);
        expect(result.freshness, Freshness.stale);
        expect(result.observations, same(original));
      }
      expect((await repo.refresh()).freshness, Freshness.fresh);
    },
  );

  test(
    'legacy restore rejects bad input and honors old reference or failure',
    () {
      FocusRepository create() =>
          FocusRepository(MockClient((_) => fail('network')), clock: () => at);
      final repo = create();
      for (final invalid in [
        '{}',
        body.replaceAll('04-09', '04-31'),
        jsonEncode({
          'value': [row, row],
        }),
      ]) {
        expect(repo.restore({...envelope, 'body': invalid}), isFalse);
      }
      expect(
        repo.restore({...envelope, 'at': '2033-01-01T00:00:00Z'}),
        isFalse,
      );
      expect(repo.restore(envelope, failed: true), isTrue);
      expect(repo.read().freshness, Freshness.stale);
      final old = create();
      expect(
        old.restore({...envelope, 'body': body.replaceAll('04-09', '04-03')}),
        isTrue,
      );
      expect(old.read().freshness, Freshness.stale);
    },
  );

  test('sector relevance is local, attributed and never matches unknown', () {
    SectorCatalog catalog(String license) => SectorCatalog(
      source: Uri.https('example.org', '/catalog'),
      license: license,
      coverage: Coverage.partial,
      sectors: const {'AAA': 'Teste'},
    );
    expect(() => catalog(''), throwsArgumentError);
    final sectors = catalog('Licença fictícia');
    expect(sectors.sectorOf('BBB'), 'N/D');
    expect(sectors.localReason('BBB', 'N/D'), isNull);
    expect(sectors.localReason('AAA', 'Outro'), isNull);
    expect(sectors.localReason('AAA', 'Teste'), contains('Teste'));
  });
}
