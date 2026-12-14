import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../format.dart';
import '../models.dart';
import '../quotes.dart';
import 'record.dart';
import 'storage.dart';

class Preview {
  final List<Observation> _add = [], _same = [], _conflict = [];
  List<Observation> get add => List.unmodifiable(_add);
  List<Observation> get same => List.unmodifiable(_same);
  List<Observation> get conflict => List.unmodifiable(_conflict);
  final String? _base;
  Preview(this._base);
}

class History extends ChangeNotifier {
  final Future<String?> Function() read;
  final Future<void> Function(String?, String) write;
  final Future<bool> Function(int) capacity;
  History({
    this.read = readHistory,
    this.write = writeHistory,
    this.capacity = nearLimit,
  });
  String? _raw;
  List<Observation> _records = const [];
  List<Observation> get records => _records;
  Set<String> _days = {};
  bool warning = false, busy = false, ready = false;
  String status = 'Histórico local';
  bool pending(DateTime now) => !_days.contains(isoDate(now));

  String _encode(List<Observation> list, Set<String> days) => jsonEncode({
    'version': 1,
    'records': list,
    'automaticDays': days.toList(),
  });
  String backup() => _encode(records, _days);

  List<Observation> _decode(Json j) {
    if (j['version'] != 1) throw const FormatException('Versão incompatível');
    final list = (j['records'] as List)
        .map((v) => Observation.fromJson(v))
        .toList();
    if (list.map((r) => r.id).toSet().length != list.length) {
      throw const FormatException('IDs repetidos');
    }
    return list..sort((a, b) => a.at.compareTo(b.at));
  }

  Future<void> load() async {
    if (busy) return;
    busy = true;
    try {
      final raw = await read();
      final Json j = raw == null
          ? {'version': 1, 'records': []}
          : jsonDecode(raw);
      final list = _decode(j);
      _days = {
        ...List<String>.from(j['automaticDays'] ?? []),
        for (final r in list)
          if (r.origin == 'automatic') r.day,
      };
      _records = List.unmodifiable(list);
      _raw = raw;
      warning = await capacity(raw?.length ?? 0);
      ready = true;
      status = 'Histórico local';
    } catch (_) {
      ready = false;
      status = 'Falha ao ler histórico. Dados preservados. Tente reabrir.';
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> _commit(List<Observation> list, String message) async {
    if (!ready || busy) return;
    busy = true;
    try {
      list.sort((a, b) => a.at.compareTo(b.at));
      final days = {
        ..._days,
        for (final r in list)
          if (r.origin == 'automatic') r.day,
      };
      final data = _encode(list, days);
      warning = await capacity(data.length);
      await write(_raw, data);
      _raw = data;
      _days = days;
      _records = List.unmodifiable(list);
      status = message;
    } catch (_) {
      status = 'Alteração não salva. Reabra para conferir outras gravações ou exporte e libere espaço manualmente.';
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> capture(
    Snapshot s,
    DateTime now, {
    QuoteBatchResult? result,
    bool manual = false,
  }) async {
    if (!ready || busy || (!manual && !pending(now))) return;
    final exceptions = <String>[];
    final unavailable = <int>{};
    final quotes = <String, int>{};
    final usd = s.positions.any((p) => p.currency == 'USD');
    bool blocked = false;
    for (final (i, p) in s.positions.indexed) {
      if (p.quantity != null && p.quantity! <= 0) continue;
      if (AppStateSymbol.yahoo(p) == null) {
        exceptions.add('${p.ticker} · sem fonte');
      } else if (result?.notTrading.contains(p) == true) {
        unavailable.add(i);
        exceptions.add('${p.ticker} · sem negociação, valor indisponível');
      } else {
        final timestamp = result?.times[p];
        if (!fresh(timestamp, now)) {
          blocked = true;
        } else {
          quotes['$i'] = timestamp!;
        }
      }
    }
    if (usd) {
      final fx = result?.fx;
      if (fx == null ||
          !fx.isFinite ||
          fx <= 0 ||
          !fresh(result?.fxTime, now)) {
        blocked = true;
      } else {
        quotes['BRL=X'] = result!.fxTime!;
      }
    }
    if (blocked) {
      status = 'Captura pendente. Atualize cotações e câmbio. Dados ausentes ou fora da janela de 15 min.';
      notifyListeners();
      return;
    }
    try {
      final record = Observation.capture(
        s,
        now,
        manual: manual,
        fx: usd ? result!.fx : null,
        exceptions: exceptions,
        quotes: quotes,
        unavailable: unavailable,
      );
      await _commit([...records, record], 'Captura salva · ${record.label}');
    } catch (_) {
      status = 'Dados inválidos. Captura não salva.';
      notifyListeners();
    }
  }

  Future<void> remove(String id, {required bool confirmed}) async {
    if (confirmed) {
      await _commit(
        records.where((r) => r.id != id).toList(),
        'Captura excluída',
      );
    }
  }

  Preview preview(String raw) {
    final p = Preview(_raw);
    final current = {for (final r in records) r.id: r};
    for (final item in _decode(jsonDecode(raw))) {
      final old = current[item.id];
      if (old == null) {
        p._add.add(item);
      } else if (_equal(old.toJson(), item.toJson())) {
        p._same.add(item);
      } else {
        p._conflict.add(item);
      }
    }
    return p;
  }

  Future<void> restore(Preview p) async {
    if (p._base != _raw) throw StateError('Refaça a prévia');
    await _commit(
      [...records, ...p.add],
      'Adicionadas: ${p.add.length} · existentes: ${p.same.length} · conflitos preservados: ${p.conflict.length}',
    );
  }
}

bool _equal(dynamic a, dynamic b) {
  if (a is Map && b is Map) {
    return a.length == b.length &&
        a.keys.every((k) => b.containsKey(k) && _equal(a[k], b[k]));
  }
  if (a is List && b is List) {
    return a.length == b.length &&
        a.asMap().entries.every((e) => _equal(e.value, b[e.key]));
  }
  return a == b;
}
