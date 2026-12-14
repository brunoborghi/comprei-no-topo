const missingWorkerTokenMessage = 'Falta o token neste aparelho.';

const yahooCorsMessage =
    'Navegador bloqueou o Yahoo Finance (CORS) — no app Android funciona';

const quoteUnauthorizedMessage = 'O Worker recusou o token (401).';

const quoteRateLimitMessage = 'O Worker limitou os pedidos (429).';

const quoteNetworkMessage =
    'Não foi possível obter cotações agora (verifique a conexão)';

const workerOffMessage = 'Desligado.';

const ipeUnchangedMessage = 'O IPE não mudou.';

const largeFileSkippedMessage =
    'O arquivo grande de fundos fica para o Wi-Fi. Há o botão Baixar agora nos dados móveis.';

final _ipv4 = RegExp(r'^\d{1,3}(?:\.\d{1,3}){3}$');

/// `''` quando o campo está vazio. `null` quando a URL não pode ser salva.
String? acceptedWorkerUrl(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return '';
  final uri = Uri.tryParse(trimmed);
  if (uri == null || !uri.hasScheme || uri.scheme != 'https') return null;
  if (uri.userInfo.isNotEmpty) return null;
  if (uri.host.isEmpty) return null;
  if (_ipv4.hasMatch(uri.host)) return null;
  if (uri.host.startsWith('[') || uri.host.contains(':')) return null;
  return trimmed;
}

/// Base sem barra final, para concatenar `/v1/...`.
String workerBase(String stored) {
  final accepted = acceptedWorkerUrl(stored);
  if (accepted == null || accepted.isEmpty) return '';
  final uri = Uri.parse(accepted);
  final path = uri.path == '/' ? '' : uri.path.replaceFirst(RegExp(r'/+$'), '');
  final port = uri.hasPort ? ':${uri.port}' : '';
  return 'https://${uri.host}$port$path';
}

Uri workerUri(String base, String path, Map<String, String> query) {
  return Uri.parse('$base$path').replace(
    queryParameters: {
      for (final entry in query.entries)
        if (entry.value.isNotEmpty) entry.key: entry.value,
    },
  );
}

Map<String, String> workerHeaders(
  String token, {
  String? etag,
  String accept = '*/*',
}) => {
  'Authorization': 'Bearer $token',
  'Accept': accept,
  if (etag != null && etag.isNotEmpty) 'If-None-Match': etag,
};

bool workerReady(String url, String token) =>
    workerBase(url).isNotEmpty && token.trim().isNotEmpty;
