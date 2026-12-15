import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;

import 'cvm_ipe.dart';
import 'events_projection.dart';
import 'fii_cvm.dart';
import 'issuer_map.dart';
import 'models.dart';
import 'network_kind.dart';
import 'news_rss.dart';
import 'storage.dart';
import 'worker_config.dart';

const feedUserAgent = 'Mozilla/5.0 (Linux; Android 14) CompreiNoTopo/1.0';

enum FeedRuntime { android, web }

class FeedResponse {
  final int statusCode;
  final List<int> bodyBytes;
  final Map<String, String> headers;
  const FeedResponse(
    this.statusCode,
    this.bodyBytes, {
    this.headers = const {},
  });

  String get text => utf8.decode(bodyBytes, allowMalformed: true);

  String header(String name) {
    for (final entry in headers.entries) {
      if (entry.key.toLowerCase() == name.toLowerCase()) return entry.value;
    }
    return '';
  }
}

typedef FeedGet = Future<FeedResponse> Function(
  Uri uri,
  Map<String, String> headers,
);

Future<FeedResponse> defaultFeedGet(
  Uri uri,
  Map<String, String> headers,
) async {
  final response = await http
      .get(uri, headers: headers)
      .timeout(const Duration(seconds: 25));
  return FeedResponse(
    response.statusCode,
    response.bodyBytes,
    headers: response.headers,
  );
}

abstract class FeedStore {
  Future<String?> read();
  Future<void> write(String data);
  Future<void> clear();
}

class DiskFeedStore implements FeedStore {
  @override
  Future<String?> read() => readFeed();

  @override
  Future<void> write(String data) => writeFeed(data);

  @override
  Future<void> clear() => clearFeed();
}

class MemoryFeedStore implements FeedStore {
  String? raw;

  @override
  Future<String?> read() async => raw;

  @override
  Future<void> write(String data) async => raw = data;

  @override
  Future<void> clear() async => raw = null;
}

class FeedController extends ChangeNotifier {
  FeedController({
    bool persist = true,
    FeedStore? store,
    this.runtime,
    FeedGet? httpGet,
    DateTime Function()? now,
    this.useIsolate = true,
    this.unmeteredCheck,
  }) : _store = store ?? (persist ? DiskFeedStore() : MemoryFeedStore()),
       _httpGet = httpGet ?? defaultFeedGet,
       _now = now ?? DateTime.now;

  final FeedStore _store;
  final FeedRuntime? runtime;
  final FeedGet _httpGet;
  final DateTime Function() _now;
  final bool useIsolate;

  /// Teste injeta Wi-Fi ou rede móvel. Em produção, o plugin de conectividade.
  final Future<bool> Function()? unmeteredCheck;

  VoidCallback? onChanged;

  Snapshot? _snap;
  List<Issuer> issuers = const [];
  List<CorporateEvent> demoEvents = const [];
  List<PortfolioNewsItem> demoNews = const [];
  List<CorporateEvent> cachedEvents = const [];
  List<PortfolioNewsItem> cachedNews = const [];
  DateTime? cvmFetchedAt;
  DateTime? fiiFetchedAt;
  DateTime? registroFetchedAt;
  String? ipeEtag;
  String? eventualEtag;
  String? informeMensalEtag;
  String? informeTrimestralEtag;
  String? registroEtag;
  final Map<String, DateTime> newsFetchedAt = {};
  String status = '';
  bool refreshing = false;
  bool largeFileSkipped = false;
  Future<void> _tail = Future<void>.value();

  Future<void> get settled => _tail;

  DateTime get clock => _now();

  bool get isWeb => runtime != null ? runtime == FeedRuntime.web : kIsWeb;

  bool get isDemo => _snap?.source['kind'] == 'demo';

  bool get showDemoEvents =>
      isDemo &&
      !cachedEvents.any(
        (event) =>
            event.source == 'cvm-ipe' ||
            event.source == 'cvm-fii' ||
            event.source == 'cvm-fii-informe',
      );

  bool get showDemoNews => isDemo && cachedNews.isEmpty;

  void bindPreview(
    Snapshot snapshot, {
    List<CorporateEvent> demoEvents = const [],
    List<PortfolioNewsItem> demoNews = const [],
    List<Issuer> issuers = const [],
  }) {
    _snap = snapshot;
    this.demoEvents = demoEvents;
    this.demoNews = demoNews;
    this.issuers = issuers;
  }

