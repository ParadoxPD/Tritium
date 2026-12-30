import 'dart:math' as math;

import 'package:app/core/math/plot.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  List<double> roots(PartialFunction f, [double from = -10, double to = 10]) =>
      findRoots(f, sampleCurve(f, from, to));

  test('samples both ends and leaves gaps where there is no value', () {
    final points = sampleCurve((x) => x < 0 ? null : 1 / x, -1, 1, steps: 2);
    expect(points, [null, null, (x: 1.0, y: 1.0)]);
  });

  group('roots', () {
    test('are exact between samples and on them', () {
      final found = roots((x) => x * x - 2);
      expect(found, hasLength(2));
      expect(found.first, closeTo(-math.sqrt2, 1e-12));
      expect(found.last, closeTo(math.sqrt2, 1e-12));
      expect(roots((x) => x), [0]);
      expect(roots((x) => x * x), [0], reason: 'touches zero on a sample');
      expect(roots((x) => x - 10), [10], reason: 'the last sample');
      expect(roots(math.sin), hasLength(7));
    });

    test('are not reported at jumps, gaps or along the axis', () {
      expect(roots((x) => 1 / x), isEmpty);
      expect(roots((x) => 1 / (x - 0.33)), isEmpty);
      expect(roots((x) => x < 0.33 ? -1 : 1), isEmpty);
      expect(roots((x) => (x - 0.25).abs() < 0.01 ? null : x - 0.25), isEmpty);
      expect(roots((_) => 0), isEmpty);
      expect(roots(math.tan), hasLength(7), reason: 'the poles are no roots');
    });
  });

  group('visibleRange', () {
    test('has a margin and never collapses', () {
      expect(visibleRange([0, 10]), (low: -1, high: 11));
      expect(visibleRange([]), (low: -5, high: 5));
      expect(visibleRange([3, 3]), (low: 2, high: 4));
      final large = visibleRange([1e300, 1e300]);
      expect(large.high, greaterThan(large.low));
    });

    test('cuts off poles', () {
      final range = visibleRange([
        for (final p in sampleCurve(math.tan, -10, 10)) p!.y,
      ]);
      expect(range.high, lessThan(20));
      expect(range.low, greaterThan(-20));
    });
  });
}
