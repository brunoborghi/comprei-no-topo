import 'dart:convert';

import 'package:archive/archive.dart';

import 'cvm_ipe.dart';
import 'issuer_map.dart';
import 'models.dart';

const fiiEventualColumns = <String>[
  'TP_FUNDO_CLASSE',
  'CNPJ_FUNDO_CLASSE',
  'DENOM_SOCIAL',
  'DT_COMPTC',
  'DT_RECEB',
  'TP_DOC',
  'LINK_ARQ',
];

const informeMensalColumns = <String>[
  'CNPJ_Fundo_Classe',
  'Data_Referencia',
  'Versao',
  'Patrimonio_Liquido',
];

const informeResultadoColumns = <String>[
  'CNPJ_Fundo_Classe',
  'Data_Referencia',
  'Resultado_Trimestral_Liquido_Financeiro',
];

const informeImovelColumns = <String>[
  'CNPJ_Fundo_Classe',
  'Data_Referencia',
  'Percentual_Vacancia',
];

Uri eventualFiCsvUri(int year) => Uri.parse(
  'https://dados.cvm.gov.br/dados/FI/DOC/EVENTUAL/DADOS/eventual_fi_$year.csv',
);

Uri informeMensalZipUri(int year) => Uri.parse(
  'https://dados.cvm.gov.br/dados/FII/DOC/INF_MENSAL/DADOS/inf_mensal_fii_$year.zip',
);

Uri informeTrimestralZipUri(int year) => Uri.parse(
  'https://dados.cvm.gov.br/dados/FII/DOC/INF_TRIMESTRAL/DADOS/inf_trimestral_fii_$year.zip',
);

Uri registroFundoZipUri() => Uri.parse(
  'https://dados.cvm.gov.br/dados/FI/CAD/DADOS/registro_fundo_classe.zip',
);

const fiiExtractTtl = Duration(hours: 24);
const registroTtl = Duration(days: 7);

double? parseCvmNumber(String raw) {
  var text = raw.trim();
  if (text.isEmpty || text == '-' || text == '—') return null;
  if (text.contains(',') && text.contains('.')) {
    text = text.replaceAll('.', '').replaceAll(',', '.');
  } else if (text.contains(',')) {
    text = text.replaceAll(',', '.');
  }
  return double.tryParse(text);
}

String competenceLabel(String? iso) {
  final day = calendarDate(iso);
  if (day == null) return '';
  final mm = day.month.toString().padLeft(2, '0');
  return 'competência $mm/${day.year}';
}

String quarterLabel(String? iso) {
  final day = calendarDate(iso);
  if (day == null) return '';
  final quarter = ((day.month - 1) ~/ 3) + 1;
  return '$quarterº trimestre/${day.year}';
}

int? quarterKey(String? iso) {
  final day = calendarDate(iso);
  if (day == null) return null;
  return day.year * 10 + ((day.month - 1) ~/ 3) + 1;
}

class _Table {
  final Map<String, int> index;
  final List<List<String>> rows;
  const _Table(this.index, this.rows);

  String cell(List<String> row, String column) {
    final at = index[column]!;
    return at < row.length ? row[at].trim() : '';
  }
}

_Table _table(String csv, List<String> required) {
  final parsed = parseSemicolonCsv(csv);
  if (parsed.isEmpty) {
    throw const FormatException('CSV sem cabeçalho.');
  }
  final header = [
    for (final cell in parsed.first) cell.trim().replaceAll('\uFEFF', ''),
  ];
  final index = <String, int>{
    for (var i = 0; i < header.length; i++) header[i]: i,
  };
  final missing = [
    for (final column in required)
      if (!index.containsKey(column)) column,
  ];
  if (missing.isNotEmpty) {
    throw FormatException('Cabeçalho mudou: falta ${missing.join(', ')}.');
  }
  return _Table(index, parsed.skip(1).toList());
}

String _withCompetence(String title, String iso) {
  final label = competenceLabel(iso);
  if (label.isEmpty) return title;
  if (title.toLowerCase().contains('competência') ||
      title.toLowerCase().contains('competencia')) {
    return title;
  }
  return '$title — $label';
}

