import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import 'bench.dart';
import 'feed.dart';
import 'format.dart';
import 'issuer_map.dart';
import 'history/history.dart';
import 'models.dart';
import 'notices.dart';
import 'pages/dashboard/layout.dart';
import 'privacy.dart';
import 'quotes.dart';
import 'storage.dart';
import 'storage_lifecycle.dart';
import 'storage_preferences.dart';
import 'worker_config.dart';

export 'storage_lifecycle.dart';
export 'storage_preferences.dart';

class AporteItem {
  final Position p;
  final double amount;
  final double? shares;
  final double gapPct;
  const AporteItem(this.p, this.amount, this.shares, this.gapPct);
}

class AppState extends ChangeNotifier {
  late final History history;
  Snapshot? _snap;
  Bench? bench;
  Snapshot get s => _snap!;
  bool loading = true;
  int _revision = 0;
  int get dataRevision => _revision;
  PrivacyGuard _privacy = const PrivacyGuard();
  bool changingPrivacy = false;
  String? privacyError;
  PrivacyGuard get privacy =>
      loading || error != null ? const PrivacyGuard() : _privacy;

  Future<void> setMasked(bool masked) async {
    if (changingPrivacy || loading || error != null) return;
    changingPrivacy = true;
    privacyError = null;
    final next = PrivacyGuard(masked: masked);
    if (masked) _privacy = next;
    notifyListeners();
    try {
      if (_persist) await next.persist();
      _privacy = next;
    } catch (_) {
      _privacy = const PrivacyGuard();
      privacyError =
          'Preferência não salva. Verifique a máscara antes de reiniciar.';
    } finally {
      changingPrivacy = false;
      notifyListeners();
    }
  }

  final bool _persist;
  late final FeedController feed;

  // O nome público do parâmetro fica `persist`; o campo é privado.
  // ignore: prefer_initializing_formals
  AppState({bool persist = true})
    : transactionWriter = null,
      layoutsWriter = null,
      _persist = persist {
    history = History();
    feed = FeedController(persist: persist);
    feed.onChanged = notifyListeners;
  }

  /// Estado já hidratado, sem gravar no disco. Usado pelos testes de widget.
  @visibleForTesting
  AppState.preview(
    Snapshot snapshot, {
    this.transactionWriter,
    this.layoutsWriter,
    Map<String, dynamic>? settings,
    ThemeMode mode = ThemeMode.dark,
    History? localHistory,
    DateTime Function()? now,
    FeedRuntime? feedRuntime,
    FeedGet? feedHttp,
    FeedStore? feedStore,
    bool useFeedIsolate = false,
    List<CorporateEvent>? demoEvents,
    List<PortfolioNewsItem>? demoNews,
    List<Issuer>? issuers,
  }) : _persist = false {
    history = localHistory ?? History();
    _snap = snapshot;
    loading = false;
    _local = LocalPreferences(theme: mode);
    if (settings != null) _restorePreferences(settings);
    fx = _fxFromSource(snapshot);
    quoteMsg = snapshot.source['kind'] == 'demo'
        ? 'Cotações do snapshot demo'
        : 'Cotações da carteira local';
    feed = FeedController(
      persist: false,
      store: feedStore,
      runtime: feedRuntime,
      httpGet: feedHttp,
      now: now,
      useIsolate: useFeedIsolate,
    );
    feed.onChanged = notifyListeners;
    feed.bindPreview(
      snapshot,
      demoEvents: demoEvents ?? const [],
      demoNews: demoNews ?? const [],
      issuers: issuers ?? const [],
    );
  }
  String? error;
  LocalPreferences _local = const LocalPreferences();
  ThemeMode get themeMode => _local.theme;
  Layouts _layouts = const Layouts();
  EffectivePreferences get preferences =>
      (local: _local, privacy: privacy, layouts: _layouts);
  String? preferenceError;
  // Preserve unreadable/future settings across unrelated portfolio saves.
  Map<String, dynamic>? _unreadableSettings;
  bool get canEditPreferences => _unreadableSettings == null;

  void _restorePreferences(Map<String, dynamic> settings) {
    _unreadableSettings = null;
    try {
      _local = LocalPreferences.fromSettings(settings);
    } catch (_) {
      _unreadableSettings = {'preferences': settings['preferences']};
      _local = LocalPreferences.fromSettings({'theme': settings['theme']});
      preferenceError = 'Preferências incompatíveis. Edição indisponível.';
    }
  }

  Future<void>? _layoutRead;

  Future<void> ensureLayouts() => _layoutRead ??= _readLayouts();
  Future<void> _readLayouts() async {
    try {
      _layouts = await Layouts.read();
    } catch (_) {
      _layoutRead = null;
      rethrow;
    }
  }

  Future<void> setLayouts(Layouts next) =>
      _enqueuePreference(() => _commitLayouts(next));

  Future<void> _commitLayouts(Layouts next) async {
    final checked = Layouts.decode(next.encode());
    if (checked.active != next.active) {
      throw ArgumentError('Layout desconhecido');
    }
    await _layoutRead;
    await _persistLayouts(checked);
    _layouts = checked;
    _layoutRead = Future.value();
    _revision++;
  }

