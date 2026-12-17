import 'package:shared_preferences/shared_preferences.dart';

import '../analytics/adapter.dart';
import '../analytics/engine.dart' show Metric;
import 'events/focus.dart';

import 'package:material_ui/material_ui.dart';

import '../design_system/cnt_header.dart';

import '../empty_copy.dart';
import '../events_projection.dart';
import '../format.dart';
import '../links.dart';
import '../models.dart';
import '../notice_router.dart';
import '../state.dart';
import '../privacy_export.dart';
import '../theme.dart';
import '../widgets.dart';

class EventosScaffold extends StatelessWidget {
  final int initialSegment;
  const EventosScaffold({super.key, this.initialSegment = 0});

  @override
  Widget build(BuildContext context) {
    final theme = context.cnt;
    return Scaffold(
      backgroundColor: theme.surfaceCanvas,
      appBar: cntHeader(context, 'Eventos', back: true),
      body: AppScope.of(context).privacy.present<Widget>(
        neutral: const ProtectedHome(),
        financial: () =>
            EventosPage(inShell: false, initialSegment: initialSegment),
      ),
    );
  }
}

class EventosPage extends StatefulWidget {
  final bool inShell;
  final int initialSegment;
  const EventosPage({super.key, this.inShell = true, this.initialSegment = 0});

  @override
  State<EventosPage> createState() => _EventosPageState();
}

class _EventosPageState extends State<EventosPage> {
  late int segment;

  @override
  void initState() {
    super.initState();
    _restore();
    segment = NoticeRouter.segment ?? widget.initialSegment;
    NoticeRouter.events.addListener(_onNoticeRoute);
  }

  @override
  void dispose() {
    NoticeRouter.events.removeListener(_onNoticeRoute);
    search.dispose();
    super.dispose();
  }

  void _onNoticeRoute() {
    final next = NoticeRouter.segment;
    if (next == null || !mounted) return;
    setState(() => segment = next);
  }

  final search = TextEditingController();
  late final prefs = SharedPreferencesAsync();
  static const preference = 'cnt_events_saved_v1';
  Set<String> saved = {};
  bool storageFailed = false;
  bool saving = true, watch = false, favorites = false;
  bool? expanded;
  bool grouped = true;

  Future<void> _restore() async {
    try {
      saved = (await prefs.getStringList(preference) ?? []).toSet();
    } catch (_) {
      storageFailed = true;
    }
    if (mounted) setState(() => saving = false);
  }

