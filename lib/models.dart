import 'package:material_ui/material_ui.dart';

import 'theme.dart';

double? toD(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v.replaceAll(',', '.'));
  return null;
}

class ClassMeta {
  final String key, label;
  final Color color;
  final IconData icon;
  const ClassMeta(this.key, this.label, this.color, this.icon);
}

const classOrder = [
  'fiis',
  'acoes_br',
  'renda_fixa',
  'previdencia',
  'stocks_eua',
  'tesouro',
  'bdrs',
  'cripto',
];

const classMeta = <String, ClassMeta>{
  'fiis': ClassMeta('fiis', 'FIIs', kCobalt, Icons.apartment_rounded),
  'acoes_br': ClassMeta(
    'acoes_br',
    'Ações BR',
    kEmerald,
    Icons.candlestick_chart_rounded,
  ),
  'renda_fixa': ClassMeta(
    'renda_fixa',
    'Renda Fixa',
    kGold,
    Icons.savings_rounded,
  ),
  'previdencia': ClassMeta(
    'previdencia',
    'Previdência',
    kViolet,
    Icons.umbrella_rounded,
  ),
  'stocks_eua': ClassMeta(
    'stocks_eua',
    'Stocks EUA',
    kCyan,
    Icons.public_rounded,
  ),
  'tesouro': ClassMeta(
    'tesouro',
    'Tesouro Direto',
    kOrange,
    Icons.account_balance_rounded,
  ),
  'bdrs': ClassMeta('bdrs', 'BDRs', kRose, Icons.language_rounded),
  'cripto': ClassMeta(
    'cripto',
    'Cripto',
    kAmber,
    Icons.currency_bitcoin_rounded,
  ),
};

ClassMeta metaOf(String k) =>
    classMeta[k] ?? ClassMeta(k, k, kSlate, Icons.category_rounded);

bool isBalanceClass(String c) => c == 'renda_fixa' || c == 'previdencia';

class Position {
  String ticker, name, assetClass, currency;
  double? quantity,
      averagePrice,
      currentPrice,
      note,
      balance,
      marketValue,
      dayChangePct;
  double? variationPercent, returnPercent, refPrice;
  double idealPercent;
  String? indexer, institution;
  Map<String, dynamic> extra;

  Position({
    required this.ticker,
    String? name,
    required this.assetClass,
    this.currency = 'BRL',
    this.quantity,
    this.averagePrice,
    this.currentPrice,
    this.note,
    this.balance,
    this.marketValue,
    this.dayChangePct,
    this.variationPercent,
    this.returnPercent,
    this.refPrice,
    this.idealPercent = 0,
    this.indexer,
    this.institution,
    Map<String, dynamic>? extra,
  }) : name = name ?? ticker,
       extra = extra ?? {};

  static const _keys = {
    'ticker',
    'name',
    'assetClass',
    'currency',
    'quantity',
    'averagePrice',
    'currentPrice',
    'note',
    'idealPercent',
    'balance',
    'marketValue',
    'indexer',
    'institution',
    'dayChangePct',
    'variationPercent',
    'returnPercent',
    'refPrice',
  };

  factory Position.fromJson(Map<String, dynamic> j) => Position(
    ticker: '${j['ticker']}',
    name: j['name']?.toString(),
    assetClass: (j['assetClass'] ?? 'acoes_br').toString(),
    currency: (j['currency'] ?? 'BRL').toString(),
    quantity: toD(j['quantity']),
    averagePrice: toD(j['averagePrice']),
    currentPrice: toD(j['currentPrice']),
    note: toD(j['note']),
    balance: toD(j['balance']),
    marketValue: toD(j['marketValue']),
    dayChangePct: toD(j['dayChangePct']),
    variationPercent: toD(j['variationPercent']),
    returnPercent: toD(j['returnPercent']),
    refPrice: toD(j['refPrice']) ?? toD(j['currentPrice']),
    idealPercent: toD(j['idealPercent']) ?? 0,
    indexer: j['indexer']?.toString(),
    institution: j['institution']?.toString(),
    extra: Map<String, dynamic>.of(j)..removeWhere((k, _) => _keys.contains(k)),
  );