  Future<void> _persistLayouts(Layouts value) =>
      layoutsWriter != null ? layoutsWriter!(value) : value.persist();

  Future<void> updatePreferences(
    LocalPreferences Function(LocalPreferences) change,
  ) => _enqueuePreference(() async {
    if (!canEditPreferences) throw StateError('Preferências incompatíveis');
    final next = change(_local)..validate();
    final writer = transactionWriter ?? (_persist ? writeState : null);
    if (writer != null) {
      final at = DateTime.now();
      await writer(_encode(s, at, next));
      savedAt = at;
    }
    _local = next;
    _revision++;
  });

  Future<void> _enqueuePreference(Future<void> Function() commit) {
    final pending = _writes.then((_) async {
      if (loading || error != null) throw StateError('Estado indisponível');
      try {
        await commit();
        preferenceError = null;
      } catch (_) {
        preferenceError = 'Preferência não salva.';
        rethrow;
      } finally {
        notifyListeners();
      }
    });
    _writes = pending.catchError((Object _) {});
    return pending;
  }

  Future<void> _resetPrivacy() async {
    if (changingPrivacy || loading || error != null) {
      throw StateError('Privacidade indisponível');
    }
    await setMasked(true);
    if (privacyError != null) throw StateError(privacyError!);
  }

  Future<void> resetPreferences(PreferenceScope scope) => switch (scope) {
    PreferenceScope.privacy => _resetPrivacy(),
    PreferenceScope.dashboard => _enqueuePreference(() async {
      await ensureLayouts();
      await _commitLayouts(Layouts('Executivo', _layouts.custom));
    }),
    PreferenceScope.appearance => updatePreferences(
      (p) => p.copyWith(theme: ThemeMode.system, density: Density.standard),
    ),
    PreferenceScope.analysis => updatePreferences(
      (p) => p.copyWith(
        clearBenchmark: true,
        window: AnalysisWindow.automatic,
        income: IncomeBasis.net,
        matrix: MatrixScale.global,
      ),
    ),
    PreferenceScope.accessibility => updatePreferences(
      (p) => p.copyWith(reduceMotion: false, textScale: 1),
    ),
  };
  double fx = 5.74;
  DateTime? fxAt, quotesAt, savedAt;
  bool refreshing = false;
  int quotesOk = 0, quotesFail = 0;
  String quoteMsg = 'Cotações do snapshot demo';
  String origin = 'Snapshot demo · Comprei no Topo';
  String workerToken = '';
  String liveStatus = '';
  String noticeHint = '';
  NoticePrefs noticePrefs = const NoticePrefs();
  Set<String> seenNoticeKeys = {};
  final Map<String, Object> _memo = {};

  T _m<T extends Object>(String k, T Function() f) =>
      _memo.putIfAbsent(k, f) as T;

  void _changed({bool persist = true}) {
    _revision++;
    _memo.clear();
    notifyListeners();
    if (persist) unawaited(save());
  }

  static DateTime? _dt(dynamic v) => v is String ? DateTime.tryParse(v) : null;

  Future<Snapshot> _initial() async => Snapshot.fromJson(
    jsonDecode(await rootBundle.loadString('assets/initial_snapshot.json'))
        as Map<String, dynamic>,
  );

  double _fxFromSource(Snapshot sn) {
    final classes = sn.source['classes'];
    double? stocksBrl;
    if (classes is List) {
      for (final c in classes) {
        if (c is Map && c['assetClass'] == 'Stocks') {
          stocksBrl = toD(c['totalValue']);
        }
      }
    }
    final usd = sn.positions
        .where((p) => p.currency == 'USD')
        .fold(0.0, (a, p) => a + p.nativeValue());
    if (stocksBrl != null && usd > 0) return stocksBrl / usd;
    return 5.4;
  }

  Future<void> load() async {
    loading = true;
    notifyListeners();
    try {
      _privacy = _persist ? await PrivacyGuard.read() : const PrivacyGuard();
    } catch (_) {
      _privacy = const PrivacyGuard();
      privacyError = 'Preferência indisponível. Máscara ativa.';
    }
    if (_persist) {
      try {
        await ensureLayouts();
      } catch (_) {
        preferenceError = 'Não foi possível ler os layouts.';
      }
    }
    bench = await Bench.load();
    try {
      final raw = await readState();
      if (raw != null) {
        final j = jsonDecode(raw) as Map<String, dynamic>;
        _snap = _readPortfolio(Map<String, dynamic>.from(j['snapshot'] as Map));
        if ((j['snapshot'] as Map)['txnVersion'] == null && _persist) {
          await backupLegacyState(raw);
        }
        final st = (j['settings'] is Map)
            ? Map<String, dynamic>.from(j['settings'])
            : <String, dynamic>{};
        _restorePreferences(st);
        fx = toD(st['fx']) ?? _fxFromSource(_snap!);
        fxAt = _dt(st['fxAt']);
        quotesAt = _dt(st['quotesAt']);
        savedAt = _dt(st['savedAt']);
        origin = (st['origin'] ?? origin).toString();
        workerToken = (st['workerToken'] ?? '').toString();
        noticePrefs = NoticePrefs.fromJson(st['notices']);
        if (quotesAt != null) {
          quoteMsg = 'Última atualização ao vivo em ${hhmm(quotesAt!)}';
        }
      }
    } catch (_) {
      error = 'Dados locais inválidos. Não foi possível abrir a carteira.';
      _snap = null;
    }
    if (_snap == null) {
      _snap = await _initial();
      fx = _fxFromSource(_snap!);
      if (error == null) await save();
    }
    if (_persist) {
      try {
        final rawNotices = await readNotices();
        if (rawNotices != null && rawNotices.trim().isNotEmpty) {
          final decoded = jsonDecode(rawNotices);
          if (decoded is Map && decoded['keys'] is List) {
            seenNoticeKeys = {
              for (final key in decoded['keys'] as List) '$key',
            };
          }
        }
      } catch (_) {
        seenNoticeKeys = {};
      }
    }
    try {
      await feed.attach(_snap!);
    } catch (_) {
      // Cache de eventos ilegível não pode impedir a abertura da carteira.
    }
    if (_persist) {
      await history.load();
      if (error == null) await history.capture(s, DateTime.now());
    }
    loading = false;
    _memo.clear();
    notifyListeners();
  }

