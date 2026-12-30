import 'package:app/core/engine.dart';
import 'package:app/core/engine_result.dart';
import 'package:app/core/eval_context.dart';
import 'package:app/core/eval_types.dart';
import 'package:app/core/math/calculus.dart';
import 'package:app/core/number_format.dart';
import 'package:app/services/app_settings_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

enum CalculusOperation {
  integral('Integral', ['Lower limit', 'Upper limit']),
  derivative('Derivative', ['At x =']),
  sum('Sum', ['From x =', 'To x =']);

  final String title;

  /// Labels of the inputs besides the function itself.
  final List<String> bounds;

  const CalculusOperation(this.title, this.bounds);
}

/// Asks for a function of X and its limits, and computes the operation.
///
/// Closes with the result as text when the user chooses to insert it.
class CalculusDialog extends StatefulWidget {
  final CalculusOperation operation;

  const CalculusDialog({super.key, required this.operation});

  @override
  State<CalculusDialog> createState() => _CalculusDialogState();
}

class _CalculusDialogState extends State<CalculusDialog> {
  final _function = TextEditingController();
  late final _bounds = [
    for (final _ in widget.operation.bounds) TextEditingController(),
  ];
  double? _result;
  String? _error;

  @override
  void dispose() {
    _function.dispose();
    for (final controller in _bounds) {
      controller.dispose();
    }
    super.dispose();
  }

  EngineResult _evaluate(String text, [double? x]) =>
      context.read<EvaluationEngine>().evaluate(
        text,
        EvalContext(
          angleMode: context
              .read<AppSettingsService>()
              .settings
              .calculator
              .defaultAngleMode,
          variables: x == null
              ? const {}
              : {'X': NumberValue(x), 'x': NumberValue(x)},
        ),
        updateAns: false,
      );

  double _number(TextEditingController controller, String label) {
    if (controller.text.trim().isEmpty) throw '$label is empty';
    return switch (_evaluate(controller.text)) {
      EngineSuccess(value: NumberValue(:final value)) => value,
      EngineError(:final message) => throw '$label: $message',
      _ => throw '$label must be a number',
    };
  }

  double _compute() {
    if (_function.text.trim().isEmpty) throw 'Enter a function of X';
    final [first, ...rest] = [
      for (var i = 0; i < _bounds.length; i++)
        _number(_bounds[i], widget.operation.bounds[i]),
    ];
    // Report mistakes such as an unknown name; a point where the function is
    // merely undefined is left to the numerical method.
    if (_evaluate(_function.text, first) case EngineError(
      :final type,
      :final message,
    ) when !type.dependsOnValues) {
      throw message;
    }

    double f(double x) => switch (_evaluate(_function.text, x)) {
      EngineSuccess(value: NumberValue(:final value)) => value,
      _ => double.nan,
    };
    final result = switch (widget.operation) {
      CalculusOperation.integral => integrate(f, first, rest.single),
      CalculusOperation.derivative => differentiate(f, first),
      CalculusOperation.sum => _sum(f, first, rest.single),
    };
    if (!result.isFinite) {
      throw 'The ${widget.operation.title.toLowerCase()} is undefined here';
    }
    return result;
  }

  double _sum(RealFunction f, double from, double to) {
    if (from % 1 != 0 || to % 1 != 0) throw 'The limits must be whole numbers';
    if (to < from) throw 'The upper limit must not be below the lower one';
    if (to - from >= 10000) throw 'At most 10000 terms are supported';
    return summation(f, from.toInt(), to.toInt());
  }

  void _run() => setState(() {
    _result = _error = null;
    try {
      _result = _compute();
    } on String catch (message) {
      _error = message;
    }
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final result = _result;
    return AlertDialog(
      title: Text(widget.operation.title),
      content: SizedBox(
        width: 360,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            spacing: 12,
            children: [
              const SizedBox.shrink(), // Room for the first floating label.
              TextField(
                controller: _function,
                decoration: const InputDecoration(
                  labelText: 'f(X)',
                  hintText: 'X^2 + 1',
                ),
              ),
              for (var i = 0; i < _bounds.length; i++)
                TextField(
                  controller: _bounds[i],
                  decoration: InputDecoration(
                    labelText: widget.operation.bounds[i],
                  ),
                  onSubmitted: (_) => _run(),
                ),
              if (_error != null)
                Text(_error!, style: TextStyle(color: colors.error)),
              if (result != null)
                SelectableText(
                  '= ${formatNumber(result, context.read<AppSettingsService>().settings.numberFormat)}',
                  style: const TextStyle(fontSize: 22),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
        if (result != null)
          TextButton(
            // Full precision, without separators the engine cannot read.
            onPressed: () => Navigator.pop(
              context,
              result < 0 ? '(${formatNumber(result)})' : formatNumber(result),
            ),
            child: const Text('Insert'),
          ),
        FilledButton(onPressed: _run, child: const Text('Calculate')),
      ],
    );
  }
}
