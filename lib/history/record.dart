import 'dart:convert';
import 'dart:math';

import '../format.dart';
import '../models.dart';

typedef Json = Map<String, dynamic>;

String _id() {
  final rng = Random.secure();
  return List.generate(
    16,
    (_) => rng.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}

class Observation {
  final String _encoded;
  final bool demo;
  final String id, day, origin, zone;
  final int offset;
  final DateTime at;
  final double? total, fx;
  final List<String> exceptions;
  Observation._(Json j)
    : demo = j["snapshot"]["source"]["kind"] == "demo",
      _encoded = jsonEncode(j),
      id = j['id'],
      day = j['day'],
      zone = j['zone'],
      offset = j['offset'],
      origin = j['origin'],
      at = DateTime.parse(j['utc']),
      total = (j['totalBRL'] as num?)?.toDouble(),
      fx = (j['fx'] as num?)?.toDouble(),
      exceptions = List.unmodifiable(j['exceptions']);

  Json toJson() => jsonDecode(_encoded);
  Snapshot get snapshot => Snapshot.fromJson(toJson()['snapshot']);

  String get label {
    final time = at.add(Duration(minutes: offset));
    return '${dateBr(day)} ${time.toIso8601String().substring(11, 19)} $zone · ${origin == 'manual' ? 'Manual' : 'Automática'}${demo ? ' · Demo' : ''}';
  }

  factory Observation.capture(
    Snapshot s,
    DateTime now, {
    required bool manual,
    required double? fx,
    required List<String> exceptions,
    required Map<String, int> quotes,
    Set<int> unavailable = const {},
  }) {
    final values = <double?>[];
    final classes = <String, double?>{};
    double? sum = 0;
    for (final (index, p) in s.positions.indexed) {
      final inactive = p.quantity != null && p.quantity! <= 0;
      final missing = p.balanceClass
          ? p.balance == null
          : (p.quantity == null || p.currentPrice == null) &&
                p.marketValue == null &&
                p.balance == null;
      final value = inactive
          ? 0.0
          : missing || unavailable.contains(index)
          ? null
          : p.valueBrl(fx ?? 1);
      values.add(value);
      sum = sum == null || value == null ? null : sum + value;
      final old = classes.putIfAbsent(p.assetClass, () => 0);
      classes[p.assetClass] = old == null || value == null ? null : old + value;
    }
    double? weight(double? value) =>
        sum != null && sum > 0 && value != null ? value / sum * 100 : null;
    return Observation.fromJson({
      'version': 1,
      'id': _id(),
      'day': isoDate(now),
      'utc': now.toUtc().toIso8601String(),
      'zone': now.timeZoneName,
      'offset': now.timeZoneOffset.inMinutes,
      'origin': manual ? 'manual' : 'automatic',
      'fx': fx,
      'quoteTimes': quotes,
      'status': exceptions.isEmpty ? 'complete' : 'exceptions',
      'exceptions': exceptions,
      'snapshot': s.toJson(),
      'totalBRL': sum,
      'classesBRL': classes,
      'classPercent': classes.map((k, v) => MapEntry(k, weight(v))),
      'assets': [
        for (final (i, p) in s.positions.indexed)
          {
            'valueBRL': values[i],
            'weight': weight(values[i]),
            'variation': unavailable.contains(i) ? null : p.variation,
            'return': unavailable.contains(i) || p.returnPercent == null
                ? null
                : p.totalReturn,
          },
      ],
    });
  }

  factory Observation.fromJson(Json j) {
    final r = Observation._(j);
    final s = r.snapshot;
    final raw = j['snapshot'];
    for (final key in [
      'positions',
      'transactions',
      'dividends',
      'monthlyDividendsHistory',
      'classTargets',
    ]) {
      if (raw[key] is! List || !(raw[key] as List).every((v) => v is Map)) {
        throw const FormatException('Lista inválida');
      }
    }
    if (raw['portfolio'] is! Map ||
        j['assets'] is! List ||
        !(j['assets'] as List).every(
          (v) =>
              v is Map &&
              [
                'valueBRL',
                'weight',
                'variation',
                'return',
              ].every((k) => v.containsKey(k) && (v[k] == null || v[k] is num)),
        ) ||
        j['version'] != 1 ||
        r.id.isEmpty ||
        !r.at.isUtc ||
        !['manual', 'automatic'].contains(r.origin) ||
        j['zone'] is! String ||
        isoDate(r.at.add(Duration(minutes: j['offset']))) != r.day ||
        j['quoteTimes'] is! Map ||
        !(j['quoteTimes'] as Map).values.every((v) => v is int) ||
        !['complete', 'exceptions'].contains(j['status']) ||
        j['classesBRL'] is! Map ||
        j['classPercent'] is! Map ||
        ![
          j['classesBRL'],
          j['classPercent'],
        ].every((m) => (m as Map).values.every((v) => v == null || v is num)) ||
        j['assets'].length != s.positions.length ||
        !j.containsKey('totalBRL') ||
        j['snapshot']['source'] is! Map ||
        (s.positions.any((p) => p.currency == 'USD') &&
            (r.fx == null || !r.fx!.isFinite || r.fx! <= 0))) {
      throw const FormatException('Registro inválido');
    }
    return r;
  }
}