  final Future<void> Function(String)? transactionWriter;
  final Future<void> Function(Layouts)? layoutsWriter;
  Future<void> _writes = Future.value();
  bool _mutating = false;

  String _encode(
    Snapshot snapshot,
    DateTime at, [
    LocalPreferences? candidate,
    bool clearUnreadable = false,
  ]) => jsonEncode({
    'version': 1,
    'settings': {
      'theme': (candidate ?? _local).theme.name,
      if (!clearUnreadable && _unreadableSettings != null)
        ..._unreadableSettings!
      else
        'preferences': (candidate ?? _local).toJson(),
      'fx': fx,
      'fxAt': fxAt?.toIso8601String(),
      'quotesAt': quotesAt?.toIso8601String(),
      'savedAt': at.toIso8601String(),
      'origin': origin,
      if (workerToken.isNotEmpty) 'workerToken': workerToken,
      'notices': noticePrefs.toJson(),
    },
    'snapshot': snapshot.toJson(),
  });

  Future<void> save() {
    if (!_persist) return Future.value();
    return _writes = _writes.then((_) async {
      try {
        final at = DateTime.now();
        await writeState(_encode(s, at));
        savedAt = at;
      } catch (_) {
        error = 'Falha ao salvar localmente.';
        notifyListeners();
      }
    });
  }

  // ---------- Carteira ----------
  double value(Position p) => p.valueBrl(fx);

  bool isActive(Position p) =>
      (p.quantity == null || p.quantity! > 1e-9) && value(p) > 0.009;

  List<Position> get active => _m('active', () {
    final l = s.positions.where(isActive).toList();
    l.sort((a, b) => value(b).compareTo(value(a)));
    return l;
  });

  double get total =>
      _m('total', () => active.fold(0.0, (a, p) => a + value(p)));

  List<String> get classes => _m('classes', () {
    final l = [...classOrder];
    for (final p in s.positions) {
      if (!l.contains(p.assetClass)) l.add(p.assetClass);
    }
    return l;
  });

  List<Position> inClass(String c) =>
      active.where((p) => p.assetClass == c).toList();
  double classTotal(String c) =>
      _m('ct$c', () => inClass(c).fold(0.0, (a, p) => a + value(p)));
  double classPct(String c) => total > 0 ? classTotal(c) / total * 100 : 0;
  double classTarget(String c) {
    for (final t in s.classTargets) {
      if (t.assetClass == c) return t.targetPercent;
    }
    return 0;
  }

  double assetPct(Position p) => total > 0 ? value(p) / total * 100 : 0;
  bool shouldBuy(Position p) =>
      p.idealPercent > 0 && assetPct(p) < p.idealPercent;

  static const _srcLabel = {
    'Ações': 'acoes_br',
    'FIIs': 'fiis',
    'Stocks': 'stocks_eua',
    'Renda Fixa': 'renda_fixa',
    'Outros': 'previdencia',
    'Tesouro Direto': 'tesouro',
    'BDRs': 'bdrs',
    'Criptomoedas': 'cripto',
  };
  Map<String, dynamic>? _srcClass(String c) {
    final l = s.source['classes'];
    if (l is! List) return null;
    for (final e in l) {
      if (e is Map && _srcLabel[e['assetClass']] == c) {
        return Map<String, dynamic>.from(e);
      }
    }
    return null;
  }

  double classCost(String c) =>
      _m('cc$c', () => inClass(c).fold(0.0, (a, p) => a + p.costBrl(fx)));

  /// Variação da classe (somente preço) = valor atual / custo − 1.
  double? classVariation(String c) {
    final cost = classCost(c);
    if (cost <= 0) return null;
    return (classTotal(c) / cost - 1) * 100;
  }

  /// Rentabilidade da classe: retorno do snapshot, ajustado pelo movimento de preço ao vivo.
  double? classReturn(String c) {
    final src = _srcClass(c);
    final r = toD(src?['returnPercent']);
    final v0 = toD(src?['variationPercent']);
    final v = classVariation(c);
    if (r != null) return (v != null && v0 != null) ? r + (v - v0) : r;
    return _weightedReturn(inClass(c));
  }