/// `null` quando o `TP_DOC` fica de fora (regulamento, aviso, AGE, DF…).
CorporateEvent? mapFiiEventualRow({
  required String cnpj,
  required String tpDoc,
  required String dtComptc,
  required String dtReceb,
  required String link,
  required String denom,
  required String ticker,
  required String assetClass,
}) {
  final kind = tpDoc.trim().toUpperCase();
  final received = normalizeIpeDate(dtReceb);
  final competence = normalizeIpeDate(dtComptc);
  final String type;
  final String? occursOn;
  if (kind == 'FATO RELEV') {
    type = 'fato_relevante';
    occursOn = received ?? competence;
  } else if (kind == 'RELAT GERENCIAL') {
    type = 'relatorio_gerencial';
    occursOn = received ?? competence;
  } else if (kind == 'AGO') {
    type = 'assembleia';
    occursOn = received ?? competence;
  } else if (kind == 'EDITAL AGO') {
    type = 'assembleia';
    occursOn = competence ?? received;
  } else {
    return null;
  }
  if (occursOn == null || ticker.isEmpty) return null;
  final subject = denom.trim().isEmpty ? kind : denom.trim();
  final title = _withCompetence(subject, competence ?? occursOn);
  return CorporateEvent(
    ticker: ticker,
    assetClass: assetClass,
    eventType: type,
    title: title,
    occursOn: occursOn,
    source: 'cvm-fii',
    documentUrl: link.trim(),
  );
}

List<CorporateEvent> parseFiiEventualCsv(
  String csv, {
  required List<Issuer> issuers,
  required Map<String, String> assetClassByTicker,
  String batch = '',
}) {
  final table = _table(csv, fiiEventualColumns);
  final tickerByCnpj = _tickerByCnpj(issuers, assetClassByTicker);
  final events = <CorporateEvent>[];
  for (final row in table.rows) {
    if (row.every((value) => value.trim().isEmpty)) continue;
    if (table.cell(row, 'TP_FUNDO_CLASSE').trim().toUpperCase() != 'FII') {
      continue;
    }
    final cnpj = normalizeCnpj(table.cell(row, 'CNPJ_FUNDO_CLASSE'));
    final ticker = tickerByCnpj[cnpj];
    if (ticker == null) continue;
    final mapped = mapFiiEventualRow(
      cnpj: cnpj,
      tpDoc: table.cell(row, 'TP_DOC'),
      dtComptc: table.cell(row, 'DT_COMPTC'),
      dtReceb: table.cell(row, 'DT_RECEB'),
      link: table.cell(row, 'LINK_ARQ'),
      denom: table.cell(row, 'DENOM_SOCIAL'),
      ticker: ticker,
      assetClass: assetClassByTicker[ticker] ?? 'fiis',
    );
    if (mapped == null) continue;
    events.add(
      CorporateEvent(
        ticker: mapped.ticker,
        assetClass: mapped.assetClass,
        eventType: mapped.eventType,
        title: mapped.title,
        occursOn: mapped.occursOn,
        source: mapped.source,
        documentUrl: mapped.documentUrl,
        batch: batch,
      ),
    );
  }
  return dedupEvents(events);
}

class InformeFigures {
  final double? patrimonio;
  final double? resultado;
  final String resultadoRotulo;
  final double? vacancia;
  final String vacanciaEstado;
  final int versao;
  final String competencia;
  const InformeFigures({
    required this.patrimonio,
    required this.resultado,
    required this.resultadoRotulo,
    required this.vacancia,
    required this.vacanciaEstado,
    required this.versao,
    required this.competencia,
  });
}

