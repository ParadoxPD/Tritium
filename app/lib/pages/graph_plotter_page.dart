import 'package:app/core/engine.dart';
import 'package:app/core/engine_result.dart';
import 'package:app/core/eval_context.dart';
import 'package:app/core/eval_types.dart';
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
  static const _initialHalfWidth = 10.0;
  static const _maxShown = 8;

  final _f = TextEditingController(text: 'sin(x)');
  final _g = TextEditingController();
  double _center = 0;
  double _halfWidth = _initialHalfWidth;

  // Computed only when an input changes, because sampling is the slow part.
  List<PlotPoint?> _fCurve = const [];
  List<PlotPoint?> _gCurve = const [];
  List<double> _roots = const [];
  List<double> _intersections = const [];

  double get _from => _center - _halfWidth;
  double get _to => _center + _halfWidth;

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
    final (f, g) = (_function(_f.text), _function(_g.text));
    _fCurve = f == null ? const [] : sampleCurve(f, _from, _to);
    _gCurve = g == null ? const [] : sampleCurve(g, _from, _to);
    _roots = f == null ? const [] : findRoots(f, _fCurve);
    _intersections = const [];
    if (f != null && g != null) {
      double? difference(double x) {
        final (a, b) = (f(x), g(x));
        return a == null || b == null ? null : a - b;
      }

      _intersections = findRoots(
        difference,
        sampleCurve(difference, _from, _to),
      );
    }
  }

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

  void _show({double? center, double? halfWidth}) => setState(() {
    _center = center ?? _center;
    _halfWidth = (halfWidth ?? _halfWidth).clamp(0.01, 10000);
    _compute();
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().currentTheme;
    return ModePage(
      title: 'Graph Plotter',
      child: TwoPane(
        first: [
          SectionCard(
            title: 'Functions',
            child: Gaps([_formulaField('f(x)', _f), _formulaField('g(x)', _g)]),
          ),
          if (_roots.isNotEmpty)
            ResultCard(_list(_roots), title: 'f(x) = 0 at x ='),
          if (_intersections.isNotEmpty)
            ResultCard(_list(_intersections), title: 'f(x) = g(x) at x ='),
        ],
        second: [
          SectionCard(
            title: 'Graph',
            child: Gaps([
              FunctionGraph(
                curves: [(_fCurve, theme.primary), (_gCurve, theme.accent)],
                from: _from,
                to: _to,
                axisColor: theme.muted,
              ),
              Text(
                'x from ${formatNumber(_from)} to ${formatNumber(_to)}',
                key: const ValueKey('graph range'),
                textAlign: TextAlign.center,
                style: TextStyle(color: theme.muted),
              ),
              _controls(),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _formulaField(String label, TextEditingController controller) =>
      TextField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          hintText: 'x^2 - 4',
          errorText: _errorIn(controller.text),
        ),
        onChanged: (_) => _show(),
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
          () => _show(center: _center - _halfWidth / 2),
        ),
        button(
          Icons.zoom_in,
          'Zoom in',
          () => _show(halfWidth: _halfWidth / 2),
        ),
        button(
          Icons.restart_alt,
          'Reset view',
          () => _show(center: 0, halfWidth: _initialHalfWidth),
        ),
        button(
          Icons.zoom_out,
          'Zoom out',
          () => _show(halfWidth: _halfWidth * 2),
        ),
        button(
          Icons.chevron_right,
          'Move right',
          () => _show(center: _center + _halfWidth / 2),
        ),
      ],
    );
  }

  static String _list(List<double> values) {
    final shown = values
        .take(_maxShown)
        .map((x) => formatNumber(double.parse(x.toStringAsFixed(6))))
        .join(', ');
    return values.length > _maxShown ? '$shown, …' : shown;
  }
}
