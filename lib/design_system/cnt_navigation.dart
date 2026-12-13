import 'package:material_ui/material_ui.dart';

import '../pages/eventos.dart';

class CntShellScope extends InheritedWidget {
  final VoidCallback openEventos;

  const CntShellScope({
    super.key,
    required this.openEventos,
    required super.child,
  });

  static CntShellScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CntShellScope>();

  @override
  bool updateShouldNotify(CntShellScope oldWidget) =>
      openEventos != oldWidget.openEventos;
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
