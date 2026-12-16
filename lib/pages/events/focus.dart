import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../links.dart';
import '../../models.dart';

final focusReport = Uri.https(
  'www.bcb.gov.br',
  '/controleinflacao/relatoriofocus',
);
final _annual = Uri.parse(
  r'https://olinda.bcb.gov.br/olinda/servico/Expectativas/versao/v1/odata/ExpectativasMercadoAnuais?$orderby=Data%20desc&$top=600&$format=json',
);
const _units = {
  'IPCA': '%',
  'PIB Total': '%',
  'Selic': '% a.a. (fim do ano)',
  'Câmbio': 'R\$/US\$',
};
typedef Median = ({String indicator, int year, num value, int sample});

class Expectations {
  final DateTime collected;
  final DateTime reference;
  final List<Median> rows;
  Expectations._(this.collected, this.reference, this.rows);

  bool stale(DateTime now) =>
      now.difference(collected) >= const Duration(days: 1) ||
      now.difference(reference) >= const Duration(days: 7);

  factory Expectations.parse(String body, DateTime collected) {
    final entries = jsonDecode(body)['value'] as List;
    final date = entries.first['Data'] as String;
    final reference = DateTime.parse('${date}T00:00:00Z');
    if (reference.toIso8601String().split('T').first != date ||
        reference.isAfter(collected)) {
      throw const FormatException();
    }
    final rows = <Median>[];
    for (final entry in entries) {
      final name = entry['Indicador'] as String;
      if (entry['Data'] != date ||
          entry['baseCalculo'] != 0 ||
          !_units.containsKey(name) ||
          entry['IndicadorDetalhe'] != null) {
        continue;
      }
      final year = int.parse(entry['DataReferencia'] as String);
      final value = entry['Mediana'] as num;
      final sample = entry['numeroRespondentes'] as int;
      if (year < reference.year || year > reference.year + 3) continue;
      if (!value.isFinite ||
          sample <= 0 ||
          rows.any((r) => r.indicator == name && r.year == year)) {
        throw const FormatException();
      }
      rows.add((indicator: name, year: year, value: value, sample: sample));
    }
    if (rows.isEmpty) throw const FormatException();
    rows.sort((a, b) => a.year.compareTo(b.year));
    return Expectations._(collected, reference, rows);
  }
}

class FocusPanel extends StatefulWidget {
  const FocusPanel({super.key, required this.now, this.get = http.get});
  final DateTime Function() now;
  final Future<http.Response> Function(Uri) get;
  @override
  State<FocusPanel> createState() => _FocusPanelState();
}

class _FocusPanelState extends State<FocusPanel> {
  static const key = 'cnt_events_focus_v1';
  late final prefs = SharedPreferencesAsync();
  Expectations? data;
  bool busy = true, failed = false, unsaved = false;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final cached = jsonDecode(await prefs.getString(key) ?? 'null');
      if (cached != null) {
        final at = DateTime.parse(cached['at']);
        if (!at.isAfter(widget.now())) {
          data = Expectations.parse(cached['body'], at);
        }
        failed = await prefs.getBool('$key.failed') ?? false;
      }
    } catch (_) {
      failed = true;
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> refresh() async {
    setState(() => busy = true);
    try {
      final response = await widget
          .get(_annual)
          .timeout(const Duration(seconds: 30));
      if (response.statusCode != 200) throw const FormatException();
      final body = utf8.decode(response.bodyBytes);
      final now = widget.now().toUtc();
      final next = Expectations.parse(body, now);
      if (data != null && next.reference.isBefore(data!.reference)) {
        throw const FormatException();
      }
      data = next;
      failed = false;
      try {
        await prefs.setString(
          key,
          jsonEncode({'body': body, 'at': now.toIso8601String()}),
        );
        await prefs.setBool('$key.failed', false);
        unsaved = false;
      } catch (_) {
        unsaved = true;
      }
    } catch (_) {
      failed = true;
      try {
        await prefs.setBool('$key.failed', true);
      } catch (_) {
        unsaved = true;
      }
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final current = data;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Expectativas de mercado',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const Text(
          'BCB · Sistema Expectativas de Mercado · medianas anuais (base 0). Não são dados realizados nem projeções do BCB. A pesquisa diária pode diferir do boletim semanal.',
        ),
        Wrap(
          children: [
            FilledButton.icon(
              onPressed: busy ? null : refresh,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(busy ? 'Aguarde…' : 'Atualizar Focus'),
            ),
            TextButton(
              onPressed: () => openExternal(context, focusReport),
              child: const Text('Boletim oficial ↗'),
            ),
          ],
        ),
        if (unsaved) const Text('Não foi possível salvar o cache local.'),
        if (current == null && !busy) const Text('Indisponível · N/D'),
        if (current != null) ...[
          Text(
            '${failed || current.stale(widget.now()) ? "Cache desatualizado" : "Cache válido"} · referência ${formatCalendarDate(current.reference.toIso8601String())} · coleta ${formatCalendarDate(current.collected.toIso8601String())} UTC',
          ),
          for (final year in current.rows.map((r) => r.year).toSet())
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Horizonte $year',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    for (final name in _units.keys)
                      _line(
                        name,
                        current.rows
                            .where((r) => r.year == year && r.indicator == name)
                            .firstOrNull,
                      ),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }

  Widget _line(String name, Median? row) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Text(
      row == null
          ? '$name · N/D'
          : '$name · ${row.value.toStringAsFixed(2).replaceFirst(".", ",")} ${_units[name]} · n = ${row.sample}',
    ),
  );
}
