import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/widgets.dart' as pw;

import '../bench.dart';
import 'analysis.dart';
import 'record.dart';

String _cell(Object? v) {
  var s = v == null
      ? ''
      : v is num
      ? v.toString().replaceAll('.', ',')
      : v.toString();
  if (v is String && RegExp(r'^\s*[=+@-]').hasMatch(s)) s = "'$s";
  return '"${s.replaceAll('"', '""')}"';
}

Uint8List csvArchive(List<Observation> records, Bench? bench) {
  final tables = <String, List<List<Object?>>>{
    'snapshots': [
      [
        'id',
        'utc',
        'local_day',
        'zone',
        'offset_minutes',
        'origin',
        'status',
        'exceptions',
        'USD_BRL',
        'wealth',
        'currency',
      ],
    ],
    'positions': [
      [
        'snapshot_id',
        'index',
        'class',
        'ticker',
        'quantity',
        'average',
        'price',
        'currency',
        'value_BRL',
        'allocation_pct',
        'variation_pct',
        'return_pct',
      ],
    ],
    'transactions': [
      [
        'snapshot_id',
        'index',
        'date',
        'class',
        'ticker',
        'type',
        'quantity',
        'price',
        'total',
        'currency',
      ],
    ],
    'dividends': [
      [
        'snapshot_id',
        'index',
        'ex_date',
        'pay_date',
        'class',
        'ticker',
        'type',
        'status',
        'gross',
        'net',
        'currency',
      ],
    ],
    'monthly_dividends': [
      ['snapshot_id', 'year', 'month', 'total', 'currency'],
    ],
    'benchmarks': [
      ['start_id', 'end_id', 'benchmark', 'return_pct', 'basis'],
    ],
  };
  for (final (i, r) in records.indexed) {
    final j = r.toJson(), s = r.snapshot;
    tables['snapshots']!.add([
      r.id,
      j['utc'],
      r.day,
      j['zone'],
      j['offset'],
      r.origin,
      j['status'],
      r.exceptions.join(' | '),
      r.fx,
      r.total,
      'BRL',
    ]);
    for (final (k, p) in s.positions.indexed) {
      final m = j['assets'][k];
      tables['positions']!.add([
        r.id,
        k,
        p.assetClass,
        p.ticker,
        p.quantity,
        p.averagePrice,
        m['valueBRL'] == null ? null : p.currentPrice,
        p.currency,
        m['valueBRL'],
        m['weight'],
        m['variation'],
        m['return'],
      ]);
    }
    for (final (k, t) in s.transactions.indexed) {
      tables['transactions']!.add([
        r.id,
        k,
        t.date,
        t.assetClass,
        t.ticker,
        t.type,
        t.quantity,
        t.unitPrice,
        t.total,
        t.currency,
      ]);
    }
    for (final (k, d) in s.dividends.indexed) {
      tables['dividends']!.add([
        r.id,
        k,
        d.exDate,
        d.payDate,
        d.assetClass,
        d.ticker,
        d.type,
        d.status,
        d.grossAmount,
        d.netAmount,
        d.currency,
      ]);
    }
    for (final m in s.monthly) {
      tables['monthly_dividends']!.add([r.id, m.year, m.month, m.total, 'BRL']);
    }
    if (i > 0) {
      final a = records[i - 1];
      for (final name in indices) {
        tables['benchmarks']!.add([
          a.id,
          r.id,
          name,
          benchmark(bench, name, a, r),
          'month-end',
        ]);
      }
    }
  }
  final zip = Archive();
  tables.forEach((name, rows) {
    final bytes = utf8.encode(
      '\ufeff${rows.map((row) => row.map(_cell).join(';')).join('\r\n')}\r\n',
    );
    zip.addFile(ArchiveFile('$name.csv', bytes.length, bytes));
  });
  return Uint8List.fromList(ZipEncoder().encode(zip)!);
}

Future<pw.Font> _reportFont() async {
  try {
    final data = await rootBundle
        .load('assets/fonts/PlusJakartaSans-400.ttf')
        .timeout(const Duration(seconds: 5));
    return pw.Font.ttf(data);
  } catch (_) {
    // Some offline browsers lack the cached asset. Never fetch a remote font.
    return pw.Font.helvetica();
  }
}

Future<Uint8List> report(
  List<Observation> records,
  Bench? bench, {
  Observation? start,
  Observation? end,
}) async {
  final font = await _reportFont();
  final doc = pw.Document(theme: pw.ThemeData.withFont(base: font));
  final r = end ?? records.last;
  final a = start ?? records.first;
  final s = r.snapshot;
  pw.Widget title(String text) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 10),
    child: pw.Text(text, style: const pw.TextStyle(fontSize: 17)),
  );
  doc.addPage(
    pw.MultiPage(
      maxPages: records.length + 20,
      build: (_) => [
        title('Comprei no Topo · Relatório patrimonial'),
        pw.Text(r.label),
        title(amount(r.total)),
        pw.Text(
          'Desvio da meta: ${goal(r.total, s.portfolio.targetPatrimony)}\nProventos líquidos pagos (registros): ${income(s)}',
        ),
        title('Alocação por classe'),
        pw.Text(allocation(r)),
        title('Evolução observada'),
        pw.Text(a == r ? missing : comparison(a, r, bench)),
        title('Qualidade dos dados'),
        pw.Text(
          'Capturas locais. Saldos sem fonte usam valores informados. Sem estimativa entre datas. Variação patrimonial não mede retorno total. Índices mensais exigem datas compatíveis.',
        ),
        title('Histórico de capturas'),
        for (final item in records) ...[
          pw.Text(
            '${item.label} · ${amount(item.total)} · USD/BRL ${item.fx ?? "n/a"} · ${item.toJson()['status']}',
          ),
          for (final e in item.exceptions) pw.Text(e),
          pw.SizedBox(height: 6),
        ],
      ],
    ),
  );
  return doc.save();
}