  Future<void> attach(Snapshot snapshot) async {
    _snap = snapshot;
    try {
      issuers = await IssuerCatalog.load();
    } catch (_) {
      issuers = const [];
    }
    await _readCache();
    await _loadFixturesIfNeeded();
    _notify();
  }

  Future<void> onPortfolioReplaced(Snapshot snapshot) async {
    _snap = snapshot;
    _clearMemory();
    try {
      await _store.clear();
    } catch (_) {}
    await _loadFixturesIfNeeded();
    _notify();
  }

  /// Limpa o cache na hora. A gravação e a demo, se for o caso, terminam em [settled].
  void dropAndReload(Snapshot snapshot) {
    _snap = snapshot;
    _clearMemory();
    _tail = _replace(snapshot);
    _notify();
  }

  Future<void> _replace(Snapshot snapshot) async {
    try {
      await _store.clear();
    } catch (_) {}
    if (!identical(_snap, snapshot)) return;
    await _loadFixturesIfNeeded();
    _notify();
  }

  void _clearMemory() {
    cachedEvents = const [];
    cachedNews = const [];
    cvmFetchedAt = null;
    fiiFetchedAt = null;
    registroFetchedAt = null;
    ipeEtag = null;
    eventualEtag = null;
    informeMensalEtag = null;
    informeTrimestralEtag = null;
    registroEtag = null;
    largeFileSkipped = false;
    newsFetchedAt.clear();
    demoEvents = const [];
    demoNews = const [];
    status = '';
  }

  List<CorporateEvent> agendaFor(Set<String> activeTickers) {
    final extras = <CorporateEvent>[
      if (showDemoEvents) ...demoEvents,
      ...cachedEvents.where((event) => event.source != 'snapshot'),
    ];
    return dedupEvents([
      ...projectDividends(_snap?.dividends ?? const []),
      ...extras,
    ]).where((event) => activeTickers.contains(event.ticker)).toList();
  }

  List<PortfolioNewsItem> newsFor(Set<String> activeTickers) {
    final source = showDemoNews ? demoNews : cachedNews;
    final items = source.where((item) {
      if (!activeTickers.contains(item.ticker)) return false;
      return mentionsAsset(
        item.title,
        item.summary,
        item.ticker,
        shortNameOf(item.ticker, issuers),
      );
    });
    final unique = dedupNews(items);
    unique.sort((a, b) => b.publishedAt.compareTo(a.publishedAt));
    return unique;
  }

  String _workerBase = '';
  String _workerToken = '';
  bool _meteredOverride = false;
  bool _scheduledJob = false;
  int? _workerHalt;

  Future<String> refresh({
    required Snapshot snapshot,
    required bool Function(Position position) isActive,
    required double Function(Position position) valueBrl,
    bool manual = true,
    bool rest = false,
    bool documentsOnly = false,
    bool allowMeteredLarge = false,
    bool scheduled = false,
    String workerToken = '',
    int? year,
  }) async {
    if (refreshing) return status;
    _snap = snapshot;
    refreshing = true;
    largeFileSkipped = false;
    _workerHalt = null;
    _workerBase = workerBase(snapshot.workerUrl);
    _workerToken = workerToken.trim();
    _meteredOverride = allowMeteredLarge && !scheduled;
    _scheduledJob = scheduled;
    if (scheduled) documentsOnly = true;
    final messages = <String>[];
    _notify();
    try {
      if (_workerBase.isNotEmpty && _workerToken.isEmpty) {
        status = missingWorkerTokenMessage;
        return status;
      }
      if (isWeb && _workerBase.isEmpty) {
        status = webFeedBlockedMessage;
        return status;
      }
      final ranked = rankedNewsPositions(
        positions: snapshot.positions,
        isActive: isActive,
        valueBrl: valueBrl,
      );
      final batch = newsBatch(ranked, rest: rest);
      final now = clock;
      final docYear = year ?? saoPauloWall(now).year;
      if (!rest) {
        messages.add(
          await _refreshCvm(snapshot, isActive, docYear, manual, now),
        );
        if (_workerHalt == null) {
          messages.add(
            await _refreshFii(snapshot, isActive, docYear, manual, now),
          );
        }
      }
      if (!documentsOnly && _workerHalt == null) {
        messages.add(await _refreshNews(batch, manual, now));
      }
      if (_workerHalt == 401) messages.add(quoteUnauthorizedMessage);
      if (_workerHalt == 429) messages.add(quoteRateLimitMessage);
      await _writeCache();
      status = messages.where((message) => message.isNotEmpty).join(' ');
      return status;
    } finally {
      refreshing = false;
      _notify();
    }
  }

