import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:material_ui/material_ui.dart';

import '../format.dart';
import 'config_live.dart';
import '../state.dart';
import '../storage.dart' show storageLabel;
import '../theme.dart';
import '../widgets.dart';

class ConfigPage extends StatelessWidget {
  const ConfigPage({super.key});

  void _snack(BuildContext c, String m) =>
      ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _importFile(BuildContext context) async {
    final st = AppScope.of(context);
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['json'],
      );
      if (files.isEmpty) return;
      final raw = utf8.decode(await files.first.readAsBytes());
      final r = st.importJson(raw);
      if (context.mounted) _snack(context, 'Snapshot importado: $r');
    } catch (e) {
      if (context.mounted) _snack(context, 'Falha ao importar: $e');
    }
  }

  Future<void> _paste(BuildContext context) async {
    final st = AppScope.of(context);
    final ctl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: c.cnt.card,
        title: const Text('Colar JSON do snapshot'),
        content: SizedBox(
          width: 420,
          child: TextField(
            controller: ctl,
            maxLines: 10,
            minLines: 6,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              hintText: '{ "portfolio": …, "positions": [ … ] }',
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Importar'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final r = st.importJson(ctl.text);
      if (context.mounted) _snack(context, 'Snapshot importado: $r');
    } catch (e) {
      if (context.mounted) _snack(context, 'JSON inválido: $e');
    }
  }

  Future<void> _export(BuildContext context) async {
    final st = AppScope.of(context);
    final data = st.exportJson();
    final name = 'comprei-no-topo-${isoDate(DateTime.now())}.json';
    try {
      final uri = await FilePicker.saveFile(
        fileName: name,
        bytes: Uint8List.fromList(utf8.encode(data)),
        mimeType: 'application/json',
        dialogTitle: 'Salvar backup',
      );
      if (context.mounted) {
        _snack(
          context,
          uri == null && !kIsWeb
              ? 'Exportação cancelada'
              : 'Backup exportado ($name)',
        );
      }
    } catch (e) {
      await Clipboard.setData(ClipboardData(text: data));
      if (context.mounted) {
        _snack(
          context,
          'Não deu para salvar o arquivo; JSON copiado para a área de transferência.',
        );
      }
    }
  }

  Future<void> _restore(BuildContext context) async {
    final st = AppScope.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: c.cnt.card,
        title: const Text('Restaurar snapshot inicial?'),
        content: const Text(
          'Substitui os dados locais pela carteira demo embarcada no app. Lançamentos manuais e importações serão perdidos (exporte um backup antes, se quiser).',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: c.cnt.dangerFill,
              foregroundColor: const Color(0xFFFFFFFF),
            ),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Restaurar'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await st.restoreInitial();
      if (context.mounted) _snack(context, 'Snapshot inicial restaurado.');
    }
  }

  Future<void> _goals(BuildContext context) async {
    final st = AppScope.of(context);
    final s = st.s.portfolio;
    final a = TextEditingController(text: dec(s.targetPatrimony, 2));
    final b = TextEditingController(text: dec(s.targetMonthlyDividends, 2));
    final c3 = TextEditingController(text: dec(s.monthlyContribution, 2));
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: c.cnt.card,
        title: const Text('Metas'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: a,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Meta de patrimônio',
                prefixText: 'R\$ ',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: b,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Meta de proventos/mês',
                prefixText: 'R\$ ',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: c3,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Aporte mensal',
                prefixText: 'R\$ ',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
    if (ok == true) {
      st.updateGoals(
        patrimony: parseNum(a.text),
        dividends: parseNum(b.text),
        contribution: parseNum(c3.text),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final p = context.cnt;
    final s = st.s;
    Widget action(
      IconData icon,
      Color c,
      String title,
      String sub,
      VoidCallback onTap,
    ) {
      final tone = context.cnt.tone(c);
      return ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 4),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: tone.withValues(alpha: .14),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: tone, size: 20),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: p.text,
            fontSize: 14,
          ),
        ),
        subtitle: Text(sub, style: TextStyle(color: p.muted, fontSize: 12)),
        trailing: Icon(Icons.chevron_right_rounded, color: p.faint),
        onTap: onTap,
      );
    }

    Widget stat(String k, String v) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Text(k, style: TextStyle(color: p.muted, fontSize: 12.5)),
          const Spacer(),
          Flexible(
            child: Text(
              v,
              textAlign: TextAlign.right,
              style: numStyle(context, size: 12.5, w: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    return ListView(
      padding: cntPagePadding(context),
      children: [
        Text(
          'Config & Backup',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: p.text,
          ),
        ),
        Text(
          'Seus dados ficam salvos só neste aparelho',
          style: TextStyle(fontSize: 12.5, color: p.muted),
        ),
        const SizedBox(height: 16),
        CntSectionCard(
          accent: kCobalt,
          child: Column(
            children: [
              const SectionHeader(
                'Seus dados',
                icon: Icons.storage_rounded,
                color: kCobalt,
              ),
              const SizedBox(height: 10),
              stat('Origem', st.origin),
              stat(
                'Posições ativas',
                '${st.active.length} de ${s.positions.length}',
              ),
              stat('Lançamentos', qty(s.transactions.length)),
              stat('Proventos (lista)', qty(s.dividends.length)),
              stat('Histórico mensal', '${s.monthly.length} meses'),
              stat(
                'Último salvamento',
                st.savedAt == null ? '—' : hhmm(st.savedAt!),
              ),
              stat('Armazenamento', storageLabel),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const LiveDataCard(),
        const SizedBox(height: 16),
        const NoticesCard(),
        const SizedBox(height: 16),
        CntSectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader(
                'Backup e importação',
                subtitle: 'O JSON embarcado é uma carteira demo. O seu snapshot fica só neste aparelho.',
                icon: Icons.sync_alt_rounded,
              ),
              const SizedBox(height: 6),
              action(
                Icons.upload_file_rounded,
                kEmerald,
                'Importar Snapshot JSON',
                'Escolher arquivo .json',
                () => _importFile(context),
              ),
              action(
                Icons.content_paste_rounded,
                kCobalt,
                'Colar JSON',
                'Cole o conteúdo do snapshot',
                () => _paste(context),
              ),
              action(
                Icons.download_rounded,
                kGold,
                'Exportar JSON',
                'Salvar backup completo da carteira',
                () => _export(context),
              ),
              action(
                Icons.copy_all_rounded,
                kViolet,
                'Copiar JSON',
                'Copiar backup para a área de transferência',
                () async {
                  await Clipboard.setData(ClipboardData(text: st.exportJson()));
                  if (context.mounted) _snack(context, 'JSON copiado.');
                },
              ),
              action(
                Icons.restore_rounded,
                kRose,
                'Restaurar Snapshot Inicial',
                'Volta à carteira demo embarcada',
                () => _restore(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        CntSectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader(
                'Aparência e metas',
                icon: Icons.palette_rounded,
                color: kViolet,
              ),
              const SizedBox(height: 6),
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                activeThumbColor: context.cnt.positive,
                title: Text(
                  'Tema escuro',
                  style: TextStyle(fontWeight: FontWeight.w700, color: p.text),
                ),
                subtitle: Text(
                  st.themeMode == ThemeMode.dark
                      ? 'Navy executivo'
                      : 'Modo claro',
                  style: TextStyle(color: p.muted, fontSize: 12),
                ),
                value: st.themeMode == ThemeMode.dark,
                onChanged: (v) =>
                    st.setTheme(v ? ThemeMode.dark : ThemeMode.light),
              ),
              action(
                Icons.flag_rounded,
                kGold,
                'Editar metas',
                '${brlCompact(s.portfolio.targetPatrimony)} · ${brl(s.portfolio.targetMonthlyDividends)}/mês · aporte ${brl(s.portfolio.monthlyContribution)}',
                () => _goals(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        CntSectionCard(
          accent: st.quotesAt != null ? kEmerald : kGold,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                'Cotações ao vivo',
                subtitle: 'Yahoo Finance (atraso ~15 min) + USD/BRL',
                icon: Icons.bolt_rounded,
                color: kEmerald,
                trailing: st.refreshing
                    ? SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: context.cnt.positive,
                        ),
                      )
                    : IconButton.filledTonal(
                        onPressed: () => st.refreshQuotes(),
                        icon: const Icon(Icons.refresh_rounded),
                      ),
              ),
              const SizedBox(height: 10),
              stat('Status', st.quoteMsg),
              stat(
                'Última atualização',
                st.quotesAt == null
                    ? 'ainda não atualizado (preços do snapshot)'
                    : hhmm(st.quotesAt!),
              ),
              stat(
                'USD/BRL',
                '${dec(st.fx, 4)}${st.fxAt == null ? ' (snapshot)' : ' · ${hhmm(st.fxAt!)}'}',
              ),
              if (st.quotesAt != null)
                stat('Ativos', '${st.quotesOk} ok · ${st.quotesFail} falhas'),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Center(
          child: Text(
            'Comprei no Topo · v1.0.0 · dados locais',
            style: TextStyle(fontSize: 11, color: p.faint),
          ),
        ),
      ],
    );
  }
}
