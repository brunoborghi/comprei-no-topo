import 'package:material_ui/material_ui.dart';

import '../pages/eventos.dart';

class CntShellScope extends InheritedWidget {
  final VoidCallback openEventos;
  final VoidCallback? openIntelligence;

  const CntShellScope({
    super.key,
    required this.openEventos,
    this.openIntelligence,
    required super.child,
  });

  static CntShellScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CntShellScope>();

  @override
  bool updateShouldNotify(CntShellScope oldWidget) =>
      openEventos != oldWidget.openEventos ||
      openIntelligence != oldWidget.openIntelligence;
}

void openEventosScreen(BuildContext context) {
  final scope = CntShellScope.maybeOf(context);
  if (scope != null) {
    scope.openEventos();
    return;
  }
  Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => const EventosScaffold()));
}

enum CntDestination {
  home('Início', Icons.space_dashboard_outlined, Icons.space_dashboard_rounded),
  portfolio(
    'Carteira',
    Icons.account_balance_wallet_outlined,
    Icons.account_balance_wallet_rounded,
  ),
  analysis('Análises', Icons.insights_outlined, Icons.insights_rounded),
  income('Proventos', Icons.payments_outlined, Icons.payments_rounded),
  events(
    'Eventos',
    Icons.calendar_month_outlined,
    Icons.calendar_month_rounded,
  ),
  transactions(
    'Lançamentos',
    Icons.receipt_long_outlined,
    Icons.receipt_long_rounded,
  ),
  settings('Configurações', Icons.tune_outlined, Icons.tune_rounded);

  const CntDestination(this.label, this.icon, this.selectedIcon);
  final String label;
  final IconData icon, selectedIcon;

  static const primary = [home, portfolio, analysis, income];
  static const more = [transactions, events, settings];

  static CntDestination fromUri(Uri uri) =>
      switch (int.tryParse(uri.queryParameters['tab'] ?? '')) {
        1 => portfolio,
        2 => income,
        3 => transactions,
        4 => settings,
        _ => home,
      };
}