  bool get _usingWorker => _workerBase.isNotEmpty && _workerToken.isNotEmpty;

  Future<bool> _unmetered() async {
    if (_meteredOverride) return true;
    final injected = unmeteredCheck;
    if (injected != null) return injected();
    return deviceIsUnmetered();
  }

  Future<FeedResponse> _workerGet(
    String path,
    Map<String, String> query, {
    String? etag,
    String accept = '*/*',
  }) {
    return _httpGet(
      workerUri(_workerBase, path, query),
      workerHeaders(_workerToken, etag: etag, accept: accept),
    );
  }

  void _noteHalt(FeedResponse response) {
    if (response.statusCode == 401 || response.statusCode == 429) {
      _workerHalt = response.statusCode;
    }
  }

  Future<String> _refreshCvm(
    Snapshot snapshot,
    bool Function(Position position) isActive,
    int year,
    bool manual,
    DateTime now,
  ) async {
    if (!manual && withinTtl(cvmFetchedAt, now, cvmTtl)) return '';
    final equity = <String, String>{};
    for (final position in snapshot.positions) {
      if (!isActive(position) || position.assetClass != 'acoes_br') continue;
      equity[position.ticker] = position.assetClass;
    }
    final missing = unmappedEquityTickers(equity.keys, issuers);
    final mapped = equity.keys
        .where((ticker) => !missing.contains(ticker))
        .toList();
    if (mapped.isEmpty) {
      if (missing.isEmpty) return '';
      return 'Sem cadastro CVM para ${missing.join(', ')}.';
    }
    try {
      final response = await _fetchIpe(year);
      if (_workerHalt != null) return '';
      if (response.statusCode == 0) return '';
      if (response.statusCode == 304) return ipeUnchangedMessage;
      if (response.statusCode != 200) {
        throw StateError('HTTP ${response.statusCode}');
      }
      final tag = response.header('etag');
      if (tag.isNotEmpty) ipeEtag = tag;
      final parsed = await _parseZip(response.bodyBytes, equity, year);
      final kept = cachedEvents
          .where(
            (event) =>
                event.source != 'cvm-ipe' ||
                (event.batch.isNotEmpty && event.batch != 'cvm-$year'),
          )
          .toList();
      cachedEvents = dedupEvents([...kept, ...parsed]);
      cvmFetchedAt = now;
      if (missing.isEmpty) return 'Documentos CVM de $year atualizados.';
      return 'Documentos CVM de $year atualizados. Sem cadastro CVM para ${missing.join(', ')}.';
    } catch (_) {
      return cvmKeptMessage;
    }
  }

  Future<FeedResponse> _fetchIpe(int year) async {
    if (_scheduledJob && !await _unmetered()) {
      return const FeedResponse(0, []);
    }
    final directHeaders = {
      ..._headers(),
      if (ipeEtag != null && ipeEtag!.isNotEmpty) 'If-None-Match': ipeEtag!,
    };
    if (_usingWorker) {
      try {
        final response = await _workerGet(
          '/v1/ipe',
          {'year': '$year'},
          etag: ipeEtag,
          accept: 'application/zip',
        );
        _noteHalt(response);
        if (_workerHalt != null) return response;
        if (response.statusCode == 200 || response.statusCode == 304) {
          return response;
        }
        throw StateError('HTTP ${response.statusCode}');
      } catch (_) {
        if (isWeb || _workerHalt != null) rethrow;
      }
    }
    return _httpGet(ipeZipUri(year), directHeaders);
  }

