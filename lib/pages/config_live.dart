import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import '../notices.dart';
import '../state.dart';
import '../widgets.dart';
import '../worker_config.dart';

class NoticeHooks {
  static bool android = !kIsWeb;
  static Future<bool> Function() request = () async => false;
  static Future<void> Function() schedule = () async {};
  static Future<void> Function() cancel = () async {};
  static Future<bool> Function() enabled = () async => true;
  static Future<void> Function() openSettings = () async {};
}

class LiveDataCard extends StatefulWidget {
  const LiveDataCard({super.key});

  @override
  State<LiveDataCard> createState() => _LiveDataCardState();
}

class _LiveDataCardState extends State<LiveDataCard> {
  late final TextEditingController _url;
  late final TextEditingController _token;
  final _urlFocus = FocusNode();
  String? _error;
  bool _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final st = AppScope.of(context);
    if (!_ready) {
      _url = TextEditingController(text: st.s.workerUrl);
      _token = TextEditingController(text: st.workerToken);
      _ready = true;
      return;
    }
    if (!_urlFocus.hasFocus && _url.text != st.s.workerUrl) {
      _url.text = st.s.workerUrl;
    }
  }

  @override
  void dispose() {
    if (_ready) {
      _url.dispose();
      _token.dispose();
    }
    _urlFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    return CntSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            'Dados ao vivo na Web',
            subtitle:
                'O endereço viaja no backup. O token fica só neste aparelho.',
            icon: Icons.cloud_outlined,
            color: kCobalt,
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('worker-url'),
            controller: _url,
            focusNode: _urlFocus,
            decoration: const InputDecoration(
              labelText: 'Endereço do Worker',
              hintText: 'https://comprei-no-topo.workers.dev',
            ),
            keyboardType: TextInputType.url,
            autocorrect: false,
          ),
          const SizedBox(height: 8),
          TextField(
            key: const Key('worker-token'),
            controller: _token,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Token'),
            autocorrect: false,
          ),
          const SizedBox(height: 8),
          Text(
            _error ?? _statusLine(st),
            key: const Key('worker-status'),
            style: TextStyle(
              fontSize: 12.5,
              color: context.cnt.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          FilledButton(
            key: const Key('worker-save'),
            onPressed: () {
              final accepted = acceptedWorkerUrl(_url.text);
              if (accepted == null) {
                setState(() {
                  _error =
                      'O endereço precisa ser https, sem usuário e senha na URL.';
                });
                return;
              }
              setState(() => _error = null);
              st.setWorker(url: accepted, token: _token.text);
              _url.text = st.s.workerUrl;
            },
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
  }

  String _statusLine(AppState st) {
    final base = workerBase(st.s.workerUrl);
    if (base.isEmpty) return workerOffMessage;
    if (st.workerToken.trim().isEmpty) return missingWorkerTokenMessage;
    if (st.liveStatus.isNotEmpty) return st.liveStatus;
    return 'Endereço salvo. Ainda não houve resposta nesta sessão.';
  }
}

Future<bool> showNoticeExplainDialog(BuildContext context) async {
  final answer = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      key: const Key('notice-explain'),
      backgroundColor: dialogContext.cnt.card,
      title: const Text('Avisos da carteira'),
      content: const Text(noticeExplainText),
      actions: [
        TextButton(
          key: const Key('notice-later'),
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Agora não'),
        ),
        FilledButton(
          key: const Key('notice-continue'),
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text('Continuar'),
        ),
      ],
    ),
  );
  return answer == true;
}

class NoticesCard extends StatelessWidget {
  final bool? android;
  const NoticesCard({super.key, this.android});

  bool get _android => android ?? NoticeHooks.android;

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final prefs = st.noticePrefs;
    return CntSectionCard(
      key: const Key('notices-card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            'Avisos',
            icon: Icons.notifications_outlined,
            color: kGold,
          ),
          const SizedBox(height: 8),
          if (!_android) ...[
            Text(
              noticeAndroidOnlyText,
              key: const Key('notices-web'),
              style: TextStyle(
                color: context.cnt.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ] else ...[
            Text(
              noticeDelayText,
              style: TextStyle(
                fontSize: 12.5,
                color: context.cnt.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Horário silencioso 21:00–07:00 em São Paulo. Data com e pagamento esperam 08:00.',
              style: TextStyle(
                fontSize: 12.5,
                color: context.cnt.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (st.s.source['kind'] == 'demo') ...[
              const SizedBox(height: 4),
              Text(
                noticeDemoPrefixText,
                key: const Key('notices-demo'),
                style: TextStyle(
                  fontSize: 12.5,
                  color: context.cnt.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            SwitchListTile(
              key: const Key('notices-master'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Avisos da carteira'),
              value: prefs.master,
              onChanged: (value) => _toggleMaster(context, st, value),
            ),
            if (st.noticeHint.isNotEmpty)
              Text(
                st.noticeHint,
                key: const Key('notices-hint'),
                style: TextStyle(
                  fontSize: 12.5,
                  color: context.cnt.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            if (prefs.master) ...[
              _sub(context, st, 'Data com', prefs.dataCom, (value) {
                st.setNoticePrefs(prefs.copyWith(dataCom: value));
              }),
              _sub(context, st, 'Pagamento', prefs.pagamento, (value) {
                st.setNoticePrefs(prefs.copyWith(pagamento: value));
              }),
              _sub(context, st, 'Fatos relevantes', prefs.fatos, (value) {
                st.setNoticePrefs(prefs.copyWith(fatos: value));
              }),
              _sub(context, st, 'Outros documentos', prefs.outros, (value) {
                st.setNoticePrefs(prefs.copyWith(outros: value));
              }),
            ],
            if (st.noticeHint == noticeDeniedText)
              TextButton(
                key: const Key('notices-settings'),
                onPressed: NoticeHooks.openSettings,
                child: const Text(noticeSettingsAction),
              ),
          ],
        ],
      ),
    );
  }

  Widget _sub(
    BuildContext context,
    AppState st,
    String label,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      value: value,
      onChanged: onChanged,
    );
  }

  Future<void> _toggleMaster(
    BuildContext context,
    AppState st,
    bool value,
  ) async {
    if (!value) {
      st.noticeHint = '';
      st.setNoticePrefs(st.noticePrefs.copyWith(master: false));
      await NoticeHooks.cancel();
      return;
    }
    final proceed = await showNoticeExplainDialog(context);
    if (!proceed || !context.mounted) return;
    final granted = await NoticeHooks.request();
    if (!context.mounted) return;
    if (!granted) {
      st.noticeHint = noticeDeniedText;
      st.setNoticePrefs(st.noticePrefs.copyWith(master: false));
      return;
    }
    st.noticeHint = '';
    st.setNoticePrefs(st.noticePrefs.enableMaster());
    await NoticeHooks.schedule();
  }
}
