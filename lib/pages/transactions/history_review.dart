import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../history/record.dart';
import '../../state.dart';

Future<String?> _pickHistory() async {
  final files = await FilePicker.pickFiles(
    type: FileType.custom,
    allowedExtensions: const ['json'],
  );
  return files.isEmpty ? null : utf8.decode(await files.first.readAsBytes());
}

Future<void> reviewHistory(
  BuildContext context, {
  Future<String?> Function() read = _pickHistory,
}) async {
  final state = AppScope.of(context);
  if (state.privacy.masked) return;
  final history = state.history;
  void message(String text) {
    if (context.mounted && !state.privacy.masked) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  bool available() {
    if (!context.mounted || state.privacy.masked) return false;
    if (history.ready && !history.busy) return true;
    message('Histórico indisponível. Tente novamente.');
    return false;
  }

  if (!available()) return;
  try {
    final raw = await read();
    if (raw == null) return;
    if (!context.mounted || !available()) return;
    final preview = history.preview(raw);
    Widget group(String title, List<Observation> items) => ExpansionTile(
      title: Text('$title (${items.length})'),
      children: [
        for (final item in items)
          ListTile(title: Text(item.label), subtitle: Text(item.id)),
      ],
    );
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Mesclar histórico?'),
        scrollable: true,
        content: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Apenas registros novos serão adicionados. A carteira atual e as configurações serão mantidas.',
              ),
              group('Adicionar', preview.add),
              group('Idênticos', preview.same),
              group('Conflitos · manter locais', preview.conflict),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: preview.add.isEmpty
                ? null
                : () => Navigator.pop(dialog, true),
            child: const Text('Mesclar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !available()) return;
    await history.restore(preview);
    message(history.status);
  } catch (_) {
    message(
      'Não foi possível mesclar. Confira o JSON de histórico e refaça a prévia.',
    );
  }
}
