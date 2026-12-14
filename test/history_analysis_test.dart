import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:comprei_no_topo/bench.dart';
import 'package:comprei_no_topo/history/analysis.dart';
import 'package:comprei_no_topo/history/export.dart';
import 'package:comprei_no_topo/history/record.dart';
import 'package:comprei_no_topo/models.dart';
import 'package:flutter_test/flutter_test.dart';

Observation point(int month, int day) => Observation.capture(
  Snapshot.fromJson({
    'positions': [
      {'ticker': '=TEST', 'balance': month * 100, 'assetClass': 'renda_fixa'},
    ],
  }),
  DateTime(2026, month, day),
  manual: true,
  fx: null,
  exceptions: ['sem fonte'],
  quotes: {},
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final a = point(1, 31), b = point(3, 31);
  final bench = Bench(
    ['2026-01', '2026-02', '2026-03'],
    {
      'CDI': [10, 15, 21],
    },
    {},
    0,
  );
  test('sparse points and calendar filters', () {
    expect(period([a, b], 1, DateTime(2026, 3, 31)), [b]);
    expect(period([a, b], 3, DateTime(2026, 3, 31)), [a, b]);
    expect(period([a, b], 6, DateTime(2027)), isEmpty);
    expect(change(a, b), 200);
  });
  test('only aligned monthly endpoints, missing month unavailable', () {
    expect(benchmark(bench, 'CDI', a, b), closeTo(10, 1e-8));
    expect(benchmark(bench, 'CDI', point(1, 30), b), isNull);
    expect(benchmark(bench, 'IFIX', a, b), isNull);
    expect(
      benchmark(
        Bench(
          ['2026-01', '2026-03'],
          {
            'CDI': [10, 21],
          },
          {},
          0,
        ),
        'CDI',
        a,
        b,
      ),
      isNull,
    );
  });
  test('local UTF8 ZIP and safe cells', () async {
    final zip = ZipDecoder().decodeBytes(
      csvArchive([a, b], bench),
      verify: true,
    );
    expect(
      zip.files.map((f) => f.name),
      unorderedEquals([
        'snapshots.csv',
        'positions.csv',
        'transactions.csv',
        'dividends.csv',
        'monthly_dividends.csv',
        'benchmarks.csv',
      ]),
    );
    final positions = utf8.decode(
      zip.findFile('positions.csv')!.content as List<int>,
    );
    expect(positions, contains(a.id));
    expect(positions, contains("'=TEST"));
  });
  test('local executive PDF', () async {
    final pdf = await report([a, b], bench);
    expect(ascii.decode(pdf.take(4).toList()), '%PDF');
  });

  test(
    'class weights, dividends and contributions only on comparable positions',
    () {
      Observation portfolio(double qty, double price) => Observation.capture(
        Snapshot.fromJson({
          'positions': [
            {
              'assetClass': 'fiis',
              'ticker': 'TEST',
              'quantity': qty,
              'currentPrice': price,
              'averagePrice': 10,
            },
          ],
          'dividends': [
            {'status': 'Pago', 'netAmount': 12},
            {'status': 'Previsto', 'netAmount': 50},
          ],
        }),
        DateTime(2026, 1, price.toInt()),
        manual: true,
        fx: null,
        exceptions: [],
        quotes: {},
      );
      final first = portfolio(10, 10), last = portfolio(10, 12);
      expect(last.toJson()['classPercent']['fiis'], 100);
      expect(income(last.snapshot), contains('12,00'));
      expect(contributions(first, last).single, contains('20,00 p.p.'));
      expect(contributions(first, portfolio(11, 12)), isEmpty);
      expect(goal(100, 0), missing);
      expect(goal(100, 120), contains('20,00'));
    },
  );
}