  Map<String, dynamic> toJson() => {
    ...extra,
    'ticker': ticker,
    'name': name,
    'assetClass': assetClass,
    'currency': currency,
    'quantity': quantity,
    'averagePrice': averagePrice,
    'currentPrice': currentPrice,
    'note': note,
    'idealPercent': idealPercent,
    'balance': balance,
    if (marketValue != null) 'marketValue': marketValue,
    if (indexer != null) 'indexer': indexer,
    if (institution != null) 'institution': institution,
    if (dayChangePct != null) 'dayChangePct': dayChangePct,
    if (variationPercent != null) 'variationPercent': variationPercent,
    if (returnPercent != null) 'returnPercent': returnPercent,
    if (refPrice != null) 'refPrice': refPrice,
  };

  bool get balanceClass => isBalanceClass(assetClass);
  bool get usesQuote => !balanceClass && assetClass != 'tesouro';

  double nativeValue() {
    if (balanceClass) return balance ?? 0;
    if (quantity != null && currentPrice != null) {
      return quantity! * currentPrice!;
    }
    return marketValue ?? balance ?? 0;
  }

  double valueBrl(double fx) =>
      currency == 'USD' ? nativeValue() * fx : nativeValue();

  double? get costNative =>
      (!balanceClass && quantity != null && averagePrice != null)
      ? quantity! * averagePrice!
      : null;

  /// Variação: somente preço (cotação atual vs. preço médio).
  double? get variation {
    if (!balanceClass &&
        averagePrice != null &&
        averagePrice! > 0 &&
        currentPrice != null) {
      return (currentPrice! / averagePrice! - 1) * 100;
    }
    return variationPercent;
  }

  /// Rentabilidade: retorno total gravado no snapshot (inclui proventos e vendas),
  /// ajustado apenas pelo movimento de preço desde o snapshot.
  double? get totalReturn {
    if (returnPercent == null) return variation;
    if (!balanceClass &&
        refPrice != null &&
        currentPrice != null &&
        averagePrice != null &&
        averagePrice! > 0) {
      return returnPercent! + (currentPrice! - refPrice!) / averagePrice! * 100;
    }
    return returnPercent;
  }

  /// Custo (valor investido) em R\$.
  double costBrl(double fx) {
    final c = costNative;
    if (c != null && c > 0) return currency == 'USD' ? c * fx : c;
    final v = valueBrl(fx);
    final vp = variationPercent;
    if (vp != null && vp > -99) return v / (1 + vp / 100);
    return v;
  }
}

enum TxnKind { compra, venda, aporte, retirada, renda, custo }

class Txn {
  final String date, ticker, assetClass, type, currency, id;
  final double? units, price, totalAmount, fees, taxes, usdBrl;
  final String? source, notes;
  final bool legacy;
  const Txn({
    required this.date,
    required this.type,
    this.id = '',
    this.ticker = '',
    this.assetClass = '',
    double? quantity,
    double? unitPrice,
    this.totalAmount,
    this.currency = 'BRL',
    this.source,
    this.notes,
    this.fees,
    this.taxes,
    this.usdBrl,
    this.legacy = false,
  }) : units = quantity,
       price = unitPrice;

  factory Txn.fromJson(Map<String, dynamic> j) => Txn(
    id: j['id'] as String? ?? '',
    legacy: j['legacy'] == true,
    date: (j['date'] ?? '').toString(),
    ticker: (j['ticker'] ?? '').toString(),
    assetClass: (j['assetClass'] ?? '').toString(),
    type: (j['type'] ?? '').toString().toLowerCase(),
    quantity: toD(j['quantity']),
    unitPrice: toD(j['unitPrice']),
    totalAmount: toD(j['totalAmount']),
    fees: toD(j['fees']),
    taxes: toD(j['taxes']),
    usdBrl: toD(j['usdBrl']),
    currency: (j['currency'] ?? '').toString(),
    source: j['source']?.toString(),
    notes: j['notes']?.toString(),
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'legacy': legacy,
    'date': date,
    'ticker': ticker,
    'assetClass': assetClass,
    'type': type,
    'quantity': units,
    'unitPrice': price,
    'totalAmount': totalAmount,
    'currency': currency,
    'source': source,
    'notes': notes,
    'fees': fees,
    'taxes': taxes,
    'usdBrl': usdBrl,
  };

