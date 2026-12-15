import 'dart:math' as math;

typedef Sample = ({int x, double y});

List<Sample> fixture(int length, int chart) => List.unmodifiable(
  List<Sample>.generate(
    length,
    (i) => (
      x: i,
      y:
          100 +
          8 * math.sin(i / 37 + chart) +
          5 * math.cos(i / 9) +
          (i % 233 == 117 ? 12 : 0),
    ),
  ),
);

// Keep original indices, first/last observations and both extrema per bucket.
// This is only a display projection. Selection always reads the full source.
List<Sample> project(List<Sample> data, int start, int end) {
  const buckets = 512;
  if (end - start <= 2 * buckets + 2) return data.sublist(start, end);
  final result = [data[start]];
  final length = end - start - 2;
  for (var i = 0; i < buckets; i++) {
    final left = start + 1 + i * length ~/ buckets;
    final right = start + 1 + (i + 1) * length ~/ buckets;
    var low = left, high = left;
    for (var j = left + 1; j < right; j++) {
      if (data[j].y < data[low].y) low = j;
      if (data[j].y > data[high].y) high = j;
    }
    result.add(data[math.min(low, high)]);
    if (low != high) result.add(data[math.max(low, high)]);
  }
  return result..add(data[end - 1]);
}
