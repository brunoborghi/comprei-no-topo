import 'package:comprei_no_topo/design_system/design_system.dart';
import 'package:comprei_no_topo/main_gallery.dart';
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

  void display(WidgetTester tester, Size size, Brightness brightness) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.platformDispatcher.platformBrightnessTestValue = brightness;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
  }

  testWidgets('Brand geometry for dark and light fields at small sizes', (
    tester,
  ) async {
    display(tester, const Size(310, 144), Brightness.light);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              for (final theme in [CntTheme.dark, CntTheme.light])
                Container(
                  height: 72,
                  color: theme.surfaceCanvas,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      for (final height in [16.0, 24.0, 32.0, 48.0])
                        BrandMark(
                          height: height,
                          variant: theme.isDark
                              ? BrandMarkVariant.canonical
                              : BrandMarkVariant.onLight,
                        ),
                      BrandMark(
                        height: 32,
                        variant: theme.isDark
                            ? BrandMarkVariant.monoLight
                            : BrandMarkVariant.monoDark,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/brand.png'),
    );
  });

  for (final brightness in Brightness.values) {
    testWidgets('Foundation gallery ${brightness.name}', (tester) async {
      display(tester, const Size(460, 860), brightness);
      await tester.pumpWidget(const GalleryApp());
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(Scaffold),
        matchesGoldenFile('goldens/foundation_${brightness.name}.png'),
      );
    });
  }

  testWidgets('Gallery at 200%, local actions and effective theme', (
    tester,
  ) async {
    display(tester, const Size(320, 760), Brightness.light);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(const GalleryApp());
    await tester.pumpAndSettle();
    expect(find.byTooltip('Tema · Sistema (claro)'), findsOneWidget);
    final dark = find.byTooltip('Tema · Escuro');
    expect(tester.getSize(dark).shortestSide, greaterThanOrEqualTo(48));
    await tester.tap(dark);
    await tester.pumpAndSettle();
    expect(tester.element(find.byType(Scaffold)).cnt.isDark, isTrue);
    final add = find.text('Adicionar exemplo');
    await tester.ensureVisible(add);
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(find.text('Exemplo adicionado.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