  // Compatibility for the trade-only widgets.
  double get quantity => units ?? 0;
  double get unitPrice => price ?? 0;
  bool get isBuy => type == 'compra';
  bool get isTrade => isBuy || type == 'venda';
  double get total => totalAmount ?? quantity * unitPrice;
  bool get costsKnown => fees != null && taxes != null;
  bool get external => !legacy && (type == 'aporte' || type == 'retirada');
  double? get externalBrl {
    if (!external || totalAmount == null) return null;
    final rate = currency == 'BRL'
        ? 1.0
        : currency == 'USD'
        ? usdBrl
        : null;
    if (rate == null || rate <= 0 || !rate.isFinite) return null;
    return (type == 'aporte' ? 1 : -1) * totalAmount! * rate;
  }

  bool sameMovement(Txn other) =>
      date == other.date &&
      ticker == other.ticker &&
      type == other.type &&
      currency == other.currency &&
      units == other.units &&
      price == other.price &&
      total == other.total;

  bool overlapsDividend(Iterable<Dividend> dividends) =>
      type == 'renda' &&
      dividends.any(
        (d) =>
            d.payDate == date &&
            d.currency == currency &&
            (ticker.trim().isEmpty ||
                d.ticker.toUpperCase() == ticker.trim().toUpperCase()),
      );

  void validate() {
    final day = DateTime.tryParse(date);
    bool positive(double? n) => n != null && n.isFinite && n > 0;
    if (day == null ||
        date.length != 10 ||
        day.toIso8601String().split('T').first != date ||
        !TxnKind.values.any((k) => k.name == type) ||
        !const {'BRL', 'USD'}.contains(currency) ||
        id.trim().isEmpty ||
        (source ?? '').trim().isEmpty ||
        (usdBrl != null && (currency != 'USD' || !positive(usdBrl))) ||
        [fees, taxes].nonNulls.any((n) => !n.isFinite || n < 0) ||
        !positive(total) ||
        (isTrade &&
            (ticker.trim().isEmpty ||
                ticker != ticker.trim().toUpperCase() ||
                assetClass.trim().isEmpty)) ||
        (!isTrade && (units != null || price != null || totalAmount == null)) ||
        (isTrade &&
            !(isBalanceClass(assetClass) && units == null && price == null) &&
            (!positive(units) ||
                !positive(price) ||
                (total - quantity * unitPrice).abs() > 0.005))) {
      throw const FormatException('Movimentação inválida.');
    }
  }
}

class Dividend {
  final String ticker,
      assetClass,
      exDate,
      payDate,
      type,
      typeLabel,
      status,
      currency;
  final double quantity, unitAmount, grossAmount, netAmount;
  const Dividend({
    required this.ticker,
    required this.assetClass,
    required this.exDate,
    required this.payDate,
    required this.type,
    required this.typeLabel,
    required this.status,
    required this.quantity,
    required this.unitAmount,
    required this.grossAmount,
    required this.netAmount,
    required this.currency,
  });
  factory Dividend.fromJson(Map<String, dynamic> j) => Dividend(
    ticker: (j['ticker'] ?? '').toString(),
    assetClass: (j['assetClass'] ?? '').toString(),
    exDate: (j['exDate'] ?? '').toString(),
    payDate: (j['payDate'] ?? '').toString(),
    type: (j['type'] ?? '').toString(),
    typeLabel: (j['typeLabel'] ?? j['type'] ?? '').toString(),
    status: (j['status'] ?? '').toString(),
    quantity: toD(j['quantity']) ?? 0,
    unitAmount: toD(j['unitAmount']) ?? 0,
    grossAmount: toD(j['grossAmount']) ?? 0,
    netAmount: toD(j['netAmount']) ?? toD(j['grossAmount']) ?? 0,
    currency: (j['currency'] ?? 'BRL').toString(),
  );
  Map<String, dynamic> toJson() => {
    'ticker': ticker,
    'assetClass': assetClass,
    'exDate': exDate,
    'payDate': payDate,
    'type': type,
    'typeLabel': typeLabel,
    'status': status,
    'quantity': quantity,
    'unitAmount': unitAmount,
    'grossAmount': grossAmount,
    'netAmount': netAmount,
    'currency': currency,
  };
  bool get paid => status.toLowerCase().startsWith('pago');
}