  void _storageError() {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      const SnackBar(content: Text('Preferências locais indisponíveis.')),
    );
  }

  Future<void> _toggle(String id) async {
    final next = {...saved};
    if (!next.remove(id)) next.add(id);
    setState(() => saving = true);
    try {
      await prefs.setStringList(preference, next.toList());
      saved = next;
    } catch (_) {
      if (mounted) _storageError();
    }
    if (mounted) setState(() => saving = false);
  }

  void _clear() => setState(() {
    search.clear();
    query = '';
    assetClass = eventType = category = null;
    watch = favorites = false;
    recorte = AgendaRecorte.padrao;
  });

  bool _matches(String ticker, String id) =>
      (!watch || saved.contains('watch:$ticker')) &&
      (!favorites || saved.contains(id));

  Widget _context(
    String ticker,
    String id,
    Widget child, {
    String? group,
    String? source,
  }) {
    final watching = saved.contains('watch:$ticker');
    final favorite = saved.contains(id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        child,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  [?source, 'Vínculo por ticker · $ticker'].join(' · '),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              IconButton(
                tooltip: 'Por que aparece?',
                icon: const Icon(Icons.info_outline_rounded),
                onPressed: () {
                  final state = AppScope.of(context);
                  showDialog<void>(
                    context: context,
                    builder: (ctx) => ListenableBuilder(
                      listenable: state,
                      builder: (context, _) {
                        final exposure = presentAnalytics(
                          state,
                          neutral: '•••',
                          asOf: state.feed.clock,
                          financial: (input) {
                            final assets = input.portfolio.assets.where(
                              (a) =>
                                  a.ticker == ticker &&
                                  (group == null || a.group == group),
                            );
                            if (assets.length != 1) return 'N/D';
                            final weight = input.portfolio
                                .evaluate(Metric.weight, asset: assets.single)
                                .value;
                            if (weight == null) return 'N/D';
                            return '${(weight.numerator / weight.denominator).toStringAsFixed(2).replaceFirst(".", ",")}%';
                          },
                        );
                        return AlertDialog(
                          title: Text(ticker),
                          content: Text(
                            'O ticker coincide com uma posição ativa. Esse vínculo não indica causa ou direito a proventos.\nSetor: N/D\nPeso atual na carteira: $exposure',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: const Text('Fechar'),
                            ),
                          ],
                        );
                      },
                    ),
                  );
                },
              ),
              IconButton(
                tooltip: watching
                    ? 'Deixar de acompanhar $ticker'
                    : 'Acompanhar $ticker',
                onPressed: saving ? null : () => _toggle('watch:$ticker'),
                icon: Icon(
                  watching ? Icons.visibility : Icons.visibility_outlined,
                ),
              ),
              IconButton(
                tooltip: favorite ? 'Remover favorito' : 'Favoritar',
                onPressed: saving ? null : () => _toggle(id),
                icon: Icon(favorite ? Icons.star : Icons.star_border),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
      ],
    );
  }

  // Snapshot titles include net amounts. Keep them out of preference keys,
  // search and accessibility even when a user switches privacy modes.
  String _favoriteId(CorporateEvent event) => event.source == 'snapshot'
      ? 'snapshot:${event.ticker}|${event.eventType}|${event.occursOn}|${event.title.split(' · ').first}'
      : 'event:${eventIdentity(event)}';

  CorporateEvent _visibleEvent(AppState state, CorporateEvent event) {
    if (event.source != 'snapshot') return event;
    return state.privacy.present(
      neutral: CorporateEvent(
        ticker: event.ticker,
        assetClass: event.assetClass,
        eventType: event.eventType,
        occursOn: event.occursOn,
        source: event.source,
        title: '${event.title.split(' · ').first} · •••',
      ),
      financial: () => event,
    );
  }

  Widget _event(CorporateEvent event, {bool document = false}) => _context(
    event.ticker,
    _favoriteId(event),
    document && event.eventType == 'informe_mensal'
        ? _InformeCard(event)
        : _EventRow(event),
    group: event.assetClass,
    source: event.source,
  );

  String query = '';
  String? assetClass;
  String? eventType;
  String? category;
  AgendaRecorte recorte = AgendaRecorte.padrao;

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final theme = context.cnt;
    final active = st.active.map((position) => position.ticker).toSet();
    final events = st.feed
        .agendaFor(active)
        .map((event) => _visibleEvent(st, event))
        .where((e) => _matches(e.ticker, _favoriteId(e)))
        .toList();
    final show = expanded ?? MediaQuery.sizeOf(context).width >= 800;
    final count = [
      query.trim().isNotEmpty,
      watch,
      favorites,
      if (segment == 2)
        category != null
      else ...[
        assetClass != null,
        eventType != null,
      ],
      if (segment == 0) recorte != AgendaRecorte.padrao,
    ].where((x) => x).length;
    final news = st.feed.newsFor(active);
    final demo = st.s.source['kind'] == 'demo';
    return ListView(
      key: const Key('eventos-page'),
      padding: cntPagePadding(context),
      children: [
        if (widget.inShell) ...[
          Text(
            'Eventos',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: theme.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
        ],
        Text(
          segment == 3
              ? 'Dados públicos · Banco Central do Brasil'
              : demo
              ? 'Demonstração fictícia da carteira demo. Não é um export de terminal.'
              : 'Agenda local da carteira.',
          key: const Key('eventos-demo-banner'),
          style: TextStyle(
            fontSize: 12.5,
            color: theme.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        if (segment != 3) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilledButton.icon(
                key: const Key('eventos-refresh'),
                onPressed: st.feed.refreshing ? null : () => st.refreshFeed(),
                icon: st.feed.refreshing
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: theme.onPrimary,
                        ),
                      )
                    : const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Atualizar'),
              ),
              if (st.active
                      .where((p) => newsClasses.contains(p.assetClass))
                      .length >
                  newsBatchSize)
                TextButton(
                  key: const Key('eventos-fetch-rest'),
                  onPressed: st.feed.refreshing
                      ? null
                      : () => st.refreshFeed(rest: true),
                  child: const Text('Buscar os outros'),
                ),
              if (segment != 2)
                TextButton(
                  key: const Key('eventos-prev-year'),
                  onPressed: st.feed.refreshing
                      ? null
                      : () => st.refreshFeed(previousYear: true),
                  child: const Text('Buscar ano anterior'),
                ),
              if (!st.feed.isWeb &&
                  st.s.workerUrl.trim().isEmpty &&
                  st.s.positions.any(
                    (position) =>
                        position.assetClass == 'fiis' && st.isActive(position),
                  ))
                TextButton(
                  key: const Key('eventos-metered'),
                  onPressed: st.feed.refreshing
                      ? null
                      : () => st.refreshFeed(allowMeteredLarge: true),
                  child: const Text('Baixar agora nos dados móveis'),
                ),
            ],
          ),
          if (st.feed.status.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              st.feed.status,
              key: const Key('eventos-status'),
              style: TextStyle(
                fontSize: 12.5,
                color: theme.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 12),
        ],
        LayoutBuilder(
          builder: (context, box) => Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in const [
                (0, 'Agenda'),
                (1, 'Documentos'),
                (2, 'Notícias'),
                (3, 'Focus'),
              ]) ...[
                SizedBox(
                  width: box.maxWidth < 480
                      ? (box.maxWidth - 8) / 2
                      : (box.maxWidth - 24) / 4,
                  child: _Segment(
                    label: item.$2,
                    selected: segment == item.$1,
                    onTap: () => setState(() => segment = item.$1),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (segment == 3)
          FocusPanel(now: () => st.feed.clock)
        else ...[
          TextField(
            controller: search,
            key: const Key('eventos-search'),
            onChanged: (value) => setState(() => query = value),
            style: TextStyle(color: theme.textPrimary, fontSize: 14),
            decoration: InputDecoration(
              isDense: true,
              hintText: segment == 2 ? 'Ticker' : 'Ticker ou nome',
              hintStyle: TextStyle(color: theme.textSecondary),
              filled: true,
              fillColor: theme.surfaceElevated,
              prefixIcon: Icon(
                Icons.search_rounded,
                color: theme.textSecondary,
                size: 20,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: theme.borderSubtle),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: theme.borderSubtle),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: () => setState(() => expanded = !show),
                icon: Icon(show ? Icons.expand_less : Icons.expand_more),
                label: Text('Filtros ($count)'),
              ),
              if (storageFailed)
                const Text("Preferências locais indisponíveis."),
              if (count > 0)
                TextButton(onPressed: _clear, child: const Text('Limpar')),
              FilterChip(
                label: const Text('Acompanhando'),
                selected: watch,
                onSelected: (v) => setState(() => watch = v),
              ),
              FilterChip(
                label: const Text('Favoritos'),
                selected: favorites,
                onSelected: (v) => setState(() => favorites = v),
              ),
            ],
          ),
          if (show) ...[
            if (segment != 2) ...[
              _chips(context, [
                _choice(
                  context,
                  'Todas',
                  assetClass == null,
                  () => setState(() => assetClass = null),
                  key: const Key('eventos-class-todas'),
                ),
                for (final key in classOrder)
                  _choice(
                    context,
                    metaOf(key).label,
                    assetClass == key,
                    () => setState(() => assetClass = key),
                    key: Key('eventos-class-$key'),
                  ),
              ]),
              const SizedBox(height: 8),
              _chips(context, [
                _choice(
                  context,
                  'Todos os tipos',
                  eventType == null,
                  () => setState(() => eventType = null),
                ),
                for (final type in eventTypes)
                  _choice(
                    context,
                    eventTypeLabels[type] ?? type,
                    eventType == type,
                    () => setState(() => eventType = type),
                    key: Key('eventos-type-$type'),
                  ),
              ]),
            ],
            if (segment == 0) ...[
              const SizedBox(height: 8),
              _chips(context, [
                _choice(
                  context,
                  'Padrão',
                  recorte == AgendaRecorte.padrao,
                  () => setState(() => recorte = AgendaRecorte.padrao),
                ),
                _choice(
                  context,
                  'Próximos',
                  recorte == AgendaRecorte.proximos,
                  () => setState(() => recorte = AgendaRecorte.proximos),
                  key: const Key('eventos-recorte-proximos'),
                ),
                _choice(
                  context,
                  'Recentes',
                  recorte == AgendaRecorte.recentes,
                  () => setState(() => recorte = AgendaRecorte.recentes),
                  key: const Key('eventos-recorte-recentes'),
                ),
                _choice(
                  context,
                  'Todos',
                  recorte == AgendaRecorte.todos,
                  () => setState(() => recorte = AgendaRecorte.todos),
                  key: const Key('eventos-recorte-todos'),
                ),
              ]),
            ],
            if (segment == 2) ...[
              const SizedBox(height: 8),
              _chips(context, [
                _choice(
                  context,
                  'Todas',
                  category == null,
                  () => setState(() => category = null),
                ),
                for (final item in newsCategories)
                  _choice(
                    context,
                    newsCategoryLabels[item] ?? item,
                    category == item,
                    () => setState(() => category = item),
                  ),
              ]),
            ],
            const SizedBox(height: 12),
          ],
          if (segment == 0)
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _choice(
                  context,
                  'Por período',
                  grouped,
                  () => setState(() => grouped = true),
                ),
                _choice(
                  context,
                  'Lista',
                  !grouped,
                  () => setState(() => grouped = false),
                ),
                TextButton(
                  onPressed: () => setState(() => segment = 3),
                  child: const Text('Agenda macro · Focus semanal'),
                ),
              ],
            ),
          if (segment == 1)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => openExternal(context, focusReport),
                child: const Text('BCB · Boletim Focus ↗'),
              ),
            ),
          if (segment == 0) _agenda(context, st, events),
          if (segment == 1) _documents(context, events, demo),
          if (segment == 2) _news(context, news, demo),
        ],
      ],
    );
  }

  Widget _agenda(
    BuildContext context,
    AppState st,
    List<CorporateEvent> events,
  ) {
    if (_blockedClass != null) return _classNote(context, _blockedClass!);
    final filtered = filterEvents(
      events,
      query: query,
      assetClass: assetClass,
      eventType: eventType,
      issuers: st.feed.issuers,
    );
    final groups = groupAgenda(filtered, st.feed.clock, recorte: recorte);
    if (groups.upcoming.isEmpty && groups.recent.isEmpty) {
      return CntEmptyState(
        key: const Key('eventos-empty'),
        title: emptyAgendaFiltro.title,
        subtitle: emptyAgendaFiltro.subtitle,
        icon: Icons.event_busy_outlined,
      );
    }
    return CntSectionCard(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!grouped) ...[
            for (final e in [...groups.recent.reversed, ...groups.upcoming])
              _event(e),
          ] else ...[
            if (groups.upcoming.isNotEmpty) ...[
              _groupLabel(context, 'Próximos'),
              for (final event in groups.upcoming) _event(event),
            ],
            if (groups.recent.isNotEmpty) ...[
              _groupLabel(
                context,
                recorte == AgendaRecorte.todos ? 'Anteriores' : 'Recentes',
              ),
              for (final event in groups.recent) _event(event),
            ],
          ],
        ],
      ),
    );
  }

  Widget _documents(
    BuildContext context,
    List<CorporateEvent> events,
    bool demo,
  ) {
    if (_blockedClass != null) return _classNote(context, _blockedClass!);
    final docs = filterEvents(
      events.where((event) => event.isDocument()).toList(),
      query: query,
      assetClass: assetClass,
      eventType: eventType,
      issuers: AppScope.of(context).feed.issuers,
    )..sort((a, b) => b.occursOn.compareTo(a.occursOn));
    if (docs.isEmpty) {
      final copy = demo ? emptyDocsDemo : emptyDocsCache;
      return CntEmptyState(
        key: const Key('eventos-empty'),
        title: copy.title,
        subtitle: copy.subtitle,
        icon: Icons.description_outlined,
        actionLabel: copy.action,
        onAction: copy.action == null
            ? null
            : () => AppScope.of(context).refreshFeed(allowMeteredLarge: false),
      );
    }
    return CntSectionCard(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [for (final event in docs) _event(event, document: true)],
      ),
    );
  }

  Widget _news(BuildContext context, List<PortfolioNewsItem> items, bool demo) {
    final needle = query.trim().toUpperCase();
    final visible = items.where((item) {
      if (!_matches(item.ticker, 'news:${item.url}')) return false;
      if (category != null && item.category != category) return false;
      if (needle.isEmpty) return true;
      return item.ticker.toUpperCase().contains(needle) ||
          item.title.toUpperCase().contains(needle);
    }).toList();
    if (visible.isEmpty) {
      final filtered = needle.isNotEmpty || category != null;
      final copy = filtered
          ? emptyNoticiasFiltro
          : (demo ? emptyNoticiasDemo : emptyNoticiasVazia);
      return CntEmptyState(
        key: const Key('eventos-empty'),
        title: copy.title,
        subtitle: copy.subtitle,
        icon: Icons.newspaper_outlined,
        actionLabel: copy.action,
        onAction: copy.action == null
            ? null
            : () => AppScope.of(context).refreshFeed(),
      );
    }
    return CntSectionCard(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          for (final item in visible)
            _context(item.ticker, 'news:${item.url}', _NewsRow(item)),
        ],
      ),
    );
  }

  String? get _blockedClass {
    if (assetClass == null || !noCvmProtocolClasses.contains(assetClass)) {
      return null;
    }
    return assetClass;
  }

  Widget _classNote(BuildContext context, String assetClass) {
    final label = metaOf(assetClass).label;
    return CntEmptyState(
      key: const Key('eventos-class-note'),
      title: emptyClasseTitle(label),
      subtitle: emptyClasseSubtitle,
      icon: Icons.info_outline_rounded,
      actionLabel: emptyClasseAction,
      onAction: () => setState(() => this.assetClass = null),
    );
  }

  Widget _groupLabel(BuildContext context, String label) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: context.cnt.textSecondary,
          letterSpacing: .4,
        ),
      ),
    );
  }
}

