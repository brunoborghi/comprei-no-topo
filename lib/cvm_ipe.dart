import 'dart:convert';

import 'package:archive/archive.dart';

import 'issuer_map.dart';
import 'models.dart';
import 'text_fold.dart';

/// Colunas usadas do IPE. Se alguma sumir, o parse falha em vez de zerar a agenda.
const ipeRequiredColumns = <String>[
  'CNPJ_Companhia',
  'Nome_Companhia',
  'Codigo_CVM',
  'Data_Referencia',
  'Categoria',
  'Tipo',
  'Especie',
  'Assunto',
  'Data_Entrega',
  'Link_Download',
];

/// ZIP anual de companhias abertas. Não há URL de eventuais de fundos nem de informe mensal.
Uri ipeZipUri(int year) => Uri.parse(
  'https://dados.cvm.gov.br/dados/CIA_ABERTA/DOC/IPE/DADOS/ipe_cia_aberta_$year.zip',
);

class IpeMapped {
  final String type;
  final String occursOn;
  const IpeMapped(this.type, this.occursOn);
}

/// `null` quando a categoria fica de fora da agenda (art. 11, estatuto, política…).
IpeMapped? mapIpeEvent({
  required String categoria,
  required String tipo,
  required String especie,
  required String assunto,
  required String dataReferencia,
  required String dataEntrega,
}) {
  final category = foldAscii(categoria.trim());
  if (category.isEmpty) return null;
  if (category.contains('valores mobiliarios negociados') ||
      category.contains('art. 11') ||
      category.contains('art.11')) {
    return null;
  }
  final detail = foldAscii('$tipo $especie $assunto');
  final String type;
  if (category.startsWith('fato relevante')) {
    type = 'fato_relevante';
  } else if (category.contains('dados economico-financeiros') ||
      category.contains('dados economicos financeiros')) {
    type = 'resultado';
  } else if (category.startsWith('assembleia')) {
    type = 'assembleia';
  } else if (category.contains('calendario de eventos corporativos')) {
    type = 'outro';
  } else if (category.contains('documentos de oferta')) {
    type = 'subscricao';
  } else if (category.contains('relatorio de proventos') ||
      category.contains('relatorio proventos')) {
    type = detail.contains('pagamento') ? 'pagamento' : 'outro';
  } else if (category.contains('aviso aos acionistas')) {
    if (detail.contains('subscricao') || detail.contains('aumento')) {
      type = 'subscricao';
    } else if (detail.contains('assembleia')) {
      type = 'assembleia';
    } else {
      type = 'comunicado';
    }
  } else if (category.contains('comunicado ao mercado')) {
    if (detail.contains('subscricao')) {
      type = 'subscricao';
    } else if (detail.contains('desdobramento')) {
      type = 'desdobramento';
    } else if (detail.contains('grupamento')) {
      type = 'grupamento';
    } else {
      type = 'comunicado';
    }
  } else {
    return null;
  }
  final useReference =
      type == 'assembleia' &&
      (detail.contains('edital') ||
          detail.contains('convocacao') ||
          category.contains('edital') ||
          category.contains('convocacao'));
  final occursOn = normalizeIpeDate(
    useReference ? dataReferencia : dataEntrega,
  );
  if (occursOn == null) return null;
  return IpeMapped(type, occursOn);
}

String? normalizeIpeDate(String raw) {
  final text = raw.trim();
  if (text.isEmpty) return null;
  final iso = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(text);
  if (iso != null) return '${iso.group(1)}-${iso.group(2)}-${iso.group(3)}';
  final br = RegExp(r'^(\d{2})/(\d{2})/(\d{4})').firstMatch(text);
  if (br != null) return '${br.group(3)}-${br.group(2)}-${br.group(1)}';
  return null;
}

List<List<String>> parseSemicolonCsv(String text) {
  final rows = <List<String>>[];
  final row = <String>[];
  final buffer = StringBuffer();
  var quotes = false;
  final source = text.startsWith('\uFEFF') ? text.substring(1) : text;
  for (var i = 0; i < source.length; i++) {
    final char = source[i];
    if (quotes) {
      if (char == '"') {
        if (i + 1 < source.length && source[i + 1] == '"') {
          buffer.write('"');
          i++;
        } else {
          quotes = false;
        }
      } else {
        buffer.write(char);
      }
      continue;
    }
    if (char == '"') {
      quotes = true;
    } else if (char == ';') {
      row.add(buffer.toString());
      buffer.clear();
    } else if (char == '\n') {
      row.add(buffer.toString());
      buffer.clear();
      if (row.any((cell) => cell.trim().isNotEmpty)) {
        rows.add(List<String>.of(row));
      }
      row.clear();
    } else if (char != '\r') {
      buffer.write(char);
    }
  }
  if (buffer.isNotEmpty || row.isNotEmpty) {
    row.add(buffer.toString());
    if (row.any((cell) => cell.trim().isNotEmpty)) {
      rows.add(List<String>.of(row));
    }
  }
  return rows;
}