  Future<String> _refreshFii(
    Snapshot snapshot,
    bool Function(Position position) isActive,
    int year,
    bool manual,
    DateTime now,
  ) async {
    final classes = <String, String>{};
    for (final position in snapshot.positions) {
      if (!isActive(position) || position.assetClass != 'fiis') continue;
      classes[position.ticker] = position.assetClass;
    }
    if (classes.isEmpty) return '';
    final missing = unmappedEquityTickers(classes.keys, issuers);
    final mapped = classes.keys.where((ticker) => !missing.contains(ticker));
    if (mapped.isEmpty) {
      if (missing.isEmpty) return '';
      return 'Sem cadastro CVM para ${missing.join(', ')}.';
    }
    if (!manual &&
        _usingWorker &&
        withinTtl(fiiFetchedAt, now, fiiExtractTtl)) {
      return '';
    }
    try {
      final update = _usingWorker
          ? await _fiiFromWorker(classes, year, manual, now)
          : await _fiiFromOrigins(classes, year, manual, now);
      if (_workerHalt != null) return '';
      if (update == null) return cvmKeptMessage;
      _replaceFii(update, year);
      fiiFetchedAt = now;
      final tail = missing.isEmpty
          ? ''
          : ' Sem cadastro CVM para ${missing.join(', ')}.';
      final skip = largeFileSkipped ? ' $largeFileSkippedMessage' : '';
      return 'Documentos de FII de $year atualizados.$tail$skip';
    } catch (_) {
      final tail = missing.isEmpty
          ? ''
          : ' Sem cadastro CVM para ${missing.join(', ')}.';
      return '$cvmKeptMessage$tail';
    }
  }

  void _replaceFii(_FiiUpdate update, int year) {
    if (update.sources.isEmpty) return;
    final kept = cachedEvents.where((event) {
      if (!update.sources.contains(event.source)) return true;
      return event.batch.isNotEmpty && event.batch != 'cvm-$year';
    });
    final incoming = update.events.where(
      (event) => update.sources.contains(event.source),
    );
    cachedEvents = dedupEvents([...kept, ...incoming]);
  }

  Future<_FiiUpdate?> _fiiFromWorker(
    Map<String, String> classes,
    int year,
    bool manual,
    DateTime now,
  ) async {
    final response = await _workerGet('/v1/fii-extract', const {});
    _noteHalt(response);
    if (_workerHalt != null) return const _FiiUpdate([], {});
    if (response.statusCode != 200) {
      if (!isWeb) return _fiiFromOrigins(classes, year, manual, now);
      throw StateError('HTTP ${response.statusCode}');
    }
    final decoded = jsonDecode(response.text);
    if (decoded is! Map) throw const FormatException('extrato');
    final events = await _parseFii(
      classes: classes,
      year: year,
      extract: Map<String, dynamic>.from(decoded),
    );
    await _refreshRegistro(year, manual: manual, now: now);
    return _FiiUpdate(events, const {'cvm-fii', 'cvm-fii-informe'});
  }

  Future<_FiiUpdate?> _fiiFromOrigins(
    Map<String, String> classes,
    int year,
    bool manual,
    DateTime now,
  ) async {
    if (isWeb) {
      throw StateError('web sem extrato');
    }
    final unmetered = await _unmetered();
    String? eventual;
    if (unmetered) {
      final response = await _httpGet(eventualFiCsvUri(year), {
        ..._headers(),
        if (eventualEtag != null && eventualEtag!.isNotEmpty)
          'If-None-Match': eventualEtag!,
      });
      if (response.statusCode == 304) {
        eventual = null;
      } else if (response.statusCode == 200) {
        final tag = response.header('etag');
        if (tag.isNotEmpty) eventualEtag = tag;
        eventual = latin1.decode(response.bodyBytes);
      } else {
        throw StateError('HTTP ${response.statusCode}');
      }
    } else {
      largeFileSkipped = true;
    }
    final informes = await _informeTexts(year);
    await _refreshRegistro(
      year,
      manual: manual,
      now: now,
      unmetered: unmetered,
    );
    final sources = <String>{};
    final events = <CorporateEvent>[];
    if (eventual != null) {
      sources.add('cvm-fii');
      events.addAll(
        await _parseFii(classes: classes, year: year, eventual: eventual),
      );
    }
    final complemento = informes?.complemento;
    if (complemento != null && complemento.isNotEmpty) {
      sources.add('cvm-fii-informe');
      events.addAll(
        await _parseFii(
          classes: classes,
          year: year,
          complemento: complemento,
          resultado: informes?.resultado,
          imovel: informes?.imovel,
          trimestralLido: informes?.trimestralLido ?? false,
        ),
      );
    }
    return _FiiUpdate(events, sources);
  }