  double? _weightedReturn(List<Position> ps) {
    double cost = 0, gain = 0;
    for (final p in ps) {
      final r = p.totalReturn;
      if (r == null) continue;
      final c = p.costBrl(fx);
      cost += c;
      gain += c * r / 100;
    }
    return cost > 0 ? gain / cost * 100 : null;
  }

  double get totalCost =>
      _m('tcost', () => active.fold(0.0, (a, p) => a + p.costBrl(fx)));

  /// Variação da carteira (somente preço).
  double get totalVariation =>
      totalCost > 0 ? (total / totalCost - 1) * 100 : 0;

  /// Rentabilidade total da carteira: média ponderada pelo custo do retorno de cada ativo
  /// no snapshot (inclui proventos recebidos e ganhos realizados).
  double get totalReturn => _m('tret', () => _weightedReturn(active) ?? 0);

  /// Rentabilidade da série de referência desde Mar/2020, quando o benchmark está embarcado.
  double get officialReturn => bench?.total ?? totalReturn;
  double? get return12m => bench?.r12;

  double get patProgress =>
      s.portfolio.targetPatrimony > 0 ? total / s.portfolio.targetPatrimony : 0;

  // ---------- Proventos ----------
  List<MonthTotal> get monthsSorted => _m('ms', () {
    final l = [...s.monthly];
    l.sort((a, b) => a.key.compareTo(b.key));
    return l;
  });

  List<MonthTotal> get last12 => _m('l12', () {
    final now = DateTime.now();
    final k = now.year * 12 + now.month;
    final upto = monthsSorted.where((m) => m.key <= k).toList();
    return upto.length <= 12 ? upto : upto.sublist(upto.length - 12);
  });

  double get div12 => _m('d12', () => last12.fold(0.0, (a, m) => a + m.total));
  double get divAvg => div12 / 12;
  double get divAll =>
      _m('dall', () => s.monthly.fold(0.0, (a, m) => a + m.total));
  List<int> get years => _m(
    'years',
    () => (s.monthly.map((m) => m.year).toSet().toList()..sort()),
  );
  double yearTotal(int y) =>
      s.monthly.where((m) => m.year == y).fold(0.0, (a, m) => a + m.total);
  double monthTotal(int y, int mo) => s.monthly
      .where((m) => m.year == y && m.month == mo)
      .fold(0.0, (a, m) => a + m.total);
  double get maxMonth =>
      _m('mm', () => s.monthly.fold(0.0, (a, m) => math.max(a, m.total)));
  List<double> get yearlyCumulative => _m('ycum', () {
    double acc = 0;
    return years.map((y) => acc += yearTotal(y)).toList();
  });
  double get divProgress => s.portfolio.targetMonthlyDividends > 0
      ? divAvg / s.portfolio.targetMonthlyDividends
      : 0;

  // ---------- Evolução (aportes líquidos acumulados) ----------
  List<MapEntry<DateTime, double>> get investedSeries => _m('inv', () {
    final deltas = <int, double>{};
    for (final t in s.transactions) {
      final d = DateTime.tryParse(t.date);
      if (d == null) continue;
      if (!t.external) continue;
      final amt = t.externalBrl;
      if (amt == null) return <MapEntry<DateTime, double>>[];
      final k = d.year * 12 + d.month - 1;
      deltas[k] = (deltas[k] ?? 0) + amt;
    }
    if (deltas.isEmpty) return <MapEntry<DateTime, double>>[];
    final keys = deltas.keys.toList()..sort();
    final now = DateTime.now();
    final end = math.max(keys.last, now.year * 12 + now.month - 1);
    double acc = 0;
    final out = <MapEntry<DateTime, double>>[];
    for (var k = keys.first; k <= end; k++) {
      acc += deltas[k] ?? 0;
      out.add(MapEntry(DateTime(k ~/ 12, k % 12 + 1), acc));
    }
    return out;
  });

  // ---------- Lançamentos ----------
  List<Txn> get txnsDesc => _m('txd', () {
    final l = s.transactions.where((t) => t.isTrade).toList();
    l.sort((a, b) => b.date.compareTo(a.date));
    return l;
  });
  List<Txn> txnsOf(String ticker) =>
      txnsDesc.where((t) => t.ticker == ticker).toList();
  List<Dividend> divsOf(String ticker) =>
      s.dividends.where((d) => d.ticker == ticker).toList()
        ..sort((a, b) => b.payDate.compareTo(a.payDate));
  List<String> get allTickers => _m('tick', () {
    final set = <String>{
      ...s.positions.map((p) => p.ticker),
      ...s.transactions.where((t) => t.isTrade).map((t) => t.ticker),
    };
    return set.toList()..sort();
  });
  String? classOfTicker(String t) {
    for (final p in s.positions) {
      if (p.ticker == t) return p.assetClass;
    }
    for (final x in s.transactions) {
      if (x.ticker == t) return x.assetClass;
    }
    return null;
  }

  // Legacy callers expect immediate updates in memory-only previews.
  void addTransaction(Txn t) {
    unawaited(
      _commit(null, t, compatibility: true).catchError((Object _) {
        error = 'Não foi possível registrar a movimentação.';
        notifyListeners();
      }),
    );
  }

