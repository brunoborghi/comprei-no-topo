import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';

import 'design_system/brand_mark.dart';
import 'design_system/cnt_app_shell.dart';
import 'notice_bind.dart';
import 'state.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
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
      ],
      home: st.loading ? const _Splash() : const CntAppShell(),
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();
  @override
  Widget build(BuildContext context) => const Scaffold(
    backgroundColor: CntTheme.navy,
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          BrandMark(height: 96),
          SizedBox(height: 16),
          Text(
            'Comprei no Topo',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              fontFamily: 'PlusJakartaSans',
              letterSpacing: -.3,
            ),
          ),
          SizedBox(height: 16),
          SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(strokeWidth: 2.5, color: kEmerald),
          ),
        ],
      ),
    ),
  );
}
