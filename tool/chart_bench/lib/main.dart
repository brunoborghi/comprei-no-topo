import 'dart:convert';
import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart' as fl;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:graphic/graphic.dart' as g;

import 'series.dart';

void main() =>
    runApp(const MaterialApp(debugShowCheckedModeBanner: false, home: Bench()));

enum Engine { flChart, graphic }

const ink = Color(0xff4033a7);
const auto = bool.fromEnvironment('BENCH_AUTO');
const repeats = 20;

Widget draw(Engine engine, List<Sample> points) {
  if (engine == Engine.flChart) {
    return fl.LineChart(
      fl.LineChartData(
        minX: points.first.x.toDouble(),
        maxX: points.last.x.toDouble(),
        minY: 85,
        maxY: 127,
        titlesData: const fl.FlTitlesData(show: false),
        borderData: fl.FlBorderData(show: false),
        gridData: const fl.FlGridData(show: false),
        lineTouchData: const fl.LineTouchData(enabled: false),
        lineBarsData: [
          fl.LineChartBarData(
            spots: [for (final p in points) fl.FlSpot(p.x.toDouble(), p.y)],
            color: ink,
            barWidth: 2,
            dotData: const fl.FlDotData(show: false),
          ),
        ],
      ),
      duration: Duration.zero,
    );
  }
  return g.Chart<Sample>(
    data: points,
    padding: (_) => EdgeInsets.zero,
    variables: {
      'x': g.Variable<Sample, num>(
        accessor: (p) => p.x,
        scale: g.LinearScale(
          min: points.first.x,
          max: points.last.x,
          niceRange: false,
        ),
      ),
      'y': g.Variable<Sample, num>(
        accessor: (p) => p.y,
        scale: g.LinearScale(min: 85, max: 127, niceRange: false),
      ),
    },
    marks: [
      g.LineMark(
        color: g.ColorEncode(value: ink),
        size: g.SizeEncode(value: 2),
      ),
    ],
  );
}

class Bench extends StatefulWidget {
  const Bench({super.key});
  @override
  State<Bench> createState() => _BenchState();
}

class _BenchState extends State<Bench> {
  var data = List.generate(4, (i) => fixture(365, i));
  Engine engine = Engine.flChart;
  bool masked = true;
  bool narrow = false;
  int cursor = 0;
  int selected = 0;
  int start = 0;
  int end = 365;
  List<Widget> charts = [];

  @override
  void initState() {
    super.initState();
    if (auto) WidgetsBinding.instance.addPostFrameCallback((_) => run());
  }

  void showWindow(int offset, int length) {
    if (masked) return;
    start = offset;
    end = offset + length;
    cursor = cursor.clamp(start, end - 1);
    charts = [
      for (final values in data)
        RepaintBoundary(child: draw(engine, project(values, start, end))),
    ];
  }

  void hide() {
    masked = true;
    narrow = false;
    cursor = 0;
    selected = 0;
    charts = [];
  }

  void reveal() {
    masked = false;
    showWindow(0, data.first.length);
  }

  Future<int> measure(VoidCallback update) async {
    final clock = Stopwatch()..start();
    setState(update);
    await WidgetsBinding.instance.endOfFrame;
    return clock.elapsedMicroseconds;
  }

  Future<void> run() async {
    var reverse = false;
    for (final n in [365, 3650, 50000]) {
      for (final k in [4, 8, 12]) {
        data = List.generate(k, (i) => fixture(n, i));
        for (final e in reverse ? Engine.values.reversed : Engine.values) {
          engine = e;
          final samples = <String, List<int>>{};
          final operations = <String, VoidCallback>{
            'render': reveal,
            'select': () => cursor = n ~/ 2,
            'zoom': () => showWindow(n ~/ 4, n ~/ 2),
            'pan': () => showWindow(n ~/ 3, n ~/ 2),
            'resize': () => narrow = true,
            'mask': hide,
          };
          for (var round = 0; round <= repeats; round++) {
            for (final op in operations.entries) {
              final us = await measure(op.value);
              if (round > 0) (samples[op.key] ??= []).add(us);
            }
            if (round == 0) {
              // ignore: avoid_print
              print('CNT002_START ${e.name} $n $k');
            }
          }
          // ignore: avoid_print
          print(
            'CNT002 ${jsonEncode({'engine': e.name, 'points': n, 'charts': k, 'us': samples})}',
          );
          await Future<void>.delayed(const Duration(milliseconds: 450));
        }
        reverse = !reverse;
      }
    }
    // ignore: avoid_print
    print('CNT002_DONE');
  }

