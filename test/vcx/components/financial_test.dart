import 'package:comprei_no_topo/design_system/design_system.dart';
import 'package:comprei_no_topo/main_gallery.dart';
import 'package:comprei_no_topo/theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'comparison_test.dart' show loadFonts, capture;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);
  testWidgets('Proteção antecede leitura, formatação e geometria', (t) async {
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildTheme(CntTheme.light),
        home: Scaffold(
          body: CntFinancialScope(
            masked: true,
            builder: (_) => throw StateError('leitura proibida'),
          ),
        ),
      ),
    );
    expect(t.takeException(), isNull);
    expect(find.bySemanticsLabel('Dados protegidos'), findsOneWidget);
  });
  testWidgets('Entrada DEV substitui a amostra anterior e inicia protegida', (
    t,
  ) async {
    await t.pumpWidget(const GalleryApp());
    await t.pumpAndSettle();
    final add = find.text("Adicionar exemplo");
    await t.ensureVisible(add);
    await t.tap(add);
    await t.pumpAndSettle();
    final entry = find.text('Componentes financeiros');
    await t.ensureVisible(entry);
    await t.tap(entry);
    await t.pumpAndSettle();
    expect(find.text('Dados protegidos'), findsOneWidget);
    expect(find.byType(FoundationSample, skipOffstage: false), findsNothing);
    expect(find.byType(CntMetricPill, skipOffstage: false), findsNothing);
  });
  for (final theme in [CntTheme.dark, CntTheme.light]) {
    test('Contraste AA ${theme.brightness.name}', () {
      for (final surface in [theme.surfaceCard, theme.surfaceElevated]) {
        for (final color in [
          theme.textPrimary,
          theme.textSecondary,
          theme.primary,
          theme.positive,
          theme.negative,
        ]) {
          final a = surface.computeLuminance() + .05,
              b = color.computeLuminance() + .05;
          expect(
            a > b ? a / b : b / a,
            greaterThanOrEqualTo(4.5),
            reason: '$color sobre $surface',
          );
        }
        expect(
          CntChartContainer.grid(theme, zero: true).color,
          theme.textSecondary,
        );
      }
    });
    for (final width in [390, 800, 1440]) {
      for (final scale in [1.0, 2.0]) {
        final name = '$width-${theme.brightness.name}-${scale.toInt()}x';
        testWidgets(name, (t) async {
          t.view.devicePixelRatio = 1;
          t.view.physicalSize = Size(width.toDouble(), 1200);
          addTearDown(t.view.reset);
          await t.pumpWidget(
            RepaintBoundary(
              key: const Key('capture'),
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: buildTheme(theme),
                home: Builder(
                  builder: (context) => MediaQuery(
                    data: MediaQuery.of(context)
                        .copyWith(textScaler: TextScaler.linear(scale)),
                    child: const Scaffold(
                      body: SingleChildScrollView(
                        padding: EdgeInsets.all(16),
                        child: FinancialSample(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await t.pumpAndSettle();
          void protected() {
            for (final type in [
              CntKpiCard,
              CntAssetRow,
              CntMetricPill,
              CntChartContainer,
              Sparkline,
              ProgressBar,
              Tooltip,
              Table,
            ]) {
              expect(find.byType(type, skipOffstage: false), findsNothing);
            }
            expect(
              find.textContaining('123.456', skipOffstage: false),
              findsNothing,
            );
            expect(
              find.bySemanticsLabel(RegExp('123.456|PETR4')),
              findsNothing,
            );
          }

          protected();
          await capture(t, '$name-on');
          expect(
            t.getSize(find.byType(OutlinedButton)).shortestSide,
            greaterThanOrEqualTo(48),
          );
          await t.sendKeyEvent(LogicalKeyboardKey.tab);
          await t.sendKeyEvent(LogicalKeyboardKey.enter);
          await t.pumpAndSettle();
          expect(find.byType(CntAssetRow), findsNWidgets(2));
          expect(find.bySemanticsLabel(RegExp('123.456')), findsWidgets);
          for (final s in CntFinancialStatus.values) {
            expect(find.text(s.label), findsOneWidget);
          }
          expect(find.text('Extrato ausente'), findsOneWidget);
          expect(find.text('Total conciliado com o extrato.'), findsNothing);
          final colors = <Color>{};
          for (var i = 1; i <= 5; i++) {
            final cell = find.text('$i');
            final ink = t.widget<Text>(cell).style!.color!;
            final bg = t
                .widget<Container>(
                  find
                      .ancestor(of: cell, matching: find.byType(Container))
                      .first,
                )
                .color!;
            colors.add(bg);
            final a = ink.computeLuminance() + .05,
                b = bg.computeLuminance() + .05;
            expect(a > b ? a / b : b / a, greaterThanOrEqualTo(4.5));
          }
          expect(colors, hasLength(5));
          expect(
            t.getSize(find.byType(ListTile).first).height,
            greaterThanOrEqualTo(48),
          );
          await capture(t, '$name-off');
          final tile = find.text('Metodologia').first;
          await t.ensureVisible(tile);
          await t.pumpAndSettle();
          await t.tap(tile);
          await t.pumpAndSettle();
          expect(find.text('Total conciliado com o extrato.'), findsOneWidget);
          await capture(t, "$name-method");
          final hide = find.text('Ocultar dados');
          await t.ensureVisible(hide);
          await t.pumpAndSettle();
          await t.tap(hide);
          await t.pumpAndSettle();
          protected();
          expect(t.takeException(), isNull);
        });
      }
    }
  }
}