class MonthTotal {
  final int year, month;
  final double total;
  const MonthTotal(this.year, this.month, this.total);
  int get key => year * 12 + month;
}

class ClassTarget {
  final String assetClass, label;
  double targetPercent;
  ClassTarget(this.assetClass, this.targetPercent, this.label);
}

class PortfolioInfo {
  String name;
  double targetPatrimony, targetMonthlyDividends, monthlyContribution;
  PortfolioInfo(
    this.name,
    this.targetPatrimony,
    this.targetMonthlyDividends,
    this.monthlyContribution,
  );
}

class Snapshot {
  PortfolioInfo portfolio;
  List<ClassTarget> classTargets;
  List<Position> positions;
  List<Txn> transactions;
  int nextTxn = 1;
  // Only the starting position for each locally traded instrument.
  final Map<String, Position?> opening = {};
  List<Dividend> dividends;
  List<MonthTotal> monthly;
  Map<String, dynamic> source;

  /// Endereço https do Worker. O token não mora aqui.
  String workerUrl;

  Snapshot({
    required this.portfolio,
    required this.classTargets,
    required this.positions,
    required this.transactions,
    required this.dividends,
    required this.monthly,
    required this.source,
    this.workerUrl = '',
  });

  static List<Map<String, dynamic>> _list(dynamic v) => v is List
      ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
      : [];

  factory Snapshot.fromJson(Map<String, dynamic> j) {
    if (j['positions'] is! List) {
      throw const FormatException(
        'JSON sem a lista "positions" — não parece um snapshot do Comprei no Topo.',
      );
    }
    final p = (j['portfolio'] is Map)
        ? Map<String, dynamic>.from(j['portfolio'])
        : <String, dynamic>{};
    final version = j['txnVersion'] ?? 1;
    if (version != 1 && version != 2) {
      throw const FormatException('Versão incompatível.');
    }
    if (j['transactions'] != null &&
        (j['transactions'] is! List ||
            (j['transactions'] as List).any((r) => r is! Map))) {
      throw const FormatException('Lista de movimentações inválida.');
    }
    final ids = <String>{};
    final rows = <Txn>[];
    for (final (i, row) in _list(j['transactions']).indexed) {
      final t = Txn.fromJson({
        ...row,
        if (version == 1) ...{'legacy': true, 'id': row['id'] ?? 'legacy-$i'},
      });
      if (t.id.trim().isEmpty || !ids.add(t.id)) {
        throw const FormatException('Identidade inválida ou repetida.');
      }
      if (!t.legacy) {
        t.validate();
        if (rows.any(t.sameMovement)) {
          throw const FormatException('Movimentação duplicada.');
        }
      }
      rows.add(t);
    }
    final snapshot = Snapshot(
      portfolio: PortfolioInfo(
        (p['name'] ?? 'Comprei no Topo').toString(),
        toD(p['targetPatrimony']) ?? 1000000,
        toD(p['targetMonthlyDividends']) ?? 5500,
        toD(p['monthlyContribution']) ?? 6000,
      ),
      classTargets: _list(j['classTargets'])
          .map(
            (e) => ClassTarget(
              (e['assetClass'] ?? '').toString(),
              toD(e['targetPercent']) ?? 0,
              (e['label'] ?? e['assetClass'] ?? '').toString(),
            ),
          )
          .toList(),
      positions: _list(j['positions']).map(Position.fromJson).toList(),
      transactions: rows,
      dividends: _list(j['dividends']).map(Dividend.fromJson).toList(),
      monthly: _list(j['monthlyDividendsHistory'])
          .map(
            (e) => MonthTotal(
              (toD(e['year']) ?? 0).toInt(),
              (toD(e['month']) ?? 0).toInt(),
              toD(e['total']) ?? 0,
            ),
          )
          .toList(),
      source: (j['source'] is Map)
          ? Map<String, dynamic>.from(j['source'])
          : {},
      workerUrl: _workerUrl(j['workerUrl']),
    );
    if (version == 2) {
      snapshot.nextTxn = j['nextTxn'] as int;
      for (final entry in (j['opening'] as Map<String, dynamic>).entries) {
        snapshot.opening[entry.key] = entry.value == null
            ? null
            : Position.fromJson(entry.value);
      }
    }
    for (final t in rows.where((t) => !t.legacy)) {
      if (t.overlapsDividend(snapshot.dividends) ||
          (t.isTrade && !snapshot.opening.containsKey(t.ticker))) {
        throw const FormatException('Movimentação sem conciliação.');
      }
    }
    return snapshot;
  }

