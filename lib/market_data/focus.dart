import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'observation.dart';

final weeklyFocusReport = Uri.https(
  'www.bcb.gov.br',
  '/controleinflacao/relatoriofocus',
);
final _annual = Uri.parse(
  r'https://olinda.bcb.gov.br/olinda/servico/Expectativas/versao/v1/odata/ExpectativasMercadoAnuais?$orderby=Data%20desc&$top=600&$format=json',
);
const _units = {
  'IPCA': '%',
  'PIB Total': '%',
  'Selic': '% a.a. (fim do ano)',
  'Câmbio': r'R$/US$',
};

enum Freshness { missing, fresh, stale }

enum FocusFailure { offline, timeout, unavailable, invalid }

typedef FocusSnapshot = ({
  List<PublicObservation> observations,
  Freshness freshness,
  FocusFailure? failure,
});

/// In-memory only. A refresh is explicit and has no user-supplied parameters.
final class FocusRepository {
  final http.Client _client;
  final DateTime Function() _clock;
  final Duration timeout;
  List<PublicObservation> _rows = const [];
  FocusFailure? _failure;
  Future<FocusSnapshot>? _pending;

  /// Client is owned by the caller and should be dedicated to public requests.
  FocusRepository(
    this._client, {
    DateTime Function()? clock,
    this.timeout = const Duration(seconds: 30),
  }) : _clock = clock ?? DateTime.now;

  FocusSnapshot read() {
    final now = _clock().toUtc();
    final freshness = _rows.isEmpty
        ? Freshness.missing
        : _failure != null ||
              now.isBefore(_rows.first.collectedAt) ||
              !now.isBefore(_rows.first.validUntil)
        ? Freshness.stale
        : Freshness.fresh;
    return (observations: _rows, freshness: freshness, failure: _failure);
  }

  /// Accepts CNT-013's decoded cnt_events_focus_v1 envelope at startup.
  /// Invalid input never replaces an existing snapshot.
  bool restore(Object? envelope, {bool failed = false}) {
    if (_rows.isNotEmpty || _pending != null) return false;
    if (envelope case {'body': String body, 'at': String at}) {
      final collected = DateTime.tryParse(at);
      if (collected == null ||
          !collected.isUtc ||
          collected.isAfter(_clock())) {
        return false;
      }
      try {
        _rows = _parse(body, collected);
        _failure = failed ? FocusFailure.unavailable : null;
        return true;
      } on FormatException {
        return false;
      }
    }
    return false;
  }

  Future<FocusSnapshot> refresh() =>
      _pending ??= _fetch().whenComplete(() => _pending = null);

  Future<FocusSnapshot> _fetch() async {
    try {
      final response = await _client.get(_annual).timeout(timeout);
      if (response.statusCode != 200) {
        _failure = FocusFailure.unavailable;
      } else {
        final rows = _parse(utf8.decode(response.bodyBytes), _clock().toUtc());
        if (_rows.isNotEmpty &&
            rows.first.reference.isBefore(_rows.first.reference)) {
          throw const FormatException();
        }
        _rows = rows;
        _failure = null;
      }
    } on TimeoutException {
      _failure = FocusFailure.timeout;
    } on http.ClientException {
      _failure = FocusFailure.offline;
    } on FormatException {
      _failure = FocusFailure.invalid;
    }
    return read();
  }
}

List<PublicObservation> _parse(String body, DateTime collected) {
  final json = jsonDecode(body);
  if (json is! Map || json['value'] is! List) throw const FormatException();
  final entries = json['value'] as List;
  if (entries.isEmpty || entries.first is! Map) throw const FormatException();
  final date = entries.first['Data'];
  if (date is! String) throw const FormatException();
  final reference = DateTime.parse('${date}T00:00:00Z');
  if (reference.toIso8601String().split('T').first != date ||
      reference.isAfter(collected)) {
    throw const FormatException();
  }
  final expiry = collected.add(const Duration(days: 1));
  final limit = reference.add(const Duration(days: 7));
  final rows = <PublicObservation>[];
  final keys = <(String, int)>{};
  for (final entry in entries) {
    if (entry is! Map) throw const FormatException();
    final name = entry['Indicador'];
    if (entry['Data'] != date ||
        entry['baseCalculo'] != 0 ||
        entry['IndicadorDetalhe'] != null ||
        name is! String ||
        !_units.containsKey(name)) {
      continue;
    }
    final year = int.tryParse('${entry['DataReferencia']}');
    if (year == null) throw const FormatException();
    if (year < reference.year || year > reference.year + 3) continue;
    final value = entry['Mediana'];
    final sample = entry['numeroRespondentes'];
    if (value is! num ||
        !value.isFinite ||
        sample is! int ||
        sample <= 0 ||
        !keys.add((name, year))) {
      throw const FormatException();
    }
    rows.add(
      PublicObservation(
        source: _annual,
        series: name,
        unit: _units[name]!,
        horizon: '$year',
        publication: Publication.dailySurvey,
        measure: Measure.marketExpectation,
        reference: reference,
        collectedAt: collected,
        validUntil: expiry.isBefore(limit) ? expiry : limit,
        coverage: Coverage.partial,
        value: value,
        respondents: sample,
      ),
    );
  }
  if (rows.isEmpty) throw const FormatException();
  rows.sort((a, b) => a.horizon.compareTo(b.horizon));
  return List.unmodifiable(rows);
}
