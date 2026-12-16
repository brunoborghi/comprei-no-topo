import 'package:comprei_no_topo/design_system/design_system.dart';
import 'package:comprei_no_topo/main_gallery.dart';
import 'package:comprei_no_topo/theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'editor_test.dart' show capture, fonts;

Future<void> mount(
  WidgetTester t,
  int width,
  double scale,
  CntTheme theme,
) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = Size(width.toDouble(), 1500);
  t.platformDispatcher.textScaleFactorTestValue = scale;
  await t.pumpWidget(
    RepaintBoundary(
      key: const Key('frame'),
      child: MaterialApp(
        key: UniqueKey(),
        theme: buildTheme(theme),
        home: const Scaffold(
          body: SingleChildScrollView(
            padding: EdgeInsets.all(24),
            child: InteractionSample(),
          ),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
}

Future<void> tap(WidgetTester t, String text) async {
  final f = find.text(text);
  await t.ensureVisible(f);
  await t.tap(f);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('Foco após Escape e seleção após reflow', (t) async {
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await mount(t, 390, 2, CntTheme.light);
    await tap(t, 'Mostrar dados');
    await t.enterText(find.byType(TextField), 'fundos');
    await tap(t, 'Documentos');
    final trigger = Focus.of(t.element(find.text('Filtros (0)')));
    trigger.requestFocus();
    await t.pumpAndSettle();
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    expect(find.text('Aplicar'), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(trigger.hasFocus, isTrue);
    for (final width in [599, 600, 899, 900, 1023, 1024, 1440, 390]) {
      t.view.physicalSize = Size(width.toDouble(), 1000);
      await t.pumpAndSettle();
      expect(find.text('fundos'), findsOneWidget);
      expect(find.textContaining('Documentos · 1 mês'), findsOneWidget);
      expect(t.takeException(), isNull);
    }
  });
  testWidgets(
    'Teclado move e redimensiona, Escape descarta e Salvar confirma',
    (t) async {
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await mount(t, 390, 2, CntTheme.dark);
      await tap(t, 'Mostrar dados');
      await tap(t, 'Personalizar');
      for (final label in ['Descer · Patrimônio', 'Expandir · Patrimônio']) {
        final icon = find.descendant(
          of: find.byTooltip(label),
          matching: find.byType(Icon),
        );
        Focus.of(t.element(icon)).requestFocus();
        await t.pumpAndSettle();
        await t.sendKeyEvent(LogicalKeyboardKey.enter);
        await t.pumpAndSettle();
      }
      expect(find.text('Patrimônio · 2 de 8'), findsOneWidget);
      expect(find.byTooltip('Reduzir · Patrimônio'), findsOneWidget);
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();
      await tap(t, 'Personalizar');
      expect(find.text('Patrimônio · 1 de 8'), findsOneWidget);
      await tap(t, 'Salvar');
      expect(find.text('Layout · Meu layout 1'), findsOneWidget);
    },
  );
  fonts();
  test('AA de seleção e texto', () {
    for (final theme in [CntTheme.dark, CntTheme.light]) {
      for (final (a, b) in [
        (theme.primary, theme.onPrimary),
        (theme.surfaceCard, theme.textPrimary),
        (theme.surfaceCard, theme.primary),
      ]) {
        final ratio =
            (a.computeLuminance() + .05) / (b.computeLuminance() + .05);
        expect(ratio > 1 ? ratio : 1 / ratio, greaterThanOrEqualTo(4.5));
      }
    }
  });
  for (final w in [390, 599, 600, 800, 899, 900, 1023, 1024, 1440]) {
    testWidgets('Reflow e máscara $w', (t) async {
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      for (final theme in [CntTheme.dark, CntTheme.light]) {
        for (final scale in [1.0, 2.0]) {
          await mount(t, w, scale, theme);
          expect(find.byType(CntSearch, skipOffstage: false), findsNothing);
          await tap(t, 'Mostrar dados');
          await tap(t, 'Documentos');
          await tap(t, '3M');
          expect(find.textContaining('Documentos · 3 meses'), findsOneWidget);
          for (final button in find.byType(OutlinedButton).evaluate()) {
            expect(
              t.getSize(find.byWidget(button.widget)).shortestSide,
              greaterThanOrEqualTo(48),
            );
          }
          expect(
            t.getSemantics(find.text('Documentos')),
            isSemantics(isButton: true, isSelected: true, label: 'Documentos'),
          );
          if ([390, 800, 1440].contains(w)) {
            await capture(t, 'patterns-$w-${theme.brightness.name}-$scale');
          }
          await tap(t, 'Filtros (0)');
          await tap(t, 'Fundos imobiliários');
          await tap(t, 'Aplicar');
          expect(find.text('Fundos imobiliários'), findsOneWidget);
          await tap(t, 'Ocultar dados');
          expect(
            find.textContaining('DEMO-', skipOffstage: false),
            findsNothing,
          );
          expect(t.takeException(), isNull);
        }
      }
    });
  }
  testWidgets('Busca, rascunho, teclado e descarte', (t) async {
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await mount(t, 390, 2, CntTheme.light);
    await tap(t, 'Mostrar dados');
    await t.enterText(find.byType(TextField), 'fundos');
    await t.pumpAndSettle();
    await tap(t, 'Filtros (0)');
    await tap(t, 'Ações');
    await tap(t, 'Cancelar');
    expect(find.text('fundos'), findsOneWidget);
    await tap(t, 'Filtros (0)');
    await tap(t, 'Ações');
    await tap(t, 'Aplicar');
    expect(find.textContaining('0 resultados'), findsOneWidget);
    await tap(t, 'Filtros (1)');
    await tap(t, 'Limpar');
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    await tap(t, 'Filtros (1)');
    await tap(t, 'Limpar');
    await tap(t, 'Aplicar');
    expect(find.textContaining('DEMO-F'), findsOneWidget);
    await t.tap(find.byTooltip('Limpar busca'));
    await t.pumpAndSettle();
    expect(find.textContaining('DEMO-'), findsNWidgets(3));
    Focus.of(t.element(find.text('Documentos'))).requestFocus();
    await t.pumpAndSettle();
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    expect(find.textContaining('Documentos ·'), findsOneWidget);
  });
}
