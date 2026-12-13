import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;

import 'cvm_ipe.dart';
import 'events_projection.dart';
import 'issuer_map.dart';
import 'models.dart';
import 'news_rss.dart';
import 'storage.dart';

const feedUserAgent = 'Mozilla/5.0 (Linux; Android 14) CompreiNoTopo/1.0';

enum FeedRuntime { android, web }

class FeedResponse {
  final int statusCode;
  final List<int> bodyBytes;
  const FeedResponse(this.statusCode, this.bodyBytes);

  String get text => utf8.decode(bodyBytes, allowMalformed: true);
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
  return FeedResponse(response.statusCode, response.bodyBytes);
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
  }) : _store = store ?? (persist ? DiskFeedStore() : MemoryFeedStore()),
       _httpGet = httpGet ?? defaultFeedGet,
       _now = now ?? DateTime.now;

  final FeedStore _store;
  final FeedRuntime? runtime;
  final FeedGet _httpGet;
  final DateTime Function() _now;
  final bool useIsolate;

  VoidCallback? onChanged;

  Snapshot? _snap;
  List<Issuer> issuers = const [];
  List<CorporateEvent> demoEvents = const [];
  List<PortfolioNewsItem> demoNews = const [];
  List<CorporateEvent> cachedEvents = const [];
  List<PortfolioNewsItem> cachedNews = const [];
  DateTime? cvmFetchedAt;
  final Map<String, DateTime> newsFetchedAt = {};
  String status = '';
  bool refreshing = false;
  Future<void> _tail = Future<void>.value();

  Future<void> get settled => _tail;

  DateTime get clock => _now();

  bool get isWeb => runtime != null ? runtime == FeedRuntime.web : kIsWeb;

  bool get isDemo => _snap?.source['kind'] == 'demo';

  bool get showDemoEvents =>
      isDemo && !cachedEvents.any((event) => event.source == 'cvm-ipe');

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

  Future<String> refresh({
    required Snapshot snapshot,
    required bool Function(Position position) isActive,
    required double Function(Position position) valueBrl,
    bool manual = true,
    bool rest = false,
    bool documentsOnly = false,
    int? year,
  }) async {
    if (refreshing) return status;
    _snap = snapshot;
    refreshing = true;
    final messages = <String>[];
    _notify();
    try {
      if (isWeb) {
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
      if (!rest) {
        messages.add(
          await _refreshCvm(
            snapshot,
            isActive,
            year ?? saoPauloWall(now).year,
            manual,
            now,
          ),
        );
      }
      if (!documentsOnly) {
        messages.add(await _refreshNews(batch, manual, now));
      }
      await _writeCache();
      status = messages.where((message) => message.isNotEmpty).join(' ');
      return status;
    } finally {
      refreshing = false;
      _notify();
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
      final response = await _httpGet(ipeZipUri(year), _headers());
      if (response.statusCode != 200) {
        throw StateError('HTTP ${response.statusCode}');
      }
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
      if (!manual && withinTtl(newsFetchedAt[position.ticker], now, newsTtl)) {
        return;
      }
      try {
        final items = await _newsForPosition(position);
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