  Future<void> createTransaction(Txn t) => _commit(null, t);
  Future<void> editTransaction(String id, Txn replacement) =>
      _commit(id, replacement);
  Future<void> deleteTransaction(String id) => _commit(id, null);

  Future<void> _commit(
    String? id,
    Txn? input, {
    bool compatibility = false,
  }) async {
    if (_mutating || refreshing || loading || error != null) {
      throw StateError('Carteira indisponível.');
    }
    _mutating = true;
    try {
      final draft = Snapshot.fromJson(s.toJson());
      final rows = draft.transactions;
      final index = id == null
          ? rows.length
          : rows.indexWhere((t) => t.id == id);
      if (index < 0) throw StateError('Movimentação ausente.');
      final old = id == null ? null : rows.removeAt(index);
      if (old?.legacy == true) {
        throw StateError('Histórico sem posição inicial comprovada.');
      }
      if (input != null) {
        if (input.id.isNotEmpty && id != null && input.id != id) {
          throw StateError('Identidade divergente.');
        }
        while (rows.any((t) => t.id == 'local-${draft.nextTxn}')) {
          draft.nextTxn++;
        }
        final next = Txn.fromJson({
          ...input.toJson(),
          'id':
              id ?? (input.id.isEmpty ? 'local-${draft.nextTxn++}' : input.id),
          'source': input.source ?? old?.source ?? 'App Comprei no Topo',
          'legacy': false,
        });
        next.validate();
        if (rows.any((r) => r.id == next.id || r.sameMovement(next)) ||
            next.overlapsDividend(draft.dividends)) {
          throw StateError('Movimentação repetida ou conflitante.');
        }
        rows.insert(index, next);
      }
      final touched = {
        if (old?.isTrade == true) old!.ticker,
        if (input?.isTrade == true) input!.ticker,
      };
      for (final (i, p) in s.positions.indexed) {
        if (!touched.contains(p.ticker)) draft.positions[i] = p;
      }
      for (final ticker in touched) {
        _replay(draft, ticker, compatibility);
      }

      final writer = transactionWriter ?? (_persist ? writeState : null);
      if (writer != null) {
        final at = DateTime.now();
        final pending = _writes.then((_) async {
          await writer(_encode(draft, at));
          savedAt = at;
          _publish(draft, touched);
        });
        _writes = pending.catchError((Object _) {});
        await pending;
      } else {
        _publish(draft, touched);
      }
    } finally {
      _mutating = false;
    }
  }

  void _publish(Snapshot draft, Set<String> touched) {
    // Preserve Position references held by existing presentation consumers.
    final previous = {for (final p in s.positions) p.ticker: p};
    s.positions = [
      for (final p in draft.positions)
        if (previous[p.ticker] case final Position existing
            when touched.contains(p.ticker))
          existing
            ..quantity = p.quantity
            ..averagePrice = p.averagePrice
            ..balance = p.balance
            ..currentPrice = p.currentPrice
            ..marketValue = p.marketValue
        else
          p,
    ];
    s.transactions = draft.transactions;
    s.nextTxn = draft.nextTxn;
    s.opening
      ..clear()
      ..addAll(draft.opening);
    _changed(persist: false);
  }

  Snapshot _readPortfolio(Map<String, dynamic> json) {
    final snapshot = Snapshot.fromJson(json);
    if (snapshot.opening.isEmpty) return snapshot;
    final check = Snapshot.fromJson(snapshot.toJson());
    for (final ticker in snapshot.opening.keys) {
      final live = snapshot.positions
          .where((p) => p.ticker == ticker)
          .singleOrNull;
      final base = snapshot.opening[ticker];
      if (live == null ||
          (base != null &&
              (base.ticker != ticker ||
                  base.currency != live.currency ||
                  base.assetClass != live.assetClass))) {
        throw const FormatException('Posição inicial incompatível.');
      }
      // The original addTransaction API floors oversales at zero.
      _replay(check, ticker, true);
      final rebuilt = check.positions
          .where((p) => p.ticker == ticker)
          .singleOrNull;
      if (rebuilt == null ||
          rebuilt.quantity != live.quantity ||
          rebuilt.balance != live.balance ||
          rebuilt.averagePrice != live.averagePrice) {
        throw const FormatException('Posição divergente do histórico.');
      }
    }
    return snapshot;
  }

