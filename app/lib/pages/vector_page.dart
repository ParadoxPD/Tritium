import 'package:app/core/engine.dart';
import 'package:app/core/engine_result.dart';
import 'package:app/core/eval_context.dart';
import 'package:app/core/eval_types.dart';
import 'package:app/services/app_settings_service.dart';
import 'package:app/widgets/common.dart';
import 'package:app/widgets/themed_card.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Operations offered, as (label, engine formula). The inputs are bound to A,
/// B and k.
const _operations = [
  ('A + B', 'A + B'),
  ('A - B', 'A - B'),
  ('k × A', 'k * A'),
  ('A · B', 'dot(A, B)'),
  ('A × B', 'cross(A, B)'),
  ('|A|', 'norm(A)'),
  ('|B|', 'norm(B)'),
  ('Unit vector of A', 'unit(A)'),
  ('Angle(A, B)', 'angle(A, B)'),
];

/// Calculations with two vectors in 2D or 3D.
class VectorPage extends StatefulWidget {
  const VectorPage({super.key});

  @override
  State<VectorPage> createState() => _VectorPageState();
}

class _VectorPageState extends State<VectorPage> {
  static const _axes = ['x', 'y', 'z'];

  final _a = List.generate(3, (_) => TextEditingController());
  final _b = List.generate(3, (_) => TextEditingController());
  final _k = TextEditingController(text: '2');
  int _dimension = 3;
  String? _title;
  String? _result;
  String? _error;

  @override
  void dispose() {
    for (final controller in [..._a, ..._b, _k]) {
      controller.dispose();
    }
    super.dispose();
  }

  double _read(TextEditingController controller, String name) {
    if (controller.text.trim().isEmpty) return 0;
    return parseNumber(controller.text) ?? (throw '$name is not a number');
  }

  VectorValue _vector(String name, List<TextEditingController> fields) =>
      VectorValue([
        for (var i = 0; i < _dimension; i++)
          _read(fields[i], '${_axes[i]} of $name'),
      ]);

  void _run(String label, String formula) {
    FocusScope.of(context).unfocus();
    final settings = context.read<AppSettingsService>().settings;
    setState(() {
      _title = label;
      _result = _error = null;
      try {
        final outcome = context.read<EvaluationEngine>().evaluate(
          formula,
          EvalContext(
            variables: {
              'A': _vector('A', _a),
              'B': _vector('B', _b),
              'k': NumberValue(_read(_k, 'k')),
            },
            angleMode: settings.calculator.defaultAngleMode,
          ),
          updateAns: false,
        );
        switch (outcome) {
          case EngineSuccess(:final value):
            final unit = !formula.startsWith('angle')
                ? ''
                : settings.calculator.defaultAngleMode == AngleMode.degrees
                ? '°'
                : ' rad';
            _result = '${value.toDisplayString(settings.numberFormat)}$unit';
          case EngineError(:final message):
            _error = message;
        }
      } on String catch (message) {
        _error = message;
      }
    });
  }

  @override
  Widget build(BuildContext context) => ModePage(
    title: 'Vector Calculator',
    child: TwoPane(
      first: [
        ThemedCard(
          child: Gaps([
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 2, label: Text('2D')),
                ButtonSegment(value: 3, label: Text('3D')),
              ],
              selected: {_dimension},
              onSelectionChanged: (s) => setState(() {
                _dimension = s.first;
                _result = _error = null;
              }),
            ),
            _fields('A', _a),
            _fields('B', _b),
            NumberField(controller: _k, label: 'Scalar k'),
          ]),
        ),
      ],
      second: [
        SectionCard(
          title: 'Operations',
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (label, formula) in _operations)
                ActionChip(
                  label: Text(label),
                  onPressed: () => _run(label, formula),
                ),
            ],
          ),
        ),
        if (_error != null) ResultCard.error(_error!),
        if (_result != null) ResultCard(_result!, title: _title!),
      ],
    ),
  );

  Widget _fields(String name, List<TextEditingController> controllers) => Row(
    spacing: 8,
    children: [
      Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
      for (var i = 0; i < _dimension; i++)
        Expanded(
          child: NumberField(controller: controllers[i], label: _axes[i]),
        ),
    ],
  );
}
