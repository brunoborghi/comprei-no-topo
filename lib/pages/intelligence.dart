import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../design_system/cnt_header.dart';
import '../design_system/cnt_navigation.dart';

import '../analytics/adapter.dart';
import '../analytics/engine.dart';
import '../design_system/cnt_asset_logo.dart';
import '../format.dart';
import '../history/analysis.dart';
import '../privacy_export.dart';
import '../history/record.dart';
import '../models.dart';
import '../state.dart';
import '../theme.dart';

part 'intelligence/panels.dart';

const _hidden = Card(
  child: Padding(
    padding: EdgeInsets.all(16),
    child: Text('Inteligência · Valores ocultos'),
  ),
);

class IntelligenceCard extends StatelessWidget {
  const IntelligenceCard({super.key});
  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    return presentAnalytics<Widget>(
      st,
      neutral: _hidden,
      asOf: DateTime.now(),
      financial: (input) {
        final h = st.history;
        final nav = input.portfolio.evaluate(Metric.nav);
        return ListenableBuilder(
          listenable: h,
          builder: (context, _) {
            final list = h.records
                .where((r) => r.demo == (st.s.source['kind'] == 'demo'))
                .toList();
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Inteligência da carteira',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text('Patrimônio atual · ${_format(nav)}'),
                    Text(_coverage(nav)),
                    if (list.length < 2)
                      const Text(
                        'A evolução estará disponível com duas capturas.',
                      ),
                    Text(h.status),
                    if (h.warning)
                      const Text(
                        'Pouco espaço local. Exporte antes de excluir registros.',
                      ),
                    TextButton.icon(
                      icon: const Icon(Icons.timeline),
                      label: const Text('Analisar histórico'),
                      onPressed:
                          CntShellScope.maybeOf(context)?.openIntelligence ??
                          () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => const IntelligencePage(),
                            ),
                          ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class IntelligencePage extends StatefulWidget {
  const IntelligencePage({super.key});
  @override
  State<IntelligencePage> createState() => _IntelligencePageState();
}

class _IntelligencePageState extends State<IntelligencePage> {
  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    return Scaffold(
      appBar: cntHeader(context, 'Inteligência', back: true),
      body: presentAnalytics<Widget>(
        st,
        neutral: _hidden,
        asOf: DateTime.now(),
        financial: (input) => _Financial(st, input.portfolio),
      ),
    );
  }
}

class _Financial extends StatefulWidget {
  final AppState state;
  final Portfolio portfolio;
  const _Financial(this.state, this.portfolio);
  @override
  State<_Financial> createState() => _FinancialState();
}

class _FinancialState extends State<_Financial> {
  String tab = 'Histórico';
  int? selectedMonths;
  int get months =>
      selectedMonths ?? widget.state.preferences.local.window.months ?? 0;
  String? start, end;
  Future<bool> confirm(String title, String text, String action) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AppScope.of(ctx).privacy.present<Widget>(
          neutral: const AlertDialog(content: _hidden),
          financial: () => AlertDialog(
            title: Text(title),
            content: SingleChildScrollView(child: Text(text)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancelar'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(action),
              ),
            ],
          ),
        ),
      ) ??
      false;

  Future<void> transfer(
    String type,
    AppState st,
    Observation? a,
    Observation? b,
  ) async {
    final h = st.history;
    try {
      if (type == 'Restaurar') {
        final files = await FilePicker.pickFiles(
          type: FileType.custom,
          allowedExtensions: const ['json'],
        );
        if (files.isEmpty) return;
        final bytes = await files.first.readAsBytes();
        if (!mounted || st.privacy.masked) return;
        final preview = h.preview(utf8.decode(bytes));
        String group(String name, List<Observation> items) =>
            '$name (${items.length})\n${items.map((r) => "${r.label} · ${r.id}").join("\n")}';
        if (await confirm(
          'Mesclar histórico?',
          [
            group('Adicionar', preview.add),
            group('Já presentes', preview.same),
            group('Conflitos · manter cópia local', preview.conflict),
          ].join('\n\n'),
          'Mesclar',
        )) {
          if (mounted && !st.privacy.masked) await h.restore(preview);
        }
        return;
      }
      await disclose(
        context,
        switch (type) {
          'PDF' => Disclosure.pdf,
          'CSV' => Disclosure.csv,
          'JSON' => Disclosure.history,
          _ => throw ArgumentError(),
        },
        start: a,
        end: b,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Operação não concluída. Confira o arquivo e o espaço local.',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;
    final h = st.history;
    return ListenableBuilder(
      listenable: h,
      builder: (context, _) {
        final list = period(h.records, months, DateTime.now());
        final a =
            list.where((r) => r.id == start).firstOrNull ?? list.firstOrNull;
        final b = list.where((r) => r.id == end).firstOrNull ?? list.lastOrNull;
        final pair = a != null && b != null && _comparable(a, b);
        Widget selector(
          String label,
          Observation selected,
          ValueChanged<String?> onChanged,
        ) => DropdownButton<String>(
          isExpanded: true,
          value: selected.id,
          onChanged: onChanged,
          items: [
            for (final r in list)
              DropdownMenuItem(
                value: r.id,
                child: Text(
                  '$label · ${r.label}',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
        );
        return ListView(
          key: ValueKey(tab),
          padding: EdgeInsets.all(
            MediaQuery.sizeOf(context).width >= 900 ? 28 : 16,
          ),
          children: [
            Wrap(
              spacing: 8,
              children: [
                for (final label in [
                  'Desempenho',
                  'Exposição',
                  'Estratégia',
                  'Histórico',
                ])
                  ChoiceChip(
                    label: Text(label),
                    selected: tab == label,
                    onSelected: (_) => setState(() => tab = label),
                  ),
              ],
            ),
            const Divider(),
            if (tab != 'Histórico')
              ..._panels(
                context,
                tab,
                widget.portfolio,
                st,
                pair ? a : null,
                pair ? b : null,
              )
            else ...[
              Text(h.status),
              if (h.warning)
                const Text(
                  'Pouco espaço local. Exporte antes de excluir registros.',
                ),
              Text(st.quoteMsg),
              Wrap(
                spacing: 8,
                children: [
                  FilledButton(
                    onPressed: h.ready && !h.busy && !st.refreshing
                        ? st.manualCapture
                        : null,
                    child: const Text('Atualizar e capturar'),
                  ),
                  TextButton(
                    onPressed: st.refreshing ? null : st.refreshQuotes,
                    child: const Text('Atualizar cotações'),
                  ),
                  for (final type in ['JSON', 'CSV', 'PDF', 'Restaurar'])
                    TextButton(
                      onPressed:
                          h.ready &&
                              !h.busy &&
                              (type != 'PDF' || (b != null && _complete(b))) &&
                              (type == 'Restaurar' || h.records.isNotEmpty)
                          ? () => transfer(
                              type,
                              st,
                              // A null start would implicitly compare against records.first.
                              pair ? a : b,
                              b,
                            )
                          : null,
                      child: Text(type),
                    ),
                ],
              ),
              const Text(
                'PDF usa a captura final e só compara pares reconciliados. JSON e CSV incluem todo o histórico. Salve em local privado. A restauração preserva os registros existentes.',
              ),
              const Divider(),
              Wrap(
                spacing: 8,
                children: [
                  for (final m in [1, 3, 6, 12, 0])
                    ChoiceChip(
                      label: Text(switch (m) {
                        0 => 'Tudo',
                        12 => '1 ano',
                        _ => '${m}M',
                      }),
                      selected: months == m,
                      onSelected: (_) => setState(() {
                        selectedMonths = m;
                        start = end = null;
                      }),
                    ),
                ],
              ),
              if (a == null || b == null)
                const Text('Histórico indisponível neste período.')
              else ...[
                if (_sameSeries(list))
                  _Plot(list)
                else
                  const Text('Série N/D · capturas não reconciliadas.'),
                if (list.length > 1) ...[
                  selector('De', a, (v) => setState(() => start = v)),
                  selector('Até', b, (v) => setState(() => end = v)),
                  if (!pair)
                    const Text(
                      'Comparação N/D · selecione capturas completas, em ordem crescente e com o mesmo snapshot.',
                    )
                  else
                    Text(
                      'Variação calculada · ${percent(change(a, b))}\nInclui fluxos e câmbio. Não representa rentabilidade. Contribuição N/D.',
                    ),
                ],
                const Divider(),
                for (final r in list.reversed)
                  _RecordTile(
                    record: r,
                    onDelete: () async {
                      if (await confirm(
                        'Excluir captura?',
                        r.label,
                        'Excluir',
                      )) {
                        if (mounted && !st.privacy.masked) {
                          await h.remove(r.id, confirmed: true);
                        }
                      }
                    },
                  ),
              ],
            ],
          ],
        );
      },
    );
  }
}

class _RecordTile extends StatelessWidget {
  final Observation record;
  final VoidCallback onDelete;
  const _RecordTile({required this.record, required this.onDelete});
  @override
  Widget build(BuildContext context) {
    final r = record;
    final complete = _complete(r);
    return ExpansionTile(
      title: Text(complete ? amount(r.total) : "N/D · captura incompleta"),
      subtitle: Text(r.label),
      children: [
        Builder(
          builder: (context) {
            final j = r.toJson(), s = r.snapshot;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'USD/BRL · ${r.fx ?? "Não aplicável"}\n${r.exceptions.isEmpty ? "Cotações atualizadas" : r.exceptions.join("\n")}',
                ),
                if (complete) ...[
                  Text(
                    'Desvio da meta · ${goal(r.total, s.portfolio.targetPatrimony)}\n${allocation(r)}',
                  ),
                  for (final target in s.classTargets)
                    if (target.targetPercent > 0 &&
                        j['classPercent'][target.assetClass] != null)
                      Text(
                        '${target.label} · desvio da meta ${dec(j['classPercent'][target.assetClass] - target.targetPercent)} p.p.',
                      ),
                  for (final (i, p) in s.positions.indexed)
                    Row(
                      children: [
                        CntAssetLogo(p.ticker, assetClass: p.assetClass),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${p.ticker} · ${amount(j['assets'][i]['valueBRL'])} · ${percent(j['assets'][i]['weight'])}\nVariação de preço ${percent(j['assets'][i]['variation'])} · retorno informado/ajustado ${percent(j['assets'][i]['return'])}',
                          ),
                        ),
                      ],
                    ),
                ] else
                  const Text(
                    'N/D · faltam dados de preço ou câmbio para consolidar.',
                  ),
                Text('Proventos pagos · ${income(s)}'),
                for (final m in s.monthly)
                  Text('${m.month}/${m.year} · ${brl(m.total)}'),
                for (final d in s.dividends)
                  Text(
                    '${dateBr(d.payDate)} · ${d.ticker} · ${d.status} · ${money(d.netAmount, d.currency)}',
                  ),
                Text('Lançamentos · ${s.transactions.length}'),
                for (final t in s.transactions)
                  Text(
                    '${dateBr(t.date)} · ${t.ticker} · ${t.type} · ${money(t.total, t.currency)}',
                  ),
                TextButton(
                  onPressed: onDelete,
                  child: const Text('Excluir captura'),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _Plot extends StatelessWidget {
  final List<Observation> list;
  const _Plot(this.list);
  @override
  Widget build(BuildContext context) {
    final points = list.where(_complete).toList();
    if (points.isEmpty) return const Text('Patrimônio N/D');
    final values = points.map((r) => r.total!).toList()..sort();
    final first = points.first.at.millisecondsSinceEpoch;
    final duration = points.last.at.millisecondsSinceEpoch - first;
    final range = values.last - values.first;
    return Column(
      children: [
        if (points.length != list.length)
          const Text('Lacunas · capturas incompletas sem interpolação.'),
        Text(
          'Patrimônio observado · ${amount(values.first)} a ${amount(values.last)}',
        ),
        SizedBox(
          height: 144,
          child: Stack(
            children: [
              for (final p in points)
                Align(
                  alignment: Alignment(
                    duration == 0
                        ? 0
                        : 2 * (p.at.millisecondsSinceEpoch - first) / duration -
                              1,
                    range == 0 ? 0 : 1 - 2 * (p.total! - values.first) / range,
                  ),
                  child: Tooltip(
                    message: '${p.label} · ${amount(p.total)}',
                    child: Icon(
                      Icons.circle,
                      size: 12,
                      color: context.cnt.positive,
                    ),
                  ),
                ),
            ],
          ),
        ),
        Text('${dateBr(points.first.day)} — ${dateBr(points.last.day)}'),
      ],
    );
  }
}
