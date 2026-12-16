import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:comprei_no_topo/design_system/brand_mark.dart';
import 'package:comprei_no_topo/design_system/cnt_navigation.dart';
import 'package:comprei_no_topo/main.dart';
import 'package:comprei_no_topo/models.dart';
import 'package:comprei_no_topo/notice_router.dart';
import 'package:comprei_no_topo/pages/eventos.dart';
import 'package:comprei_no_topo/pages/intelligence.dart';
import 'package:comprei_no_topo/pages/resumo.dart';
import 'package:comprei_no_topo/state.dart';
import 'package:comprei_no_topo/theme.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const frame = Key('vcx-capture');
final mask = find.byKey(const Key('cnt-mask'));
final title = find.byKey(const Key('cnt-title'));

Future<AppState> mount(
  WidgetTester t,
  Size size, {
  ThemeMode mode = ThemeMode.light,
  double scale = 1,
  String query = '',
}) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = size;
  t.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  addTearDown(() => NoticeRouter.events.value = null);
  final st = AppState.preview(
    Snapshot.fromJson(
      jsonDecode(File('assets/initial_snapshot.json').readAsStringSync()),
    ),
    mode: mode,
  );
  st.quoteMsg = 'SENTINELA cotação';
  await t.pumpWidget(
    RepaintBoundary(
      key: frame,
      child: AppScope(
        state: st,
        child: CompreiApp(initialUri: Uri.parse('/?$query')),
      ),
    ),
  );
  await t.pumpAndSettle();
  return st;
}

Future<void> tap(WidgetTester t, Finder finder) async {
  await t.ensureVisible(finder);
  await t.tap(finder);
  await t.pumpAndSettle();
}

void check(WidgetTester t, String label, bool masked) {
  expect(t.widget<Text>(title).data, label);
  expect(find.byType(BrandMark), findsOneWidget);
  expect(mask, findsOneWidget);
  final size = t.getSize(mask);
  expect(size.shortestSide, greaterThanOrEqualTo(48));
  expect(
    find.byTooltip(masked ? 'Mostrar carteira' : 'Ocultar dados financeiros'),
    findsOneWidget,
  );
  if (masked) {
    for (final type in [
      IndexedStack,
      ResumoPage,
      EventosPage,
      IntelligencePage,
      LinearProgressIndicator,
    ]) {
      expect(find.byType(type, skipOffstage: false), findsNothing);
    }
    expect(find.textContaining('SENTINELA', skipOffstage: false), findsNothing);
    expect(find.bySemanticsLabel(RegExp(r'SENTINELA|R\$')), findsNothing);
  }
  expect(t.takeException(), isNull);
}

Future<void> capture(WidgetTester t, String name) async {
  const folder = String.fromEnvironment('VCX_CAPTURE');
  if (folder.isEmpty) return;
  final boundary = t.renderObject<RenderRepaintBoundary>(find.byKey(frame));
  await t.runAsync(() async {
    final image = await boundary.toImage();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('$folder/$name.png');
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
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
  test('AA do cabeçalho', () {
    for (final theme in [CntTheme.light, CntTheme.dark]) {
      final a = theme.textPrimary.computeLuminance() + .05;
      final b = theme.surfaceCard.computeLuminance() + .05;
      expect(a > b ? a / b : b / a, greaterThanOrEqualTo(4.5));
    }
  });
  testWidgets('link, aviso repetido, máscara, Escape e voltar', (t) async {
    await mount(t, const Size(390, 844), query: 'tab=2&view=eventos');
    check(t, 'Eventos', true);
    for (var i = 0; i < 2; i++) {
      NoticeRouter.request('documentos');
      await t.pumpAndSettle();
      expect(NoticeRouter.segment, isNull);
    }
    await tap(t, mask);
    check(t, 'Eventos', false);
    expect(t.widget<EventosPage>(find.byType(EventosPage)).initialSegment, 1);
    await tap(t, mask);
    check(t, 'Eventos', true);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    check(t, 'Proventos', true);
    NoticeRouter.request('agenda');
    await t.pumpAndSettle();
    check(t, 'Eventos', true);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    check(t, 'Proventos', true);
    await tap(t, mask);
    check(t, 'Proventos', false);
  });
  testWidgets('sidebar recolhida e Inteligência sobrevivem à máscara', (
    t,
  ) async {
    await mount(t, const Size(1440, 960));
    await tap(t, find.byTooltip('Recolher menu'));
    expect(find.byType(NavigationRail), findsOneWidget);
    await tap(t, find.byTooltip('Análises').first);
    await tap(t, find.text('Analisar histórico'));
    check(t, 'Inteligência', true);
    await tap(t, mask);
    check(t, 'Inteligência', false);
    await tap(t, mask);
    await tap(t, find.byType(BackButton));
    check(t, 'Análises', true);
    expect(find.byType(NavigationRail), findsOneWidget);
  });
  for (final size in [
    const Size(390, 844),
    const Size(800, 1100),
    const Size(1440, 960),
  ]) {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      for (final scale in [1.0, 2.0]) {
        final width = size.width.toInt();
        final prefix = '$width-${mode.name}-${(scale * 100).round()}';
        testWidgets('sete destinos $prefix', (t) async {
          await mount(t, size, mode: mode, scale: scale);
          for (final dest in CntDestination.values) {
            if (width == 390) {
              final primary = CntDestination.primary;
              if (primary.contains(dest)) {
                await tap(
                  t,
                  find.byType(NavigationDestination).at(primary.indexOf(dest)),
                );
              } else {
                await tap(t, find.byType(NavigationDestination).last);
                await tap(
                  t,
                  find.descendant(
                    of: find.byType(BottomSheet),
                    matching: find.text(dest.label),
                  ),
                );
              }
            } else if (width == 800) {
              await tap(t, find.byTooltip(dest.label).first);
            } else {
              await tap(
                t,
                find.byKey(
                  Key(
                    dest == CntDestination.events
                        ? 'cnt-nav-eventos'
                        : 'cnt-nav-${dest.label}',
                  ),
                ),
              );
            }
            check(t, dest.label, true);
            await capture(t, '$prefix-on-${dest.name}');
            await tap(t, mask);
            check(t, dest.label, false);
            await capture(t, '$prefix-off-${dest.name}');
            await tap(t, mask);
            check(t, dest.label, true);
            if (dest == CntDestination.events) {
              await tap(t, find.byType(BackButton));
            }
          }
        });
      }
    }
  }
}
