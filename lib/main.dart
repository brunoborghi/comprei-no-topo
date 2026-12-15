import 'package:flutter/foundation.dart'
    show LicenseRegistry, LicenseEntryWithLineBreaks;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalCupertinoLocalizations, GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';

import 'design_system/brand_mark.dart';
import 'design_system/cnt_app_shell.dart';
import 'notice_bind.dart';
import 'privacy_export.dart';
import 'state.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    for (final (name, file) in const [
      ('IBM Plex Sans', 'assets/fonts/plex/LICENSE.txt'),
      ('Lucide', 'assets/icons/lucide/LICENSE.txt'),
    ]) {
      yield LicenseEntryWithLineBreaks([
        name,
      ], await rootBundle.loadString(file));
    }
  });
  installNoticeHooks();
  final st = AppState();
  st.load();
  AppLifecycleListener(onResume: st.checkDailyCapture);
  runApp(AppScope(state: st, child: const CompreiApp()));
}

class CompreiApp extends StatelessWidget {
  const CompreiApp({super.key});
  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    return MaterialApp(
      // Drop the navigator, overlays and transient messages on privacy changes.
      key: ValueKey((st.loading, st.privacy.masked)),
      themeAnimationDuration: CntTheme.transition(context),
      title: 'Comprei no Topo',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(CntTheme.light),
      darkTheme: buildTheme(CntTheme.dark),
      themeMode: st.themeMode,
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR'), Locale('en', 'US')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: st.loading
          ? const _Splash()
          : st.privacy.present<Widget>(
              neutral: const ProtectedHome(),
              financial: () => const CntAppShell(),
            ),
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: CntTheme.navy,
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const BrandMark(height: 96),
          const SizedBox(height: 24),
          const Text(
            'Comprei no Topo',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              fontFamily: CntTheme.fontFamily,
              letterSpacing: -.3,
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: CntTheme.dark.primary,
            ),
          ),
        ],
      ),
    ),
  );
}
