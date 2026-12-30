import 'package:app/services/app_settings_service.dart';
import 'package:app/theme/theme_provider.dart';
import 'package:app/widgets/scientific_calculator_page/casio_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

/// Types into [controller] with only the digits that exist in base [radix].
class BaseNKeypad extends StatelessWidget {
  static const _keyHeight = 52.0;

  /// Rows of keys. A `0` fills the space that is left in its row.
  static const _layouts = {
    2: ['0 1 ± AC DEL'],
    8: ['4 5 6 7', '0 1 2 3', '± AC DEL'],
    10: ['7 8 9 DEL', '4 5 6 AC', '1 2 3 ±', '0'],
    16: ['A 7 8 9 DEL', 'B 4 5 6 AC', 'C 1 2 3 ±', 'D E F 0'],
  };

  final int radix;
  final TextEditingController controller;

  const BaseNKeypad({super.key, required this.radix, required this.controller});

  @override
  Widget build(BuildContext context) {
    final rows = [for (final row in _layouts[radix]!) row.split(' ')];
    final columns = rows.first.length;
    return Column(
      spacing: 6,
      children: [
        for (final row in rows)
          SizedBox(
            height: _keyHeight,
            child: Row(
              spacing: 6,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final label in row)
                  Expanded(
                    flex: label == '0' ? columns - row.length + 1 : 1,
                    child: _key(context, label),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _key(BuildContext context, String label) {
    final theme = context.watch<ThemeProvider>().currentTheme;
    final color = switch (label) {
      'AC' || 'DEL' => theme.buttonSpecial,
      '±' => theme.buttonOperator,
      _ when label.compareTo('A') >= 0 => theme.buttonFunction,
      _ => theme.buttonNumber,
    };
    return CasioButton(
      key: ValueKey('base key $label'),
      label: label,
      baseColor: color,
      textColor: theme.primaryTextColor,
      onPressed: () => _press(context, label),
      onLongPress: label == 'DEL' ? controller.clear : null,
    );
  }

  void _press(BuildContext context, String label) {
    final input = context.read<AppSettingsService>().settings.input;
    if (input.vibrationOnPress) HapticFeedback.lightImpact();
    if (input.keyClickSound) SystemSound.play(SystemSoundType.click);
    switch (label) {
      case 'AC':
        controller.clear();
      case '±':
        final text = controller.text;
        final isNegative = text.startsWith('-');
        final cursor = controller.selection.end;
        final changed = isNegative ? text.substring(1) : '-$text';
        controller.value = TextEditingValue(
          text: changed,
          selection: TextSelection.collapsed(
            offset: cursor < 0
                ? changed.length
                : (cursor + (isNegative ? -1 : 1)).clamp(0, changed.length),
          ),
        );
      case 'DEL':
        _replace('');
      default:
        _replace(label);
    }
  }

  /// Puts [text] in place of the selection, or at the cursor. Without either
  /// it goes to the end. An empty [text] deletes, as backspace does.
  void _replace(String text) {
    final old = controller.text;
    final selection = controller.selection;
    var start = selection.isValid ? selection.start : old.length;
    final end = selection.isValid ? selection.end : old.length;
    if (text.isEmpty && start == end && start > 0) start--;
    controller.value = TextEditingValue(
      text: old.replaceRange(start, end, text),
      selection: TextSelection.collapsed(offset: start + text.length),
    );
  }
}
