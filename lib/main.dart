import 'package:flutter/foundation.dart'
    show LicenseRegistry, LicenseEntryWithLineBreaks;
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import 'design_system/brand_mark.dart';
import 'design_system/cnt_app_shell.dart';
import 'notice_bind.dart';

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

class CompreiApp extends StatefulWidget {
  const CompreiApp({super.key, this.initialUri});
  final Uri? initialUri;
  @override
  State<CompreiApp> createState() => _CompreiAppState();
}

class _CompreiAppState extends State<CompreiApp> {
  late final navigation = CntNavigationState(widget.initialUri ?? Uri.base);
  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final prefs = st.preferences.local;
    ThemeData themed(CntTheme colors) {
      final base = buildTheme(colors);
      return prefs.density == Density.compact
          ? base.copyWith(visualDensity: VisualDensity.compact)
          : base;
    }

    return MaterialApp(
      // Drop the navigator, overlays and transient messages on privacy changes.
      key: ValueKey((st.loading, st.privacy.masked)),
      themeAnimationDuration: prefs.reduceMotion
          ? Duration.zero
          : CntTheme.transition(context),
      title: 'Comprei no Topo',
      debugShowCheckedModeBanner: false,
      theme: themed(CntTheme.light),
      darkTheme: themed(CntTheme.dark),
      themeMode: st.themeMode,
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(
            disableAnimations: media.disableAnimations || prefs.reduceMotion,
            textScaler: prefs.textScale == 1
                ? media.textScaler
                : media.textScaler.clamp(minScaleFactor: prefs.textScale),
          ),
          child: child!,
        );
      },
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR'), Locale('en', 'US')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: st.loading ? const _Splash() : CntAppShell(navigation: navigation),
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