class _InformeCard extends StatelessWidget {
  final CorporateEvent event;
  const _InformeCard(this.event);

  @override
  Widget build(BuildContext context) {
    final theme = context.cnt;
    final patrimonio = event.patrimonioLiquido == null
        ? '—'
        : brl(event.patrimonioLiquido!);
    final resultado = event.resultadoTrimestral == null
        ? '—'
        : '${brl(event.resultadoTrimestral!)} · ${event.resultadoRotulo}';
    final vacancia = switch (event.vacanciaEstado) {
      'nao_aplica' => 'não se aplica',
      'numero' when event.vacanciaPercent != null => pct(
        event.vacanciaPercent!,
        d: 1,
      ),
      _ => '—',
    };
    return Padding(
      key: ValueKey('informe-${event.ticker}-${event.occursOn}'),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${event.ticker} · Informe mensal',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: theme.textPrimary,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            event.title,
            style: TextStyle(
              fontSize: 13,
              color: theme.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Competência ${formatCalendarDate(event.occursOn)}',
            style: numStyle(context, size: 13),
          ),
          Text('Patrimônio $patrimonio', style: numStyle(context, size: 13)),
          Text('Resultado $resultado', style: numStyle(context, size: 13)),
          Text('Vacância $vacancia', style: numStyle(context, size: 13)),
        ],
      ),
    );
  }
}

