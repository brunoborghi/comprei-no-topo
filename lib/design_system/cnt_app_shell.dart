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
import '../state.dart';
import '../theme.dart';
import 'brand_mark.dart';
import 'cnt_navigation.dart';
import 'cnt_theme_selector.dart';
import 'layout.dart';

class CntAppShell extends StatefulWidget {
  final Uri? initialUri;
  const CntAppShell({super.key, this.initialUri});
  @override
  State<CntAppShell> createState() => _CntAppShellState();
}

class _CntAppShellState extends State<CntAppShell> with WidgetsBindingObserver {
  late CntDestination active;
  final collapsed = ValueNotifier(false);
  bool eventsOpen = false;
  Uri get _uri => widget.initialUri ?? Uri.base;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    NoticeRouter.events.addListener(_openFromNotice);

    active = CntDestination.fromUri(_uri);
    if (_uri.queryParameters['view'] == 'eventos' ||
        NoticeRouter.segment != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openEventos(NoticeRouter.segment ?? 0);
      });
    }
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
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && NoticeRouter.segment == segment) {
          NoticeRouter.events.value = null;
        }
      });
    }
    if (eventsOpen) return; // EventosPage listens for subsequent notices.
    eventsOpen = true;
    final next = await Navigator.of(context).push<CntDestination>(
      MaterialPageRoute(
        builder: (context) => CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.escape): () =>
                Navigator.maybePop(context),
          },
          child: _Frame(
            active: CntDestination.events,
            collapsed: collapsed,
            onSelect: (item) {
              if (item != CntDestination.events) Navigator.pop(context, item);
            },
            child: EventosPage(
              initialSegment: segment,
              inShell: CntViewport.of(context) != CntViewport.compact,
            ),
          ),
        ),
      ),
    );
    eventsOpen = false;
    if (mounted && next != null) _select(next);
  }

  void _select(CntDestination item) {
    if (item == CntDestination.events) {
      _openEventos();
    } else {
      setState(() => active = item);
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
                  leading: Icon(item.icon),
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
    final err = st.error;
    if (err != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || st.error == null) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(err)));
        st.error = null;
      });
    }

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
                icon: Icon(item.icon),
                selectedIcon: Icon(item.selectedIcon),
                label: item.label,
              ),
            const NavigationDestination(
              icon: Icon(Icons.more_horiz),
              label: 'Mais',
            ),
          ],
        ),
        child: IndexedStack(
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
      appBar: compact && events
          ? AppBar(title: const Text("Eventos"), leading: const BackButton())
          : null,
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
                          icon: const Icon(Icons.menu),
                          onPressed: toggle,
                        )
                      : null,
                  selectedIndex: active.index,
                  onDestinationSelected: (i) =>
                      onSelect(CntDestination.values[i]),
                  destinations: [
                    for (final item in CntDestination.values)
                      NavigationRailDestination(
                        icon: Tooltip(
                          message: item.label,
                          child: Icon(item.icon),
                        ),
                        selectedIcon: Tooltip(
                          message: item.label,
                          child: Icon(item.selectedIcon),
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
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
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
      width: 240,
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
                const BrandMark(height: 52),
                const SizedBox(width: 12),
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
              icon: const Icon(Icons.menu_open),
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
                      borderRadius: BorderRadius.circular(12),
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
                          borderRadius: BorderRadius.circular(12),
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
                            Icon(
                              _selected(item) ? item.selectedIcon : item.icon,
                              size: 20,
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
