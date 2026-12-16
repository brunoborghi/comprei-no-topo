part of '../intelligence.dart';

// No persistent portfolio identifier exists across imports. Require an
// identical snapshot, even if the only difference might be a quote.
bool _sameSnapshot(Observation a, Observation b) =>
    a.demo == b.demo &&
    jsonEncode(a.toJson()['snapshot']) == jsonEncode(b.toJson()['snapshot']);

bool _sameSeries(List<Observation> records) {
  final first = jsonEncode(records.first.toJson()['snapshot']);
  return records
      .skip(1)
      .every((r) => jsonEncode(r.toJson()['snapshot']) == first);
}

bool _complete(Observation r) {
  final nav = AnalyticsInput.history(r).portfolio.evaluate(Metric.nav);
  return r.total != null && nav.status == Status.valid;
}

bool _comparable(Observation a, Observation b) =>
    a.at.isBefore(b.at) &&
    _sameSnapshot(a, b) &&
    _complete(a) &&
    _complete(b) &&
    a.total! > 0;

double _number(Amount value) =>
    value.numerator.toDouble() / value.denominator.toDouble();

String _format(Result r) {
  final value = r.value;
  if (value == null) return 'N/D';
  final n = _number(value);
  if (!n.isFinite) return 'N/D';
  return switch (r.metric.unit) {
    Unit.brl => brl(n),
    Unit.percent => pct(n, d: 2),
    Unit.points => '${dec(n)} p.p.',
    Unit.ratio => dec(n),
  };
}

String _coverage(Result r) =>
    '${r.context.source} · ${r.period} · BRL · cobertura ${r.coverage.covered}/${r.coverage.expected}'
    '${r.reason == null ? "" : "\n${r.reason}"}';

Widget _section(BuildContext context, String heading, List<Widget> rows) =>
    Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(heading, style: Theme.of(context).textTheme.titleMedium),
            for (final row in rows)
              Padding(padding: const EdgeInsets.only(top: 8), child: row),
          ],
        ),
      ),
    );

List<Widget> _panels(
  BuildContext context,
  String tab,
  Portfolio portfolio,
  AppState st,
  Observation? a,
  Observation? b,
) {
  final nav = portfolio.evaluate(Metric.nav);
  final assets = portfolio.assets.toList();
  Widget unavailable(String title, Metric metric) =>
      Text('$title · ${Result.unavailable(metric, portfolio.context).reason}');
  Widget section(String title, List<Widget> rows) =>
      _section(context, title, rows);
  final summary = section('Patrimônio · ${_format(nav)}', [
    Text(_coverage(nav)),
    const Text(
      'Metodologia v1 · posições abertas. Conversão exige câmbio verificado na data.',
    ),
  ]);
  if (tab == 'Desempenho') {
    return [
      summary,
      section('Resultado em aberto', [
        Text('Custo · ${_format(portfolio.evaluate(Metric.cost))}'),
        Text(
          'Patrimônio menos custo · ${_format(portfolio.evaluate(Metric.pnlU))}',
        ),
        const Text('A diferença em BRL não mede a rentabilidade do período.'),
      ]),
      section('Benchmarks mensais', [
        if (a == null || b == null)
          const Text(
            'N/D · selecione duas capturas reconciliadas no Histórico.',
          )
        else ...[
          Text(
            '${dateBr(a.day)} — ${dateBr(b.day)} · índices locais acumulados entre fins de mês.',
          ),
          for (final key in indices) Text('$key · ${_index(st, key, a, b)}'),
        ],
        const Text(
          'Sem interpolação. N/D indica ausência de cobertura alinhada.',
        ),
        unavailable('Excesso sobre o índice', Metric.bench),
      ]),
      section('Retorno e risco', [
        unavailable('TWR', Metric.twr),
        unavailable('XIRR', Metric.xirr),
        unavailable('Matriz mensal de retornos', Metric.twr),
        unavailable('Drawdown', Metric.dd),
        unavailable('Volatilidade', Metric.vol),
        unavailable('Contribuição', Metric.contrib),
      ]),
    ];
  }
  if (tab == 'Exposição') {
    final groups = <String, List<Amount?>>{};
    for (final asset in assets) {
      (groups[asset.group] ??= []).add(
        portfolio.evaluate(Metric.weight, asset: asset).value,
      );
    }
    return [
      summary,
      section('Classes · peso no patrimônio', [
        if (assets.isEmpty) const Text('N/D · sem posições abertas.'),
        for (final entry in groups.entries)
          Text(
            '${classMeta[entry.key]?.label ?? entry.key} · ${entry.value.contains(null) ? "N/D" : pct(_number(Amount.sum(entry.value.whereType<Amount>())), d: 2)}',
          ),
        unavailable('Correlação', Metric.corr),
      ]),
      section('Moeda de denominação', [
        const Text(
          'Exposição direta. Pesos incompletos não são redistribuídos.',
        ),
        if (assets.isEmpty) const Text('N/D'),
        for (final currency in assets.map((a) => a.currency).toSet())
          Text(
            '$currency · ${_format(portfolio.evaluate(Metric.fx, currency: currency))}',
          ),
      ]),
    ];
  }
  final goalValue = st.s.portfolio.targetPatrimony;
  return [
    summary,
    section('Metas de alocação', [
      Text('Meta patrimonial · ${goalValue > 0 ? brl(goalValue) : "N/D"}'),
      const Text(
        'Desvio em pontos percentuais = peso atual menos meta explícita.',
      ),
      if (assets.isEmpty) const Text('N/D · sem posições abertas.'),
      for (final asset in assets)
        Row(
          children: [
            CntAssetLogo(asset.ticker, assetClass: asset.group),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${asset.ticker} · peso ${_format(portfolio.evaluate(Metric.weight, asset: asset))} · desvio ${_format(portfolio.evaluate(Metric.target, asset: asset))}',
              ),
            ),
          ],
        ),
    ]),
    section('Cenários', [
      unavailable('Projeção de meta', Metric.goal),
      unavailable('Choque cambial', Metric.stress),
      const Text('Focus · N/D · sem boletim local validado para a data.'),
    ]),
  ];
}

String _index(AppState st, String key, Observation a, Observation b) {
  final value = benchmark(st.bench, key, a, b);
  return value == null || !value.isFinite ? 'N/D' : pct(value, d: 2);
}
