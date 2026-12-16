import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../notice_router.dart';
import '../notices.dart';
import '../pages/carteira.dart';
import '../pages/config_live.dart';
import '../pages/config.dart';
import '../pages/eventos.dart';
import '../pages/intelligence.dart';
import '../pages/lancamentos.dart';
import '../pages/rentab.dart';
import '../pages/proventos.dart';
import '../pages/resumo.dart';
import '../privacy_export.dart';
import '../state.dart';
import '../theme.dart';
import 'brand_mark.dart';
import 'cnt_header.dart';
import 'cnt_icons.dart';
import 'cnt_navigation.dart';
import 'cnt_theme_selector.dart';
import 'layout.dart';

// Only non-financial routing intent survives the keyed MaterialApp.
class CntNavigationState {
  CntNavigationState(Uri uri)
    : active = CntDestination.fromUri(uri),
      segment = uri.queryParameters['view'] == 'eventos' ? 0 : null;
  CntDestination active;
  int? segment;
  bool folded = false;
  bool intelligence = false;
}

CntGlyph _glyph(CntDestination item, {Color? color}) => CntGlyph(
  switch (item) {
    CntDestination.home => CntIcon.layoutDashboard,
    CntDestination.portfolio => CntIcon.wallet,
    CntDestination.analysis => CntIcon.chartNoAxesCombined,
    CntDestination.income => CntIcon.banknote,
    CntDestination.events => CntIcon.calendarDays,
    CntDestination.transactions => CntIcon.receiptText,
    CntDestination.settings => CntIcon.settings,
  },
  size: CntTheme.navigationIcon,
  color: color,
);

class CntAppShell extends StatefulWidget {
  final Uri? initialUri;
  const CntAppShell({super.key, this.initialUri, this.navigation});
  final CntNavigationState? navigation;
  @override
  State<CntAppShell> createState() => _CntAppShellState();
}

