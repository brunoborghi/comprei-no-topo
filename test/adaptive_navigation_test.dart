import 'package:comprei_no_topo/design_system/cnt_icons.dart';

import 'dart:convert';
import 'dart:io';

import 'package:comprei_no_topo/design_system/cnt_app_shell.dart';
import 'package:comprei_no_topo/design_system/cnt_navigation.dart';
import 'package:comprei_no_topo/design_system/layout.dart';
import 'package:comprei_no_topo/models.dart';
import 'package:comprei_no_topo/notice_router.dart';
import 'package:comprei_no_topo/pages/carteira.dart';
import 'package:comprei_no_topo/pages/config_live.dart';
import 'package:comprei_no_topo/pages/eventos.dart';
import 'package:comprei_no_topo/state.dart';
import 'package:comprei_no_topo/theme.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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

  Future<AppState> shell(
    WidgetTester tester,
    double width, {
    String query = 'tab=1',
    double scale = 1,
    bool dark = false,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = Size(width, 800);
    addTearDown(tester.view.reset);
    addTearDown(() => NoticeRouter.events.value = null);
    final state = AppState.preview(
      Snapshot.fromJson(
        jsonDecode(File('assets/initial_snapshot.json').readAsStringSync()),
      ),
    );
    await state.setMasked(false);
    await tester.pumpWidget(
      AppScope(
        state: state,
        child: MaterialApp(
          theme: buildTheme(dark ? CntTheme.dark : CntTheme.light),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(scale),
              padding: const EdgeInsets.only(top: 24, bottom: 16),
            ),
            child: child!,
          ),
          home: CntAppShell(initialUri: Uri.parse('/?$query')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return state;
  }

  test('N03 legacy tabs are independent of visual order', () {
    for (final entry in {
      '0': CntDestination.home,
      '1': CntDestination.portfolio,
      '2': CntDestination.income,
      '3': CntDestination.transactions,
      '4': CntDestination.settings,
      '-1': CntDestination.home,
      '5': CntDestination.home,
      'abc': CntDestination.home,
    }.entries) {
      expect(
        CntDestination.fromUri(Uri.parse('/?tab=${entry.key}')),
        entry.value,
      );
    }
  });

  testWidgets(
    'N01 N02 N12 resize keeps portfolio search, scroll and selection',
    (tester) async {
      await shell(tester, 599);
      final page = find.byType(CarteiraPage);
      final input = find.descendant(of: page, matching: find.byType(TextField));
      await tester.enterText(input, 'A');
      await tester.pump();
      final scroll = find
          .descendant(of: page, matching: find.byType(Scrollable))
          .first;
      final position = tester.state<ScrollableState>(scroll).position;
      position.jumpTo(40);
      for (final width in [599, 600, 601, 1023, 1024, 1025, 1023, 600, 599]) {
        tester.view.physicalSize = Size(width.toDouble(), 800);
        await tester.pumpAndSettle();
        expect(tester.state<ScrollableState>(scroll).position.pixels, 40);
        expect(find.text('A'), findsWidgets);
        expect(cntGutter(tester.element(page)), width >= 900 ? 28 : 16);
        if (width < 600) {
          expect(
            tester
                .widget<NavigationBar>(find.byType(NavigationBar))
                .selectedIndex,
            1,
          );
        } else if (width < 1024) {
          expect(
            tester
                .widget<NavigationRail>(find.byType(NavigationRail))
                .selectedIndex,
            1,
          );
        } else {
          expect(find.byKey(const Key('cnt-nav-Carteira')), findsOneWidget);
        }
      }
    },
  );

  for (final width in [420, 800, 1100]) {
    testWidgets('N04 N05 N06 Eventos at $width returns to tab', (tester) async {
      await shell(tester, width.toDouble(), query: 'tab=1&view=eventos');
      final field = find.byKey(const Key('eventos-search'));
      await tester.enterText(field, 'AB');
      tester.view.physicalSize = Size(width == 420 ? 1100 : 420, 800);
      await tester.pumpAndSettle();
      expect(find.text('AB'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(CarteiraPage), findsOneWidget);
      tester.view.physicalSize = Size(width.toDouble(), 800);
      await tester.pumpAndSettle();
      NoticeRouter.request('documentos');
      await tester.pumpAndSettle();
      expect(
        tester.widget<EventosPage>(find.byType(EventosPage)).initialSegment,
        1,
      );
      final segment = find
          .ancestor(
            of: find.text('Documentos'),
            matching: find.byType(Material),
          )
          .first;
      expect(tester.widget<Material>(segment).color, CntTheme.light.primary);
      expect(NoticeRouter.segment, isNull);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(CarteiraPage), findsOneWidget);
    });
    for (final dark in [false, true]) {
      testWidgets('N11 navigation $width dark=$dark', (tester) async {
        await shell(tester, width.toDouble(), dark: dark, query: 'tab=4');
        await expectLater(
          find.byType(CntAppShell),
          matchesGoldenFile('goldens/navigation_${width}_$dark.png'),
        );
      });
    }
  }

  testWidgets('N07 N08 N09 N10 Mais, Escape and focus at 200%', (tester) async {
    await shell(tester, 420, scale: 2);
    final destinations = find.byType(NavigationDestination);
    final previous = find
        .descendant(of: destinations.at(3), matching: find.byType(CntGlyph))
        .first;
    Focus.of(tester.element(previous)).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    final before = FocusManager.instance.primaryFocus;
    expect(
      before?.context
          ?.findAncestorWidgetOfExactType<NavigationDestination>()
          ?.label,
      'Mais',
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('Configurações'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(FocusManager.instance.primaryFocus, before);
    await tester.tap(
      find.byType(NavigationDestination).last,
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lançamentos'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      4,
    );
  });

  testWidgets('N08 sidebar collapses and restores', (tester) async {
    await shell(tester, 1024);
    await tester.tap(find.byTooltip('Recolher menu'));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
    await tester.tap(find.byTooltip('Expandir menu'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('cnt-sidebar')), findsOneWidget);
  });

  testWidgets('N13 resume checks enabled notifications', (tester) async {
    final state = await shell(tester, 800);
    state.noticePrefs = state.noticePrefs.copyWith(master: true);
    final enabled = NoticeHooks.enabled;
    addTearDown(() => NoticeHooks.enabled = enabled);
    var calls = 0;
    NoticeHooks.enabled = () async {
      calls++;
      return true;
    };
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(calls, 1);
  });
}
