import 'dart:io';
import 'dart:ui' as ui;

import 'package:comprei_no_topo/bench.dart';
import 'package:comprei_no_topo/design_system/brand_mark.dart';
import 'package:comprei_no_topo/format.dart';
import 'package:comprei_no_topo/pages/dashboard/layout.dart';
import 'package:comprei_no_topo/main.dart';
import 'package:comprei_no_topo/models.dart';
import 'package:comprei_no_topo/pages/resumo.dart';
import 'package:comprei_no_topo/state.dart';
import 'package:comprei_no_topo/theme.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const folder = String.fromEnvironment('VCX_CAPTURE');
const frame = Key('dashboard-frame');

Snapshot fixture(String scenario) => Snapshot.fromJson({
  'source': {'kind': 'demo'},
  'positions': [
    if (scenario != 'empty')
      {
        'ticker': 'TEST3',
        'assetClass': 'acoes_br',
        'currency': scenario == 'nd' ? 'USD' : 'BRL',
        'quantity': 120,
        'currentPrice': 51,
      },
    if (scenario == 'partial' || scenario == 'zero')
      {
        'ticker': 'DEMO11',
        'assetClass': 'fiis',
        'currency': scenario == 'partial' ? 'USD' : 'BRL',
        'quantity': 10,
        'currentPrice': 100,
      },
  ],
  'monthlyDividendsHistory': [
    if (scenario == 'zero' || scenario == 'partial')
      {'year': 2025, 'month': 1, 'total': scenario == 'zero' ? 0 : 42},
  ],
});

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
  for (final width in [390, 800, 1440]) {
    for (final dark in [false, true]) {
      for (final scale in [1, 2]) {
        if (folder.isEmpty && (width != 390 || dark || scale != 2)) continue;
        testWidgets('Dashboard $width dark=$dark scale=$scale', (t) async {
          t.view.devicePixelRatio = 1;
          t.view.physicalSize = Size(
            width.toDouble(),
            width == 390 ? 844 : 1024,
          );
          t.platformDispatcher.textScaleFactorTestValue = scale.toDouble();
          addTearDown(t.view.reset);
          addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
          for (final scenario in ['empty', 'nd', 'partial', 'zero']) {
            SharedPreferences.setMockInitialValues({});
            final state = AppState.preview(
              fixture(scenario),
              mode: dark ? ThemeMode.dark : ThemeMode.light,
            );
            if (scenario == 'zero') {
              state.bench = Bench(
                ['2025-01', '2025-02', '2025-03'],
                {
                  'Carteira': [0, 2, 1],
                  'CDI': [0, .5, 1],
                },
                {},
                1,
              );
            }
            state.quoteMsg = 'Cotações locais';
            await t.pumpWidget(
              RepaintBoundary(
                key: frame,
                child: AppScope(
                  state: state,
                  child: CompreiApp(initialUri: Uri.parse('/')),
                ),
              ),
            );
            await t.pumpAndSettle();
            for (final masked in [true, false]) {
              if (!masked) {
                await t.tap(find.byKey(const Key('cnt-mask')));
                await t.pumpAndSettle();
              }
              expect(find.byType(BrandMark), findsOneWidget);
              expect(
                t.getSize(find.byKey(const Key('cnt-mask'))).shortestSide,
                greaterThanOrEqualTo(48),
              );
              expect(
                find.byType(ResumoPage, skipOffstage: false),
                masked ? findsNothing : findsOneWidget,
              );
              if (masked) {
                expect(
                  find.bySemanticsLabel(RegExp(r'TEST3|DEMO11|R\$')),
                  findsNothing,
                );
              } else if (scenario == 'zero') {
                expect(
                  find.descendant(
                    of: find.byKey(const ValueKey(Tile.income)),
                    matching: find.text(brl(0)),
                  ),
                  findsOneWidget,
                );
              }
              expect(t.takeException(), isNull);
              if (folder.isEmpty) continue;
              final name =
                  '$width-${dark ? "dark" : "light"}-${scale}00-$scenario-${masked ? "on" : "off"}';
              await capture(t, name);
              if (!masked && scenario == 'zero') {
                for (final tile in [
                  Tile.income,
                  Tile.allocation,
                  Tile.benchmarks,
                ]) {
                  final finder = find.byKey(ValueKey(tile));
                  await Scrollable.ensureVisible(t.element(finder));
                  await t.pumpAndSettle();
                  await capture(t, '$name-${tile.name}');
                }
              }
            }
            await t.pumpWidget(const SizedBox.shrink());
          }
        });
      }
    }
  }
}

Future<void> capture(WidgetTester t, String name) async {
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