class _EventRow extends StatelessWidget {
  final CorporateEvent event;
  const _EventRow(this.event);

  @override
  Widget build(BuildContext context) {
    final theme = context.cnt;
    final url = event.documentUrl.trim();
    final uri = url.isEmpty ? null : Uri.tryParse(url);
    final accent = theme.classColor(event.assetClass);
    return InkWell(
      onTap: uri == null ? null : () => openExternal(context, uri),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 86,
              child: Text(
                formatCalendarDate(event.occursOn),
                key: ValueKey(
                  'event-date-${event.ticker}-${event.eventType}-${event.occursOn}',
                ),
                style: numStyle(context, size: 13, w: FontWeight.w700),
              ),
            ),
            TickerBadge(
              event.ticker,
              color: accent,
              size: 36,
              assetClass: event.assetClass,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        event.ticker,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: theme.textPrimary,
                          fontSize: 14,
                        ),
                      ),
                      Pill(
                        eventTypeLabels[event.eventType] ?? event.eventType,
                        color: accent,
                      ),
                      Pill(
                        impactLabels[event.impactTag] ?? event.impactTag,
                        color: _impactColor(theme, event.impactTag),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    event.title,
                    style: TextStyle(
                      fontSize: 13,
                      color: theme.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            if (uri != null)
              Icon(
                Icons.open_in_new_rounded,
                size: 16,
                color: theme.textSecondary,
              ),
          ],
        ),
      ),
    );
  }
}

