import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../notice_router.dart';
import '../notices.dart';
import '../pages/carteira.dart';
import '../pages/config_live.dart';
import '../pages/config.dart';
import '../pages/eventos.dart';
import '../pages/lancamentos.dart';
import '../pages/proventos.dart';
import '../pages/resumo.dart';
import '../state.dart';
import '../theme.dart';
import 'brand_mark.dart';
import 'cnt_navigation.dart';
import 'layout.dart';

const cntNav = [
  ('Resumo', Icons.space_dashboard_outlined, Icons.space_dashboard_rounded),
  (
    'Carteira',
    Icons.account_balance_wallet_outlined,
    Icons.account_balance_wallet_rounded,
  ),
  ('Proventos', Icons.payments_outlined, Icons.payments_rounded),
  ('Lançamentos', Icons.receipt_long_outlined, Icons.receipt_long_rounded),
  ('Config', Icons.tune_outlined, Icons.tune_rounded),
];

class _SideItem {
  final int? tab;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  const _SideItem(this.tab, this.label, this.icon, this.selectedIcon);
}

const _sideNav = <_SideItem>[
  _SideItem(
    0,
    'Resumo',
    Icons.space_dashboard_outlined,
    Icons.space_dashboard_rounded,
  ),
  _SideItem(
    1,
    'Carteira',
    Icons.account_balance_wallet_outlined,
    Icons.account_balance_wallet_rounded,
  ),
  _SideItem(2, 'Proventos', Icons.payments_outlined, Icons.payments_rounded),
  _SideItem(
    null,
    'Eventos',
    Icons.calendar_month_outlined,
    Icons.calendar_month_rounded,
  ),
  _SideItem(
    3,
    'Lançamentos',
    Icons.receipt_long_outlined,
    Icons.receipt_long_rounded,
  ),
  _SideItem(4, 'Config', Icons.tune_outlined, Icons.tune_rounded),
];

class CntAppShell extends StatefulWidget {
  final Uri? initialUri;
  const CntAppShell({super.key, this.initialUri});
  @override
  State<CntAppShell> createState() => _CntAppShellState();
}

class _CntAppShellState extends State<CntAppShell> with WidgetsBindingObserver {
  int tab = 0;
  bool eventos = false;
  bool _deepLinkHandled = false;

  Uri get _uri => widget.initialUri ?? Uri.base;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    NoticeRouter.events.addListener(_openFromNotice);
    final parsed = int.tryParse(_uri.queryParameters['tab'] ?? '');
    if (parsed != null && parsed >= 0 && parsed < cntNav.length) tab = parsed;
  }

  @override
  void dispose() {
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

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_deepLinkHandled) return;
    if (_uri.queryParameters['view'] != 'eventos') {
      _deepLinkHandled = true;
      return;
    }
    _deepLinkHandled = true;
    if (cntWide(context)) {
      setState(() => eventos = true);
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const EventosScaffold()),
        );
      });
    }
  }

  void _openEventos([int segment = 0]) {
    if (cntWide(context)) {
      setState(() => eventos = true);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EventosScaffold(initialSegment: segment),
      ),
    );
  }

  void _select(_SideItem item) {
    setState(() {
      if (item.tab == null) {
        eventos = true;
      } else {
        eventos = false;
        tab = item.tab!;
      }
    });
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
    const pages = [
      ResumoPage(),
      CarteiraPage(),
      ProventosPage(),
      LancamentosPage(),
      ConfigPage(),
    ];
    final wide = cntWide(context);
    final showEventos = wide && eventos;
    final stack = Stack(
      fit: StackFit.expand,
      children: [
        Offstage(
          offstage: showEventos,
          child: IndexedStack(index: tab, children: pages),
        ),
        Offstage(offstage: !showEventos, child: const EventosPage()),
      ],
    );
    if (wide) {
      return CntShellScope(
        openEventos: _openEventos,
        child: Scaffold(
          body: Row(
            children: [
              _Sidebar(tab: tab, eventos: eventos, onSelect: _select),
              Expanded(child: stack),
            ],
          ),
        ),
      );
    }
    return CntShellScope(
      openEventos: _openEventos,
      child: Scaffold(
        body: SafeArea(bottom: false, child: stack),
        bottomNavigationBar: Container(
          key: const Key('cnt-bottom-nav'),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: context.cnt.borderSubtle)),
          ),
          child: NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: (i) => setState(() {
              tab = i;
              eventos = false;
            }),
            destinations: [
              for (final n in cntNav)
                NavigationDestination(
                  icon: Icon(n.$2),
                  selectedIcon: Icon(n.$3),
                  label: n.$1,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  final int tab;
  final bool eventos;
  final ValueChanged<_SideItem> onSelect;
  const _Sidebar({
    required this.tab,
    required this.eventos,
    required this.onSelect,
  });

  bool _selected(_SideItem item) =>
      item.tab == null ? eventos : !eventos && item.tab == tab;

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final dark = st.themeMode != ThemeMode.light;
    final target = st.s.portfolio.targetPatrimony;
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
                          fontFamily: 'PlusJakartaSans',
                        ),
                      ),
                      Text(
                        portfolioSubtitle(st.s.source),
                        style: const TextStyle(
                          color: CntTheme.navyMuted,
                          fontSize: 11,
                          fontFamily: 'PlusJakartaSans',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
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
                  style: const TextStyle(
                    color: kEmerald,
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
                    color: kEmerald,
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
          ),
          const SizedBox(height: 20),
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
          for (final item in _sideNav)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  key: Key(
                    item.tab == null
                        ? 'cnt-nav-eventos'
                        : 'cnt-nav-${item.label}',
                  ),
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onSelect(item),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: _selected(item)
                          ? kEmerald.withValues(alpha: .14)
                          : null,
                      border: Border.all(
                        color: _selected(item)
                            ? kEmerald.withValues(alpha: .40)
                            : Colors.transparent,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _selected(item) ? item.selectedIcon : item.icon,
                          size: 20,
                          color: _selected(item)
                              ? kEmerald
                              : CntTheme.navyMuted,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            item.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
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
                            key: item.tab == null
                                ? const Key('cnt-nav-eventos-active')
                                : null,
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: kEmerald,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: CntTheme.sidebarToggle,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: CntTheme.sidebarToggleBorder),
            ),
            child: Row(
              children: [
                for (final o in const [
                  (false, 'Claro', Icons.light_mode_rounded),
                  (true, 'Escuro', Icons.dark_mode_rounded),
                ])
                  Expanded(
                    child: GestureDetector(
                      onTap: () =>
                          st.setTheme(o.$1 ? ThemeMode.dark : ThemeMode.light),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: dark == o.$1 ? CntTheme.sidebarToggleOn : null,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              o.$3,
                              size: 15,
                              color: dark == o.$1 ? kGold : CntTheme.navyMuted,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              o.$2,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: dark == o.$1
                                    ? Colors.white
                                    : CntTheme.navyMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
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
    );
  }
}