List<CorporateEvent> parseInformeCsvs({
  required String? complementoCsv,
  required String? resultadoCsv,
  required String? imovelCsv,
  required bool trimestralLido,
  required List<Issuer> issuers,
  required Map<String, String> assetClassByTicker,
  String batch = '',
}) {
  if (complementoCsv == null || complementoCsv.trim().isEmpty) {
    throw const FormatException('Informe mensal sem complemento.');
  }
  final mensal = _table(complementoCsv, informeMensalColumns);
  final tickerByCnpj = _tickerByCnpj(issuers, assetClassByTicker);
  final resultado = <String, (double?, String)>{};
  if (trimestralLido &&
      resultadoCsv != null &&
      resultadoCsv.trim().isNotEmpty) {
    final table = _table(resultadoCsv, informeResultadoColumns);
    for (final row in table.rows) {
      final cnpj = normalizeCnpj(table.cell(row, 'CNPJ_Fundo_Classe'));
      final key = quarterKey(
        normalizeIpeDate(table.cell(row, 'Data_Referencia')),
      );
      if (cnpj.isEmpty || key == null) continue;
      final value = parseCvmNumber(
        table.cell(row, 'Resultado_Trimestral_Liquido_Financeiro'),
      );
      final rotulo = quarterLabel(
        normalizeIpeDate(table.cell(row, 'Data_Referencia')),
      );
      resultado['$cnpj|$key'] = (value, rotulo);
    }
  }
  final vacancias = <String, List<double>>{};
  final imoveis = <String>{};
  if (trimestralLido && imovelCsv != null && imovelCsv.trim().isNotEmpty) {
    final table = _table(imovelCsv, informeImovelColumns);
    for (final row in table.rows) {
      final cnpj = normalizeCnpj(table.cell(row, 'CNPJ_Fundo_Classe'));
      final key = quarterKey(
        normalizeIpeDate(table.cell(row, 'Data_Referencia')),
      );
      if (cnpj.isEmpty || key == null) continue;
      final id = '$cnpj|$key';
      imoveis.add(id);
      final value = parseCvmNumber(table.cell(row, 'Percentual_Vacancia'));
      if (value != null) {
        vacancias.putIfAbsent(id, () => []).add(value);
      }
    }
  }

  final best = <String, CorporateEvent>{};
  final bestVersion = <String, int>{};
  for (final row in mensal.rows) {
    final cnpj = normalizeCnpj(mensal.cell(row, 'CNPJ_Fundo_Classe'));
    final ticker = tickerByCnpj[cnpj];
    if (ticker == null) continue;
    final competencia = normalizeIpeDate(mensal.cell(row, 'Data_Referencia'));
    if (competencia == null) continue;
    final versao =
        int.tryParse(mensal.cell(row, 'Versao').split('.').first) ?? 0;
    final identity = '$ticker|$competencia';
    if (bestVersion.containsKey(identity) && versao < bestVersion[identity]!) {
      continue;
    }
    final qk = quarterKey(competencia);
    final result = qk == null ? null : resultado['$cnpj|$qk'];
    final vacKey = qk == null ? '' : '$cnpj|$qk';
    final samples = vacancias[vacKey] ?? const <double>[];
    final String estado;
    double? media;
    if (!trimestralLido) {
      estado = 'traco';
    } else if (!imoveis.contains(vacKey)) {
      estado = 'nao_aplica';
    } else if (samples.isEmpty) {
      estado = 'traco';
    } else {
      estado = 'numero';
      media = samples.reduce((a, b) => a + b) / samples.length;
    }
    bestVersion[identity] = versao;
    best[identity] = CorporateEvent(
      ticker: ticker,
      assetClass: assetClassByTicker[ticker] ?? 'fiis',
      eventType: 'informe_mensal',
      title: _withCompetence('Informe mensal', competencia),
      occursOn: competencia,
      source: 'cvm-fii-informe',
      documentUrl: '',
      batch: batch,
      patrimonioLiquido: parseCvmNumber(mensal.cell(row, 'Patrimonio_Liquido')),
      resultadoTrimestral: trimestralLido ? result?.$1 : null,
      resultadoRotulo: trimestralLido ? (result?.$2 ?? '') : '',
      vacanciaPercent: media,
      vacanciaEstado: estado,
    );
  }
  return best.values.toList();
}

