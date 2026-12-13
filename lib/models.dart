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

const classOrder = ['fiis', 'acoes_br', 'renda_fixa', 'previdencia', 'stocks_eua', 'tesouro', 'bdrs', 'cripto'];

const classMeta = <String, ClassMeta>{
  'fiis': ClassMeta('fiis', 'FIIs', kCobalt, Icons.apartment_rounded),
  'acoes_br': ClassMeta('acoes_br', 'Ações BR', kEmerald, Icons.candlestick_chart_rounded),
  'renda_fixa': ClassMeta('renda_fixa', 'Renda Fixa', kGold, Icons.savings_rounded),
  'previdencia': ClassMeta('previdencia', 'Previdência', kViolet, Icons.umbrella_rounded),
  'stocks_eua': ClassMeta('stocks_eua', 'Stocks EUA', kCyan, Icons.public_rounded),
  'tesouro': ClassMeta('tesouro', 'Tesouro Direto', kOrange, Icons.account_balance_rounded),
  'bdrs': ClassMeta('bdrs', 'BDRs', kRose, Icons.language_rounded),
  'cripto': ClassMeta('cripto', 'Cripto', kAmber, Icons.currency_bitcoin_rounded),
};

ClassMeta metaOf(String k) => classMeta[k] ?? ClassMeta(k, k, kSlate, Icons.category_rounded);

bool isBalanceClass(String c) => c == 'renda_fixa' || c == 'previdencia';

class Position {
  String ticker, name, assetClass, currency;
  double? quantity, averagePrice, currentPrice, note, balance, marketValue, dayChangePct;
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
  })  : name = name ?? ticker,
        extra = extra ?? {};

  static const _keys = {
    'ticker', 'name', 'assetClass', 'currency', 'quantity', 'averagePrice', 'currentPrice', 'note',
    'idealPercent', 'balance', 'marketValue', 'indexer', 'institution', 'dayChangePct',
    'variationPercent', 'returnPercent', 'refPrice'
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
    if (quantity != null && currentPrice != null) return quantity! * currentPrice!;
    return marketValue ?? balance ?? 0;
  }

  double valueBrl(double fx) => currency == 'USD' ? nativeValue() * fx : nativeValue();

  double? get costNative =>
      (!balanceClass && quantity != null && averagePrice != null) ? quantity! * averagePrice! : null;

  /// Variação: somente preço (cotação atual vs. preço médio).
  double? get variation {
    if (!balanceClass && averagePrice != null && averagePrice! > 0 && currentPrice != null) {
      return (currentPrice! / averagePrice! - 1) * 100;
    }
    return variationPercent;
  }

  /// Rentabilidade: retorno total gravado no snapshot (inclui proventos e vendas),
  /// ajustado apenas pelo movimento de preço desde o snapshot.
  double? get totalReturn {
    if (returnPercent == null) return variation;
    if (!balanceClass && refPrice != null && currentPrice != null && averagePrice != null && averagePrice! > 0) {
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

class Txn {
  final String date, ticker, assetClass, type, currency;
  final double quantity, unitPrice;
  final double? totalAmount;
  final String? source, notes;
  const Txn({
    required this.date,
    required this.ticker,
    required this.assetClass,
    required this.type,
    required this.quantity,
    required this.unitPrice,
    this.totalAmount,
    this.currency = 'BRL',
    this.source,
    this.notes,
  });
  factory Txn.fromJson(Map<String, dynamic> j) => Txn(
        date: (j['date'] ?? '').toString(),
        ticker: (j['ticker'] ?? '').toString(),
        assetClass: (j['assetClass'] ?? '').toString(),
        type: (j['type'] ?? 'compra').toString().toLowerCase(),
        quantity: toD(j['quantity']) ?? 0,
        unitPrice: toD(j['unitPrice']) ?? 0,
        totalAmount: toD(j['totalAmount']),
        currency: (j['currency'] ?? 'BRL').toString(),
        source: j['source']?.toString(),
        notes: j['notes']?.toString(),
      );
  Map<String, dynamic> toJson() => {
        'date': date,
        'ticker': ticker,
        'assetClass': assetClass,
        'type': type,
        'quantity': quantity,
        'unitPrice': unitPrice,
        'totalAmount': totalAmount,
        'currency': currency,
        'source': source,
        'notes': notes,
      };
  bool get isBuy => type == 'compra';
  double get total => totalAmount ?? quantity * unitPrice;
}

class Dividend {
  final String ticker, assetClass, exDate, payDate, type, typeLabel, status, currency;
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
  PortfolioInfo(this.name, this.targetPatrimony, this.targetMonthlyDividends, this.monthlyContribution);
}

class Snapshot {
  PortfolioInfo portfolio;
  List<ClassTarget> classTargets;
  List<Position> positions;
  List<Txn> transactions;
  List<Dividend> dividends;
  List<MonthTotal> monthly;
  Map<String, dynamic> source;

  Snapshot({
    required this.portfolio,
    required this.classTargets,
    required this.positions,
    required this.transactions,
    required this.dividends,
    required this.monthly,
    required this.source,
  });

  static List<Map<String, dynamic>> _list(dynamic v) =>
      v is List ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList() : [];

  factory Snapshot.fromJson(Map<String, dynamic> j) {
    if (j['positions'] is! List) {
      throw const FormatException('JSON sem a lista "positions" — não parece um snapshot do Comprei no Topo.');
    }
    final p = (j['portfolio'] is Map) ? Map<String, dynamic>.from(j['portfolio']) : <String, dynamic>{};
    return Snapshot(
      portfolio: PortfolioInfo(
        (p['name'] ?? 'Comprei no Topo').toString(),
        toD(p['targetPatrimony']) ?? 1000000,
        toD(p['targetMonthlyDividends']) ?? 5500,
        toD(p['monthlyContribution']) ?? 6000,
      ),
      classTargets: _list(j['classTargets'])
          .map((e) => ClassTarget((e['assetClass'] ?? '').toString(), toD(e['targetPercent']) ?? 0,
              (e['label'] ?? e['assetClass'] ?? '').toString()))
          .toList(),
      positions: _list(j['positions']).map(Position.fromJson).toList(),
      transactions: _list(j['transactions']).map(Txn.fromJson).toList(),
      dividends: _list(j['dividends']).map(Dividend.fromJson).toList(),
      monthly: _list(j['monthlyDividendsHistory'])
          .map((e) => MonthTotal((toD(e['year']) ?? 0).toInt(), (toD(e['month']) ?? 0).toInt(), toD(e['total']) ?? 0))
          .toList(),
      source: (j['source'] is Map) ? Map<String, dynamic>.from(j['source']) : {},
    );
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
            .map((c) => {'assetClass': c.assetClass, 'targetPercent': c.targetPercent, 'label': c.label})
            .toList(),
        'positions': positions.map((e) => e.toJson()).toList(),
        'transactions': transactions.map((e) => e.toJson()).toList(),
        'dividends': dividends.map((e) => e.toJson()).toList(),
        'monthlyDividendsHistory':
            monthly.map((m) => {'year': m.year, 'month': m.month, 'total': m.total}).toList(),
        'source': source,
      };
}