  void move(int delta) {
    if (!masked) {
      setState(() => cursor = (cursor + delta).clamp(start, end - 1));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            if (!auto)
              Wrap(
                children: [
                  TextButton(
                    onPressed: () => setState(masked ? reveal : hide),
                    child: Text(masked ? 'Exibir' : 'Ocultar'),
                  ),
                  TextButton(
                    onPressed: () => setState(() {
                      engine = engine == Engine.flChart
                          ? Engine.graphic
                          : Engine.flChart;
                      if (!masked) showWindow(start, end - start);
                    }),
                    child: Text(engine.name),
                  ),
                  if (!masked) ...[
                    IconButton(
                      tooltip: 'Anterior',
                      onPressed: () => move(-1),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    IconButton(
                      tooltip: 'Próximo',
                      onPressed: () => move(1),
                      icon: const Icon(Icons.chevron_right),
                    ),
                    TextButton(
                      onPressed: () => setState(() {
                        final n = data.first.length;
                        if (end - start == n) {
                          showWindow(n ~/ 4, n ~/ 2);
                        } else {
                          reveal();
                        }
                      }),
                      child: const Text('Zoom'),
                    ),
                    TextButton(
                      onPressed: () => setState(() {
                        final n = data.first.length;
                        showWindow(start == 0 ? n ~/ 2 : 0, n ~/ 2);
                      }),
                      child: const Text('Deslocar'),
                    ),
                  ],
                ],
              ),
            SizedBox(
              height: 32,
              child: Center(
                child: masked
                    ? const Text('Dados ocultos')
                    : Semantics(
                        liveRegion: true,
                        child: Text(
                          'Série ${selected + 1} · Amostra $cursor · ${data[selected][cursor].y.toStringAsFixed(2)}',
                        ),
                      ),
              ),
            ),
            if (!masked)
              Expanded(
                child: FractionallySizedBox(
                  widthFactor: narrow ? .74 : 1,
                  child: CallbackShortcuts(
                    bindings: {
                      const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
                          move(-1),
                      const SingleActivator(
                        LogicalKeyboardKey.arrowRight,
                      ): () =>
                          move(1),
                    },
                    child: Focus(
                      autofocus: !auto,
                      child: LayoutBuilder(
                        builder: (context, box) {
                          final cols = box.maxWidth < 600 ? 2 : 4;
                          return Stack(
                            children: [
                              for (var i = 0; i < charts.length; i++)
                                Positioned(
                                  left: i % cols * box.maxWidth / cols,
                                  top:
                                      i ~/
                                      cols *
                                      box.maxHeight /
                                      (charts.length / cols),
                                  width: box.maxWidth / cols,
                                  height:
                                      box.maxHeight / (charts.length / cols),
                                  child: Padding(
                                    padding: const EdgeInsets.all(6),
                                    child: LayoutBuilder(
                                      builder: (context, size) =>
                                          GestureDetector(
                                            behavior: HitTestBehavior.opaque,
                                            onTapDown: (event) => setState(() {
                                              selected = i;
                                              cursor =
                                                  (start +
                                                          event
                                                                  .localPosition
                                                                  .dx /
                                                              size.maxWidth *
                                                              (end - start - 1))
                                                      .round()
                                                      .clamp(start, end - 1);
                                            }),
                                            child: Stack(
                                              fit: StackFit.expand,
                                              children: [
                                                IgnorePointer(child: charts[i]),
                                                Positioned(
                                                  left: math.max(
                                                    0,
                                                    (size.maxWidth - 1) *
                                                        (cursor - start) /
                                                        (end - start - 1),
                                                  ),
                                                  top: 0,
                                                  bottom: 0,
                                                  width: 1,
                                                  child: const ColoredBox(
                                                    color: Colors.black,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
