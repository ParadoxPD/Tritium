import 'package:app/core/engine.dart';
import 'package:app/core/engine_result.dart';
import 'package:app/core/eval_context.dart';
import 'package:app/core/eval_types.dart';
import 'package:app/core/math/graph_view.dart';
import 'package:app/core/math/plot.dart';
import 'package:app/core/number_format.dart';
import 'package:app/services/app_settings_service.dart';
import 'package:app/services/function_service.dart';
import 'package:app/theme/theme_provider.dart';
import 'package:app/widgets/common.dart';
import 'package:app/widgets/function_graph.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Plots f(x) and optionally g(x), with their roots and intersections.
///
/// Formulas may use everything the calculator knows, including memory and the
/// user's functions, and follow its angle unit.
class GraphPlotterPage extends StatefulWidget {
  const GraphPlotterPage({super.key});

  @override
  State<GraphPlotterPage> createState() => _GraphPlotterPageState();
}

class _GraphPlotterPageState extends State<GraphPlotterPage> {
  static const _maxShown = 8;
  static const _samples = 300;

  final _f = TextEditingController(text: 'sin(x)');
  final _g = TextEditingController();
  GraphView _view = const GraphView();

  // Computed only when an input changes, because sampling is the slow part.
  List<GraphCurve> _curves = const [];
  List<PlotPoint> _roots = const [];
  List<PlotPoint> _intersections = const [];

  @override
  void initState() {
    super.initState();
    _compute();
  }

  @override
  void dispose() {
    _f.dispose();
    _g.dispose();
    super.dispose();
  }

  void _compute() {
    final theme = context.read<ThemeProvider>().currentTheme;
    final (f, g) = (_function(_f.text), _function(_g.text));
    GraphCurve curve(String name, PartialFunction f, Color color) => (
      name: name,
      f: f,
      points: sampleCurve(f, _view.left, _view.right, steps: _samples),
      color: color,
    );
    final fCurve = f == null ? null : curve('f(x)', f, theme.primary);
    final gCurve = g == null ? null : curve('g(x)', g, theme.accent);
    _curves = [?fCurve, ?gCurve];
    _roots = [
      if (fCurve != null)
        for (final x in findRoots(fCurve.f, fCurve.points)) (x: x, y: 0),
    ];
    _intersections = [
      if (fCurve != null && gCurve != null)
        for (final x in _crossings(fCurve, gCurve))
          if (fCurve.f(x) case final y?) (x: x, y: y),
    ];
  }

  /// Where the two curves meet: the roots of their difference.
  static List<double> _crossings(GraphCurve a, GraphCurve b) => findRoots(
    (x) => switch ((a.f(x), b.f(x))) {
      (final y1?, final y2?) => y1 - y2,
      _ => null,
    },
    [
      for (final (i, p) in a.points.indexed)
        if ((p, b.points[i]) case (final p?, final q?))
          (x: p.x, y: p.y - q.y)
        else
          null,
    ],
  );

  /// [formula] as a function of x; null when there is nothing to plot.
  PartialFunction? _function(String formula) {
    if (formula.trim().isEmpty || _errorIn(formula) != null) return null;
    final engine = context.read<EvaluationEngine>();
    final angleMode = context
        .read<AppSettingsService>()
        .settings
        .calculator
        .defaultAngleMode;
    return (x) => switch (engine.evaluate(
      formula,
      EvalContext(variables: {'x': NumberValue(x)}, angleMode: angleMode),
      updateAns: false,
    )) {
      EngineSuccess(:final value) => value.toDouble(),
      _ => null,
    };
  }

  String? _errorIn(String formula) => formula.trim().isEmpty
      ? null
      : context.read<FunctionService>().getValidationError(formula, ['x']);

  void _show(GraphView view) => setState(() {
    _view = view;
    _compute();
  });

  /// Chooses the height so that the curves fill the graph.
  void _fit() {
    final (:low, :high) = visibleRange([
      for (final curve in _curves)
        for (final point in curve.points) ?point?.y,
    ]);
    _show(_view.fittedTo(low, high));
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().currentTheme;
    return ModePage(
      title: 'Graph Plotter',
      child: TwoPane(
        first: [
          SectionCard(
            title: 'Graph',
            child: Gaps([
              FunctionGraph(
                curves: _curves,
                marks: [..._roots, ..._intersections],
                view: _view,
                onViewChanged: _show,
              ),
              Text(
                'x from ${_rangeText(_view.left)} to ${_rangeText(_view.right)}',
                key: const ValueKey('graph range'),
                textAlign: TextAlign.center,
                style: TextStyle(color: theme.muted),
              ),
              _controls(),
              Text(
                'Drag to read values. Use two fingers, or the mouse wheel, to '
                'zoom and move.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: theme.muted),
              ),
            ]),
          ),
        ],
        second: [
          SectionCard(
            title: 'Functions',
            child: Gaps([
              _formulaField('f(x)', _f, theme.primary),
              _formulaField('g(x)', _g, theme.accent),
            ]),
          ),
          if (_roots.isNotEmpty)
            ResultCard(_list(_roots), title: 'f(x) = 0 at x ='),
          if (_intersections.isNotEmpty)
            ResultCard(_list(_intersections), title: 'f(x) = g(x) at x ='),
        ],
      ),
    );
  }

  /// An end of the x-axis, rounded to what can be seen.
  String _rangeText(double x) => formatNumber(
    double.parse(axisLabel(x, niceInterval(2 * _view.halfWidth, 100))),
  );

  Widget _formulaField(
    String label,
    TextEditingController controller,
    Color color,
  ) => TextField(
    controller: controller,
    decoration: InputDecoration(
      labelText: label,
      hintText: 'x^2 - 4',
      errorText: _errorIn(controller.text),
      prefixIcon: Icon(Icons.show_chart, color: color),
    ),
    onChanged: (_) => _show(_view),
  );

  Widget _controls() {
    Widget button(IconData icon, String tooltip, VoidCallback onPressed) =>
        IconButton(icon: Icon(icon), tooltip: tooltip, onPressed: onPressed);
    return Wrap(
      alignment: WrapAlignment.center,
      children: [
        button(
          Icons.chevron_left,
          'Move left',
          () => _show(_view.movedBy(-_view.halfWidth / 2, 0)),
        ),
        button(Icons.zoom_in, 'Zoom in', () => _show(_view.zoomedBy(2))),
        button(Icons.restart_alt, 'Reset view', () => _show(const GraphView())),
        button(Icons.fit_screen, 'Fit height', _fit),
        button(Icons.zoom_out, 'Zoom out', () => _show(_view.zoomedBy(0.5))),
        button(
          Icons.chevron_right,
          'Move right',
          () => _show(_view.movedBy(_view.halfWidth / 2, 0)),
        ),
      ],
    );
  }

  static String _list(List<PlotPoint> values) {
    final shown = values
        .take(_maxShown)
        .map((p) => formatNumber(double.parse(p.x.toStringAsFixed(6))))
        .join(', ');
    return values.length > _maxShown ? '$shown, …' : shown;
  }
}