  void _replay(Snapshot draft, String ticker, bool compatibility) {
    final matches = draft.positions.where((p) => p.ticker == ticker);
    final live = matches.isEmpty ? null : matches.single;
    final base = draft.opening.putIfAbsent(
      ticker,
      () => live == null ? null : Position.fromJson(live.toJson()),
    );
    final trades =
        draft.transactions.indexed
            .where((e) => !e.$2.legacy && e.$2.isTrade && e.$2.ticker == ticker)
            .toList()
          ..sort((a, b) {
            final cmp = a.$2.date.compareTo(b.$2.date);
            return cmp == 0 ? a.$1.compareTo(b.$1) : cmp;
          });
    if (trades.isEmpty) draft.opening.remove(ticker);
    if (trades.isEmpty && base == null) {
      draft.positions.remove(live);
      return;
    }
    final p =
        live ??
        Position(
          ticker: ticker,
          assetClass: trades.first.$2.assetClass,
          currency: trades.first.$2.currency,
          note: 10,
          idealPercent: 0,
        );
    if (live == null) draft.positions.add(p);
    p.quantity = base?.quantity;
    p.averagePrice = base?.averagePrice;
    p.balance = base?.balance;
    for (final (_, t) in trades) {
      if (p.assetClass != t.assetClass || p.currency != t.currency) {
        throw StateError('Ativo incompatível.');
      }
      if (p.balanceClass) {
        if (base != null && p.balance == null) {
          throw StateError('Saldo desconhecido.');
        }
        final amount = (p.balance ?? 0) + (t.isBuy ? t.total : -t.total);
        if (!compatibility && amount < -1e-9) {
          throw StateError('Saldo insuficiente.');
        }
        p.balance = math.max(0, amount);
      } else {
        if (base != null && p.quantity == null) {
          throw StateError('Quantidade desconhecida.');
        }
        final q = p.quantity ?? 0;
        final n = q + (t.isBuy ? t.quantity : -t.quantity);
        if (!compatibility && n < -1e-9) {
          throw StateError('Quantidade insuficiente.');
        }
        if (t.isBuy) {
          p.averagePrice = q == 0
              ? t.unitPrice
              : p.averagePrice == null
              ? null
              : (q * p.averagePrice! + t.total) / n;
        }
        p.quantity = math.max(0, n);
        p.currentPrice ??= t.unitPrice;
      }
    }
    if (!p.balanceClass &&
        p.marketValue != null &&
        p.currentPrice != null &&
        p.quantity != null) {
      p.marketValue = p.quantity! * p.currentPrice!;
    }
  }

  // ---------- Aporte inteligente ----------
  List<AporteItem> aporte(double amount) {
    if (amount <= 0) return [];
    final t = total + amount;
    final c = <MapEntry<Position, double>>[];
    for (final p in s.positions) {
      if (p.idealPercent <= 0) continue;
      if (p.quantity != null && p.quantity! <= 1e-9) continue;
      if (!shouldBuy(p)) continue;
      final def = p.idealPercent / 100 * t - value(p);
      if (def > 0) c.add(MapEntry(p, def));
    }
    c.sort((a, b) => b.value.compareTo(a.value));
    final top = c.take(8).toList();
    final sum = top.fold(0.0, (a, e) => a + e.value);
    if (sum <= 0) return [];
    final scale = math.min(1.0, amount / sum);
    return top
        .map((e) {
          final p = e.key;
          var amt = e.value * scale;
          double? shares;
          if (p.usesQuote && (p.currentPrice ?? 0) > 0) {
            final priceBrl = p.currentPrice! * (p.currency == 'USD' ? fx : 1);
            final fractional = p.currency == 'USD' || p.assetClass == 'cripto';
            shares = fractional
                ? amt / priceBrl
                : (amt / priceBrl).floorToDouble();
            if (!fractional) amt = shares * priceBrl;
          }
          return AporteItem(p, amt, shares, p.idealPercent - assetPct(p));
        })
        .where((i) => i.amount > 0.5)
        .toList();
  }

  // ---------- Cotações ao vivo (Yahoo Finance) ----------
  static String? yahooSymbol(Position p) => AppStateSymbol.yahoo(p);

  Future<void> checkDailyCapture() async {
    if (!loading &&
        !refreshing &&
        error == null &&
        history.pending(DateTime.now())) {
      await history.capture(s, DateTime.now());
    }
  }

  Future<void> refreshQuotes() => _refresh(false);
  Future<void> manualCapture() => _refresh(true);

  Future<void> _refresh(bool manual) async {
    if (refreshing || _mutating) return;
    refreshing = true;
    quoteMsg = 'Atualizando cotações (Yahoo Finance)…';
    notifyListeners();
    if (manual &&
        !s.positions.any(
          (p) => p.currency == 'USD' || AppStateSymbol.yahoo(p) != null,
        )) {
      await history.capture(s, DateTime.now(), manual: true);
      quoteMsg = "Sem ativos cotáveis ou câmbio necessário.";
      refreshing = false;
      _changed(persist: false);
      return;
    }
    final before = s;
    final start = DateTime.now();
    try {
      final input = jsonEncode(s.toJson());
      final copy = Snapshot.fromJson(jsonDecode(input));
      final result = await refreshQuoteBatch(
        positions: copy.positions,
        isWeb: kIsWeb,
        workerUrl: s.workerUrl,
        workerToken: workerToken,
        transport: httpQuoteTransport,
      );
      if (before != s || input != jsonEncode(s.toJson())) {
        quoteMsg = 'Carteira alterada. Atualize novamente.';
        return;
      }
      for (final (i, p) in copy.positions.indexed) {
        s.positions[i].currentPrice = p.currentPrice;
        s.positions[i].dayChangePct = p.dayChangePct;
      }
      if (result.fx != null) {
        fx = result.fx!;
        fxAt = DateTime.now();
      }
      quotesOk = result.ok;
      quotesFail = result.fail;
      quoteMsg = result.message;
      if (result.ok > 0) quotesAt = DateTime.now();
      if (workerBase(s.workerUrl).isNotEmpty) liveStatus = result.message;
      final now = DateTime.now();
      if (isoDate(start) == isoDate(now) &&
          start.timeZoneOffset == now.timeZoneOffset) {
        await history.capture(copy, now, result: result, manual: manual);
      } else {
        quoteMsg = 'Data local alterada. Atualize novamente.';
      }
    } catch (_) {
      quoteMsg = 'Falha na atualização. Captura não salva.';
    } finally {
      refreshing = false;
      _changed();
    }
  }

