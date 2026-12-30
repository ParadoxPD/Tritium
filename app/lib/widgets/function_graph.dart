import 'dart:math' as math;

import 'package:app/core/math/graph_view.dart';
import 'package:app/core/math/plot.dart';
import 'package:app/core/number_format.dart';
import 'package:app/theme/theme_data.dart';
import 'package:app/theme/theme_provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// A curve with the function behind it, for exact values under the tracer.
typedef GraphCurve = ({
  String name,
  PartialFunction f,
  List<PlotPoint?> points,
  Color color,
});

/// An interactive graph on a grid with labeled axes.
///
/// One finger, or a hovering mouse, moves the tracer. Two fingers move and
/// zoom, as do dragging with a mouse and its wheel.
class FunctionGraph extends StatefulWidget {
  final List<GraphCurve> curves;

  /// Roots and intersections: marked, and the tracer snaps to them.
  final List<PlotPoint> marks;
  final GraphView view;
  final ValueChanged<GraphView> onViewChanged;

  const FunctionGraph({
    super.key,
    required this.curves,
    this.marks = const [],
    required this.view,
    required this.onViewChanged,
  });

  @override
  State<FunctionGraph> createState() => _FunctionGraphState();
}

class _FunctionGraphState extends State<FunctionGraph> {
  static const _yLabels = 46.0;
  static const _xLabels = 24.0;
  static const _snapPixels = 8.0;

  /// The x-value being traced; null until the user points at the graph.
  double? _traceX;
  Size _plot = Size.zero;
  double _lastScale = 1;
  bool _isMouse = false;

  /// After zooming, the finger that is lifted last must not move the tracer.
  bool _wasZooming = false;

  double get _aspect => _plot.height / _plot.width;
  ({double low, double high}) get _vertical => widget.view.vertical(_aspect);

  double _toX(double pixel) =>
      widget.view.left +
      (pixel - _yLabels) / _plot.width * 2 * widget.view.halfWidth;

  double _toY(double pixel) {
    final (:low, :high) = _vertical;
    return high - pixel / _plot.height * (high - low);
  }

  double _pixelX(double x) =>
      _yLabels +
      (x - widget.view.left) / (2 * widget.view.halfWidth) * _plot.width;

  double _pixelY(double y) {
    final (:low, :high) = _vertical;
    return (high - y) / (high - low) * _plot.height;
  }

  void _trace(Offset position) {
    final pixel = position.dx.clamp(_yLabels, _yLabels + _plot.width);
    double? snapped;
    var nearest = _snapPixels;
    for (final mark in widget.marks) {
      final distance = (_pixelX(mark.x) - pixel).abs();
      if (distance < nearest) (nearest, snapped) = (distance, mark.x);
    }
    // Rounded to less than a pixel, so that the value is short to read.
    final step = niceInterval(2 * widget.view.halfWidth, 2000);
    final x = _toX(pixel);
    setState(
      () => _traceX =
          snapped ?? double.parse(axisLabel((x / step).round() * step, step)),
    );
  }

  void _zoom(double factor, Offset focus) => widget.onViewChanged(
    widget.view.zoomedBy(factor, x: _toX(focus.dx), y: _toY(focus.dy)),
  );

  void _pan(Offset delta) {
    final (:low, :high) = _vertical;
    widget.onViewChanged(
      widget.view.movedBy(
        -delta.dx / _plot.width * 2 * widget.view.halfWidth,
        delta.dy / _plot.height * (high - low),
      ),
    );
  }

  bool _isTracing(int pointers) => pointers < 2 && !_isMouse && !_wasZooming;

  void _onScaleStart(ScaleStartDetails details) {
    _lastScale = 1;
    if (_isTracing(details.pointerCount)) _trace(details.localFocalPoint);
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    if (_isTracing(details.pointerCount)) {
      _trace(details.localFocalPoint);
    } else if (details.pointerCount > 1 || _isMouse) {
      final factor = details.scale / _lastScale;
      _lastScale = details.scale;
      if (factor != 1 && factor > 0 && factor.isFinite) {
        _zoom(factor, details.localFocalPoint);
      } else {
        _pan(details.focalPointDelta);
      }
    }
  }

