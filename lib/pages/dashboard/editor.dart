import 'package:material_ui/material_ui.dart';

import '../../design_system/cnt_header.dart';

import 'layout.dart';

class DashboardEditor extends StatefulWidget {
  final Layouts saved;
  final bool copy;
  const DashboardEditor(this.saved, {super.key, this.copy = false});
  @override
  State<DashboardEditor> createState() => _EditorState();
}

class _EditorState extends State<DashboardEditor> {
  late final original = widget.saved;
  late final replacing =
      !widget.copy && original.custom.containsKey(original.active)
      ? original.active
      : null;
  late final name = TextEditingController(
    text: replacing ?? 'Meu layout ${original.custom.length + 1}',
  );
  late Layout draft = {...original.current};
  String? error;
  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  void move(int from, int to) {
    final entries = draft.entries.toList();
    entries.insert(to, entries.removeAt(from));
    setState(() => draft = Map.fromEntries(entries));
  }

  Future<bool> confirm(String action) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(action),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Confirmar'),
            ),
          ],
        ),
      ) ??
      false;
  void save() {
    try {
      final next = original.save(name.text.trim(), draft, replacing: replacing);
      Navigator.pop(context, next);
    } on ArgumentError {
      setState(() => error = 'Escolha um nome único e pelo menos um widget.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = draft.keys.toList();
    return Scaffold(
      appBar: cntHeader(context, 'Personalizar', back: true),
      body: SafeArea(
        child: ReorderableListView.builder(
          padding: const EdgeInsets.all(16),
          buildDefaultDragHandles: false,
          header: Column(
            children: [
              TextField(
                controller: name,
                maxLength: 40,
                decoration: InputDecoration(
                  labelText: 'Nome do layout',
                  errorText: error,
                  errorMaxLines: 4,
                ),
              ),
              Wrap(
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancelar'),
                  ),
                  FilledButton(onPressed: save, child: const Text('Salvar')),
                  TextButton(
                    onPressed: () async {
                      if (await confirm(
                            'Restaurar o padrão Executivo no rascunho?',
                          ) &&
                          mounted) {
                        setState(() => draft = {...presets['Executivo']!});
                      }
                    },
                    child: const Text('Restaurar padrão'),
                  ),
                  if (replacing != null)
                    TextButton(
                      onPressed: () async {
                        if (await confirm('Excluir ${original.active}?') &&
                            context.mounted) {
                          Navigator.pop(context, original.delete());
                        }
                      },
                      child: const Text('Excluir layout'),
                    ),
                  PopupMenuButton<Tile>(
                    tooltip: 'Adicionar widget',
                    onSelected: (t) => setState(() => draft[t] = false),
                    itemBuilder: (_) => [
                      for (final t in Tile.values)
                        if (!draft.containsKey(t))
                          PopupMenuItem(value: t, child: Text(t.label)),
                    ],
                    enabled: items.length < Tile.values.length,
                    child: const Padding(
                      padding: EdgeInsets.all(14),
                      child: Text('+ Adicionar widget'),
                    ),
                  ),
                ],
              ),
            ],
          ),
          itemCount: items.length,
          onReorderItem: move,
          itemBuilder: (context, i) {
            final tile = items[i], wide = draft[tile]!;
            Widget action(
              String label,
              IconData icon,
              VoidCallback? callback,
            ) => IconButton(
              tooltip: '$label · ${tile.label}',
              icon: Icon(icon),
              onPressed: callback,
            );
            return Card(
              key: ValueKey(tile),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  children: [
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        '${tile.label} · ${i + 1} de ${items.length}',
                      ),
                    ),
                    Wrap(
                      children: [
                        ReorderableDragStartListener(
                          index: i,
                          child: const SizedBox.square(
                            dimension: 48,
                            child: Icon(Icons.drag_handle),
                          ),
                        ),
                        action(
                          'Subir',
                          Icons.arrow_upward,
                          i == 0 ? null : () => move(i, i - 1),
                        ),
                        action(
                          'Descer',
                          Icons.arrow_downward,
                          i == items.length - 1 ? null : () => move(i, i + 1),
                        ),
                        action(
                          wide ? 'Reduzir' : 'Expandir',
                          wide ? Icons.unfold_less : Icons.unfold_more,
                          () => setState(() => draft[tile] = !wide),
                        ),
                        action(
                          'Remover',
                          Icons.remove_circle_outline,
                          () => setState(() => draft.remove(tile)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
