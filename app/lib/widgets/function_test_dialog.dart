import 'package:app/core/engine_result.dart';
import 'package:app/core/eval_types.dart';
import 'package:app/models/custom_function.dart';
import 'package:app/services/app_settings_service.dart';
import 'package:app/services/function_service.dart';
import 'package:app/theme/theme_provider.dart';
import 'package:app/widgets/common.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Asks for a value of every parameter of [function] and shows the result.
class FunctionTestDialog extends StatefulWidget {
  final CustomFunction function;

  const FunctionTestDialog({super.key, required this.function});

  @override
  State<FunctionTestDialog> createState() => _FunctionTestDialogState();
}

class _FunctionTestDialogState extends State<FunctionTestDialog> {
  late final List<TextEditingController> _controllers;
  String? _result;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(
      widget.function.parameters.length,
      (_) => TextEditingController(),
    );
  }

  @override
  void dispose() {
    for (var controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _evaluate() {
    setState(() {
      _result = null;
      _error = null;
    });

    // Parse input values
    final values = <Value>[];
    for (var controller in _controllers) {
      final text = controller.text.trim();
      if (text.isEmpty) {
        setState(() => _error = 'Please fill all parameters');
        return;
      }

      final num = parseNumber(text);
      if (num == null) {
        setState(() => _error = 'Invalid number: $text');
        return;
      }

      values.add(NumberValue(num));
    }

    final settings = context.read<AppSettingsService>().settings;
    final result = context.read<FunctionService>().evaluateFunction(
      widget.function.name,
      values,
      angleMode: settings.calculator.defaultAngleMode,
    );
    setState(() {
      switch (result) {
        case EngineSuccess(:final value):
          _result = value.toDisplayString(settings.numberFormat);
        case EngineError(:final message):
          _error = message;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().currentTheme;

    return AlertDialog(
      backgroundColor: theme.surface,
      title: Text(
        'Test ${widget.function.name}',
        style: TextStyle(color: theme.foreground),
      ),
      scrollable: true,
      content: SizedBox(
        width: 300,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Formula display
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.background,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: theme.subtle),
              ),
              child: Text(
                widget.function.formula,
                style: TextStyle(
                  fontFamily: 'monospace',
                  color: theme.muted,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Parameter inputs
            ...List.generate(widget.function.parameters.length, (i) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TextField(
                  controller: _controllers[i],
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  style: TextStyle(color: theme.foreground),
                  decoration: InputDecoration(
                    labelText: widget.function.parameters[i],
                    labelStyle: TextStyle(color: theme.primary),
                    filled: true,
                    fillColor: theme.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onSubmitted: (_) => _evaluate(),
                ),
              );
            }),

            // Result or Error display
            if (_result != null) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.success.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: theme.success),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.check_circle,
                          color: theme.success,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Result:',
                            style: TextStyle(
                              color: theme.success,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _result!,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'monospace',
                        color: theme.foreground,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            if (_error != null) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.error.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: theme.error),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error_outline, color: theme.error, size: 16),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _error!,
                        style: TextStyle(color: theme.error, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Close', style: TextStyle(color: theme.muted)),
        ),
        ElevatedButton(
          onPressed: _evaluate,
          style: ElevatedButton.styleFrom(
            backgroundColor: theme.primary,
            foregroundColor: theme.background,
          ),
          child: const Text('Evaluate'),
        ),
      ],
    );
  }
}