  static String _workerUrl(dynamic raw) {
    if (raw == null) return '';
    final text = raw.toString().trim();
    if (text.isEmpty) return '';
    final uri = Uri.tryParse(text);
    if (uri == null || uri.scheme != 'https' || uri.userInfo.isNotEmpty) {
      return '';
    }
    if (uri.host.isEmpty) return '';
    if (RegExp(r'^\d{1,3}(?:\.\d{1,3}){3}$').hasMatch(uri.host)) return '';
    if (uri.host.startsWith('[') || uri.host.contains(':')) return '';
    return text;
  }

  Map<String, dynamic> toJson() => {
    'clearExisting': true,
    'portfolio': {
      'name': portfolio.name,
      'targetPatrimony': portfolio.targetPatrimony,
      'targetMonthlyDividends': portfolio.targetMonthlyDividends,
      'monthlyContribution': portfolio.monthlyContribution,
    },
    'classTargets': classTargets
        .map(
          (c) => {
            'assetClass': c.assetClass,
            'targetPercent': c.targetPercent,
            'label': c.label,
          },
        )
        .toList(),
    'positions': positions.map((e) => e.toJson()).toList(),
    'txnVersion': 2,
    'nextTxn': nextTxn,
    'opening': opening.map((k, v) => MapEntry(k, v?.toJson())),
    'transactions': transactions.map((e) => e.toJson()).toList(),
    'dividends': dividends.map((e) => e.toJson()).toList(),
    'monthlyDividendsHistory': monthly
        .map((m) => {'year': m.year, 'month': m.month, 'total': m.total})
        .toList(),
    'source': source,
    if (workerUrl.isNotEmpty) 'workerUrl': workerUrl,
  };
}

/// Tipos fechados de evento corporativo. Qualquer outro valor vira `outro`.
const eventTypes = <String>{
  'fato_relevante',
  'comunicado',
  'resultado',
  'assembleia',
  'subscricao',
  'desdobramento',
  'grupamento',
  'data_com',
  'pagamento',
  'relatorio_gerencial',
  'informe_mensal',
  'outro',
};

const newsCategories = <String>{
  'resultado',
  'provento',
  'societario',
  'mercado',
};

/// Classes que geram busca de notícia. Cripto, renda fixa, previdência e tesouro ficam de fora.
const newsClasses = <String>{'acoes_br', 'fiis', 'bdrs', 'stocks_eua'};

/// Classes sem protocolo CVM neste calendário.
const noCvmProtocolClasses = <String>{
  'renda_fixa',
  'previdencia',
  'tesouro',
  'cripto',
};

const eventTypeLabels = <String, String>{
  'fato_relevante': 'Fato relevante',
  'comunicado': 'Comunicado',
  'resultado': 'Resultado',
  'assembleia': 'Assembleia',
  'subscricao': 'Subscrição',
  'desdobramento': 'Desdobramento',
  'grupamento': 'Grupamento',
  'data_com': 'Data com',
  'pagamento': 'Pagamento',
  'relatorio_gerencial': 'Relatório gerencial',
  'informe_mensal': 'Informe mensal',
  'outro': 'Outro',
};

const impactLabels = <String, String>{
  'alto': 'Alto',
  'medio': 'Médio',
  'info': 'Info',
};

const newsCategoryLabels = <String, String>{
  'resultado': 'Resultado',
  'provento': 'Provento',
  'societario': 'Societário',
  'mercado': 'Mercado',
};

String normalizeEventType(String? raw) {
  final value = (raw ?? '').trim();
  return eventTypes.contains(value) ? value : 'outro';
}

String normalizeNewsCategory(String? raw) {
  final value = (raw ?? '').trim();
  return newsCategories.contains(value) ? value : 'mercado';
}