class _CntAppShellState extends State<CntAppShell> with WidgetsBindingObserver {
  late final route =
      widget.navigation ?? CntNavigationState(widget.initialUri ?? Uri.base);
  CntDestination get active => route.active;
  late final collapsed = ValueNotifier(route.folded)
    ..addListener(_rememberMenu);
  void _rememberMenu() => route.folded = collapsed.value;
  bool eventsOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    NoticeRouter.events.addListener(_openFromNotice);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (route.intelligence) _openIntelligence();
      final segment = NoticeRouter.segment ?? route.segment;
      if (segment != null && !eventsOpen) _openEventos(segment);
    });
  }

  @override
  void dispose() {
    collapsed.dispose();
    WidgetsBinding.instance.removeObserver(this);
    NoticeRouter.events.removeListener(_openFromNotice);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncNoticePermission();
    }
  }

  Future<void> _syncNoticePermission() async {
    if (!NoticeHooks.android) return;
    final st = AppScope.of(context);
    if (!st.noticePrefs.master) return;
    final enabled = await NoticeHooks.enabled();
    if (!mounted || enabled) return;
    st.noticeHint = noticeRevokedText;
    st.setNoticePrefs(st.noticePrefs.copyWith(master: false));
    await NoticeHooks.cancel();
  }

  void _openFromNotice() {
    final segment = NoticeRouter.segment;
    if (segment == null || !mounted) return;
    _openEventos(segment);
  }

  // One route across all widths keeps filters, scroll and back history intact.
  Future<void> _openEventos([int segment = 0]) async {
    // Consume the notification after EventosPage has seen it. Otherwise the
    // ValueNotifier suppresses the next tap on the same segment.
    if (NoticeRouter.segment != null) {
      // A masked Eventos route has no page listener to schedule the frame.
      WidgetsBinding.instance.ensureVisualUpdate();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && NoticeRouter.segment == segment) {
          NoticeRouter.events.value = null;
        }
      });
    }
    route.segment = segment;
    if (eventsOpen) return; // EventosPage listens for subsequent notices.
    eventsOpen = true;
    final next = await Navigator.of(context).push<CntDestination>(
      MaterialPageRoute(
        builder: (context) => CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.escape): () =>
                Navigator.maybePop(context),
          },
          child: Focus(
            autofocus: true,
            child: _Frame(
              active: CntDestination.events,
              collapsed: collapsed,
              onSelect: (item) {
                if (item != CntDestination.events) Navigator.pop(context, item);
              },
              child: AppScope.of(context).privacy.present<Widget>(
                neutral: const ProtectedHome(),
                financial: () =>
                    EventosPage(initialSegment: segment, inShell: false),
              ),
            ),
          ),
        ),
      ),
    );
    if (!mounted) return;
    route.segment = null;
    eventsOpen = false;
    if (next != null) _select(next);
  }

  Future<void> _openIntelligence() async {
    route.intelligence = true;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => AppScope.of(context).privacy.present<Widget>(
          neutral: Scaffold(
            appBar: cntHeader(context, 'Inteligência', back: true),
            body: const ProtectedHome(),
          ),
          financial: () => const IntelligencePage(),
        ),
      ),
    );
    if (mounted) route.intelligence = false;
  }

  void _select(CntDestination item) {
    if (item == CntDestination.events) {
      _openEventos();
    } else {
      setState(() => route.active = item);
    }
  }

  Future<void> _more() async {
    final origin = FocusManager.instance.primaryFocus;
    final next = await showModalBottomSheet<CntDestination>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : null,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final item in CntDestination.more)
                ListTile(
                  leading: _glyph(item),
                  selected: active == item,
                  title: Text(item.label),
                  onTap: () => Navigator.pop(context, item),
                ),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    if (next != null) {
      _select(next);
    } else if (origin?.context != null && origin!.canRequestFocus) {
      origin.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    const pages = {
      CntDestination.home: ResumoPage(),
      CntDestination.portfolio: CarteiraPage(),
      CntDestination.income: ProventosPage(),
      CntDestination.transactions: LancamentosPage(),
      CntDestination.settings: ConfigPage(),
    };
    final primary = CntDestination.primary;
    return CntShellScope(
      openEventos: _openEventos,
      openIntelligence: _openIntelligence,
      child: _Frame(
        active: active,
        collapsed: collapsed,
        onSelect: _select,
        bottom: NavigationBar(
          key: const Key('cnt-bottom-nav'),
          selectedIndex: primary.contains(active)
              ? primary.indexOf(active)
              : primary.length,
          onDestinationSelected: (i) =>
              i == primary.length ? _more() : _select(primary[i]),
          destinations: [
            for (final item in primary)
              NavigationDestination(
                icon: _glyph(item),
                selectedIcon: _glyph(item),
                label: item.label,
              ),
            const NavigationDestination(
              icon: CntGlyph(CntIcon.ellipsis, size: CntTheme.navigationIcon),
              label: 'Mais',
            ),
          ],
        ),
        child: st.privacy.present<Widget>(
          neutral: active == CntDestination.analysis
              ? Column(
                  children: [
                    TextButton(
                      onPressed: _openIntelligence,
                      child: const Text('Analisar histórico'),
                    ),
                    const Expanded(child: ProtectedHome()),
                  ],
                )
              : const ProtectedHome(),
          financial: () => IndexedStack(
            index: [...pages.keys, CntDestination.analysis].indexOf(active),
            children: [
              ...pages.values,
              ListView(
                padding: cntPagePadding(context),
                children: const [
                  IntelligenceCard(),
                  SizedBox(height: 16),
                  RentabCard(),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Frame extends StatelessWidget {
  const _Frame({
    required this.active,
    required this.collapsed,
    required this.onSelect,
    required this.child,
    this.bottom,
  });
  final CntDestination active;
  final ValueNotifier<bool> collapsed;
  final ValueChanged<CntDestination> onSelect;
  final Widget child;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final viewport = CntViewport.of(context);
    final compact = viewport == CntViewport.compact;
    final events = active == CntDestination.events;
    return Scaffold(
      appBar: cntHeader(context, active.label, back: events),
      bottomNavigationBar: compact ? bottom : null,
      body: SafeArea(
        bottom: !compact || events,
        child: Row(
          children: [
            ValueListenableBuilder(
              valueListenable: collapsed,
              builder: (context, folded, _) {
                if (compact) return const SizedBox.shrink();
                final expanded = viewport == CntViewport.expanded;
                void toggle() => collapsed.value = !folded;
                if (expanded && !folded) {
                  return _Sidebar(
                    active: active,
                    onSelect: onSelect,
                    toggle: toggle,
                  );
                }
                return NavigationRail(
                  key: const Key('cnt-rail'),
                  scrollable: true,
                  leading: expanded
                      ? IconButton(
                          tooltip: 'Expandir menu',
                          icon: const CntGlyph(CntIcon.panelLeftOpen),
                          onPressed: toggle,
                        )
                      : null,
                  selectedIndex: active.index,
                  onDestinationSelected: (i) =>
                      onSelect(CntDestination.values[i]),
                  destinations: [
                    for (final item in CntDestination.values)
                      NavigationRailDestination(
                        icon: Tooltip(message: item.label, child: _glyph(item)),
                        selectedIcon: Tooltip(
                          message: item.label,
                          child: _glyph(item),
                        ),
                        label: Text(item.label),
                      ),
                  ],
                );
              },
            ),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}

// Privacy Guard owns masked presentation. Never pass raw values into this placeholder.
class _PortfolioPanel extends StatelessWidget {
  const _PortfolioPanel();

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    return st.privacy.present<Widget>(
      neutral: const ListTile(
        leading: Icon(Icons.lock_outline, color: CntTheme.navyMuted),
        title: Text(
          'Patrimônio protegido',
          style: TextStyle(color: Colors.white, fontSize: 14),
        ),
      ),
      financial: () {
        final target = st.s.portfolio.targetPatrimony;
        return Container(
          key: const Key('cnt-portfolio-financial-panel'),
          width: double.infinity,
          padding: const EdgeInsets.all(CntTheme.cardPadding),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(CntTheme.cardRadius),
            gradient: const LinearGradient(
              colors: [CntTheme.sidebarPanelTop, CntTheme.sidebarPanelBottom],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(color: CntTheme.sidebarPanelBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Patrimônio',
                style: TextStyle(
                  color: CntTheme.navyMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'R\$ ${dec(st.total / 1000, 1)}k',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  fontFeatures: tnum,
                  letterSpacing: -.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${pct(st.officialReturn, d: 2, sign: true)} desde Mar/20',
                style: TextStyle(
                  color: st.officialReturn < 0
                      ? CntTheme.dark.negative
                      : CntTheme.dark.positive,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  fontFeatures: tnum,
                ),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: st.patProgress.clamp(0, 1).toDouble(),
                  minHeight: 6,
                  backgroundColor: CntTheme.sidebarTrack,
                  color: CntTheme.dark.primary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${pct(st.patProgress * 100)} da meta de ${brlCompact(target)}',
                style: const TextStyle(
                  color: CntTheme.navyMuted,
                  fontSize: 11,
                  fontFeatures: tnum,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Sidebar extends StatelessWidget {
  final CntDestination active;
  final ValueChanged<CntDestination> onSelect;
  final VoidCallback toggle;
  const _Sidebar({
    required this.active,
    required this.onSelect,
    required this.toggle,
  });

  bool _selected(CntDestination item) => active == item;

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    return Container(
      key: const Key('cnt-sidebar'),
      width: cntSidebarWidth(context),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [CntTheme.navy, CntTheme.sidebarWash],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        border: Border(right: BorderSide(color: CntTheme.sidebarEdge)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Comprei no Topo',
                          maxLines: 1,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -.3,
                            fontFamily: CntTheme.fontFamily,
                          ),
                        ),
                        if (!st.privacy.masked)
                          Text(
                            portfolioSubtitle(st.s.source),
                            style: const TextStyle(
                              color: CntTheme.navyMuted,
                              fontSize: 11,
                              fontFamily: CntTheme.fontFamily,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            const _PortfolioPanel(),
            IconButton(
              tooltip: 'Recolher menu',
              color: Colors.white,
              icon: const CntGlyph(CntIcon.panelLeftClose),
              onPressed: toggle,
            ),
            const Padding(
              padding: EdgeInsets.only(left: 12, bottom: 8),
              child: Text(
                'MENU',
                style: TextStyle(
                  color: CntTheme.navyMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.4,
                ),
              ),
            ),
            for (final item in CntDestination.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Material(
                  color: Colors.transparent,
                  child: Semantics(
                    button: true,
                    selected: _selected(item),
                    child: InkWell(
                      key: Key(
                        item == CntDestination.events
                            ? 'cnt-nav-eventos'
                            : 'cnt-nav-${item.label}',
                      ),
                      borderRadius: BorderRadius.circular(
                        CntTheme.controlRadius,
                      ),
                      onTap: () => onSelect(item),
                      child: AnimatedContainer(
                        constraints: const BoxConstraints(
                          minHeight: CntTheme.touchTarget,
                        ),
                        duration: CntTheme.transition(context),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(
                            CntTheme.controlRadius,
                          ),
                          color: _selected(item)
                              ? CntTheme.dark.primary.withValues(alpha: .14)
                              : null,
                          border: Border.all(
                            color: _selected(item)
                                ? CntTheme.dark.primary.withValues(alpha: .40)
                                : Colors.transparent,
                          ),
                        ),
                        child: Row(
                          children: [
                            _glyph(
                              item,
                              color: _selected(item)
                                  ? CntTheme.dark.accent
                                  : CntTheme.navyMuted,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                item.label,

                                style: TextStyle(
                                  color: _selected(item)
                                      ? Colors.white
                                      : CntTheme.sidebarItem,
                                  fontSize: 13.5,
                                  fontWeight: _selected(item)
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                ),
                              ),
                            ),
                            if (_selected(item))
                              Container(
                                key: item == CntDestination.events
                                    ? const Key('cnt-nav-eventos-active')
                                    : null,
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: CntTheme.dark.accent,
                                  shape: BoxShape.circle,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 16),
            CntThemeSelector(
              mode: st.themeMode,
              onChanged: st.setTheme,
              onBrandField: true,
            ),
            const SizedBox(height: 8),
            if (!st.privacy.masked)
              Text(
                st.quoteMsg,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: CntTheme.navyMuted, fontSize: 11),
              ),
          ],
        ),
      ),
    );
  }
}
