import 'number.dart';
export 'number.dart';
part 'income.dart';
part 'portfolio.dart';

enum Status { valid, partial, unavailable, stale, estimated }

enum Unit { brl, percent, points, ratio }

enum Metric {
  nav('NAV', 'valor e câmbio'),
  cost('COST', 'quantidade, custo médio e câmbio'),
  pnlU('PNL_U', 'NAV e COST'),
  pnlR('PNL_R', 'receita líquida e custo baixado'),
  flow('FLOW', 'fluxos externos identificados'),
  weight('WEIGHT', 'NAV positivo', Unit.percent),
  target('TARGET', 'peso e meta explícita', Unit.points),
  top('TOP', 'pesos completos e N positivo', Unit.percent),
  hhi('HHI', 'pesos completos', Unit.ratio),
  fx('FX', 'pesos por moeda', Unit.percent),
  inc('INC', 'pagamentos efetivos'),
  pending('INC_PENDING', 'anúncios elegíveis'),
  average('INC_AVG', 'meses completos'),
  growth('INC_GROWTH', 'períodos equivalentes e base positiva', Unit.percent),
  dy('DY', 'unidade ajustada 12M e preço', Unit.percent),
  yoc('YOC', 'unidade ajustada 12M e médio', Unit.percent),
  dyPort('DY_PORT', 'renda de referência e NAV elegível', Unit.percent),
  yocPort('YOC_PORT', 'renda de referência e custo elegível', Unit.percent),
  share('INC_SHARE', 'renda completa positiva', Unit.percent),
  fees('FEES', 'taxas e tributos segregados'),
  twr('TWR', 'avaliações antes e após fluxos', Unit.percent),
  xirr(
    'XIRR',
    'fluxos datados de sinais opostos, terminal e raiz única',
    Unit.percent,
  ),
  real('REAL', 'retorno e IPCA realizado alinhados', Unit.percent),
  bench('BENCH', 'índice e retorno comparáveis', Unit.points),
  dd('DD', 'índice de retorno e pico', Unit.percent),
  mdd('MDD', 'série de drawdowns', Unit.percent),
  vol('VOL', 'amostra diária suficiente', Unit.percent),
  corr('CORR', 'pares alinhados e variâncias positivas', Unit.ratio),
  beta('BETA', 'pares alinhados e variância positiva do índice', Unit.ratio),
  sharpe('SHARPE', 'excessos diários e desvio positivo', Unit.ratio),
  contrib('CONTRIB', 'pesos iniciais e residual reconciliado', Unit.points),
  forecast('INC_FORECAST', 'premissas sem sobreposição com anúncios'),
  stress('FX_STRESS', 'exposição e choque isolado'),
  goal('GOAL', 'aporte, taxa e horizonte'),
  duration('RATE_STRESS', 'duration e contratos'),
  cagr('INC_CAGR', 'anos completos', Unit.percent),
  regularity('INC_REGULARITY', 'calendário coberto', Unit.percent),
  accumulated('INC_ACCUMULATED', 'histórico completo'),
  recovery('INC_RECOVERY', 'capital de referência', Unit.percent),
  realIncome('INC_REAL', 'inflação realizada'),
  progress('INC_GOAL', 'meta de renda', Unit.percent),
  seasonality('INC_SEASONALITY', 'anos comparáveis', Unit.percent),
  annual('INC_ANNUAL', 'premissas anuais');

  const Metric(this.id, this.requires, [this.unit = Unit.brl]);
  final String id, requires;
  final Unit unit;
  String get version => '1';
}

typedef Asset = ({String ticker, String group, String currency});
typedef Context = ({DateTime asOf, String source});
typedef Coverage = ({int covered, int expected});

final class Result {
  final Metric metric;
  final Context context;
  final String period, assumptions;
  final Set<String> currencies;
  final Amount? value;
  final Coverage coverage;
  final String? reason;
  final Status status;
  String get base => 'BRL';
  Result._(
    this.metric,
    this.context,
    this.period,
    this.assumptions,
    Iterable<String> currencies,
    this.value,
    this.coverage,
    this.reason,
  ) : currencies = Set.unmodifiable(currencies),
      status = value == null
          ? Status.unavailable
          : reason == null
          ? Status.valid
          : Status.partial;

  factory Result.unavailable(
    Metric metric,
    Context context, {
    String? reason,
    String period = '—',
  }) => Result._(metric, context, period, 'Sem extrapolação', const [], null, (
    covered: 0,
    expected: 0,
  ), reason ?? 'N/D · requer validação e ${metric.requires}');
}

Amount? _percent(Amount? n, Amount? d) =>
    n != null && d != null && d.positive ? (n * Amount.hundred).over(d) : null;