/// Impacto derivado só do tipo. Valor gravado no JSON não entra aqui.
String impactTagFor(String eventType) {
  switch (eventType) {
    case 'fato_relevante':
    case 'resultado':
    case 'assembleia':
    case 'subscricao':
    case 'desdobramento':
    case 'grupamento':
      return 'alto';
    case 'relatorio_gerencial':
      return 'medio';
    case 'data_com':
    case 'pagamento':
    case 'informe_mensal':
      return 'info';
    default:
      return 'medio';
  }
}

/// `America/Sao_Paulo` é UTC−3 o ano inteiro desde o fim do horário de verão em 2019.
DateTime saoPauloWall(DateTime instant) =>
    instant.toUtc().subtract(const Duration(hours: 3));

DateTime saoPauloToday(DateTime instant) {
  final wall = saoPauloWall(instant);
  return DateTime.utc(wall.year, wall.month, wall.day);
}

/// Data de calendário, sem converter meia-noite UTC para o dia anterior.
DateTime? calendarDate(String? iso) {
  if (iso == null) return null;
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(iso.trim());
  if (match == null) return null;
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  if (month < 1 || month > 12 || day < 1 || day > 31) return null;
  return DateTime.utc(year, month, day);
}

String formatCalendarDate(String occursOn) {
  final day = calendarDate(occursOn);
  if (day == null) return occursOn;
  final dd = day.day.toString().padLeft(2, '0');
  final mm = day.month.toString().padLeft(2, '0');
  return '$dd/$mm/${day.year}';
}

bool occursOnIsUpcoming(String occursOn, DateTime now) {
  final day = calendarDate(occursOn);
  if (day == null) return false;
  return !day.isBefore(saoPauloToday(now));
}

bool occursOnIsRecent(String occursOn, DateTime now, {int days = 14}) {
  final day = calendarDate(occursOn);
  if (day == null) return false;
  final today = saoPauloToday(now);
  if (!day.isBefore(today)) return false;
  final start = today.subtract(Duration(days: days));
  return !day.isBefore(start);
}

class CorporateEvent {
  final String ticker;
  final String assetClass;
  final String eventType;
  final String title;
  final String occursOn;
  final String? occursAt;
  final String source;
  final String documentUrl;

  /// Lote de origem no cache (`cvm-2026`). Não vem do snapshot.
  final String batch;

  /// Números do card de informe. Ficam no cache do feed, nunca no snapshot.
  final double? patrimonioLiquido;
  final double? resultadoTrimestral;
  final String resultadoRotulo;
  final double? vacanciaPercent;

  /// `numero`, `traco` ou `nao_aplica`.
  final String vacanciaEstado;

  const CorporateEvent({
    required this.ticker,
    this.assetClass = '',
    required this.eventType,
    required this.title,
    required this.occursOn,
    this.occursAt,
    this.source = '',
    this.documentUrl = '',
    this.batch = '',
    this.patrimonioLiquido,
    this.resultadoTrimestral,
    this.resultadoRotulo = '',
    this.vacanciaPercent,
    this.vacanciaEstado = '',
  });

  String get impactTag => impactTagFor(eventType);

  bool isUpcoming(DateTime now) => occursOnIsUpcoming(occursOn, now);

  bool isDocument() =>
      source == 'cvm-ipe' ||
      source == 'cvm-fii' ||
      source == 'cvm-fii-informe' ||
      (source == 'demo' && eventType != 'data_com' && eventType != 'pagamento');

