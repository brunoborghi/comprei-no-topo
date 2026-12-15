import 'package:chart_bench/main.dart';
import 'package:chart_bench/series.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphic/graphic.dart' as graphic;
import 'package:material_ui/material_ui.dart';

void main() {
  for (final count in [365, 3650, 50000]) {
    test('projection preserves original indices and extrema, n=$count', () {
      final data = fixture(count, 0);
      expect(data, fixture(count, 0));
      for (final window in [
        (0, count),
        (count ~/ 3, count ~/ 3 + count ~/ 2),
      ]) {
        final (start, end) = window;
        final samples = project(data, start, end);
        expect(samples.first, data[start]);
        expect(samples.last, data[end - 1]);
        expect(samples.length, lessThanOrEqualTo(1026));
        var previous = -1;
        for (final p in samples) {
          expect(p.x, greaterThan(previous));
          expect(p, data[p.x]);
          previous = p.x;
        }
        if (end - start <= 1026) {
          expect(samples, data.sublist(start, end));
        } else {
          final indices = samples.map((p) => p.x).toSet();
          for (var bucket = 0; bucket < 512; bucket++) {
            final values = data.getRange(
              start + 1 + bucket * (end - start - 2) ~/ 512,
              start + 1 + (bucket + 1) * (end - start - 2) ~/ 512,
            );
            expect(
              indices,
              contains(values.reduce((a, b) => a.y <= b.y ? a : b).x),
            );
            expect(
              indices,
              contains(values.reduce((a, b) => a.y >= b.y ? a : b).x),
            );
          }
        }
      }
    });
  }

  testWidgets('both engines: keyboard, pointer, zoom, pan and privacy', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: Bench()));
    Future<void> tap(String title) async {
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
    }

    void expectMasked() {
      expect(find.text('Dados ocultos'), findsOneWidget);
      expect(find.byType(LineChart), findsNothing);
      expect(find.byType(graphic.Chart<Sample>), findsNothing);
      expect(find.textContaining('Amostra'), findsNothing);
      expect(find.bySemanticsLabel(RegExp('Amostra')), findsNothing);
    }

    expectMasked();
    for (final engine in Engine.values) {
      if (engine == Engine.graphic) await tap('flChart');
      await tap('Exibir');
      final chart = engine == Engine.flChart
          ? find.byType(LineChart)
          : find.byType(graphic.Chart<Sample>);
      expect(chart, findsNWidgets(4));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(find.textContaining('Amostra 1 ·'), findsOneWidget);
      await tester.tapAt(tester.getCenter(chart.at(1)));
      await tester.pumpAndSettle();
      final expected = fixture(365, 1)[182].y.toStringAsFixed(2);
      expect(find.text('Série 2 · Amostra 182 · $expected'), findsOneWidget);
      await tap('Zoom');
      await tap('Deslocar');
      expect(find.textContaining('Amostra 181 ·'), findsOneWidget);
      await tap('Ocultar');
      expectMasked();
    }
  });
}
