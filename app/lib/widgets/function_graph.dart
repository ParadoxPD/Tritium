import 'package:app/core/math/plot.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// A sampled curve and its color.
typedef ColoredCurve = (List<PlotPoint?> points, Color color);

/// Draws curves over the x-axis from [from] to [to]. The y-axis fits them.
class FunctionGraph extends StatelessWidget {
  final List<ColoredCurve> curves;
  final double from;
  final double to;
  final Color axisColor;

  const FunctionGraph({
    super.key,
    required this.curves,
    required this.from,
    required this.to,
    required this.axisColor,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Graph of the functions',
    image: true,
    child: SizedBox(
      height: 280,
      child: ClipRect(
        child: CustomPaint(painter: _GraphPainter(curves, from, to, axisColor)),
      ),
    ),
  );
}

class _GraphPainter extends CustomPainter {
  final List<ColoredCurve> curves;
  final double from;
  final double to;
  final Color axisColor;

  const _GraphPainter(this.curves, this.from, this.to, this.axisColor);

  @override
  void paint(Canvas canvas, Size size) {
    final (:low, :high) = visibleRange([
      for (final (points, _) in curves)
        for (final point in points) ?point?.y,
    ]);
    double toX(double x) => (x - from) / (to - from) * size.width;
    double toY(double y) => (high - y) / (high - low) * size.height;

    final axis = Paint()..color = axisColor.withValues(alpha: 0.5);
    canvas
      ..drawLine(Offset(0, toY(0)), Offset(size.width, toY(0)), axis)
      ..drawLine(Offset(toX(0), 0), Offset(toX(0), size.height), axis);

    for (final (points, color) in curves) {
      final path = Path();
      PlotPoint? previous;
      for (final point in points) {
        if (point != null) {
          final (x, y) = (toX(point.x), toY(point.y));
          // Gaps and jumps across the whole graph are not connected.
          final isConnected =
              previous != null && (point.y - previous.y).abs() < high - low;
          isConnected ? path.lineTo(x, y) : path.moveTo(x, y);
        }
        previous = point;
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..strokeWidth = 2
          ..style = PaintingStyle.stroke,
      );
    }
  }

  @override
  bool shouldRepaint(_GraphPainter old) =>
      !listEquals(old.curves, curves) ||
      old.from != from ||
      old.to != to ||
      old.axisColor != axisColor;
}