List<CorporateEvent> eventsFromFiiExtract(
  Map<String, dynamic> json, {
  required List<Issuer> issuers,
  required Map<String, String> assetClassByTicker,
  String batch = '',
}) {
  if (json['documents'] is! List) {
    throw const FormatException('Extrato de FII sem documents.');
  }
  final tickerByCnpj = _tickerByCnpj(issuers, assetClassByTicker);
  final events = <CorporateEvent>[];
  for (final raw in json['documents'] as List) {
    if (raw is! Map) continue;
    final row = Map<String, dynamic>.from(raw);
    final cnpj = normalizeCnpj('${row['cnpj'] ?? ''}');
    final ticker = tickerByCnpj[cnpj];
    if (ticker == null) continue;
    final mapped = mapFiiEventualRow(
      cnpj: cnpj,
      tpDoc: '${row['tpDoc'] ?? ''}',
      dtComptc: '${row['dtComptc'] ?? ''}',
      dtReceb: '${row['dtReceb'] ?? ''}',
      link: '${row['link'] ?? ''}',
      denom: '${row['denom'] ?? ''}',
      ticker: ticker,
      assetClass: assetClassByTicker[ticker] ?? 'fiis',
    );
    if (mapped == null) continue;
    events.add(
      CorporateEvent(
        ticker: mapped.ticker,
        assetClass: mapped.assetClass,
        eventType: mapped.eventType,
        title: mapped.title,
        occursOn: mapped.occursOn,
        source: 'cvm-fii',
        documentUrl: mapped.documentUrl,
        batch: batch,
      ),
    );
  }
  final informes = json['informes'];
  if (informes is List) {
    final trimestral = json['trimestralIncluido'] == true;
    for (final raw in informes) {
      if (raw is! Map) continue;
      final row = Map<String, dynamic>.from(raw);
      final cnpj = normalizeCnpj('${row['cnpj'] ?? ''}');
      final ticker = tickerByCnpj[cnpj];
      if (ticker == null) continue;
      final competencia = normalizeIpeDate('${row['competencia'] ?? ''}');
      if (competencia == null) continue;
      final estado =
          '${row['vacanciaEstado'] ?? (trimestral ? 'traco' : 'traco')}';
      events.add(
        CorporateEvent(
          ticker: ticker,
          assetClass: assetClassByTicker[ticker] ?? 'fiis',
          eventType: 'informe_mensal',
          title: _withCompetence('Informe mensal', competencia),
          occursOn: competencia,
          source: 'cvm-fii-informe',
          batch: batch,
          patrimonioLiquido: toD(row['patrimonioLiquido']),
          resultadoTrimestral: trimestral ? toD(row['resultado']) : null,
          resultadoRotulo: trimestral ? '${row['resultadoRotulo'] ?? ''}' : '',
          vacanciaPercent: estado == 'numero' ? toD(row['vacancia']) : null,
          vacanciaEstado: estado.isEmpty ? 'traco' : estado,
        ),
      );
    }
  }
  return dedupEvents(events);
}

