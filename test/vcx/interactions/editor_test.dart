import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:comprei_no_topo/models.dart';
import 'package:comprei_no_topo/pages/dashboard/editor.dart';
import 'package:comprei_no_topo/pages/dashboard/layout.dart';
import 'package:comprei_no_topo/state.dart';
import 'package:comprei_no_topo/theme.dart';

Future<void> capture(WidgetTester t, String name) async {
  final folder = Platform.environment['VCX_CAPTURE'];
  if (folder == null) return;
  final boundary = t.renderObject<RenderRepaintBoundary>(
    find.byKey(const Key('frame')),
  );
  await t.runAsync(() async {
    final image = await boundary.toImage();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$folder/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

void fonts() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final plex = FontLoader(CntTheme.fontFamily);
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      plex.addFont(
        rootBundle.load('assets/fonts/plex/IBMPlexSans-$weight.ttf'),
      );
    }
    await plex.load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
}

void main() {
  fonts();
  testWidgets('Editor adaptativo', (t) async {
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final st = AppState.preview(
      Snapshot.fromJson(
        jsonDecode(File('assets/initial_snapshot.json').readAsStringSync()),
      ),
    );
    await st.setMasked(false);
    for (final w in [390, 800, 1440]) {
      for (final theme in [CntTheme.light, CntTheme.dark]) {
        for (final scale in [1.0, 2.0]) {
          t.view.physicalSize = Size(w.toDouble(), 960);
          t.platformDispatcher.textScaleFactorTestValue = scale;
          await t.pumpWidget(
            RepaintBoundary(
              key: const Key('frame'),
              child: AppScope(
                state: st,
                child: MaterialApp(
                  theme: buildTheme(theme),
                  home: const DashboardEditor(Layouts('Analítico')),
                ),
              ),
            ),
          );
          await t.pumpAndSettle();
          expect(t.takeException(), isNull);
          await capture(t, 'editor-$w-${theme.brightness.name}-$scale');
        }
      }
    }
  });
}
