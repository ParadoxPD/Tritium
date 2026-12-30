import 'dart:math' as math;

import 'package:app/core/math/graph_view.dart';
import 'package:app/core/math/plot.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('units are equally long on both axes until the height is fitted', () {
    const view = GraphView();
    expect(view.vertical(0.5), (low: -5.0, high: 5.0));
    expect(view.fittedTo(1, 3).vertical(0.5), (low: 1.0, high: 3.0));
  });

  test('zooming keeps the point under the finger in place', () {
    for (final view in [const GraphView(), const GraphView().fittedTo(-1, 7)]) {
      final zoomed = view.zoomedBy(4, x: 5, y: 2);
      expect(zoomed.halfWidth, 2.5);
      double share(GraphView v) => (5 - v.left) / (v.right - v.left);
      expect(share(zoomed), closeTo(share(view), 1e-12));
      double shareY(GraphView v) {
        final (:low, :high) = v.vertical(0.8);
        return (2 - low) / (high - low);
      }

      expect(shareY(zoomed), closeTo(shareY(view), 1e-12));
    }
  });

  test('zoom has limits in both directions', () {
    var (near, far) = (const GraphView(centerX: 1e6), const GraphView());
    for (var i = 0; i < 200; i++) {
      near = near.zoomedBy(2);
      far = far.zoomedBy(0.5);
    }
    expect(near.right, greaterThan(near.left));
    expect(far.halfWidth, 1e9);
  });

  test('grid lines are 1, 2 or 5 times a power of ten apart', () {
    expect(niceInterval(20, 10), 2);
    expect(niceInterval(20, 5), 5);
    expect(niceInterval(1, 10), closeTo(0.1, 1e-12));
    expect(niceInterval(7000, 10), 1000);
    expect(niceInterval(0.003, 6), closeTo(0.0005, 1e-12));
  });

  test('labels have the decimals that the grid needs', () {
    expect(axisLabel(0.30000000000000004, 0.1), '0.3');
    expect(axisLabel(-1e-17, 0.1), '0');
    expect(axisLabel(150, 50), '150');
    expect(axisLabel(0.0125, 0.0005), '0.0125');
    expect(axisLabel(2000000, 500000), '2e6');
  });

  test('curves break at poles and steps but not where they are steep', () {
    bool splits(PartialFunction f) =>
        splitAtJumps(f, sampleCurve(f, -1.05, 1, steps: 100), 5).contains(null);
    expect(splits((x) => 1 / x), isTrue);
    expect(splits((x) => x < 0 ? -10 : 10), isTrue);
    expect(splits((x) => 5000 * x), isFalse);
    expect(splits((x) => 1000 * math.sin(20 * x)), isFalse);
  });
}