  void _onScaleEnd(ScaleEndDetails details) =>
      _wasZooming = details.pointerCount > 0;

  void _onPointerSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) return;
    // Claims the wheel, so that the page does not scroll as well.
    GestureBinding.instance.pointerSignalResolver.register(
      event,
      (_) => _zoom(
        math.exp(-event.scrollDelta.dy / 400).clamp(0.5, 2),
        event.localPosition,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().currentTheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = math.min(
          width * 0.9,
          (MediaQuery.sizeOf(context).height * 0.55).clamp(200.0, 520.0),
        );
        _plot = Size(math.max(1, width - _yLabels), height - _xLabels);
        return SizedBox(
          height: height,
          child: Listener(
            onPointerDown: (event) =>
                _isMouse = event.kind == PointerDeviceKind.mouse,
            onPointerSignal: _onPointerSignal,
            child: MouseRegion(
              cursor: SystemMouseCursors.precise,
              onHover: (event) => _trace(event.localPosition),
              child: RawGestureDetector(
                behavior: HitTestBehavior.opaque,
                gestures: {
                  _EagerScaleRecognizer:
                      GestureRecognizerFactoryWithHandlers<
                        _EagerScaleRecognizer
                      >(
                        _EagerScaleRecognizer.new,
                        (recognizer) => recognizer
                          ..onStart = _onScaleStart
                          ..onUpdate = _onScaleUpdate
                          ..onEnd = _onScaleEnd,
                      ),
                },
                child: Semantics(
                  label: 'Graph of the functions',
                  image: true,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(child: _chart(theme)),
                      ..._tracer(theme),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _chart(AppThemeData theme) {
    final (:low, :high) = _vertical;
    final view = widget.view;
    final stepX = niceInterval(
      2 * view.halfWidth,
      (_plot.width / 48).floor().clamp(2, 12),
    );
    // Squares where both axes have the same scale.
    final stepY = view.halfHeight == null
        ? stepX
        : niceInterval(high - low, (_plot.height / 40).floor().clamp(2, 10));

    FlLine line(double value, double step) {
      final isAxis = value.abs() < step / 1e6;
      return FlLine(
        color: theme.muted.withValues(alpha: isAxis ? 0.9 : 0.22),
        strokeWidth: isAxis ? 1.5 : 1,
      );
    }

    AxisTitles labels(double step, double reserved, Alignment alignment) =>
        AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            interval: step,
            reservedSize: reserved,
            minIncluded: false,
            maxIncluded: false,
            getTitlesWidget: (value, meta) => SideTitleWidget(
              meta: meta,
              space: 6,
              child: SizedBox(
                width: 40,
                height: 14,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: alignment,
                  child: Text(
                    axisLabel(value, step),
                    style: TextStyle(fontSize: 11, color: theme.muted),
                  ),
                ),
              ),
            ),
          ),
        );

    // Far outside the graph the exact height is not visible, but coordinates
    // that are too large cannot be drawn.
    final reach = 50 * (high - low);
    FlSpot spot(PlotPoint? point) => point == null
        ? FlSpot.nullSpot
        : FlSpot(point.x, point.y.clamp(low - reach, high + reach));

    LineChartBarData dots(List<PlotPoint> points, Color color, double radius) =>
        LineChartBarData(
          spots: [for (final point in points) FlSpot(point.x, point.y)],
          barWidth: 0,
          color: Colors.transparent,
          dotData: FlDotData(
            getDotPainter: (_, _, _, _) => FlDotCirclePainter(
              radius: radius,
              color: color,
              strokeWidth: 2,
              strokeColor: theme.surface,
            ),
          ),
        );

    bool isVisible(PlotPoint p) =>
        p.x >= view.left && p.x <= view.right && p.y >= low && p.y <= high;

    final marks = widget.marks.where(isVisible).toList();
    return LineChart(
      duration: Duration.zero, // The graph has to follow the finger.
      LineChartData(
        minX: view.left,
        maxX: view.right,
        minY: low,
        maxY: high,
        clipData: const FlClipData.all(),
        lineTouchData: const LineTouchData(enabled: false),
        borderData: FlBorderData(
          border: Border.all(color: theme.muted.withValues(alpha: 0.4)),
        ),
        gridData: FlGridData(
          horizontalInterval: stepY,
          verticalInterval: stepX,
          getDrawingHorizontalLine: (y) => line(y, stepY),
          getDrawingVerticalLine: (x) => line(x, stepX),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: labels(stepY, _yLabels, Alignment.centerRight),
          bottomTitles: labels(stepX, _xLabels, Alignment.center),
        ),
        lineBarsData: [
          for (final curve in widget.curves)
            if (curve.points.any((point) => point != null))
              LineChartBarData(
                spots: [
                  for (final point in splitAtJumps(
                    curve.f,
                    curve.points,
                    high - low,
                  ))
                    spot(point),
                ],
                color: curve.color,
                barWidth: 2.5,
                isStrokeJoinRound: true,
                dotData: const FlDotData(show: false),
              ),
          if (marks.isNotEmpty) dots(marks, theme.muted, 3.5),
          for (final (curve, y) in _traced)
            if (isVisible((x: _traceX!, y: y)))
              dots([(x: _traceX!, y: y)], curve.color, 5.5),
        ],
        extraLinesData: ExtraLinesData(
          verticalLines: [
            if (_isTraceVisible)
              VerticalLine(
                x: _traceX!,
                color: theme.foreground.withValues(alpha: 0.6),
                strokeWidth: 1,
                dashArray: [4, 4],
              ),
          ],
        ),
      ),
    );
  }

  bool get _isTraceVisible =>
      _traceX != null &&
      widget.curves.isNotEmpty &&
      _traceX! >= widget.view.left &&
      _traceX! <= widget.view.right;

  /// The curves that have a value at the tracer.
  List<(GraphCurve, double)> get _traced => [
    if (_isTraceVisible)
      for (final curve in widget.curves)
        if (curve.f(_traceX!) case final y? when y.isFinite) (curve, y),
  ];

  /// The box with the values, beside the tracer on the side with more room.
  List<Widget> _tracer(AppThemeData theme) {
    if (!_isTraceVisible) return const [];
    final traced = _traced;
    final x = _pixelX(_traceX!);
    final isRight = x > _yLabels + _plot.width / 2;
    final y = traced.isEmpty ? 0.0 : _pixelY(traced.first.$2);
    final boxHeight = 24.0 + 18 * widget.curves.length;
    String text(double value) =>
        formatNumber(double.parse(value.toStringAsPrecision(6)));
    return [
      Positioned(
        left: isRight ? null : x + 12,
        right: isRight ? _yLabels + _plot.width - x + 12 : null,
        top: (y - boxHeight - 8).clamp(
          4.0,
          math.max(4.0, _plot.height - boxHeight - 4),
        ),
        child: IgnorePointer(
          child: Container(
            key: const ValueKey('graph tracer'),
            constraints: BoxConstraints(maxWidth: _plot.width / 2),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: theme.panel.withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: theme.muted.withValues(alpha: 0.5)),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'x = ${text(_traceX!)}',
                    style: TextStyle(fontSize: 12, color: theme.foreground),
                  ),
                  for (final curve in widget.curves)
                    Text(
                      '${curve.name} = ${switch (curve.f(_traceX!)) {
                        final y? when y.isFinite => text(y),
                        _ => 'undefined',
                      }}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: curve.color,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    ];
  }
}

/// Takes every touch on the graph at once. Otherwise the page around it would
/// scroll as soon as a finger moves up or down.
class _EagerScaleRecognizer extends ScaleGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}
