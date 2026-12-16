import '../../analytics/engine.dart';
import '../../format.dart';
import '../../models.dart';

enum Field {
  balance('Saldo'),
  cost('Custo'),
  gain('Resultado não realizado'),
  priceReturn('Retorno de preço'),
  weight('Peso'),
  goal('Meta'),
  gap('Desvio'),
  dy('DY 12M'),
  yoc('YoC 12M'),
  price('Cotação'),
  average('Preço médio'),
  quantity('Quantidade'),
  note('Nota');

  const Field(this.label);
  final String label;
}

Asset identityOf(Position p) =>
    (ticker: p.ticker, group: p.assetClass, currency: p.currency);

String display(Result result) {
  final amount = result.value;
  if (amount == null) return 'N/D';
  final value = amount.numerator.toDouble() / amount.denominator.toDouble();
  if (!value.isFinite) return 'N/D';
  return switch (result.metric.unit) {
    Unit.brl => brl(value),
    Unit.percent => pct(value, d: 2),
    Unit.points => '${dec(value)} pp',
    Unit.ratio => dec(value),
  };
}

String fieldValue(Portfolio book, Position p, Field field) {
  String metric(Metric id) => display(book.evaluate(id, asset: identityOf(p)));
  bool positive(double? v) => v != null && v.isFinite && v > 0;
  String price(double? v) =>
      positive(v) && const {'BRL', 'USD'}.contains(p.currency)
      ? money(v!, p.currency)
      : 'N/D';
  return switch (field) {
    Field.balance => metric(Metric.nav),
    Field.cost => metric(Metric.cost),
    Field.gain => metric(Metric.pnlU),
    Field.weight => metric(Metric.weight),
    Field.gap => metric(Metric.target),
    Field.dy => metric(Metric.dy),
    Field.yoc => metric(Metric.yoc),
    Field.goal =>
      positive(p.idealPercent) && p.idealPercent <= 100
          ? pct(p.idealPercent, d: 2)
          : 'N/D',
    Field.price => price(p.currentPrice),
    Field.average => price(p.averagePrice),
    Field.priceReturn =>
      positive(p.currentPrice) &&
              positive(p.averagePrice) &&
              p.variation?.isFinite == true
          ? pct(p.variation!, d: 2, sign: true)
          : 'N/D',
    Field.quantity => positive(p.quantity) ? qty(p.quantity!) : 'N/D',
    Field.note => p.note?.isFinite == true ? dec(p.note!, 0) : 'N/D',
  };
}
