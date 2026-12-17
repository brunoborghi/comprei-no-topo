import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show Clipboard, ClipboardData;

import 'package:material_ui/material_ui.dart';
import 'package:pdf/widgets.dart' as pw;

import 'format.dart';
import 'history/export.dart';
import 'history/record.dart';
import 'state.dart';

enum Disclosure {
  snapshot('Salvar backup JSON da carteira'),
  copy('Copiar JSON da carteira'),
  backup('Salvar backup completo versionado'),
  copyBackup('Copiar backup completo versionado'),
  history('Salvar backup JSON do histórico'),
  pdf('Salvar PDF real do histórico'),
  csv('Salvar CSV real do histórico');

  const Disclosure(this.label);
  final String label;
}

Future<void> disclose(
  BuildContext context,
  Disclosure operation, {
  Observation? start,
  Observation? end,
}) async {
  final st = AppScope.of(context);
  if (!await confirmDisclosure(context, operation.label) || !context.mounted) {
    return;
  }
  if (st.loading || st.error != null) return;
  void message(String text) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  try {
    if (operation == Disclosure.copy) {
      await Clipboard.setData(ClipboardData(text: st.exportJson()));
      message('JSON copiado.');
      return;
    }
    if (operation == Disclosure.copyBackup) {
      await Clipboard.setData(ClipboardData(text: st.exportBackupJson()));
      message('Backup copiado.');
      return;
    }
    final h = st.history;
    final needsHistory =
        operation == Disclosure.pdf ||
        operation == Disclosure.csv ||
        operation == Disclosure.history;
    if (needsHistory &&
        (!h.ready || h.busy || h.records.isEmpty || st.refreshing)) {
      message('Histórico indisponível.');
      return;
    }
    final (ext, bytes) = switch (operation) {
      Disclosure.pdf => (
        'pdf',
        await report(h.records, st.bench, start: start, end: end),
      ),
      Disclosure.csv => ('zip', csvArchive(h.records, st.bench)),
      Disclosure.history => ('json', utf8.encode(h.backup())),
      Disclosure.snapshot => ('json', utf8.encode(st.exportJson())),
      Disclosure.backup => ('json', utf8.encode(st.exportBackupJson())),
      Disclosure.copy ||
      Disclosure.copyBackup => throw StateError('Destino inválido'),
    };
    if (!context.mounted) return;
    final prefix = switch (operation) {
      Disclosure.snapshot => 'comprei-no-topo',
      Disclosure.backup => 'comprei-no-topo-backup',
      _ => 'historico',
    };
    final uri = await FilePicker.saveFile(
      fileName: '$prefix-${isoDate(DateTime.now())}.$ext',
      bytes: bytes,
      mimeType: 'application/$ext',
    );
    message(
      uri == null && !kIsWeb ? 'Exportação cancelada' : 'Exportação concluída.',
    );
  } catch (_) {
    message('Não foi possível concluir a exportação.');
    if (operation == Disclosure.snapshot && context.mounted) {
      await disclose(context, Disclosure.copy);
    } else if (operation == Disclosure.backup && context.mounted) {
      await disclose(context, Disclosure.copyBackup);
    }
  }
}

Future<bool> confirmDisclosure(BuildContext context, String operation) async {
  final accepted = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(operation),
      content: const Text(
        'Esta operação divulga dados financeiros reais. A preferência de privacidade não será alterada.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c),
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(c, true),
          child: const Text('Confirmar dados reais'),
        ),
      ],
    ),
  );
  return context.mounted && accepted == true;
}

enum ProtectedReport { pdf, csv }

/// No portfolio input, even for metadata, row counts or chart bounds.
Future<Uint8List> protectedReport(ProtectedReport type) async {
  const labels = ['Patrimonio', 'Alocacao', 'Movimentacoes', 'Proventos'];
  if (type == ProtectedReport.csv) {
    final bytes = utf8.encode(
      'Categoria;Estado\r\n${labels.map((label) => "$label;Oculto").join("\r\n")}\r\n',
    );
    final archive = Archive()
      ..addFile(ArchiveFile('mascarado.csv', bytes.length, bytes));
    return Uint8List.fromList(ZipEncoder().encode(archive)!);
  }
  final doc = pw.Document(title: 'Relatorio mascarado', compress: false);
  doc.addPage(
    pw.Page(
      build: (_) => pw.Column(
        children: [
          pw.Text('Comprei no Topo - Relatorio mascarado'),
          for (final label in labels) pw.Text('$label - Oculto'),
          pw.Text('Nao serve para restauracao.'),
        ],
      ),
    ),
  );
  return doc.save();
}

Future<void> saveProtected(BuildContext context, ProtectedReport type) async {
  final pdf = type == ProtectedReport.pdf;
  try {
    final bytes = await protectedReport(type);
    if (!context.mounted) return;
    await FilePicker.saveFile(
      fileName: pdf ? 'mascarado.pdf' : 'mascarado.zip',
      mimeType: pdf ? 'application/pdf' : 'application/zip',
      bytes: bytes,
    );
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível salvar o relatório.')),
      );
    }
  }
}

class ProtectedHome extends StatelessWidget {
  const ProtectedHome({super.key});
  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.visibility_off, size: 40),
            const Text('Máscara ativa · Dados financeiros ocultos'),
            if (st.error != null) const Text('Carteira indisponível.'),
            if (st.privacyError != null) Text(st.privacyError!),
            const SizedBox(height: 24),
            const Text('Relatórios mascarados · Não servem para restauração'),
            for (final type in ProtectedReport.values)
              TextButton(
                onPressed: () => saveProtected(context, type),
                child: Text(
                  type == ProtectedReport.pdf
                      ? 'Salvar PDF'
                      : 'Salvar CSV (ZIP)',
                ),
              ),
            if (st.error == null)
              ExpansionTile(
                title: const Text('Exportar dados reais'),
                children: [
                  for (final op in Disclosure.values)
                    TextButton(
                      onPressed: () => disclose(context, op),
                      child: Text(op.label),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
