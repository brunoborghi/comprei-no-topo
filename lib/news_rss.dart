import 'package:xml/xml.dart';

import 'models.dart';
import 'text_fold.dart';

const googleNewsHost = 'news.google.com';
const yahooHeadlineHost = 'feeds.finance.yahoo.com';

String googleNewsQuery(String ticker, String shortName) {
  final name = shortName.trim();
  if (name.isEmpty) return '"$ticker"';
  return '"$ticker" OR "$name"';
}

Uri googleNewsUri(String query) => Uri.https(googleNewsHost, '/rss/search', {
  'q': query,
  'hl': 'pt-BR',
  'gl': 'BR',
  'ceid': 'BR:pt-419',
});

Uri yahooHeadlineUri(String symbol) =>
    Uri.https(yahooHeadlineHost, '/rss/2.0/headline', {'s': symbol});

/// Símbolo da reserva. Ação americana usa o ticker; o resto, quando o Google volta vazio, usa `.SA`.
String yahooSymbolFor(String ticker, String assetClass) =>
    assetClass == 'stocks_eua' ? ticker : '$ticker.SA';

String categorizeHeadline(String title) {
  final text = foldAscii(title);
  bool has(List<String> words) => words.any(text.contains);
  if (has(const [
    'resultado',
    'balanco',
    'earnings',
    'trimestre',
    '1t',
    '2t',
    '3t',
    '4t',
    'itr',
    'dfp',
  ])) {
    return 'resultado';
  }
  if (has(const ['dividendo', 'jcp', 'provento', 'rendimento'])) {
    return 'provento';
  }
  if (has(const [
    'assembleia',
    'fusao',
    'aquisicao',
    'subscricao',
    'desdobramento',
    'grupamento',
    'cisao',
  ])) {
    return 'societario';
  }
  return 'mercado';
}

bool mentionsAsset(
  String title,
  String summary,
  String ticker,
  String shortName,
) {
  final haystack = foldAscii('$title $summary');
  final symbol = foldAscii(ticker.trim());
  if (symbol.isNotEmpty && haystack.contains(symbol)) return true;
  final name = foldAscii(shortName.trim());
  return name.length >= 3 && haystack.contains(name);
}

String stripHtml(String raw) {
  var text = raw.replaceAll(RegExp(r'<[^>]+>'), ' ');
  text = text
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&apos;', "'")
      .replaceAll('&nbsp;', ' ');
  text = text.replaceAllMapped(RegExp(r'&#(\d+);'), (match) {
    final code = int.tryParse(match.group(1)!);
    return code == null ? '' : String.fromCharCode(code);
  });
  return text.replaceAll(RegExp(r'\s+'), ' ').trim();
}

class RssEntry {
  final String title;
  final String summary;
  final String url;
  final String source;
  final DateTime? publishedAt;
  const RssEntry({
    required this.title,
    required this.summary,
    required this.url,
    required this.source,
    required this.publishedAt,
  });
}

List<RssEntry> parseRss(String xml) {
  final document = XmlDocument.parse(xml);
  final entries = <RssEntry>[];
  for (final item in document.findAllElements('item')) {
    final rawTitle = stripHtml(item.getElement('title')?.innerText ?? '');
    final sourceElement = item.getElement('source')?.innerText.trim() ?? '';
    final split = _splitSource(rawTitle, sourceElement);
    final link = item.getElement('link');
    final url = (link?.innerText ?? '').trim().isNotEmpty
        ? link!.innerText.trim()
        : (link?.getAttribute('href') ?? '').trim();
    if (split.$1.isEmpty || url.isEmpty) continue;
    entries.add(
      RssEntry(
        title: split.$1,
        summary: stripHtml(item.getElement('description')?.innerText ?? ''),
        url: url,
        source: split.$2,
        publishedAt: parseRssDate(item.getElement('pubDate')?.innerText ?? ''),
      ),
    );
  }
  return entries;
}

(String, String) _splitSource(String title, String elementSource) {
  final named = elementSource.trim();
  if (named.isNotEmpty) {
    final suffix = ' - $named';
    if (title.endsWith(suffix)) {
      return (title.substring(0, title.length - suffix.length).trim(), named);
    }
    return (title, named);
  }
  final index = title.lastIndexOf(' - ');
  if (index > 0) {
    return (
      title.substring(0, index).trim(),
      title.substring(index + 3).trim(),
    );
  }
  return (title, '');
}

DateTime? parseRssDate(String raw) {
  final text = raw.trim();
  if (text.isEmpty) return null;
  final iso = DateTime.tryParse(text);
  if (iso != null) return iso.toUtc();
  final match = RegExp(
    r'(\d{1,2})\s+([A-Za-z]{3})\s+(\d{4})\s+(\d{2}):(\d{2})(?::(\d{2}))?\s*(?:GMT|UTC|([+-]\d{4}))?',
  ).firstMatch(text);
  if (match == null) return null;
  const months = {
    'jan': 1,
    'feb': 2,
    'mar': 3,
    'apr': 4,
    'may': 5,
    'jun': 6,
    'jul': 7,
    'aug': 8,
    'sep': 9,
    'oct': 10,
    'nov': 11,
    'dec': 12,
  };
  final month = months[match.group(2)!.toLowerCase()];
  if (month == null) return null;
  final base = DateTime.utc(
    int.parse(match.group(3)!),
    month,
    int.parse(match.group(1)!),
    int.parse(match.group(4)!),
    int.parse(match.group(5)!),
    int.parse(match.group(6) ?? '0'),
  );
  final zone = match.group(7);
  if (zone == null || zone.length < 5) return base;
  final sign = zone.startsWith('-') ? -1 : 1;
  final hours = int.parse(zone.substring(1, 3));
  final minutes = int.parse(zone.substring(3, 5));
  return base.subtract(Duration(hours: sign * hours, minutes: sign * minutes));
}

String toSaoPauloIso(DateTime instant) {
  final wall = saoPauloWall(instant);
  String two(int value) => value.toString().padLeft(2, '0');
  return '${wall.year.toString().padLeft(4, '0')}-${two(wall.month)}-${two(wall.day)}'
      'T${two(wall.hour)}:${two(wall.minute)}:${two(wall.second)}-03:00';
}

PortfolioNewsItem newsFromEntry(
  RssEntry entry,
  String ticker, {
  String fallbackSource = '',
}) {
  return PortfolioNewsItem(
    ticker: ticker,
    title: entry.title,
    summary: entry.summary,
    source: entry.source.isNotEmpty ? entry.source : fallbackSource,
    publishedAt: entry.publishedAt == null
        ? ''
        : toSaoPauloIso(entry.publishedAt!),
    url: entry.url,
    category: categorizeHeadline(entry.title),
    sentiment: '',
  );
}

List<PortfolioNewsItem> filterRssEntries({
  required List<RssEntry> entries,
  required String ticker,
  required String shortName,
  String fallbackSource = '',
}) {
  final items = <PortfolioNewsItem>[];
  for (final entry in entries) {
    if (!mentionsAsset(entry.title, entry.summary, ticker, shortName)) continue;
    items.add(newsFromEntry(entry, ticker, fallbackSource: fallbackSource));
  }
  return dedupNews(items);
}
