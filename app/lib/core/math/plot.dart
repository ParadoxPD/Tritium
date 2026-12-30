/// Samples functions for a graph and finds where they cross zero.
library;

import 'dart:math' as math;

/// A function that has no value, null, outside its domain.
typedef PartialFunction = double? Function(double x);

/// A point of a curve.
typedef PlotPoint = ({double x, double y});

/// Values of [f] at `steps + 1` evenly spaced places from [from] to [to].
///
/// A place where [f] has no finite value is null, which is a gap in the curve.
List<PlotPoint?> sampleCurve(
  PartialFunction f,
  double from,
  double to, {
  int steps = 200,
}) => [
  for (var i = 0; i <= steps; i++)
    _pointAt(f, from + (to - from) * (i / steps)),
];

PlotPoint? _pointAt(PartialFunction f, double x) {
  final y = f(x);
  return y != null && y.isFinite ? (x: x, y: y) : null;
}

/// Places where [f] crosses zero between neighbouring [points] of its curve.
///
/// Jumps such as the one of `1/x` at 0 are not roots. A curve that touches zero
/// without crossing it is only found when a sample hits the exact place.
List<double> findRoots(PartialFunction f, List<PlotPoint?> points) {
  bool isZero(int i) =>
      i >= 0 && i < points.length && points[i] != null && points[i]!.y == 0;

  final roots = <double>[];
  for (var i = 0; i < points.length; i++) {
    final a = points[i];
    if (a == null) continue;
    if (a.y == 0) {
      // A stretch of zeros, as in `f(x) = 0`, has no single root to report.
      if (!isZero(i - 1) && !isZero(i + 1)) roots.add(a.x);
      continue;
    }
    final b = i + 1 < points.length ? points[i + 1] : null;
    if (b == null || a.y.sign * b.y.sign >= 0) continue;
    final root = _bisect(f, a, b);
    if (root != null) roots.add(root);
  }
  return roots;
}

/// Narrows down the sign change between [a] and [b]; null if it is a jump.
double? _bisect(PartialFunction f, PlotPoint a, PlotPoint b) {
  var (low, high) = (a, b);
  for (var i = 0; i < 60; i++) {
    final middle = _pointAt(f, (low.x + high.x) / 2);
    if (middle == null) return null;
    if (middle.y == 0) return middle.x;
    if (middle.y.sign == low.y.sign) {
      low = middle;
    } else {
      high = middle;
    }
  }
  // Next to a root the values shrink; next to a jump they do not.
  final limit = 1e-6 * math.max(a.y.abs(), b.y.abs());
  return low.y.abs() <= limit && high.y.abs() <= limit ? low.x : null;
}

/// [points] with a gap at every jump of [f], such as the poles of `tan(x)`.
///
/// Only steps higher than [threshold] are examined. A steep but unbroken curve
/// stays connected.
List<PlotPoint?> splitAtJumps(
  PartialFunction f,
  List<PlotPoint?> points,
  double threshold,
) => [
  for (final (i, point) in points.indexed) ...[
    if (i > 0 &&
        point != null &&
        points[i - 1] != null &&
        (point.y - points[i - 1]!.y).abs() > threshold &&
        _isJump(f, points[i - 1]!, point))
      null,
    point,
  ],
];

/// Follows the larger half of the step from [a] to [b]. On an unbroken curve it
/// shrinks along with the interval; at a jump it does not.
bool _isJump(PartialFunction f, PlotPoint a, PlotPoint b) {
  final step = (b.y - a.y).abs();
  var (low, high) = (a, b);
  for (var i = 0; i < 30; i++) {
    final middle = _pointAt(f, (low.x + high.x) / 2);
    if (middle == null) return true;
    if ((middle.y - low.y).abs() > (high.y - middle.y).abs()) {
      high = middle;
    } else {
      low = middle;
    }
    if ((high.y - low.y).abs() < step / 8) return false;
  }
  return true;
}

/// The part of the y-axis to show for [values], with a small margin.
///
/// Extreme values, as `tan(x)` has next to its poles, are cut off so that they
/// do not flatten the rest of the curve.
({double low, double high}) visibleRange(Iterable<double> values) {
  final sorted = values.toList()..sort();
  if (sorted.isEmpty) return (low: -5, high: 5);
  var (low, high) = (sorted.first, sorted.last);
  final cut = sorted.length ~/ 20;
  final (coreLow, coreHigh) = (sorted[cut], sorted[sorted.length - 1 - cut]);
  final core = coreHigh - coreLow;
  if (core > 0 && high - low > 10 * core) {
    (low, high) = (coreLow - core / 2, coreHigh + core / 2);
  }
  final span = high - low;
  // A horizontal line still needs a height, whatever its size.
  final margin = span > 0 ? span * 0.1 : math.max(1.0, low.abs() * 0.1);
  return (low: low - margin, high: high + margin);
}