class _NewsRow extends StatelessWidget {
  final PortfolioNewsItem item;
  const _NewsRow(this.item);

  @override
  Widget build(BuildContext context) {
    final theme = context.cnt;
    final uri = Uri.tryParse(item.url);
    final when = item.publishedAt.length >= 10
        ? formatCalendarDate(item.publishedAt)
        : item.publishedAt;
    return InkWell(
      onTap: uri == null ? null : () => openExternal(context, uri),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TickerBadge(item.ticker, color: theme.textCobalt, size: 36),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        item.ticker,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: theme.textPrimary,
                        ),
                      ),
                      Pill(
                        newsCategoryLabels[item.category] ?? item.category,
                        color: theme.textCobalt,
                      ),
                      if (item.sentiment.trim().isNotEmpty)
                        Pill(
                          item.sentiment,
                          color: theme.warning,
                          key: Key('news-sentiment-${item.ticker}'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: theme.textPrimary,
                    ),
                  ),
                  if (item.summary.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      item.summary,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.textSecondary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    '${item.source} · $when',
                    style: numStyle(
                      context,
                      size: 11,
                      w: FontWeight.w600,
                      color: theme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Color _impactColor(CntTheme theme, String impact) {
  switch (impact) {
    case 'alto':
      return theme.warning;
    case 'info':
      return theme.textSecondary;
    default:
      return theme.textCobalt;
  }
}

class _Segment extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _Segment({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.cnt;
    return Semantics(
      selected: selected,
      button: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Material(
          color: selected ? theme.primary : theme.surfaceCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: selected ? theme.primary : theme.borderSubtle,
            ),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
              child: Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: selected ? theme.onPrimary : theme.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Widget _chips(BuildContext context, List<Widget> children) {
  return Wrap(spacing: 0, runSpacing: 6, children: children);
}

Widget _choice(
  BuildContext context,
  String label,
  bool selected,
  VoidCallback onTap, {
  Key? key,
}) {
  final theme = context.cnt;
  return Padding(
    padding: const EdgeInsets.only(right: 6),
    child: ChoiceChip(
      key: key,
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
      selectedColor: theme.primary.withValues(alpha: .10),
      side: BorderSide(color: selected ? theme.accent : theme.borderSubtle),
      labelStyle: TextStyle(
        fontWeight: FontWeight.w700,
        fontSize: 12,
        color: selected ? theme.accent : theme.textSecondary,
      ),
      onSelected: (_) => onTap(),
    ),
  );
}
