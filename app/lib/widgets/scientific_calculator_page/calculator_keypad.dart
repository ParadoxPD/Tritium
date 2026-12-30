import 'dart:math' as math;

import 'package:app/state/calculator_keys.dart';
import 'package:app/state/calculator_state.dart';
import 'package:app/theme/accessible_theme.dart';
import 'package:app/theme/theme_provider.dart';
import 'package:app/widgets/scientific_calculator_page/casio_button.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// The grid of calculator keys, sized to fit the space it is given.
class CalculatorKeypad extends StatelessWidget {
  static const _gap = 6.0;
  static const _minKeyHeight = 36.0;
  static const _maxKeyHeight = 88.0;

  /// Keys wider than this look stretched.
  static const _maxWidth = 760.0;

  /// Shown instead of the keys of the current keypad mode.
  final List<CalculatorKey>? keys;

  final ValueChanged<CalculatorKey> onPressed;
  final ValueChanged<CalculatorKey>? onLongPress;

  const CalculatorKeypad({
    super.key,
    this.keys,
    required this.onPressed,
    this.onLongPress,
  });

  static List<CalculatorKey> _keys(CalculatorState state) =>
      state.uiMode == CalculatorUIMode.basic
      ? basicKeys
      : scientificKeys(hyp: state.isHyp);

  /// Height the keypad would like at [width]: roughly square keys on a phone,
  /// wider ones on a tablet. [scale] is the button size setting.
  static double preferredHeight(
    CalculatorState state,
    double width, {
    double scale = 1,
  }) {
    final rows = _keys(state).length ~/ keyColumns;
    final keyWidth = math.min(width, _maxWidth) / keyColumns;
    final keyHeight = (keyWidth * scale).clamp(
      _minKeyHeight,
      _maxKeyHeight * scale,
    );
    return rows * keyHeight + _gap;
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CalculatorState>();
    final theme = context.watch<ThemeProvider>().currentTheme;
    final keys = this.keys ?? _keys(state);
    final rows = keys.length ~/ keyColumns;

    Widget button(CalculatorKey key) {
      final color = switch (key.kind) {
        KeyKind.number => theme.buttonNumber,
        KeyKind.operator => theme.buttonOperator,
        KeyKind.function => theme.buttonFunction,
        KeyKind.control => theme.buttonSpecial,
      };
      final enabled = state.isEnabled(key);
      return CasioButton(
        key: ValueKey('key ${key.label}'),
        label: key.label,
        shiftLabel: key.shift,
        alphaLabel: key.alpha,
        isActiveShift: state.isShift,
        isActiveAlpha: state.isAlpha,
        textColor: theme.primaryTextColor,
        baseColor: color,
        shiftColor: theme.shiftColor(color),
        alphaColor: theme.alphaColor(color),
        // High contrast and color-blind themes keep the labels strong.
        hintOpacity: theme is AccessibleTheme ? 0.9 : 0.55,
        onPressed: enabled ? () => onPressed(key) : null,
        onLongPress: enabled && onLongPress != null
            ? () => onLongPress!(key)
            : null,
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxWidth),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final height = math.max(
              constraints.maxHeight,
              rows * _minKeyHeight + _gap,
            );
            // Scrolls only when the keys would become too small to tap.
            return SingleChildScrollView(
              child: SizedBox(
                height: height,
                child: Padding(
                  padding: const EdgeInsets.all(_gap / 2),
                  child: Column(
                    children: [
                      for (var row = 0; row < rows; row++)
                        Expanded(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (final key
                                  in keys
                                      .skip(row * keyColumns)
                                      .take(keyColumns))
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.all(_gap / 2),
                                    child: button(key),
                                  ),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
