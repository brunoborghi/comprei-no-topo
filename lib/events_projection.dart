import 'format.dart';
import 'issuer_map.dart';
import 'models.dart';
import 'text_fold.dart';

const cvmTtl = Duration(hours: 12);
const newsTtl = Duration(minutes: 60);
const newsBatchSize = 8;
const newsConcurrency = 3;

const webFeedBlockedMessage =
    'Navegador bloqueou a CVM e o RSS (CORS) — no app Android funciona. A agenda local continua.';

const cvmKeptMessage =
    'Não foi possível atualizar os documentos CVM. A agenda anterior foi mantida.';

String dividendEventTitle(String kind, Dividend dividend) {
  final base = '$kind — ${dividend.typeLabel}';
  if (dividend.netAmount == 0) return base;
  return '$base · ${brl(dividend.netAmount)}';
}

List<CorporateEvent> projectDividends(Iterable<Dividend> dividends) {
  final events = <CorporateEvent>[];
  for (final dividend in dividends) {
    final ex = calendarDate(dividend.exDate);
    if (ex != null) {
      events.add(
        CorporateEvent(
          ticker: dividend.ticker,
          assetClass: dividend.assetClass,
          eventType: 'data_com',
          title: dividendEventTitle('Data com', dividend),
          occursOn: _iso(ex),
          source: 'snapshot',
        ),
      );
    }
    final pay = calendarDate(dividend.payDate);
    if (pay != null) {
      events.add(
        CorporateEvent(
          ticker: dividend.ticker,
          assetClass: dividend.assetClass,
          eventType: 'pagamento',
          title: dividendEventTitle('Pagamento', dividend),
          occursOn: _iso(pay),
          source: 'snapshot',
        ),
      );
    }
  }
  return dedupEvents(events);
}

String _iso(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

enum AgendaRecorte { padrao, proximos, recentes, todos }

class AgendaView {
  final List<CorporateEvent> upcoming;
  final List<CorporateEvent> recent;
  const AgendaView(this.upcoming, this.recent);
}

int _byDateAsc(CorporateEvent a, CorporateEvent b) {
  final date = a.occursOn.compareTo(b.occursOn);
  if (date != 0) return date;
  final ticker = a.ticker.compareTo(b.ticker);
  if (ticker != 0) return ticker;
  return a.title.compareTo(b.title);
}

int _byDateDesc(CorporateEvent a, CorporateEvent b) => _byDateAsc(b, a);

AgendaView groupAgenda(
  List<CorporateEvent> events,
  DateTime now, {
  AgendaRecorte recorte = AgendaRecorte.padrao,
}) {
  final upcoming = events.where((event) => event.isUpcoming(now)).toList()
    ..sort(_byDateAsc);
  final past = events.where((event) => !event.isUpcoming(now)).toList()
    ..sort(_byDateDesc);
  switch (recorte) {
    case AgendaRecorte.proximos:
      return AgendaView(upcoming, const []);
    case AgendaRecorte.recentes:
      final recent = past
          .where((event) => occursOnIsRecent(event.occursOn, now))
          .toList();
      return AgendaView(const [], recent);
    case AgendaRecorte.todos:
      return AgendaView(upcoming, past);
    case AgendaRecorte.padrao:
      final recent = past
          .where((event) => occursOnIsRecent(event.occursOn, now))
          .toList();
      return AgendaView(upcoming, recent);
  }
}

List<CorporateEvent> upcomingPreview(
  List<CorporateEvent> events,
  DateTime now, {
  int limit = 3,
}) {
  final upcoming = events.where((event) => event.isUpcoming(now)).toList()
    ..sort(_byDateAsc);
  if (upcoming.length <= limit) return upcoming;
  return upcoming.sublist(0, limit);
}

bool eventMatchesQuery(
  CorporateEvent event,
  String query,
  List<Issuer> issuers,
) {
  final needle = foldAscii(query.trim());
  if (needle.isEmpty) return true;
  final issuer = _issuerOf(event.ticker, issuers);
  final haystack = foldAscii(
    '${event.ticker} ${event.title} ${issuer?.shortName ?? ''} ${issuer?.root ?? ''}',
  );
  if (haystack.contains(needle)) return true;
  final typed = issuers.where((item) {
    return foldAscii(item.ticker) == needle ||
        foldAscii(item.root) == needle ||
        foldAscii(item.shortName) == needle;
  });
  if (typed.isEmpty || issuer == null) return false;
  return typed.any((item) => item.root.isNotEmpty && item.root == issuer.root);
}

List<CorporateEvent> filterEvents(
  List<CorporateEvent> events, {
  String query = '',
  String? assetClass,
  String? eventType,
  List<Issuer> issuers = const [],
}) {
  return [
    for (final event in events)
      if ((assetClass == null ||
              assetClass.isEmpty ||
              event.assetClass == assetClass) &&
          (eventType == null ||
              eventType.isEmpty ||
              event.eventType == eventType) &&
          eventMatchesQuery(event, query, issuers))
        event,
  ];
}

Issuer? _issuerOf(String ticker, List<Issuer> issuers) {
  for (final issuer in issuers) {
    if (issuer.ticker == ticker) return issuer;
  }
  return null;
}

String shortNameOf(String ticker, List<Issuer> issuers) =>
    _issuerOf(ticker, issuers)?.shortName ?? '';

List<Position> rankedNewsPositions({
  required List<Position> positions,
  required bool Function(Position position) isActive,
  required double Function(Position position) valueBrl,
}) {
  final ranked = positions
      .where(isActive)
      .where((position) => newsClasses.contains(position.assetClass))
      .toList();
  ranked.sort((a, b) => valueBrl(b).compareTo(valueBrl(a)));
  return ranked;
}

List<Position> newsBatch(List<Position> ranked, {required bool rest}) {
  if (ranked.length <= newsBatchSize) return rest ? const [] : ranked;
  return rest
      ? ranked.sublist(newsBatchSize)
      : ranked.sublist(0, newsBatchSize);
}

bool withinTtl(DateTime? fetchedAt, DateTime now, Duration ttl) {
  if (fetchedAt == null) return false;
  return now.difference(fetchedAt) < ttl;
}

Future<void> runPool<T>(
  List<T> items,
  int limit,
  Future<void> Function(T item) body,
) async {
  if (items.isEmpty || limit <= 0) return;
  final queue = List<T>.of(items);
  Future<void> worker() async {
    while (queue.isNotEmpty) {
      final item = queue.removeAt(0);
      await body(item);
    }
  }

  final workers = limit < queue.length ? limit : queue.length;
  await Future.wait(List<Future<void>>.generate(workers, (_) => worker()));
}

List<String> unmappedEquityTickers(
  Iterable<String> activeEquity,
  List<Issuer> issuers,
) {
  final known = issuers.map((issuer) => issuer.ticker).toSet();
  return [
    for (final ticker in activeEquity)
      if (!known.contains(ticker)) ticker,
  ];
}
