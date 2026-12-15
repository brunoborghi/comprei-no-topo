import 'package:comprei_no_topo/analytics/engine.dart';
import 'package:flutter_test/flutter_test.dart';

const a = (ticker: 'A', group: 'acoes_br', currency: 'BRL');
const b = (ticker: 'B', group: 'fiis', currency: 'BRL');
const usd = (ticker: 'C', group: 'stocks_eua', currency: 'USD');
final context = (asOf: DateTime.utc(2026, 3, 1), source: 'Sintético');
final lot = holding(a, quantity: 100, price: 25, average: 20, target: 45)!;
final jan = DateTime.utc(2026, 1);
final feb = DateTime.utc(2026, 2);
Payment payment({
  Asset asset = a,
  bool paid = true,
  String day = '2026-01-31',
  double net = 10,
  String type = 'JCP',
}) => (
  asset: asset,
  day: day,
  exDay: '2025-12-01',
  type: type,
  paid: paid,
  gross: 12,
  net: net,
  quantity: 1,
  unit: 12,
);
void check(Result r, num expected) {
  expect(r.status, Status.valid);
  expect(r.value, Amount.of(expected));
}

void missing(Result r) {
  expect(r.status, Status.unavailable);
  expect(r.value, isNull);
  expect(r.reason, isNotEmpty);
}

