import 'package:app/core/engine.dart';
import 'package:app/core/engine_result.dart';
import 'package:app/core/eval_context.dart';
import 'package:app/core/eval_types.dart';
import 'package:app/theme/theme_provider.dart';
import 'package:app/widgets/app_page.dart';
import 'package:app/widgets/common.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// 2D function plotter for f(x) and optional g(x), with zoom and root finding.
class GraphPlotterPage extends StatefulWidget {
  const GraphPlotterPage({super.key});

  @override
  State<GraphPlotterPage> createState() => _GraphPlotterPageState();
}

class _GraphPlotterPageState extends State<GraphPlotterPage> {
  final _engine = EvaluationEngine();
  final _fx = TextEditingController(text: 'sin(x)');
  final _gx = TextEditingController(text: '');
  double _xMin = -10;
  double _xMax = 10;

  @override
  void dispose() {
    _fx.dispose();
    _gx.dispose();
    super.dispose();
  }

  List<Offset?> _sample(String expr, int steps) {
    final trimmed = expr.trim();
    if (trimmed.isEmpty) return const [];
    final points = <Offset?>[];
    final dx = (_xMax - _xMin) / steps;
    for (var i = 0; i <= steps; i++) {
      final x = _xMin + i * dx;
      final res = _engine.evaluate(
        trimmed,
        EvalContext(variables: {'x': NumberValue(x)}),
        updateAns: false,
      );
      if (res case EngineSuccess(value: NumberValue(:final value))) {
        points.add(
          value.isFinite && value.abs() < 1e6 ? Offset(x, value) : null,
        );
      } else {
        points.add(null);
      }
    }
    return points;
  }

  List<double> _findRoots(List<Offset?> pts) {
    final roots = <double>[];
    for (var i = 1; i < pts.length; i++) {
      final a = pts[i - 1];
      final b = pts[i];
      if (a == null || b == null) continue;
      if (a.dy == 0) {
        roots.add(a.dx);
      } else if (a.dy * b.dy < 0) {
        // Linear interpolation for the sign-change root.
        final t = a.dy.abs() / (a.dy.abs() + b.dy.abs());
        roots.add(a.dx + t * (b.dx - a.dx));
      }
    }
    return roots;
  }

  void _zoom(double factor) {
    final center = (_xMin + _xMax) / 2;
    final half = ((_xMax - _xMin) / 2 * factor).clamp(0.5, 1000.0);
    setState(() {
      _xMin = center - half;
      _xMax = center + half;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().currentTheme;
    final fPts = _sample(_fx.text, 200);
    final gPts = _sample(_gx.text, 200);
    final roots = _findRoots(fPts);

    return AppPage(
      title: 'Graph Plotter',
      child: Gaps([
        SectionCard(
          title: 'Functions',
          child: Gaps([
            TextField(
              controller: _fx,
              decoration: const InputDecoration(
                labelText: 'f(x)',
                hintText: 'e.g. sin(x), x^2 - 4',
              ),
              onChanged: (_) => setState(() {}),
            ),
            TextField(
              controller: _gx,
              decoration: const InputDecoration(
                labelText: 'g(x) (optional)',
                hintText: 'e.g. cos(x)',
              ),
              onChanged: (_) => setState(() {}),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'x ∈ [${_xMin.toStringAsFixed(1)}, ${_xMax.toStringAsFixed(1)}]',
                  style: TextStyle(color: theme.muted),
                ),
                OutlinedButton(
                  onPressed: () => _zoom(0.5),
                  child: const Text('Zoom in'),
                ),
                OutlinedButton(
                  onPressed: () => _zoom(2),
                  child: const Text('Zoom out'),
                ),
                OutlinedButton(
                  onPressed: () => setState(() {
                    _xMin = -10;
                    _xMax = 10;
                  }),
                  child: const Text('Reset'),
                ),
              ],
            ),
          ]),
        ),
        SectionCard(
          title: 'Plot',
          child: SizedBox(
            height: 260,
            width: double.infinity,
            child: CustomPaint(
              painter: _GraphPainter(
                fPts: fPts,
                gPts: gPts,
                xMin: _xMin,
                xMax: _xMax,
                axisColor: theme.muted,
                fColor: theme.primary,
                gColor: theme.accent,
              ),
            ),
          ),
        ),
        if (roots.isNotEmpty)
          ResultCard(
            roots.take(8).map((r) => r.toStringAsFixed(3)).join(', '),
            title: 'Approximate roots of f(x)',
          ),
      ]),
    );
  }
}

class _GraphPainter extends CustomPainter {
  final List<Offset?> fPts;
  final List<Offset?> gPts;
  final double xMin;
  final double xMax;
  final Color axisColor;
  final Color fColor;
  final Color gColor;

  _GraphPainter({
    required this.fPts,
    required this.gPts,
    required this.xMin,
    required this.xMax,
    required this.axisColor,
    required this.fColor,
    required this.gColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final allY = [
      for (final p in [...fPts, ...gPts])
        if (p != null) p.dy,
    ];
    var yMin = allY.isEmpty ? -5.0 : allY.reduce((a, b) => a < b ? a : b);
    var yMax = allY.isEmpty ? 5.0 : allY.reduce((a, b) => a > b ? a : b);
    if ((yMax - yMin).abs() < 1e-6) {
      yMin -= 1;
      yMax += 1;
    } else {
      final pad = (yMax - yMin) * 0.1;
      yMin -= pad;
      yMax += pad;
    }

    Offset toCanvas(Offset p) => Offset(
      (p.dx - xMin) / (xMax - xMin) * size.width,
      size.height - (p.dy - yMin) / (yMax - yMin) * size.height,
    );

    final axisPaint = Paint()
      ..color = axisColor.withValues(alpha: 0.4)
      ..strokeWidth = 1;
    if (yMin <= 0 && yMax >= 0) {
      final y0 = toCanvas(Offset(xMin, 0)).dy;
      canvas.drawLine(Offset(0, y0), Offset(size.width, y0), axisPaint);
    }
    if (xMin <= 0 && xMax >= 0) {
      final x0 = toCanvas(Offset(0, yMin)).dx;
      canvas.drawLine(Offset(x0, 0), Offset(x0, size.height), axisPaint);
    }

    void drawCurve(List<Offset?> pts, Color color) {
      final paint = Paint()
        ..color = color
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke;
      final path = Path();
      var started = false;
      for (final p in pts) {
        if (p == null) {
          started = false;
          continue;
        }
        final c = toCanvas(p);
        if (!started) {
          path.moveTo(c.dx, c.dy);
          started = true;
        } else {
          path.lineTo(c.dx, c.dy);
        }
      }
      canvas.drawPath(path, paint);
    }

    drawCurve(fPts, fColor);
    drawCurve(gPts, gColor);
  }

  @override
  bool shouldRepaint(covariant _GraphPainter oldDelegate) => true;
}