List<CorporateEvent> parseIpeCsv(
  String csv, {
  required List<Issuer> issuers,
  required Map<String, String> assetClassByTicker,
  String batch = '',
}) {
  final table = parseSemicolonCsv(csv);
  if (table.isEmpty) {
    throw const FormatException('IPE sem cabeçalho.');
  }
  final header = [
    for (final cell in table.first) cell.trim().replaceAll('\uFEFF', ''),
  ];
  final index = <String, int>{
    for (var i = 0; i < header.length; i++) header[i]: i,
  };
  final missing = [
    for (final column in ipeRequiredColumns)
      if (!index.containsKey(column)) column,
  ];
  if (missing.isNotEmpty) {
    throw FormatException(
      'Cabeçalho do IPE mudou: falta ${missing.join(', ')}.',
    );
  }

  String cell(List<String> row, String column) {
    final at = index[column]!;
    return at < row.length ? row[at].trim() : '';
  }

  final byCnpj = <String, List<Issuer>>{};
  final byCode = <String, List<Issuer>>{};
  for (final issuer in issuers) {
    if (!assetClassByTicker.containsKey(issuer.ticker)) continue;
    if (issuer.cnpj.isNotEmpty) {
      byCnpj.putIfAbsent(issuer.cnpj, () => []).add(issuer);
    }
    final code = normCode(issuer.cvmCode);
    if (code.isNotEmpty) byCode.putIfAbsent(code, () => []).add(issuer);
  }

  final events = <CorporateEvent>[];
  for (final row in table.skip(1)) {
    if (row.every((value) => value.trim().isEmpty)) continue;
    final holders = _holders(
      cell(row, 'CNPJ_Companhia'),
      cell(row, 'Codigo_CVM'),
      byCnpj,
      byCode,
    );
    if (holders.isEmpty) continue;
    final mapped = mapIpeEvent(
      categoria: cell(row, 'Categoria'),
      tipo: cell(row, 'Tipo'),
      especie: cell(row, 'Especie'),
      assunto: cell(row, 'Assunto'),
      dataReferencia: cell(row, 'Data_Referencia'),
      dataEntrega: cell(row, 'Data_Entrega'),
    );
    if (mapped == null) continue;
    final assunto = cell(row, 'Assunto');
    final categoria = cell(row, 'Categoria');
    for (final issuer in holders) {
      events.add(
        CorporateEvent(
          ticker: issuer.ticker,
          assetClass: assetClassByTicker[issuer.ticker] ?? 'acoes_br',
          eventType: mapped.type,
          title: assunto.isNotEmpty ? assunto : categoria,
          occursOn: mapped.occursOn,
          source: 'cvm-ipe',
          documentUrl: cell(row, 'Link_Download'),
          batch: batch,
        ),
      );
    }
  }
  return dedupEvents(events);
}

List<Issuer> _holders(
  String rawCnpj,
  String rawCode,
  Map<String, List<Issuer>> byCnpj,
  Map<String, List<Issuer>> byCode,
) {
  final found = <String, Issuer>{};
  final cnpj = normalizeCnpj(rawCnpj);
  if (cnpj.isNotEmpty) {
    for (final issuer in byCnpj[cnpj] ?? const <Issuer>[]) {
      found[issuer.ticker] = issuer;
    }
  }
  if (found.isEmpty) {
    final code = normCode(rawCode);
    for (final issuer in byCode[code] ?? const <Issuer>[]) {
      found[issuer.ticker] = issuer;
    }
  }
  return found.values.toList();
}

List<int>? csvBytesFromIpeZip(List<int> bytes) {
  final archive = ZipDecoder().decodeBytes(bytes);
  for (final file in archive) {
    if (!file.isFile) continue;
    if (!file.name.toLowerCase().endsWith('.csv')) continue;
    final content = file.content;
    if (content is List<int> && content.isNotEmpty) return content;
  }
  return null;
}

List<CorporateEvent> parseIpeZip(
  List<int> bytes, {
  required List<Issuer> issuers,
  required Map<String, String> assetClassByTicker,
  String batch = '',
}) {
  final csvBytes = csvBytesFromIpeZip(bytes);
  if (csvBytes == null) {
    throw const FormatException('ZIP do IPE sem CSV.');
  }
  return parseIpeCsv(
    latin1.decode(csvBytes),
    issuers: issuers,
    assetClassByTicker: assetClassByTicker,
    batch: batch,
  );
}

/// Entrada de isolate: mapas simples na ida e JSON na volta.
List<Map<String, dynamic>> parseIpeZipEntry(Map<String, dynamic> args) {
  final issuers = [
    for (final raw in args['issuers'] as List)
      Issuer.fromJson(Map<String, dynamic>.from(raw as Map)),
  ];
  final classes = Map<String, String>.from(args['classes'] as Map);
  final events = parseIpeZip(
    (args['bytes'] as List).cast<int>(),
    issuers: issuers,
    assetClassByTicker: classes,
    batch: 'cvm-${args['year']}',
  );
  return events.map((event) => event.toJson()).toList();
}
