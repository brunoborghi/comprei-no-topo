import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../history/analysis.dart';
import '../history/export.dart';
import '../history/record.dart';
import '../models.dart';
import '../state.dart';
import '../theme.dart';

class IntelligenceCard extends StatelessWidget {
  const IntelligenceCard({super.key});
  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final h = st.history;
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
                Text(
                  'Patrimônio atual · ${brl(st.total)}\nDesvio da meta · ${goal(st.total, st.s.portfolio.targetPatrimony)}',
                ),
                Text('Proventos pagos · ${income(st.s)}'),
                Text(
                  'Desvio da meta mensal · ${goal(st.last12.length == 12 ? st.divAvg : null, st.s.portfolio.targetMonthlyDividends)}',
                ),
                Text(
                  'Referência desde mar/20 · ${percent(st.bench?.total)} (série ilustrativa, não é o histórico local)',
                ),
                Text(
                  'Alocação atual · ${st.classes.where((c) => st.classTotal(c) > 0).map((c) => "${classMeta[c]?.label ?? c} ${pct(st.classPct(c))}").join(" · ")}',
                ),
                if (list.isNotEmpty)
                  Text(
                    'Última observação · ${amount(list.last.total)} em ${list.last.label}',
                  ),
                if (list.length < 2)
                  const Text('A evolução estará disponível com duas capturas.')
                else
                  Text(
                    'Variação patrimonial de ${dateBr(list.first.day)} a ${dateBr(list.last.day)} · ${percent(change(list.first, list.last))} (inclui fluxos e câmbio)',
                  ),
                Text(h.status),
                if (h.warning)
                  const Text(
                    'Pouco espaço local. Exporte antes de excluir registros.',
                  ),
                TextButton.icon(
                  icon: const Icon(Icons.timeline),
                  label: const Text('Analisar histórico'),
                  onPressed: () => Navigator.push(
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
  }
}

class IntelligencePage extends StatefulWidget {
  const IntelligencePage({super.key});
  @override
  State<IntelligencePage> createState() => _IntelligencePageState();
}

class _IntelligencePageState extends State<IntelligencePage> {
  int months = 0;
  String? start, end;
  Future<bool> confirm(String title, String text, String action) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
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
        final preview = h.preview(utf8.decode(await files.first.readAsBytes()));
        if (!mounted) return;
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
          await h.restore(preview);
        }
        return;
      }
      final Uint8List bytes = switch (type) {
        'PDF' => await report(h.records, st.bench, start: a, end: b),
        'CSV' => csvArchive(h.records, st.bench),
        _ => utf8.encode(h.backup()),
      };
      final ext = type == 'CSV' ? 'zip' : type.toLowerCase();
      await FilePicker.saveFile(
        fileName: 'historico-${isoDate(DateTime.now())}.$ext',
        bytes: bytes,
        mimeType: 'application/$ext',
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
    final st = AppScope.of(context);
    final h = st.history;
    return Scaffold(
      appBar: AppBar(title: const Text('Histórico local')),
      body: ListenableBuilder(
        listenable: h,
        builder: (context, _) {
          final list = period(h.records, months, DateTime.now());
          final a =
              list.where((r) => r.id == start).firstOrNull ?? list.firstOrNull;
          final b =
              list.where((r) => r.id == end).firstOrNull ?? list.lastOrNull;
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
            padding: EdgeInsets.all(
              MediaQuery.sizeOf(context).width >= 900 ? 28 : 16,
            ),
            children: [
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
                              (type == 'Restaurar' || h.records.isNotEmpty)
                          ? () => transfer(type, st, a, b)
                          : null,
                      child: Text(type),
                    ),
                ],
              ),
              const Text(
                'JSON e CSV incluem todo o histórico. Salve em local privado. A restauração preserva os registros existentes.',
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
                        months = m;
                        start = end = null;
                      }),
                    ),
                ],
              ),
              if (a == null || b == null)
                const Text('Histórico indisponível neste período.')
              else ...[
                _Plot(list),
                if (list.length > 1) ...[
                  selector('De', a, (v) => setState(() => start = v)),
                  selector('Até', b, (v) => setState(() => end = v)),
                  if (!a.at.isBefore(b.at) || a.demo != b.demo)
                    const Text(
                      'Selecione datas crescentes da mesma origem (demo ou local).',
                    )
                  else ...[
                    Text(comparison(a, b, st.bench)),
                    const Divider(),
                    const Text(
                      'Contribuição estimada de preço e câmbio · quantidade constante, sem movimentação registrada, em pontos percentuais do patrimônio inicial. Não inclui proventos.',
                    ),
                    Text(
                      contributions(a, b).isEmpty
                          ? missing
                          : contributions(a, b).join('\n'),
                    ),
                  ],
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
                        await h.remove(r.id, confirmed: true);
                      }
                    },
                  ),
              ],
            ],
          );
        },
      ),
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
    return ExpansionTile(
      title: Text(amount(r.total)),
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
                  Text(
                    '${p.ticker} · ${amount(j['assets'][i]['valueBRL'])} · ${percent(j['assets'][i]['weight'])}\nVariação de preço ${percent(j['assets'][i]['variation'])} · retorno informado/ajustado ${percent(j['assets'][i]['return'])}',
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
    final points = list.where((r) => r.total != null).toList();
    if (points.isEmpty) return const Text('Patrimônio indisponível');
    final values = points.map((r) => r.total!).toList()..sort();
    final first = points.first.at.millisecondsSinceEpoch;
    final duration = points.last.at.millisecondsSinceEpoch - first;
    final range = values.last - values.first;
    return Column(
      children: [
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
