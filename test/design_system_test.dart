import 'dart:convert';
import 'dart:io';

import 'package:comprei_no_topo/design_system/brand_mark.dart';
import 'package:comprei_no_topo/design_system/cnt_app_shell.dart';
import 'package:comprei_no_topo/design_system/cnt_kpi_card.dart';
import 'package:comprei_no_topo/design_system/cnt_metric_pill.dart';
import 'package:comprei_no_topo/design_system/layout.dart';
import 'package:comprei_no_topo/models.dart';
import 'package:comprei_no_topo/pages/resumo.dart';
import 'package:comprei_no_topo/state.dart';
import 'package:comprei_no_topo/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

double _contrast(Color a, Color b) {
  final l1 = a.computeLuminance();
  final l2 = b.computeLuminance();
  final hi = l1 > l2 ? l1 : l2;
  final lo = l1 > l2 ? l2 : l1;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CntTheme', () {
    test('semantic tokens match the approved brand source', () {
      final tokens = jsonDecode(
        File('assets/brand/v2/tokens.json').readAsStringSync(),
      );
      expect(CntTheme.fontFamily, tokens['fontFamily']);
      for (final t in [CntTheme.dark, CntTheme.light]) {
        final colors = tokens[t.brightness.name];
        for (final entry in {
          'canvas': t.surfaceCanvas,
          'surface': t.surfaceCard,
          'text': t.textPrimary,
          'primary': t.primary,
          'onPrimary': t.onPrimary,
          'accent': t.accent,
          'positive': t.positive,
          'negative': t.negative,
          'warning': t.warning,
          'info': t.info,
        }.entries) {
          expect(
            entry.value.toARGB32(),
            int.parse('FF${colors[entry.key].substring(1)}', radix: 16),
            reason: entry.key,
          );
        }
        expect(t.series('Carteira'), t.positive);
        expect(t.primary, isNot(t.positive));
        expect(_contrast(t.onPrimary, t.primary), greaterThanOrEqualTo(4.5));
        for (final background in [
          t.surfaceCanvas,
          t.surfaceCard,
          t.surfaceElevated,
        ]) {
          for (final foreground in [
            t.primary,
            t.accent,
            t.textPrimary,
            t.textSecondary,
            t.positive,
            t.negative,
            t.warning,
            t.info,
          ]) {
            expect(
              _contrast(foreground, background),
              greaterThanOrEqualTo(4.5),
              reason: '$foreground on $background',
            );
          }
        }
      }
      expect(CntTheme.dark.classColor('acoes_br'), const Color(0xFF10B981));
      expect(CntTheme.light.classColor('acoes_br'), const Color(0xFF047857));
      expect(CntTheme.light.classColor('fiis'), const Color(0xFF1D4ED8));
      expect(CntTheme.light.series('IBOV'), const Color(0xFF0369A1));
      expect(CntTheme.dark.series('IBOV'), const Color(0xFF38BDF8));
    });

    test('text pairs clear WCAG AA and brand emerald is not a text color', () {
      const dark = CntTheme.dark;
      const light = CntTheme.light;
      expect(
        _contrast(dark.textPrimary, dark.surfaceCard),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(dark.textSecondary, dark.surfaceCanvas),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(dark.positive, dark.surfaceCard),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(dark.negative, dark.surfaceCard),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(dark.warning, dark.surfaceCard),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(dark.sidebarMuted, dark.sidebarBg),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(dark.textOnEmerald, dark.brandEmerald),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(light.textPrimary, light.surfaceCard),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(light.textSecondary, light.surfaceCanvas),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(light.positive, light.surfaceCard),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(light.negative, light.surfaceCanvas),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(light.warning, light.surfaceCanvas),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(light.textCobalt, light.surfaceCard),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(dark.textCobalt, dark.surfaceCard),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(const Color(0xFFFFFFFF), light.dangerFill),
        greaterThanOrEqualTo(4.5),
      );
      expect(_contrast(light.brandEmerald, light.surfaceCard), lessThan(3));
      expect(
        _contrast(light.series('IBOV'), light.surfaceCard),
        greaterThanOrEqualTo(3),
      );
      expect(
        _contrast(dark.series('IBOV'), dark.surfaceCard),
        greaterThanOrEqualTo(3),
      );
    });
  });

  group('BrandMark', () {
    test('brand variants preserve the approved stroke and peak', () {
      for (final suffix in [
        '',
        '-simple',
        '-on-light',
        '-mono-light',
        '-mono-dark',
      ]) {
        final svg = File('assets/brand/v2/logo-mark$suffix.svg')
            .readAsStringSync();
        expect(svg, contains('viewBox="0 0 164 128"'));
        expect(svg, contains('M20 108 L68 57 L94 80 L142 20'));
        expect(svg, contains('cx="142" cy="20"'));
        expect(svg, isNot(contains('CNT')));
      }
    });

    test('pages do not paint #00E599 as UI text', () {
      final pages = Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'));
      for (final file in pages) {
        if (file.path.endsWith('cnt_theme.dart')) continue;
        final text = file.readAsStringSync();
        expect(text, isNot(contains('00E599')), reason: file.path);
        expect(text, isNot(contains('CNT')), reason: file.path);
      }
    });

    testWidgets('widget exposes the mark and not the letters CNT', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: BrandMark(height: 48))),
      );
      expect(
        find.bySemanticsLabel('Comprei no Topo · Topo em Destaque'),
        findsOneWidget,
      );
      expect(find.text('CNT'), findsNothing);
    });
  });

  group('CntMetricPill', () {
    Future<void> pump(WidgetTester tester, Widget child, {double width = 520}) {
      return tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(CntTheme.dark),
          home: Scaffold(
            body: Center(
              child: SizedBox(width: width, child: child),
            ),
          ),
        ),
      );
    }

    testWidgets(
      'variation is outline weight 600 and rentability is filled weight 800',
      (tester) async {
        await pump(
          tester,
          const Column(
            children: [
              CntMetricPill.variation(12.5),
              CntMetricPill.rentability(4.2),
            ],
          ),
        );
        final variation = tester.widget<Text>(find.textContaining('Variação'));
        final rentability = tester.widget<Text>(
          find.textContaining('Rentabilidade'),
        );
        expect(variation.style!.fontWeight, FontWeight.w600);
        expect(rentability.style!.fontWeight, FontWeight.w800);
        expect(find.textContaining('Var.'), findsNothing);
        expect(find.textContaining('Rentab.'), findsNothing);
        expect(find.byKey(const Key('cnt-rentability-bar')), findsOneWidget);

        final box = tester.widget<Container>(
          find.byKey(const ValueKey('variation')),
        );
        final deco = box.decoration! as BoxDecoration;
        expect(deco.border, isNotNull);
        expect(deco.color, Colors.transparent);
        final rentBox = tester.widget<Container>(
          find.byKey(const ValueKey('rentability')),
        );
        final rentDeco = rentBox.decoration! as BoxDecoration;
        expect(rentDeco.color, isNot(Colors.transparent));
        expect(rentDeco.border, isNull);
      },
    );

    testWidgets('abbreviates only under 400px and keeps desde Mar/20', (
      tester,
    ) async {
      await pump(tester, const CntMetricPill.variation(1), width: 320);
      expect(find.textContaining('Var.'), findsOneWidget);
      expect(find.textContaining('Variação'), findsNothing);

      await pump(tester, const CntMetricPill.reference(88.2), width: 280);
      expect(find.textContaining('desde Mar/20'), findsOneWidget);
      expect(find.textContaining('Rentab'), findsNothing);
    });

    testWidgets('filled emerald label uses textOnEmerald', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(CntTheme.light),
          home: const Scaffold(
            body: Pill('Comprar', color: kEmerald, filled: true),
          ),
        ),
      );
      final text = tester.widget<Text>(find.text('Comprar'));
      expect(text.style!.color, CntTheme.light.textOnEmerald);
    });

    testWidgets('kpi value uses tabular figures', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(CntTheme.dark),
          home: const Scaffold(
            body: CntKpiCard(
              title: 'Patrimônio',
              value: 'R\$ 10,00',
              icon: Icons.savings,
              color: kEmerald,
            ),
          ),
        ),
      );
      final value = tester.widget<Text>(find.text('R\$ 10,00'));
      expect(
        value.style!.fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );
      expect(value.style!.fontSize, 19);
      expect(value.style!.fontWeight, FontWeight.w800);
    });
  });

  group('shell bugs', () {
    Snapshot demo({double? target, String? kind}) {
      final json = jsonDecode(
        File('assets/initial_snapshot.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      if (target != null) {
        (json['portfolio'] as Map)['targetPatrimony'] = target;
      }
      if (kind != null) {
        (json['source'] as Map)['kind'] = kind;
      }
      return Snapshot.fromJson(json);
    }

    Future<void> pumpShell(
      WidgetTester tester,
      Snapshot snap,
      Size size, {
      bool masked = true,
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final state = AppState.preview(snap);
      if (!masked) await state.setMasked(false);
      await tester.pumpWidget(
        AppScope(
          state: state,
          child: MaterialApp(
            theme: buildTheme(CntTheme.light),
            darkTheme: buildTheme(CntTheme.dark),
            themeMode: ThemeMode.dark,
            home: const CntAppShell(),
          ),
        ),
      );
      await tester.pump();
    }

    testWidgets(
      'wide protected shell hides the source and shows a neutral panel',
      (tester) async {
        await pumpShell(tester, demo(target: 2500000), const Size(1280, 900));
        expect(find.byKey(const Key('cnt-sidebar')), findsOneWidget);
        expect(find.byKey(const Key('cnt-bottom-nav')), findsNothing);
        expect(find.text('Comprei no Topo'), findsWidgets);
        expect(find.text('CNT'), findsNothing);
        expect(find.textContaining('Carteira demo'), findsNothing);
        final sidebar = find.byKey(const Key('cnt-sidebar'));
        expect(
          find.descendant(
            of: sidebar,
            matching: find.text('Patrimônio protegido'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: sidebar,
            matching: find.textContaining('2,50 mi'),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: sidebar,
            matching: find.byType(LinearProgressIndicator),
          ),
          findsNothing,
        );
      },
    );

    testWidgets('local snapshot is labeled local', (tester) async {
      await pumpShell(
        tester,
        demo(kind: 'local'),
        const Size(1280, 900),
        masked: false,
      );
      expect(find.textContaining('Carteira local'), findsWidgets);
      expect(find.textContaining('Carteira demo'), findsNothing);
    });

    testWidgets('narrow shell uses the bottom navigation', (tester) async {
      await pumpShell(tester, demo(), const Size(420, 900));
      expect(find.byKey(const Key('cnt-bottom-nav')), findsOneWidget);
      expect(find.byKey(const Key('cnt-sidebar')), findsNothing);
      expect(find.text('CNT'), findsNothing);
    });

    testWidgets('resumo at 880px keeps the narrow gutter', (tester) async {
      tester.view.physicalSize = const Size(880, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final state = AppState.preview(demo());
      await state.setMasked(false);
      await tester.pumpWidget(
        AppScope(
          state: state,
          child: MaterialApp(
            theme: buildTheme(CntTheme.dark),
            home: const ResumoPage(),
          ),
        ),
      );
      await tester.pump();
      final list = tester.widget<ListView>(find.byType(ListView).first);
      expect((list.padding! as EdgeInsets).left, 16);
      expect(kCntBreakpoint, 900);
    });

    testWidgets('resumo at 960px uses the wide gutter', (tester) async {
      tester.view.physicalSize = const Size(960, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final state = AppState.preview(demo());
      await state.setMasked(false);
      await tester.pumpWidget(
        AppScope(
          state: state,
          child: MaterialApp(
            theme: buildTheme(CntTheme.light),
            home: const ResumoPage(),
          ),
        ),
      );
      await tester.pump();
      final list = tester.widget<ListView>(find.byType(ListView).first);
      expect((list.padding! as EdgeInsets).left, 28);
      expect(find.textContaining('desde Mar/20'), findsWidgets);
      expect(find.text('CNT'), findsNothing);
    });
  });
}
