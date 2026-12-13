import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

class ExternalLinks extends InheritedWidget {
  final Future<void> Function(Uri uri) open;

  const ExternalLinks({super.key, required this.open, required super.child});

  static ExternalLinks? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ExternalLinks>();

  @override
  bool updateShouldNotify(ExternalLinks oldWidget) => open != oldWidget.open;
}

Future<void> openExternal(BuildContext context, Uri uri) async {
  final scope = ExternalLinks.maybeOf(context);
  if (scope != null) {
    await scope.open(uri);
    return;
  }
  if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
    await launchUrl(uri);
  }
}
