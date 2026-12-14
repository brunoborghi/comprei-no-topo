import 'dart:convert';

import 'package:http/http.dart' as http;

import 'format.dart';
import 'models.dart';
import 'worker_config.dart';

class QuoteResponse {
  final int statusCode;
  final String body;
  const QuoteResponse(this.statusCode, this.body);
}

typedef QuoteTransport = Future<QuoteResponse> Function(
  Uri uri,
  Map<String, String> headers,
);

class QuoteBatchResult {
  final String message;
  final int ok;
  final int fail;
  final double? fx;
  final int? statusCode;
  const QuoteBatchResult({
    required this.message,
    required this.ok,
    required this.fail,
    this.fx,
    this.statusCode,
  });
}

(double, double?)? parseYahooChart(String body) {
  try {
    final decoded = jsonDecode(body);
    final result = decoded['chart']['result'];
    if (result is! List || result.isEmpty) return null;
    final meta = result.first['meta'];
    if (meta is! Map) return null;
    final price = toD(meta['regularMarketPrice']);
    final prev = toD(meta['chartPreviousClose']) ?? toD(meta['previousClose']);
    final change =
        toD(meta['regularMarketChangePercent']) ??
        ((price != null && prev != null && prev > 0)
            ? (price / prev - 1) * 100
            : null);
    if (price == null || price <= 0) return null;
    return (price, change);
  } catch (_) {
    return null;
  }
}

Uri yahooChartUri(String host, String symbol) => Uri.parse(
  'https://$host.finance.yahoo.com/v8/finance/chart/${Uri.encodeComponent(symbol)}?range=1d&interval=15m',
);

/// Atualiza preços no lugar. Um símbolo por pedido. Android fala direto com o Yahoo.
Future<QuoteBatchResult> refreshQuoteBatch({
  required List<Position> positions,
  required bool isWeb,
  required String workerUrl,
  required String workerToken,
  required QuoteTransport transport,
  DateTime? now,
}) async {
  final clock = now ?? DateTime.now();
  final base = workerBase(workerUrl);
  final token = workerToken.trim();
  final useWorker = isWeb && base.isNotEmpty && token.isNotEmpty;
  if (isWeb && base.isEmpty) {
    return const QuoteBatchResult(
      message: yahooCorsMessage,
      ok: 0,
      fail: 0,
    );
  }
  if (isWeb && base.isNotEmpty && token.isEmpty) {
    return const QuoteBatchResult(
      message: missingWorkerTokenMessage,
      ok: 0,
      fail: 0,
    );
  }

  Future<QuoteResponse> fetchSymbol(String symbol) {
    if (useWorker) {
      return transport(
        workerUri(base, '/v1/quote', {'symbol': symbol}),
        workerHeaders(token, accept: 'application/json'),
      );
    }
    return _yahooDirect(symbol, transport);
  }

  var halted = 0;
  final fxResponse = await fetchSymbol('BRL=X');
  if (fxResponse.statusCode == 401 || fxResponse.statusCode == 429) {
    halted = fxResponse.statusCode;
  }
  double? fx;
  if (halted == 0 && fxResponse.statusCode == 200) {
    fx = parseYahooChart(fxResponse.body)?.$1;
  }

  final targets = positions
      .where((position) => AppStateSymbol.yahoo(position) != null)
      .where((position) => (position.quantity ?? 0) > 0)
      .toList();
  var ok = 0;
  var fail = 0;
  for (var i = 0; i < targets.length && halted == 0; i += 6) {
    final slice = targets.skip(i).take(6).toList();
    await Future.wait(
      slice.map((position) async {
        final symbol = AppStateSymbol.yahoo(position)!;
        final response = await fetchSymbol(symbol);
        if (response.statusCode == 401 || response.statusCode == 429) {
          halted = response.statusCode;
          fail++;
          return;
        }
        final parsed = response.statusCode == 200
            ? parseYahooChart(response.body)
            : null;
        if (parsed == null) {
          fail++;
          return;
        }
        position.currentPrice = parsed.$1;
        position.dayChangePct = parsed.$2;
        ok++;
      }),
    );
  }
  if (halted == 401) {
    return QuoteBatchResult(
      message: quoteUnauthorizedMessage,
      ok: ok,
      fail: fail,
      fx: fx,
      statusCode: 401,
    );
  }
  if (halted == 429) {
    return QuoteBatchResult(
      message: quoteRateLimitMessage,
      ok: ok,
      fail: fail,
      fx: fx,
      statusCode: 429,
    );
  }
  if (ok > 0) {
    return QuoteBatchResult(
      message:
          '$ok ativos atualizados às ${hhmm(clock)}${fail > 0 ? ' · $fail sem cotação' : ''}',
      ok: ok,
      fail: fail,
      fx: fx,
    );
  }
  return QuoteBatchResult(
    message: quoteNetworkMessage,
    ok: 0,
    fail: fail,
    fx: fx,
  );
}

Future<QuoteResponse> _yahooDirect(String symbol, QuoteTransport transport) async {
  QuoteResponse? last;
  for (final host in ['query1', 'query2']) {
    try {
      final response = await transport(yahooChartUri(host, symbol), const {
        'Accept': 'application/json',
        'User-Agent': 'Mozilla/5.0 (Linux; Android 14) CompreiNoTopo/1.0',
      });
      last = response;
      if (response.statusCode == 200) return response;
    } catch (_) {}
  }
  return last ?? const QuoteResponse(0, '');
}

Future<QuoteResponse> httpQuoteTransport(
  Uri uri,
  Map<String, String> headers,
) async {
  final response = await http
      .get(uri, headers: headers)
      .timeout(const Duration(seconds: 12));
  return QuoteResponse(response.statusCode, response.body);
}

/// Espelho de [AppState.yahooSymbol], sem acoplar o estado da UI.
class AppStateSymbol {
  static String? yahoo(Position position) {
    switch (position.assetClass) {
      case 'acoes_br':
      case 'fiis':
      case 'bdrs':
        return '${position.ticker}.SA';
      case 'stocks_eua':
        return position.ticker.replaceAll('.', '-');
      case 'cripto':
        return '${position.ticker}-BRL';
    }
    return null;
  }
}