  Future<
    ({
      String? complemento,
      String? resultado,
      String? imovel,
      bool trimestralLido,
    })?
  >
  _informeTexts(int year) async {
    final mensal = await _conditionalZip(
      informeMensalZipUri(year),
      informeMensalEtag,
      (tag) => informeMensalEtag = tag,
    );
    final trimestral = await _conditionalZip(
      informeTrimestralZipUri(year),
      informeTrimestralEtag,
      (tag) => informeTrimestralEtag = tag,
    );
    if (mensal == null && trimestral == null) return null;
    final mensalBytes = mensal == null
        ? null
        : csvBytesNamed(mensal, (name) => name.contains('complemento'));
    final resultadoBytes = trimestral == null
        ? null
        : csvBytesNamed(trimestral, (name) => name.contains('resultado'));
    final imovelBytes = trimestral == null
        ? null
        : csvBytesNamed(trimestral, (name) => name.contains('imovel'));
    return (
      complemento: latin1Csv(mensalBytes),
      resultado: latin1Csv(resultadoBytes),
      imovel: latin1Csv(imovelBytes),
      trimestralLido: trimestral != null,
    );
  }

  /// `null` em 304. Lança se o arquivo não veio.
  Future<List<int>?> _conditionalZip(
    Uri uri,
    String? etag,
    void Function(String tag) store,
  ) async {
    final response = await _httpGet(uri, {
      ..._headers(),
      if (etag != null && etag.isNotEmpty) 'If-None-Match': etag,
    });
    if (response.statusCode == 304) return null;
    if (response.statusCode != 200) {
      throw StateError('HTTP ${response.statusCode}');
    }
    final tag = response.header('etag');
    if (tag.isNotEmpty) store(tag);
    return response.bodyBytes;
  }

  Future<void> _refreshRegistro(
    int year, {
    required bool manual,
    DateTime? now,
    bool? unmetered,
  }) async {
    final clockNow = now ?? clock;
    if (!manual && withinTtl(registroFetchedAt, clockNow, registroTtl)) return;
    if (!_usingWorker && isWeb) return;
    final wifi = unmetered ?? await _unmetered();
    if (!isWeb && !wifi) {
      largeFileSkipped = true;
      return;
    }
    FeedResponse response;
    if (_usingWorker && isWeb) {
      response = await _workerGet(
        '/v1/registro-fundo',
        const {},
        etag: registroEtag,
        accept: 'application/zip',
      );
      _noteHalt(response);
      if (_workerHalt != null) return;
    } else if (_usingWorker) {
      try {
        response = await _workerGet(
          '/v1/registro-fundo',
          const {},
          etag: registroEtag,
          accept: 'application/zip',
        );
        _noteHalt(response);
        if (_workerHalt != null) return;
        if (response.statusCode != 200 && response.statusCode != 304) {
          throw StateError('HTTP ${response.statusCode}');
        }
      } catch (_) {
        response = await _httpGet(registroFundoZipUri(), {
          ..._headers(),
          if (registroEtag != null && registroEtag!.isNotEmpty)
            'If-None-Match': registroEtag!,
        });
      }
    } else if (isWeb) {
      return;
    } else {
      response = await _httpGet(registroFundoZipUri(), {
        ..._headers(),
        if (registroEtag != null && registroEtag!.isNotEmpty)
          'If-None-Match': registroEtag!,
      });
    }
    if (response.statusCode == 304) {
      registroFetchedAt = clockNow;
      return;
    }
    if (response.statusCode != 200) return;
    final tag = response.header('etag');
    if (tag.isNotEmpty) registroEtag = tag;
    final csvBytes = csvBytesNamed(
      response.bodyBytes,
      (name) => name.endsWith('.csv'),
    );
    final csv = latin1Csv(csvBytes);
    if (csv == null) throw const FormatException('cadastro sem CSV');
    issuers = applyRegistroCsv(issuers, csv);
    registroFetchedAt = clockNow;
  }

