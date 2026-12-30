/// The visible part of a graph, and how its axes are divided.
library;

import 'dart:math' as math;

/// The part of the plane that a graph shows.
///
/// Without [halfHeight] a unit is as long on the y-axis as on the x-axis,
/// whatever the shape of the graph.
class GraphView {
  static const _minHalf = 1e-6;
  static const _maxHalf = 1e9;

  final double centerX;
  final double centerY;
  final double halfWidth;
  final double? halfHeight;

  const GraphView({
    this.centerX = 0,
    this.centerY = 0,
    this.halfWidth = 10,
    this.halfHeight,
  });

  double get left => centerX - halfWidth;
  double get right => centerX + halfWidth;

  /// Lowest and highest y in a graph that is [aspect] times as high as wide.
  ({double low, double high}) vertical(double aspect) {
    final half = halfHeight ?? halfWidth * aspect;
    return (low: centerY - half, high: centerY + half);
  }

  GraphView movedBy(double dx, double dy) => GraphView(
    centerX: (centerX + dx).clamp(-_maxHalf, _maxHalf),
    centerY: (centerY + dy).clamp(-_maxHalf, _maxHalf),
    halfWidth: halfWidth,
    halfHeight: halfHeight,
  );

  /// Magnifies by [factor]. The point ([x], [y]), by default the center, stays
  /// where it is on the screen.
  GraphView zoomedBy(double factor, {double? x, double? y}) {
    final smallest = _smallestHalf(math.max(centerX.abs(), centerY.abs()));
    double limit(double half) =>
        (half / factor).clamp(smallest, math.max(smallest, _maxHalf));
    final width = limit(halfWidth);
    final height = halfHeight == null ? null : limit(halfHeight!);
    final scaleX = width / halfWidth;
    final scaleY = height == null ? scaleX : height / halfHeight!;
    final (focusX, focusY) = (x ?? centerX, y ?? centerY);
    return GraphView(
      centerX: focusX + (centerX - focusX) * scaleX,
      centerY: focusY + (centerY - focusY) * scaleY,
      halfWidth: width,
      halfHeight: height,
    );
  }

  /// Shows the same x-values and the y-values from [low] to [high], as far as
  /// they are within the limits of a graph.
  GraphView fittedTo(double low, double high) {
    final bottom = low.clamp(-_maxHalf, _maxHalf);
    final top = high.clamp(-_maxHalf, _maxHalf);
    final center = (bottom + top) / 2;
    return GraphView(
      centerX: centerX,
      centerY: center,
      halfWidth: halfWidth,
      halfHeight: math.max((top - bottom) / 2, _smallestHalf(center)),
    );
  }

  /// Far from zero, doubles are too coarse to zoom in as far as near it.
  static double _smallestHalf(double center) =>
      math.max(_minHalf, center.abs() * 1e-9);
}

/// Distance of the grid lines: 1, 2 or 5 times a power of ten, so that [span]
/// has at most [maxLines] of them.
double niceInterval(double span, int maxLines) {
  final rough = span / maxLines;
  final power = math.pow(10, (math.log(rough) / math.ln10).floor()).toDouble();
  for (final step in const [1, 2, 5]) {
    if (step * power >= rough * (1 - 1e-9)) return step * power;
  }
  return 10 * power;
}

/// [value] with as many decimals as distinguish values [interval] apart.
String axisLabel(double value, double interval) {
  if (value.abs() < interval / 1e6) return '0';
  if (value.abs() >= 1e6) {
    return value
        .toStringAsExponential(3)
        .replaceFirst(RegExp(r'\.?0+e'), 'e')
        .replaceFirst('e+', 'e');
  }
  final decimals = (-(math.log(interval) / math.ln10 + 1e-9).floor()).clamp(
    0,
    12,
  );
  return value.toStringAsFixed(decimals);
}