/// Atualiza situação e CNPJ dos tickers que o mapa já tem. Não cria ticker.
List<Issuer> applyRegistroCsv(List<Issuer> issuers, String csv) {
  final parsed = parseSemicolonCsv(csv);
  if (parsed.isEmpty) {
    throw const FormatException('Cadastro de fundos sem cabeçalho.');
  }
  final header = [
    for (final cell in parsed.first) cell.trim().replaceAll('\uFEFF', ''),
  ];
  final index = <String, int>{
    for (var i = 0; i < header.length; i++) header[i]: i,
  };
  final cnpjColumn = index.containsKey('CNPJ_Classe')
      ? 'CNPJ_Classe'
      : (index.containsKey('CNPJ_Fundo_Classe') ? 'CNPJ_Fundo_Classe' : null);
  final situacaoColumn = index.containsKey('Situacao')
      ? 'Situacao'
      : (index.containsKey('Situacao_Classe') ? 'Situacao_Classe' : null);
  if (cnpjColumn == null || situacaoColumn == null) {
    throw FormatException(
      'Cabeçalho do cadastro mudou: falta ${[if (cnpjColumn == null) 'CNPJ_Classe', if (situacaoColumn == null) 'Situacao'].join(', ')}.',
    );
  }
  String cell(List<String> row, String column) {
    final at = index[column]!;
    return at < row.length ? row[at].trim() : '';
  }

  final byCnpj = <String, String>{};
  for (final row in parsed.skip(1)) {
    final cnpj = normalizeCnpj(cell(row, cnpjColumn));
    if (cnpj.isEmpty) continue;
    byCnpj[cnpj] = cell(row, situacaoColumn);
  }
  return [
    for (final issuer in issuers)
      if (issuer.cnpj.isEmpty || !byCnpj.containsKey(issuer.cnpj))
        issuer
      else
        Issuer(
          ticker: issuer.ticker,
          root: issuer.root,
          cnpj: issuer.cnpj,
          cvmCode: issuer.cvmCode,
          shortName: issuer.shortName,
          situation: byCnpj[issuer.cnpj] ?? '',
        ),
  ];
}

/// Dois fundos com nome parecido não escolhem CNPJ para um ticker ausente.
List<Issuer> issuersUnchangedByName(List<Issuer> before, List<Issuer> after) {
  final known = before.map((issuer) => issuer.ticker).toSet();
  return [
    for (final issuer in after)
      if (known.contains(issuer.ticker)) issuer,
  ];
}

List<int>? csvBytesNamed(List<int> zipBytes, bool Function(String name) match) {
  final archive = ZipDecoder().decodeBytes(zipBytes);
  for (final file in archive) {
    if (!file.isFile) continue;
    if (!file.name.toLowerCase().endsWith('.csv')) continue;
    if (!match(file.name.toLowerCase())) continue;
    final content = file.content;
    if (content is List<int> && content.isNotEmpty) return content;
  }
  return null;
}

String? latin1Csv(List<int>? bytes) =>
    bytes == null ? null : latin1.decode(bytes);

Map<String, String> _tickerByCnpj(
  List<Issuer> issuers,
  Map<String, String> assetClassByTicker,
) {
  final out = <String, String>{};
  for (final issuer in issuers) {
    if (!assetClassByTicker.containsKey(issuer.ticker)) continue;
    if (issuer.cnpj.isEmpty) continue;
    out.putIfAbsent(issuer.cnpj, () => issuer.ticker);
  }
  return out;
}

List<Map<String, dynamic>> parseFiiBundleEntry(Map<String, dynamic> args) {
  final issuers = [
    for (final raw in args['issuers'] as List)
      Issuer.fromJson(Map<String, dynamic>.from(raw as Map)),
  ];
  final classes = Map<String, String>.from(args['classes'] as Map);
  final year = args['year'];
  final batch = 'cvm-$year';
  final events = <CorporateEvent>[];
  final eventual = args['eventual'];
  if (eventual is String && eventual.isNotEmpty) {
    events.addAll(
      parseFiiEventualCsv(
        eventual,
        issuers: issuers,
        assetClassByTicker: classes,
        batch: batch,
      ),
    );
  }
  final extract = args['extract'];
  if (extract is Map) {
    events.addAll(
      eventsFromFiiExtract(
        Map<String, dynamic>.from(extract),
        issuers: issuers,
        assetClassByTicker: classes,
        batch: batch,
      ),
    );
  }
  final complemento = args['complemento'];
  if (complemento is String && complemento.isNotEmpty) {
    events.addAll(
      parseInformeCsvs(
        complementoCsv: complemento,
        resultadoCsv: args['resultado'] as String?,
        imovelCsv: args['imovel'] as String?,
        trimestralLido: args['trimestralLido'] == true,
        issuers: issuers,
        assetClassByTicker: classes,
        batch: batch,
      ),
    );
  }
  return dedupEvents(events).map((event) => event.toJson()).toList();
}