  // ---------- Backup ----------
  String exportJson() => const JsonEncoder.withIndent('  ').convert(s.toJson());

  String exportBackupJson({DateTime? exportedAt}) {
    if (loading || error != null || _snap == null) {
      throw StateError('Carteira indisponível.');
    }
    return encodeVersionedBackup(
      snapshot: s,
      layouts: _layouts,
      preferences: canEditPreferences ? _local : null,
      historyBackupJson: history.ready ? history.backup() : null,
      exportedAt: exportedAt,
    );
  }

  DataImportPreview previewDataImport(String raw, DataImportMode mode) {
    if (loading || error != null || _snap == null) {
      throw StateError('Carteira indisponível.');
    }
    return buildDataImportPreview(
      raw: raw,
      mode: mode,
      currentSnapshot: s,
      history: history,
      privacy: privacy,
      stateRevision: _revision,
      readPortfolio: _readPortfolio,
    );
  }

  Future<DataImportResult> commitDataImport(
    DataImportPreview preview, {
    required bool confirmed,
    String? expectedDigest,
  }) async {
    if (!confirmed) {
      throw StateError('Confirmação explícita obrigatória.');
    }
    if (expectedDigest != null && expectedDigest != preview.contentDigest) {
      throw StateError('Conteúdo divergente da prévia.');
    }
    if (!preview.valid) {
      throw StateError('Prévia inválida.');
    }
    final plan = planForPreview(preview);
    if (plan == null) {
      throw StateError('Prévia sem plano válido.');
    }
    if (_mutating || refreshing || loading || error != null || _snap == null) {
      throw StateError('Carteira indisponível.');
    }
    _mutating = true;
    try {
      late DataImportResult result;
      final pending = _writes.then((_) async {
        if (loading || error != null || refreshing || _snap == null) {
          throw StateError('Carteira indisponível.');
        }
        final currentHistoryFp = history.ready
            ? contentDigestOf(history.backup())
            : null;
        if (preview.stateRevision != _revision ||
            plan.historyFingerprint != currentHistoryFp) {
          throw StateError('Revisão obsoleta. Refaça a prévia.');
        }

        if (preview.mode == DataImportMode.mergeHistory) {
          final hp = plan.historyPreview;
          if (hp == null || !history.ready || history.busy) {
            throw StateError('Histórico local indisponível.');
          }
          await history.restore(hp);
          if (!history.status.startsWith('Adicionadas:')) {
            throw StateError(history.status);
          }
          _revision++;
          notifyListeners();
          result = DataImportResult(
            mode: preview.mode,
            revision: _revision,
            addedHistory: hp.add.length,
            duplicateHistory: hp.same.length,
            conflictHistory: hp.conflict.length,
            policies: preview.policies,
            summary: preview.summaryFor(privacy),
          );
          return;
        }

        if (plan.historyPreview != null && (!history.ready || history.busy)) {
          throw StateError('Histórico local indisponível.');
        }

        final nextSnap = _readPortfolio(
          Map<String, dynamic>.from(plan.snapshotJson!),
        );
        final nextLocal = plan.preferences ?? _local;
        final nextLayouts = plan.layouts;
        final at = DateTime.now();
        final nextFx = _fxFromSource(nextSnap);
        final nextOrigin = preview.mode == DataImportMode.restoreBackup
            ? 'Backup restaurado em ${hhmm(at)}'
            : 'JSON importado em ${hhmm(at)}';
        final nextQuoteMsg = preview.mode == DataImportMode.restoreBackup
            ? 'Cotações do backup restaurado'
            : 'Cotações do snapshot importado';

        final writer = transactionWriter ?? (_persist ? writeState : null);
        final prevStateEncoded = writer != null
            ? _encode(s, savedAt ?? at, _local)
            : null;
        final prevLayouts = _layouts;
        var stateWritten = false;
        var layoutsWritten = false;

        try {
          if (writer != null) {
            final encoded = jsonEncode({
              'version': 1,
              'settings': {
                'theme': nextLocal.theme.name,
                if (plan.preferences == null && _unreadableSettings != null)
                  ..._unreadableSettings!
                else
                  'preferences': nextLocal.toJson(),
                'fx': nextFx,
                'fxAt': fxAt?.toIso8601String(),
                'quotesAt': null,
                'savedAt': at.toIso8601String(),
                'origin': nextOrigin,
                if (workerToken.isNotEmpty) 'workerToken': workerToken,
                'notices': noticePrefs.toJson(),
              },
              'snapshot': nextSnap.toJson(),
            });
            await writer(encoded);
            stateWritten = true;
          }

          if (nextLayouts != null) {
            await _layoutRead;
            await _persistLayouts(nextLayouts);
            layoutsWritten = true;
          }

          if (plan.historyPreview != null) {
            await history.restore(plan.historyPreview!);
            if (!history.status.startsWith('Adicionadas:')) {
              throw StateError(history.status);
            }
          }
        } catch (_) {
          if (layoutsWritten) {
            try {
              await _persistLayouts(prevLayouts);
            } catch (_) {}
          }
          if (stateWritten && writer != null && prevStateEncoded != null) {
            try {
              await writer(prevStateEncoded);
            } catch (_) {}
          }
          rethrow;
        }

        _snap = nextSnap;
        if (plan.preferences != null) {
          _local = plan.preferences!;
          _unreadableSettings = null;
          preferenceError = null;
        }
        if (nextLayouts != null) {
          _layouts = nextLayouts;
          _layoutRead = Future.value();
        }
        fx = nextFx;
        quotesAt = null;
        quoteMsg = nextQuoteMsg;
        origin = nextOrigin;
        if (writer != null) savedAt = at;
        feed.dropAndReload(nextSnap);
        clearNoticeKeys();
        _revision++;
        _memo.clear();
        notifyListeners();

        final hp = plan.historyPreview;
        result = DataImportResult(
          mode: preview.mode,
          revision: _revision,
          addedHistory: hp?.add.length ?? 0,
          duplicateHistory: hp?.same.length ?? preview.duplicates,
          conflictHistory: hp?.conflict.length ?? preview.conflicts,
          policies: preview.policies,
          summary: preview.summaryFor(privacy),
        );
      });
      _writes = pending.catchError((Object _) {});
      await pending;
      return result;
    } finally {
      _mutating = false;
    }
  }

