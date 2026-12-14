import 'dart:convert';

import 'package:comprei_no_topo/history/history.dart';
import 'package:comprei_no_topo/history/record.dart';
import 'package:comprei_no_topo/models.dart';
import 'package:comprei_no_topo/quotes.dart';
import 'package:flutter_test/flutter_test.dart';

Snapshot fixture() => Snapshot.fromJson({
  'positions': [
    {'ticker': 'TEST', 'assetClass': 'renda_fixa', 'balance': 100},
  ],
});
void main() {
  late History h;
  late Snapshot s;
  String? disk;
  bool fail = false;
  final now = DateTime(2026, 1, 31, 23, 59);
  History open() => History(
    read: () async => disk,
    write: (old, data) async {
      if (fail || disk != old) throw StateError('full');
      disk = data;
    },
    capacity: (n) async => n > 0,
  );
  setUp(() async {
    disk = null;
    fail = false;
    h = open();
    await h.load();
    s = fixture();
  });
  test('manual, daily, midnight, restart and confirmed deletion', () async {
    await h.capture(s, now, manual: true);
    expect(h.pending(now), isTrue);
    await Future.wait([h.capture(s, now), h.capture(s, now)]);
    await h.capture(s, now);
    expect(h.records, hasLength(2));
    expect(h.records.last.exceptions.single, contains('sem fonte'));
    final original = h.backup();
    s.positions.first.balance = 999;
    h.records.first.snapshot.positions.clear();
    expect(h.backup(), original);
    final id = h.records.firstWhere((r) => r.origin == 'automatic').id;
    await h.remove(id, confirmed: false);
    expect(h.records, hasLength(2));
    await h.remove(id, confirmed: true);
    h = open();
    await h.load();
    await h.capture(s, now);
    expect(h.records.single.total, 100);
    await h.capture(s, DateTime(2026, 2, 1));
    expect(h.records.last.total, 999);
  });
  test('local calendar preserved across zones', () async {
    await h.capture(s, now);
    final j = h.records.single.toJson()
      ..['offset'] = 120
      ..['zone'] = 'UTC+2'
      ..['utc'] = '2026-01-30T23:59:00Z';
    expect(Observation.fromJson(j).day, '2026-01-31');
    j['offset'] = -180;
    expect(() => Observation.fromJson(j), throwsFormatException);
  });
  test(
    'quota, atomic failure, unknown version and corruption fail closed',
    () async {
      await h.capture(s, now);
      expect(h.warning, isTrue);
      final saved = disk;
      fail = true;
      await h.capture(s, now, manual: true);
      expect(disk, saved);
      expect(h.records, hasLength(1));
      expect(h.status, contains('não salva'));
      fail = false;
      for (final bad in ['{', '{"version":2,"records":[]}']) {
        disk = bad;
        await h.load();
        await h.capture(s, now, manual: true);
        expect(disk, bad);
        expect(h.ready, isFalse);
      }
      disk = saved;
      await h.load();
      expect(h.records.single.total, 100);
    },
  );
  test('local merge preview, duplicates, conflict and new ID', () async {
    await h.capture(s, now);
    final first = h.records.single;
    final j = first.toJson()..['zone'] = 'another';
    final second = first.toJson()..['id'] = 'new';
    final p = h.preview(
      jsonEncode({
        'version': 1,
        'records': [j, second],
      }),
    );
    expect(p.add, hasLength(1));
    expect(p.conflict, hasLength(1));
    expect(h.records, hasLength(1));
    await h.restore(p);
    expect(
      h.records.firstWhere((r) => r.id == first.id).toJson(),
      first.toJson(),
    );
    expect(h.preview(h.backup()).same, hasLength(2));
    expect(() => h.restore(p), throwsStateError);
  });
  test(
    'only symbols on transport, failed/stale FX or quote blocks and retries',
    () async {
      s.positions.add(
        Position(
          ticker: 'FAKE',
          assetClass: 'stocks_eua',
          currency: 'USD',
          quantity: 3,
          currentPrice: 10,
        ),
      );
      final epoch = now.millisecondsSinceEpoch ~/ 1000;
      Future<void> attempt(
        int? fx,
        int? quote, {
        String state = 'REGULAR',
      }) async {
        final result = await refreshQuoteBatch(
          positions: s.positions,
          isWeb: false,
          workerUrl: '',
          workerToken: '',
          transport: (uri, headers) async {
            final symbol = uri.pathSegments.last;
            expect(symbol, isIn(['FAKE', 'BRL=X']));
            expect(
              uri.queryParameters.keys,
              unorderedEquals(['range', 'interval']),
            );
            final stamp = symbol == 'FAKE' ? quote : fx;
            if (stamp == null) return const QuoteResponse(503, '');
            return QuoteResponse(
              200,
              jsonEncode({
                'chart': {
                  'result': [
                    {
                      'meta': {
                        'marketState': state,
                        'regularMarketPrice': 5,
                        'regularMarketTime': stamp,
                      },
                    },
                  ],
                },
              }),
            );
          },
        );
        await h.capture(s, now, result: result);
      }

      await attempt(null, epoch);
      await attempt(epoch - 901, epoch);
      await attempt(epoch, null);
      await attempt(epoch, epoch - 901);
      expect(h.records, isEmpty);
      await attempt(epoch, epoch);
      expect(h.records.single.fx, 5);
      expect(h.records.single.total, 175);
      await attempt(epoch, epoch);
      expect(h.records, hasLength(1));
    },
  );

  test(
    'explicitly closed market excludes stale values from valuation',
    () async {
      final p = Position(
        ticker: 'FAKE',
        assetClass: 'acoes_br',
        quantity: 1,
        currentPrice: 30,
      );
      s.positions.add(p);
      final result = await refreshQuoteBatch(
        positions: s.positions,
        isWeb: true,
        workerUrl: 'https://example.invalid',
        workerToken: 'test',
        now: now,
        transport: (uri, headers) async {
          expect(uri.queryParameters.keys, ['symbol']);
          expect(uri.queryParameters['symbol'], isIn(['BRL=X', 'FAKE.SA']));
          return const QuoteResponse(
            200,
            '{"chart":{"result":[{"meta":{"marketState":"CLOSED","regularMarketPrice":20}}]}}',
          );
        },
      );
      await h.capture(s, now, result: result);
      expect(h.records.single.total, isNull);
      expect(h.records.single.exceptions.last, contains('sem negociação'));
    },
  );
  test(
    'partial result and stale manual refresh cannot consume daily slot',
    () async {
      final a = Position(
        ticker: 'A',
        assetClass: 'fiis',
        quantity: 1,
        currentPrice: 50,
      );
      final b = Position(
        ticker: 'B',
        assetClass: 'fiis',
        quantity: 1,
        currentPrice: 40,
      );
      s.positions.addAll([a, b]);
      final stamp = now.millisecondsSinceEpoch ~/ 1000;
      QuoteBatchResult batch(Map<Position, int> times) =>
          QuoteBatchResult(message: '', ok: 2, fail: 0, times: times);
      await h.capture(s, now, result: batch({a: stamp}));
      await h.capture(
        s,
        now,
        manual: true,
        result: batch({a: stamp, b: stamp - 901}),
      );
      expect(h.records, isEmpty);
      await h.capture(s, now, result: batch({a: stamp, b: stamp}));
      expect(h.records.single.total, 190);
    },
  );
}
