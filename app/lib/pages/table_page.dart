import 'dart:math' as math;

import 'package:app/core/engine.dart';
import 'package:app/core/engine_result.dart';
import 'package:app/core/eval_context.dart';
import 'package:app/core/eval_types.dart';
import 'package:app/core/number_format.dart';
import 'package:app/services/app_settings_service.dart';
import 'package:app/widgets/common.dart';
import 'package:app/widgets/themed_card.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Lists the values of one or two functions over a range.
class TablePage extends StatefulWidget {
  const TablePage({super.key});

  @override
  State<TablePage> createState() => _TablePageState();
}

class _TablePageState extends State<TablePage> {
  static const _maxRows = 1000;

  final _f = TextEditingController();
  final _g = TextEditingController();
  final _start = TextEditingController(text: '0');
  final _end = TextEditingController(text: '10');
  final _step = TextEditingController(text: '1');

  bool _useG = false;

  /// Each row holds x, f(x) and possibly g(x); null where undefined.
  List<List<double?>> _rows = [];
  String? _error;

  @override
  void dispose() {
    for (final controller in [_f, _g, _start, _end, _step]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _generate() {
    FocusScope.of(context).unfocus();
    setState(() {
      _rows = [];
      _error = null;
      try {
        _rows = _compute();
      } on String catch (message) {
        _error = message;
      }
    });
  }

  List<List<double?>> _compute() {
    final functions = [
      ('f(x)', _f.text.trim()),
      if (_useG) ('g(x)', _g.text.trim()),
    ];
    for (final (name, text) in functions) {
      if (text.isEmpty) throw 'Enter $name';
    }
    final start = parseNumber(_start.text) ?? (throw 'Start is not a number');
    final end = parseNumber(_end.text) ?? (throw 'End is not a number');
    final step = parseNumber(_step.text) ?? (throw 'Step is not a number');
    if (step == 0) throw 'Step must not be 0';
    // The small allowance keeps the last row when 1/0.1 is just below 10.
    final steps = (end - start) / step + 1e-9;
    if (steps < 0) throw 'The step leads away from the end value';
    if (steps >= _maxRows) throw 'At most $_maxRows rows are supported';

    return [
      for (var i = 0; i <= steps.floor(); i++)
        _row(functions, start + i * step), // Adding up steps would drift.
    ];
  }

  List<double?> _row(List<(String, String)> functions, double x) {
    // 3 * 0.1 is 0.30000000000000004; use the number the user means.
    final exact = double.parse(x.toStringAsPrecision(14));
    return [
      exact,
      for (final (name, text) in functions) _evaluate(name, text, exact),
    ];
  }

  double? _evaluate(String name, String text, double x) {
    final result = context.read<EvaluationEngine>().evaluate(
      text,
      EvalContext(
        variables: {'x': NumberValue(x), 'X': NumberValue(x)},
        angleMode: context
            .read<AppSettingsService>()
            .settings
            .calculator
            .defaultAngleMode,
      ),
      updateAns: false,
    );
    return switch (result) {
      EngineSuccess(:final value) => value.toDouble(),
      EngineError(:final type) when type.dependsOnValues => null,
      EngineError(:final message) => throw '$name: $message',
    };
  }

  @override
  Widget build(BuildContext context) => ModePage(
    title: 'Table Generator',
    child: TwoPane(
      first: [
        ThemedCard(
          child: Gaps([
            _function(_f, 'f(x)', 'x^2 + 1'),
            SwitchListTile(
              title: const Text('Two functions'),
              contentPadding: EdgeInsets.zero,
              value: _useG,
              onChanged: (on) => setState(() {
                _useG = on;
                _rows = []; // The old rows have a different number of columns.
              }),
            ),
            if (_useG) _function(_g, 'g(x)', '2x'),
            Row(
              spacing: 8,
              children: [
                for (final (label, controller) in [
                  ('Start', _start),
                  ('End', _end),
                  ('Step', _step),
                ])
                  Expanded(
                    child: NumberField(
                      controller: controller,
                      label: label,
                      onSubmitted: _generate,
                    ),
                  ),
              ],
            ),
            FilledButton.icon(
              onPressed: _generate,
              icon: const Icon(Icons.table_chart),
              label: const Text('GENERATE TABLE'),
            ),
          ]),
        ),
      ],
      second: [
        if (_error != null) ResultCard.error(_error!),
        if (_rows.isNotEmpty) _table(),
      ],
    ),
  );

  Widget _function(TextEditingController c, String label, String hint) =>
      TextField(
        controller: c,
        style: const TextStyle(fontFamily: 'monospace'),
        decoration: InputDecoration(labelText: label, hintText: hint),
        onSubmitted: (_) => _generate(),
      );

  Widget _table() {
    final format = context.watch<AppSettingsService>().settings.numberFormat;

    Widget row(List<String> cells, {bool isHeader = false}) => Row(
      children: [
        for (final cell in cells)
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                cell,
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontWeight: isHeader ? FontWeight.bold : null,
                ),
              ),
            ),
          ),
      ],
    );

    const rowHeight = 36.0;
    return ThemedCard(
      padding: const EdgeInsets.all(8),
      child: Column(
        children: [
          SizedBox(
            height: rowHeight,
            child: row(['x', 'f(x)', if (_useG) 'g(x)'], isHeader: true),
          ),
          const Divider(height: 1),
          SizedBox(
            height: math.min(_rows.length * rowHeight, 480),
            // Lazy, because a table can have a thousand rows.
            child: ListView.builder(
              primary: false,
              itemExtent: rowHeight,
              itemCount: _rows.length,
              itemBuilder: (_, i) => row([
                for (final value in _rows[i])
                  value == null ? 'undefined' : formatNumber(value, format),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}
