import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:comprei_no_topo/design_system/design_system.dart';
import 'package:comprei_no_topo/theme.dart';

Future<void> loadFonts() async {
  final loader = FontLoader(CntTheme.fontFamily);
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    loader.addFont(rootBundle.load('assets/fonts/plex/IBMPlexSans-$w.ttf'));
  }
  await loader.load();
  await (FontLoader(
    'MaterialIcons',
  )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
}

Future<void> capture(WidgetTester t, String name) async {
  final dir = Platform.environment['VCX_CAPTURE'];
  if (dir == null) return;
  final boundary = t.renderObject<RenderRepaintBoundary>(
    find.byKey(const Key('capture')),
  );
  await t.runAsync(() async {
    final image = await boundary.toImage();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await File('$dir/$name.png').writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);
  for (final theme in [CntTheme.light, CntTheme.dark]) {
    testWidgets('KPI 390 ${theme.brightness.name}', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(390, 350);
      addTearDown(t.view.reset);
      await t.pumpWidget(
        RepaintBoundary(
          key: const Key('capture'),
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: buildTheme(theme),
            home: Scaffold(
              body: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  CntKpiCard(
                    featured: true,
                    title: 'Patrimônio',
                    value: r'R$ 123.456.789.012,34',
                    icon: Icons.wallet,
                    color: theme.primary,
                    sub: 'BRL · Dez 2026 · Demo · 100%',
                    spark: const [1, 3, 2, 4],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      await capture(t, 'kpi-${theme.brightness.name}');
    });
  }
}