  Future<List<CorporateEvent>> _parseFii({
    required Map<String, String> classes,
    required int year,
    String? eventual,
    Map<String, dynamic>? extract,
    String? complemento,
    String? resultado,
    String? imovel,
    bool trimestralLido = false,
  }) async {
    final args = {
      'issuers': issuers.map((issuer) => issuer.toJson()).toList(),
      'classes': classes,
      'year': year,
      'eventual': ?eventual,
      'extract': ?extract,
      'complemento': ?complemento,
      'resultado': ?resultado,
      'imovel': ?imovel,
      'trimestralLido': trimestralLido,
    };
    final payload = Map<String, dynamic>.from(args);
    if (!useIsolate) {
      return parseFiiBundleEntry(payload).map(CorporateEvent.fromJson).toList();
    }
    final rows = await compute(parseFiiBundleEntry, payload);
    return rows.map(CorporateEvent.fromJson).toList();
  }

  Future<List<CorporateEvent>> _parseZip(
    List<int> bytes,
    Map<String, String> classes,
    int year,
  ) async {
    if (!useIsolate) {
      return parseIpeZip(
        bytes,
        issuers: issuers,
        assetClassByTicker: classes,
        batch: 'cvm-$year',
      );
    }
    final rows = await compute(parseIpeZipEntry, {
      'bytes': bytes,
      'issuers': issuers.map((issuer) => issuer.toJson()).toList(),
      'classes': classes,
      'year': year,
    });
    return rows.map(CorporateEvent.fromJson).toList();
  }

  Future<String> _refreshNews(
    List<Position> batch,
    bool manual,
    DateTime now,
  ) async {
    if (batch.isEmpty) return '';
    var failed = 0;
    var updated = 0;
    await runPool(batch, newsConcurrency, (position) async {
      if (_workerHalt != null) return;
      if (!manual && withinTtl(newsFetchedAt[position.ticker], now, newsTtl)) {
        return;
      }
      try {
        final items = await _newsForPosition(position);
        if (_workerHalt != null) return;
        cachedNews = [
          ...cachedNews.where((item) => item.ticker != position.ticker),
          ...items,
        ];
        newsFetchedAt[position.ticker] = now;
        updated++;
      } catch (_) {
        failed++;
      }
    });
    if (failed > 0) {
      final noun = failed == 1 ? 'ticker ficou' : 'tickers ficaram';
      return '$failed $noun de fora. A lista anterior foi mantida.';
    }
    if (updated == 0) return '';
    return 'Notícias atualizadas.';
  }

  Future<List<PortfolioNewsItem>> _newsForPosition(Position position) async {
    final name = shortNameOf(position.ticker, issuers);
    if (_usingWorker) {
      try {
        final response = await _workerGet('/v1/news', {
          'ticker': position.ticker,
          'name': name,
          'symbol': yahooSymbolFor(position.ticker, position.assetClass),
        });
        _noteHalt(response);
        if (_workerHalt != null) return const [];
        if (response.statusCode != 200) {
          throw StateError('HTTP ${response.statusCode}');
        }
        final decoded = jsonDecode(response.text);
        if (decoded is! Map || decoded['items'] is! List) {
          throw const FormatException('notícias');
        }
        final entries = <RssEntry>[
          for (final raw in decoded['items'] as List)
            if (raw is Map) ..._workerEntries(Map<String, dynamic>.from(raw)),
        ];
        return filterRssEntries(
          entries: entries,
          ticker: position.ticker,
          shortName: name,
        );
      } catch (_) {
        if (isWeb || _workerHalt != null) rethrow;
      }
    }
    try {
      final google = await _httpGet(
        googleNewsUri(googleNewsQuery(position.ticker, name)),
        _headers(),
      );
      if (google.statusCode == 200) {
        final kept = filterRssEntries(
          entries: parseRss(google.text),
          ticker: position.ticker,
          shortName: name,
        );
        if (kept.isNotEmpty) return kept;
      }
    } catch (_) {}
    final yahoo = await _httpGet(
      yahooHeadlineUri(yahooSymbolFor(position.ticker, position.assetClass)),
      _headers(),
    );
    if (yahoo.statusCode != 200) {
      throw StateError('HTTP ${yahoo.statusCode}');
    }
    return filterRssEntries(
      entries: parseRss(yahoo.text),
      ticker: position.ticker,
      shortName: name,
      fallbackSource: 'Yahoo Finance',
    );
  }