  String importJson(String raw) {
    if (_mutating) throw StateError("Gravação em curso.");
    final j = jsonDecode(raw);
    if (j is! Map) throw const FormatException('O JSON precisa ser um objeto.');
    final sn = _readPortfolio(Map<String, dynamic>.from(j));
    _snap = sn;
    fx = _fxFromSource(sn);
    quotesAt = null;
    quoteMsg = 'Cotações do snapshot importado';
    origin = 'JSON importado em ${hhmm(DateTime.now())}';
    feed.dropAndReload(sn);
    clearNoticeKeys();
    _changed();
    return '${sn.positions.length} posições · ${sn.transactions.length} lançamentos · ${sn.dividends.length} proventos';
  }

  Future<void> restoreInitial() async {
    if (_mutating) throw StateError("Gravação em curso.");
    _snap = await _initial();
    fx = _fxFromSource(_snap!);
    quotesAt = null;
    fxAt = null;
    quoteMsg = 'Cotações do snapshot demo';
    origin = 'Snapshot demo · Comprei no Topo (restaurado)';
    await feed.onPortfolioReplaced(_snap!);
    clearNoticeKeys();
    _changed();
  }

  Future<void> refreshFeed({
    bool rest = false,
    bool previousYear = false,
    bool allowMeteredLarge = false,
    bool scheduled = false,
  }) async {
    final clock = feed.clock;
    final message = await feed.refresh(
      snapshot: s,
      isActive: isActive,
      valueBrl: value,
      manual: !scheduled,
      rest: rest,
      documentsOnly: previousYear,
      allowMeteredLarge: allowMeteredLarge,
      scheduled: scheduled,
      workerToken: workerToken,
      year: previousYear ? saoPauloWall(clock).year - 1 : null,
    );
    if (workerBase(s.workerUrl).isNotEmpty) liveStatus = message;
    if (!scheduled && noticePrefs.master) {
      for (final event in feed.cachedEvents) {
        if (event.isDocument()) seenNoticeKeys.add(eventIdentity(event));
      }
      await persistNoticeKeys();
    }
  }

  void clearNoticeKeys() {
    seenNoticeKeys.clear();
    if (_persist) unawaited(clearNotices());
  }

  Future<void> persistNoticeKeys() async {
    if (!_persist) return;
    await writeNotices(jsonEncode({'keys': seenNoticeKeys.toList()}));
  }

  void setWorker({required String url, required String token}) {
    final accepted = acceptedWorkerUrl(url);
    if (accepted == null) {
      liveStatus = 'O endereço precisa ser https, sem usuário e senha na URL.';
      notifyListeners();
      return;
    }
    s.workerUrl = accepted;
    workerToken = token.trim();
    liveStatus = accepted.isEmpty
        ? workerOffMessage
        : (workerToken.isEmpty ? missingWorkerTokenMessage : liveStatus);
    _changed();
  }

  void setNoticePrefs(NoticePrefs prefs) {
    noticePrefs = prefs;
    _changed();
  }

  void setTheme(ThemeMode m) {
    unawaited(
      updatePreferences((p) => p.copyWith(theme: m)).catchError((Object _) {
        // Legacy callbacks return void. The observable error is set by the queue.
      }),
    );
  }

  void updateGoals({
    double? patrimony,
    double? dividends,
    double? contribution,
  }) {
    if (patrimony != null) s.portfolio.targetPatrimony = patrimony;
    if (dividends != null) s.portfolio.targetMonthlyDividends = dividends;
    if (contribution != null) s.portfolio.monthlyContribution = contribution;
    _changed();
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);
  static AppState of(BuildContext c) =>
      c.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