  factory CorporateEvent.fromJson(Map<String, dynamic> json) {
    final rawDate = (json['occursOn'] ?? '').toString();
    final parsed = calendarDate(rawDate);
    final occursOn = parsed == null
        ? rawDate
        : '${parsed.year.toString().padLeft(4, '0')}-'
              '${parsed.month.toString().padLeft(2, '0')}-'
              '${parsed.day.toString().padLeft(2, '0')}';
    return CorporateEvent(
      ticker: (json['ticker'] ?? '').toString(),
      assetClass: (json['assetClass'] ?? '').toString(),
      eventType: normalizeEventType(json['eventType']?.toString()),
      title: (json['title'] ?? '').toString(),
      occursOn: occursOn,
      occursAt: json['occursAt']?.toString(),
      source: (json['source'] ?? '').toString(),
      documentUrl: (json['documentUrl'] ?? '').toString(),
      batch: (json['batch'] ?? '').toString(),
      patrimonioLiquido: toD(json['patrimonioLiquido']),
      resultadoTrimestral: toD(json['resultadoTrimestral']),
      resultadoRotulo: (json['resultadoRotulo'] ?? '').toString(),
      vacanciaPercent: toD(json['vacanciaPercent']),
      vacanciaEstado: (json['vacanciaEstado'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'ticker': ticker,
    'assetClass': assetClass,
    'eventType': eventType,
    'title': title,
    'occursOn': occursOn,
    if (occursAt != null) 'occursAt': occursAt,
    'source': source,
    'documentUrl': documentUrl,
    if (batch.isNotEmpty) 'batch': batch,
    if (patrimonioLiquido != null) 'patrimonioLiquido': patrimonioLiquido,
    if (resultadoTrimestral != null) 'resultadoTrimestral': resultadoTrimestral,
    if (resultadoRotulo.isNotEmpty) 'resultadoRotulo': resultadoRotulo,
    if (vacanciaPercent != null) 'vacanciaPercent': vacanciaPercent,
    if (vacanciaEstado.isNotEmpty) 'vacanciaEstado': vacanciaEstado,
  };
}

String eventIdentity(CorporateEvent event) {
  final id = event.documentUrl.trim().isNotEmpty
      ? event.documentUrl.trim()
      : event.title.trim();
  return '${event.ticker}|${event.eventType}|${event.occursOn}|$id';
}

List<CorporateEvent> dedupEvents(Iterable<CorporateEvent> events) {
  final seen = <String>{};
  final out = <CorporateEvent>[];
  for (final event in events) {
    if (seen.add(eventIdentity(event))) out.add(event);
  }
  return out;
}

List<CorporateEvent> eventsFromJson(dynamic raw) {
  final list = raw is Map && raw['events'] is List
      ? raw['events'] as List
      : raw;
  if (list is! List) return const [];
  return [
    for (final item in list)
      if (item is Map) CorporateEvent.fromJson(Map<String, dynamic>.from(item)),
  ];
}

class PortfolioNewsItem {
  final String ticker;
  final String title;
  final String summary;
  final String source;
  final String publishedAt;
  final String url;
  final String category;
  final String sentiment;

  const PortfolioNewsItem({
    required this.ticker,
    required this.title,
    this.summary = '',
    this.source = '',
    this.publishedAt = '',
    this.url = '',
    this.category = 'mercado',
    this.sentiment = '',
  });

  factory PortfolioNewsItem.fromJson(Map<String, dynamic> json) {
    final sentiment = (json['sentiment'] ?? '').toString().trim();
    const allowed = {'positivo', 'neutro', 'negativo'};
    return PortfolioNewsItem(
      ticker: (json['ticker'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      summary: (json['summary'] ?? '').toString(),
      source: (json['source'] ?? '').toString(),
      publishedAt: (json['publishedAt'] ?? '').toString(),
      url: (json['url'] ?? '').toString(),
      category: normalizeNewsCategory(json['category']?.toString()),
      sentiment: allowed.contains(sentiment) ? sentiment : '',
    );
  }

  Map<String, dynamic> toJson() => {
    'ticker': ticker,
    'title': title,
    'summary': summary,
    'source': source,
    'publishedAt': publishedAt,
    'url': url,
    'category': category,
    'sentiment': sentiment,
  };
}

List<PortfolioNewsItem> newsFromJson(dynamic raw) {
  final list = raw is Map && raw['items'] is List ? raw['items'] as List : raw;
  if (list is! List) return const [];
  return [
    for (final item in list)
      if (item is Map)
        PortfolioNewsItem.fromJson(Map<String, dynamic>.from(item)),
  ];
}

String newsIdentity(PortfolioNewsItem item) => '${item.ticker}|${item.url}';

List<PortfolioNewsItem> dedupNews(Iterable<PortfolioNewsItem> items) {
  final seen = <String>{};
  final out = <PortfolioNewsItem>[];
  for (final item in items) {
    if (seen.add(newsIdentity(item))) out.add(item);
  }
  return out;
}