  Map<String, String> _headers() => {
    if (!isWeb) 'User-Agent': feedUserAgent,
    'Accept': 'application/xml, application/zip, */*',
  };

  Future<void> _loadFixturesIfNeeded() async {
    if (!isDemo) return;
    if (showDemoEvents && demoEvents.isEmpty) {
      try {
        demoEvents = eventsFromJson(
          jsonDecode(await rootBundle.loadString('assets/events_demo.json')),
        );
      } catch (_) {
        demoEvents = const [];
      }
    }
    if (showDemoNews && demoNews.isEmpty) {
      try {
        demoNews = newsFromJson(
          jsonDecode(await rootBundle.loadString('assets/news_demo.json')),
        );
      } catch (_) {
        demoNews = const [];
      }
    }
  }

  Future<void> _readCache() async {
    try {
      final raw = await _store.read();
      if (raw == null || raw.trim().isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) throw const FormatException('feed');
      final json = Map<String, dynamic>.from(decoded);
      if (json['version'] != 1) throw const FormatException('feed');
      cvmFetchedAt = DateTime.tryParse('${json['cvmFetchedAt'] ?? ''}');
      fiiFetchedAt = DateTime.tryParse('${json['fiiFetchedAt'] ?? ''}');
      registroFetchedAt = DateTime.tryParse(
        '${json['registroFetchedAt'] ?? ''}',
      );
      ipeEtag = _nullable(json['ipeEtag']);
      eventualEtag = _nullable(json['eventualEtag']);
      informeMensalEtag = _nullable(json['informeMensalEtag']);
      informeTrimestralEtag = _nullable(json['informeTrimestralEtag']);
      registroEtag = _nullable(json['registroEtag']);
      newsFetchedAt
        ..clear()
        ..addAll({
          for (final entry
              in ((json['newsFetchedAt'] is Map)
                      ? Map<String, dynamic>.from(json['newsFetchedAt'] as Map)
                      : <String, dynamic>{})
                  .entries)
            if (DateTime.tryParse('${entry.value}') != null)
              entry.key: DateTime.parse('${entry.value}'),
        });
      cachedEvents = eventsFromJson(json['events'])
          .where((event) => event.source != 'snapshot')
          .toList();
      cachedNews = newsFromJson(json['news']);
    } catch (_) {
      _clearMemory();
      try {
        await _store.clear();
      } catch (_) {}
    }
  }

  Future<void> _writeCache() async {
    final payload = jsonEncode({
      'version': 1,
      'cvmFetchedAt': cvmFetchedAt?.toUtc().toIso8601String(),
      'fiiFetchedAt': fiiFetchedAt?.toUtc().toIso8601String(),
      'registroFetchedAt': registroFetchedAt?.toUtc().toIso8601String(),
      'ipeEtag': ipeEtag,
      'eventualEtag': eventualEtag,
      'informeMensalEtag': informeMensalEtag,
      'informeTrimestralEtag': informeTrimestralEtag,
      'registroEtag': registroEtag,
      'newsFetchedAt': newsFetchedAt.map(
        (ticker, at) => MapEntry(ticker, at.toUtc().toIso8601String()),
      ),
      'events': cachedEvents.map((event) => event.toJson()).toList(),
      'news': cachedNews.map((item) => item.toJson()).toList(),
    });
    await _store.write(payload);
  }

  void _notify() {
    notifyListeners();
    onChanged?.call();
  }
}

String? _nullable(dynamic value) {
  if (value == null) return null;
  final text = value.toString();
  return text.isEmpty ? null : text;
}

List<RssEntry> _workerEntries(Map<String, dynamic> json) {
  final title = (json['title'] ?? '').toString();
  final url = (json['url'] ?? '').toString();
  if (title.isEmpty || url.isEmpty) return const [];
  final published = DateTime.tryParse('${json['publishedAt'] ?? ''}');
  return [
    RssEntry(
      title: title,
      summary: (json['summary'] ?? '').toString(),
      url: url,
      source: (json['source'] ?? '').toString(),
      publishedAt: published,
    ),
  ];
}

class _FiiUpdate {
  final List<CorporateEvent> events;
  final Set<String> sources;
  const _FiiUpdate(this.events, this.sources);
}
