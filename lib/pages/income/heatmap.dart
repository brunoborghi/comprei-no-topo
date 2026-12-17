import 'package:material_ui/material_ui.dart';

import '../../analytics/engine.dart';
import '../../format.dart';
import '../../widgets.dart';

const _dark = [0xff30263f, 0xff413063, 0xff6243a0, 0xff8155d0, 0xffb294ff];
const _light = [0xffeee7fc, 0xffded0ff, 0xffbca3f6, 0xff9166df, 0xff6335c9];

String incomeValue(Result? result) {
  final n = result?.value;
  if (n == null) return 'N/D';
  final value = n.numerator / n.denominator;
  return '${brl(value)}${result!.status == Status.valid ? "" : " · parcial"}';
}

Amount peak(Iterable<Result> cells) => cells.fold(
  Amount.zero,
  (max, r) => r.value != null && r.value!.compareTo(max) > 0 ? r.value! : max,
);

int? band(Amount? value, Amount max) {
  if (value == null || !value.positive || !max.positive) return null;
  for (var i = 1; i <= 5; i++) {
    if ((value * Amount.of(5)).compareTo(max * Amount.of(i)) <= 0) return i;
  }
  return null;
}

class IncomeHeatmap extends StatefulWidget {
  final IncomeMatrix matrix;
  final List<Payment> payments;
  final bool byRow;
  const IncomeHeatmap(
    this.matrix,
    this.payments, {
    super.key,
    this.byRow = false,
  });
  @override
  State<IncomeHeatmap> createState() => _IncomeHeatmapState();
}

class _IncomeHeatmapState extends State<IncomeHeatmap> {
  late bool local = widget.byRow;
  bool byClass = false;
  (String, DateTime)? selected;
  @override
  Widget build(BuildContext context) {
    final matrix = widget.matrix;
    final colors =
        (Theme.of(context).brightness == Brightness.dark ? _dark : _light)
            .map(Color.new)
            .toList();
    final assets = matrix.cells.keys.map((c) => c.asset).toSet().toList();
    final months = matrix.cells.keys.map((c) => c.month).toSet();
    final rows = <String, IncomeMatrix>{};
    if (byClass) {
      for (final group in assets.map((a) => a.group).toSet()) {
        rows[group] = IncomeMatrix(
          matrix.context,
          widget.payments,
          assets: assets.where((a) => a.group == group).toSet(),
          firstMonth: months.first,
          months: months.length,
          gross: matrix.gross,
          pending: matrix.pending,
        );
      }
    }
    final data = <String, List<Result>>{
      if (byClass)
        for (final e in rows.entries)
          e.key: [for (final m in months) e.value.total(month: m)]
      else
        for (final a in assets)
          '${a.ticker} · ${a.group} · ${a.currency}': [
            for (final m in months) matrix.cells[(asset: a, month: m)]!,
          ],
    };
    final max = peak(data.values.expand((r) => r));
    final width = MediaQuery.textScalerOf(context).scale(140);
    Widget label(String s) => SizedBox(
      width: width,
      child: Padding(padding: const EdgeInsets.all(8), child: Text(s)),
    );
    Widget cell(String name, int index, Result result, Amount limit) {
      final month = months.elementAt(index);
      final level = band(result.value, limit);
      final color = level == null ? null : colors[level - 1];
      final value = incomeValue(result);
      return SizedBox(
        width: width,
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: TextButton(
            onPressed: () => setState(() => selected = (name, month)),
            style: TextButton.styleFrom(
              backgroundColor: color,
              foregroundColor: color == null
                  ? context.cnt.text
                  : color.computeLuminance() > .179
                  ? Colors.black
                  : Colors.white,
              minimumSize: const Size(48, 56),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            child: Text(
              result.value == null ? '┄ N/D ┄' : value,
              semanticsLabel:
                  '$name, ${monthsShort[index]}, $value${level == null ? "" : ", faixa $level de 5"}',
            ),
          ),
        ),
      );
    }

    final selection = selected;
    final names = data.keys.toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Por classe'),
              selected: byClass,
              onSelected: (v) => setState(() {
                byClass = v;
                selected = null;
              }),
            ),
            ChoiceChip(
              label: const Text('Por linha'),
              selected: local,
              onSelected: (v) => setState(() => local = v),
            ),
          ],
        ),
        Text(
          local
              ? 'Escala por linha · linhas não comparáveis'
              : 'Escala global · máximo ${max.positive ? brl(max.numerator / max.denominator) : "N/D"}',
        ),
        Wrap(
          spacing: 8,
          children: [
            for (final (i, c) in colors.indexed)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ColoredBox(
                    color: c,
                    child: const SizedBox.square(dimension: 20),
                  ),
                  Text(' ≤${(i + 1) * 20}%'),
                ],
              ),
          ],
        ),
        const Text(
          '0 confirmado · ┄ N/D ┄ indisponível · negativos e totais fora da escala',
        ),
        if (selection != null && data.containsKey(selection.$1))
          CntSectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${selection.$1} · ${monthsShort[selection.$2.month - 1]} · Snapshot',
                ),
                for (final a in assets.where(
                  (a) => byClass
                      ? a.group == selection.$1
                      : names.indexOf(selection.$1) == assets.indexOf(a),
                )) ...[
                  Text(
                    '${a.ticker} · ${matrix.cells[(asset: a, month: selection.$2)]!.reason ?? "Cobertura confirmada"}',
                  ),
                  for (final p
                      in matrix.details[(asset: a, month: selection.$2)]!)
                    Text(
                      '${p.day} · ${p.type} · ${p.paid ? "Recebido" : "Anunciado"} · ${p.asset.currency} · bruto ${p.gross ?? "N/D"} · líquido ${p.net ?? "N/D"}',
                    ),
                ],
                TextButton(
                  onPressed: () => setState(() => selected = null),
                  child: const Text('Fechar detalhe'),
                ),
              ],
            ),
          ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Column(
            children: [
              Row(
                children: [
                  label(byClass ? 'Classe' : 'Ativo'),
                  for (final m in months) label(monthsShort[m.month - 1]),
                  label('Total'),
                ],
              ),
              for (final (i, name) in names.indexed)
                Builder(
                  builder: (context) {
                    final row = data[name]!;
                    final limit = local ? peak(row) : max;
                    final asset = byClass ? null : assets.elementAt(i);
                    return Row(
                      children: [
                        Column(
                          children: [
                            if (asset != null)
                              CntAssetLogo(
                                asset.ticker,
                                color: context.cnt.classColor(asset.group),
                                size: 28,
                                assetClass: asset.group,
                              ),
                            label(name),
                          ],
                        ),
                        for (final (j, result) in row.indexed)
                          cell(name, j, result, limit),
                        label(
                          incomeValue(
                            byClass
                                ? rows[name]!.total()
                                : matrix.total(asset: asset),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              Row(
                children: [
                  label('Total'),
                  for (final m in months)
                    label(incomeValue(matrix.total(month: m))),
                  label(incomeValue(matrix.total())),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
