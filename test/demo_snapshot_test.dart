import 'dart:convert';
import 'dart:io';

import 'package:comprei_no_topo/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('bundled snapshot is a labeled demo and round-trips the schema', () {
    final raw = File('assets/initial_snapshot.json').readAsStringSync();
    final json = jsonDecode(raw) as Map<String, dynamic>;
    final snap = Snapshot.fromJson(json);

    expect(snap.source['kind'], 'demo');
    expect(snap.portfolio.name, contains('demo'));
    expect(snap.portfolio.targetPatrimony, 1000000);
    expect(snap.positions, isNotEmpty);
    expect(snap.transactions, isNotEmpty);
    expect(snap.dividends, isNotEmpty);
    expect(snap.monthly, isNotEmpty);
    expect(snap.classTargets, isNotEmpty);

    const required = {
      'acoes_br',
      'fiis',
      'renda_fixa',
      'previdencia',
      'stocks_eua',
      'tesouro',
      'cripto',
    };
    expect(
      snap.positions.map((p) => p.assetClass).toSet(),
      containsAll(required),
    );

    final again = Snapshot.fromJson(snap.toJson());
    expect(again.positions.length, snap.positions.length);
    expect(again.transactions.length, snap.transactions.length);
    expect(again.dividends.length, snap.dividends.length);
    expect(again.monthly.length, snap.monthly.length);
    expect(again.portfolio.name, snap.portfolio.name);
    expect(again.toJson()['positions'], snap.toJson()['positions']);
  });
}