void main() {
  test('A01 patrimônio e rendimento ajustado', () {
    final p = Portfolio(context, [lot], adjusted12m: {a: 2});
    check(p.evaluate(Metric.nav), 2500);
    check(p.evaluate(Metric.cost), 2000);
    check(p.evaluate(Metric.pnlU), 500);
    check(p.evaluate(Metric.dy, asset: a), 8);
    check(p.evaluate(Metric.yoc, asset: a), 10);
  });
  test('A02 A03 sem fluxo externo ou baixa líquida comprovada', () {
    final p = Portfolio(context, [
      holding(a, quantity: 60, price: 20, average: 20)!,
    ]);
    check(p.evaluate(Metric.pnlU), 0);
    check(p.evaluate(Metric.cost), 1200);
    for (final m in [Metric.flow, Metric.pnlR, Metric.fees]) {
      missing(p.evaluate(m));
    }
  });
  test('A04 posição após split já ajustada', () {
    final p = Portfolio(context, [
      holding(a, quantity: 200, price: 12.5, average: 10)!,
    ]);
    check(p.evaluate(Metric.pnlU), 500);
    missing(p.evaluate(Metric.dy, asset: a));
  });
  test('A05 câmbio datado por denominação', () {
    final positions = [
      lot,
      holding(usd, quantity: 10, price: 50, average: 40)!,
    ];
    for (final rate in [
      null,
      (day: '2026-02-28', usdBrl: 5.0),
      (day: '2026-03-01', usdBrl: double.infinity),
    ]) {
      final r = Portfolio(context, positions, rate: rate).evaluate(Metric.nav);
      missing(r);
      expect(r.coverage, (covered: 1, expected: 2));
    }
    final p = Portfolio(
      context,
      positions,
      rate: (day: '2026-03-01', usdBrl: 5.0),
    );
    check(p.evaluate(Metric.fx, currency: 'USD'), 50);
    check(p.evaluate(Metric.nav), 5000);
  });
  test('A06 bases inválidas e precisão decimal', () {
    for (final n in [0.0, -1.0, double.nan, double.infinity]) {
      final p = Portfolio(
        context,
        [holding(a, quantity: 2, price: n, average: n)!],
        adjusted12m: {a: 1},
      );
      missing(p.evaluate(Metric.dy, asset: a));
      missing(p.evaluate(Metric.yoc, asset: a));
    }
    expect(Amount.of(.1) + Amount.of(.2), Amount.of(.3));
    expect(Amount.of(1e-8) * Amount.of(1e8), Amount.one);
    expect(Amount.one.over(Amount.of(3)) * Amount.of(3), Amount.one);
  });
  test('A07 universo e metas', () {
    final p = Portfolio(context, [
      lot,
      holding(b, balanceOnly: true, balance: 7500)!,
    ]);
    check(p.evaluate(Metric.weight, asset: a), 25);
    check(p.evaluate(Metric.target, asset: a), -20);
    check(p.evaluate(Metric.top, top: 1), 75);
    check(p.evaluate(Metric.hhi), .625);
    missing(p.evaluate(Metric.cost));
    missing(Portfolio(context, [lot, lot]).evaluate(Metric.nav));
  });
  test('A08 status, líquido, bruto, data efetiva e conflito', () {
    final paid = payment();
    final items = [paid, paid, payment(paid: false, type: 'DIV', net: 5)];
    IncomeMatrix matrix({bool gross = false, bool pending = false}) =>
        IncomeMatrix(
          context,
          items,
          assets: {a},
          firstMonth: jan,
          months: 1,
          gross: gross,
          pending: pending,
          confirmed: {(asset: a, month: jan)},
        );
    check(matrix().total(), 10);
    check(matrix(gross: true).total(), 12);
    check(matrix(pending: true).total(), 5);
    items.add(payment(net: 11));
    missing(matrix().total());
  });
  test('A09 totais, lacuna e zero confirmado', () {
    final covered = {
      (asset: a, month: jan),
      (asset: b, month: jan),
      (asset: a, month: feb),
    };
    IncomeMatrix matrix() => IncomeMatrix(
      context,
      [payment(), payment(asset: b, net: 30)],
      assets: {a, b},
      firstMonth: jan,
      months: 2,
      confirmed: covered,
    );
    final m = matrix();
    check(m.total(asset: a), 10);
    check(m.total(month: jan), 40);
    check(m.cells[(asset: a, month: feb)]!, 0);
    missing(m.cells[(asset: b, month: feb)]!);
    expect(m.total().status, Status.partial);
    missing(m.derive(Metric.average));
    covered.add((asset: b, month: feb));
    check(matrix().total(), 40);
    check(matrix().derive(Metric.share, asset: b), 75);
    check(matrix().derive(Metric.average), 20);
  });
  test('A10 bases ponderadas e cobertura', () {
    final lots = [lot, holding(b, quantity: 100, price: 75, average: 30)!];
    final p = Portfolio(context, lots, adjusted12m: {a: 2, b: 3});
    check(p.evaluate(Metric.dyPort), 5);
    check(p.evaluate(Metric.yocPort), 10);
    missing(
      Portfolio(context, lots, adjusted12m: {a: 2}).evaluate(Metric.dyPort),
    );
  });
  test('A11 períodos fechados consecutivos', () {
    IncomeMatrix month(DateTime date, double n) => IncomeMatrix(
      context,
      [payment(day: date.toIso8601String().substring(0, 10), net: n)],
      assets: {a},
      firstMonth: date,
      months: 1,
      confirmed: {(asset: a, month: date)},
    );
    check(month(feb, 15).derive(Metric.growth, previous: month(jan, 10)), 50);
    missing(month(feb, 15).derive(Metric.growth, previous: month(jan, 0)));
    missing(month(feb, 15).derive(Metric.growth, previous: month(feb, 10)));
    missing(month(context.asOf, 5).derive(Metric.average));
  });
  test('A12 A13 A14 A15 contratos sem cálculo aprovado', () {
    expect(
      Metric.values.map((m) => m.id).toSet(),
      hasLength(Metric.values.length),
    );
    for (final m in Metric.values.skipWhile((m) => m != Metric.twr)) {
      missing(Portfolio(context, [lot]).evaluate(m));
      expect(m.version, '1');
    }
  });
  test('A18 cópia imutável e resultado determinístico', () {
    final input = [lot];
    final p = Portfolio(context, input);
    input.clear();
    check(p.evaluate(Metric.nav), 2500);
    expect(
      () => p.evaluate(Metric.nav).currencies.clear(),
      throwsUnsupportedError,
    );
    check(p.evaluate(Metric.nav), 2500);
  });

  test('A05 A08 sem conversão fora do dia e sem pagamento futuro', () {
    IncomeMatrix matrix(String day, Map<String, double> rates) => IncomeMatrix(
      context,
      [payment(asset: usd, day: day)],
      assets: {usd},
      firstMonth: jan,
      months: 1,
      confirmed: {(asset: usd, month: jan)},
      usdByDay: rates,
    );
    check(matrix('2026-01-31', {'2026-01-31': 5}).total(), 50);
    missing(matrix('2026-01-31', {'2026-01-30': 5}).total());
    missing(matrix('2026-01-32', {}).total());
    missing(
      IncomeMatrix(
        context,
        [payment(day: '2026-03-02')],
        assets: {a},
        firstMonth: context.asOf,
        months: 1,
        confirmed: {(asset: a, month: context.asOf)},
      ).total(),
    );
  });
  test('A08 A18 subtotal sem certificação e detalhe imutável', () {
    final m = IncomeMatrix(
      context,
      [payment()],
      assets: {a},
      firstMonth: jan,
      months: 1,
    );
    expect(m.total().status, Status.partial);
    expect(m.total().value, Amount.of(10));
    expect(() => m.details.values.single.clear(), throwsUnsupportedError);
    expect(() => m.cells.clear(), throwsUnsupportedError);
  });
}
