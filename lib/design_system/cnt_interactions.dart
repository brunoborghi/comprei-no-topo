import 'package:material_ui/material_ui.dart';

import 'cnt_icons.dart';
import 'cnt_theme.dart';

class CntActions extends StatelessWidget {
  const CntActions({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: CntTheme.iconGap,
    runSpacing: CntTheme.iconGap,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      for (final child in children)
        ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: CntTheme.touchTarget,
            minWidth: CntTheme.touchTarget,
          ),
          child: child,
        ),
    ],
  );
}

/// Seleção controlada. Só a tela monta o painel ativo.
class CntTabs<T extends Object> extends StatelessWidget {
  const CntTabs({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.label = 'Abas',
  });
  const CntTabs.periods({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
  }) : label = 'Período';
  final String label;
  final Map<T, String> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    explicitChildNodes: true,
    label: label,
    child: CntActions(
      children: [
        for (final option in options.entries)
          _Choice(
            label: option.value,
            selected: value == option.key,
            onTap: () => onChanged(option.key),
          ),
      ],
    ),
  );
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.cnt;
    return MergeSemantics(
      child: Semantics(
        selected: selected,
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.square(CntTheme.touchTarget),
            foregroundColor: selected ? t.onPrimary : t.textPrimary,
            backgroundColor: selected ? t.primary : t.surfaceCard,
            side: BorderSide(color: t.primary),
            padding: const EdgeInsets.symmetric(
              horizontal: CntTheme.sectionGap,
              vertical: CntTheme.iconGap,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(CntTheme.controlRadius),
            ),
          ),
          onPressed: onTap,
          child: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: CntTheme.iconGap,
            children: [
              if (selected) CntGlyph(CntIcon.check, color: t.onPrimary),
              Text(label, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}

class CntSearch extends StatelessWidget {
  const CntSearch({
    super.key,
    required this.controller,
    required this.onChanged,
    this.label = 'Buscar',
  });
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final String label;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: controller,
    builder: (context, value, _) => TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        labelText: label,
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(color: context.cnt.primary),
          borderRadius: BorderRadius.circular(CntTheme.controlRadius),
        ),
        prefixIcon: const Center(
          widthFactor: 1,
          child: CntGlyph(CntIcon.search),
        ),
        suffixIcon: value.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Limpar busca',
                icon: const Icon(Icons.close),
                onPressed: () {
                  controller.clear();
                  onChanged('');
                },
              ),
      ),
    ),
  );
}

/// Fechar a rota descarta o rascunho. Limpar também requer Aplicar.
class CntFilters<T extends Object> extends StatelessWidget {
  const CntFilters({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
  });
  final Map<T, String> options;
  final Set<T> value;
  final ValueChanged<Set<T>> onChanged;

  Future<void> _edit(BuildContext context) async {
    final draft = {...value};
    final result = await showDialog<Set<T>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) => AlertDialog(
          scrollable: true,
          insetPadding: const EdgeInsets.all(CntTheme.cardPadding),
          title: Text('Filtros (${draft.length})'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CntActions(
                children: [
                  for (final entry in options.entries)
                    _Choice(
                      label: entry.value,
                      selected: draft.contains(entry.key),
                      onTap: () => update(() {
                        if (!draft.add(entry.key)) draft.remove(entry.key);
                      }),
                    ),
                ],
              ),
              const SizedBox(height: CntTheme.gridGap),
              CntActions(
                children: [
                  TextButton(
                    onPressed: draft.isEmpty ? null : () => update(draft.clear),
                    child: const Text('Limpar'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancelar'),
                  ),
                  FilledButton(
                    onPressed: () =>
                        Navigator.pop(ctx, Set<T>.unmodifiable(draft)),
                    child: const Text('Aplicar'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (context.mounted && result != null) onChanged(result);
  }

  @override
  Widget build(BuildContext context) => CntActions(
    children: [
      TextButton(
        onPressed: () => _edit(context),
        child: Text('Filtros (${value.length})'),
      ),
      if (value.isNotEmpty)
        Semantics(
          liveRegion: true,
          child: Text(
            options.entries
                .where((e) => value.contains(e.key))
                .map((e) => e.value)
                .join(' · '),
          ),
        ),
    ],
  );
}
