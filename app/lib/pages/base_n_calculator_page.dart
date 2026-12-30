import 'package:app/core/eval_context.dart';
import 'package:app/services/app_settings_service.dart';
import 'package:app/theme/theme_provider.dart';
import 'package:app/widgets/app_page.dart';
import 'package:app/widgets/base_n_keypad.dart';
import 'package:app/widgets/common.dart';
import 'package:app/widgets/themed_card.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// A number system the converter supports.
enum NumberBase {
  binary(2, 'Binary', '0-1', '0b'),
  octal(8, 'Octal', '0-7', '0o'),
  decimal(10, 'Decimal', '0-9', ''),
  hexadecimal(16, 'Hexadecimal', '0-9, A-F', '0x');

  final int radix;
  final String label;
  final String digits;

  /// Optional marker in front of a number, as used in programming.
  final String prefix;

  const NumberBase(this.radix, this.label, this.digits, this.prefix);

  /// Reads a whole number of any size; null when [text] is not valid here.
  BigInt? parse(String text) {
    var digits = text.replaceAll(RegExp(r'[\s_]'), '').toLowerCase();
    final isNegative = digits.startsWith('-');
    if (isNegative) digits = digits.substring(1);
    if (prefix.isNotEmpty && digits.startsWith(prefix)) {
      digits = digits.substring(prefix.length);
    }
    // BigInt accepts a second sign, which is not a valid number here.
    if (!RegExp(r'^[0-9a-f]+$').hasMatch(digits)) return null;
    final value = BigInt.tryParse(digits, radix: radix);
    return value == null || !isNegative ? value : -value;
  }

  String format(BigInt value) => value.toRadixString(radix).toUpperCase();
}

class BaseNCalculatorPage extends StatefulWidget {
  const BaseNCalculatorPage({super.key});

  @override
  State<BaseNCalculatorPage> createState() => _BaseNCalculatorPageState();
}

class _BaseNCalculatorPageState extends State<BaseNCalculatorPage> {
  final _input = TextEditingController();
  late NumberBase _from = switch (context
      .read<AppSettingsService>()
      .settings
      .calculator
      .defaultBaseMode) {
    BaseMode.binary => NumberBase.binary,
    BaseMode.octal => NumberBase.octal,
    BaseMode.decimal => NumberBase.decimal,
    BaseMode.hexadecimal => NumberBase.hexadecimal,
  };

  @override
  void initState() {
    super.initState();
    _input.addListener(() => setState(() {}));
  }

  /// Changes the base and rewrites the number in it, so it keeps its value.
  void _setBase(NumberBase base) {
    final value = _from.parse(_input.text);
    _from = base;
    if (value != null) _input.text = base.format(value);
    setState(() {});
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().currentTheme;
    final isEmpty = _input.text.trim().isEmpty;
    final value = _from.parse(_input.text);

    return AppPage(
      title: 'Base-N Converter',
      child: TwoPane(
        first: [
          ThemedCard(
            child: Gaps([
              DropdownButtonFormField<NumberBase>(
                initialValue: _from,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'From'),
                items: [
                  for (final base in NumberBase.values)
                    DropdownMenuItem(
                      value: base,
                      child: Text('${base.label} (${base.radix})'),
                    ),
                ],
                onChanged: (base) => _setBase(base!),
              ),
              TextField(
                controller: _input,
                // The keypad below types; a hardware keyboard still works.
                keyboardType: TextInputType.none,
                autocorrect: false,
                enableSuggestions: false,
                style: const TextStyle(fontSize: 18, fontFamily: 'monospace'),
                decoration: InputDecoration(
                  labelText: 'Number',
                  helperText: 'Digits ${_from.digits}',
                  suffixIcon: isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.clear),
                          tooltip: 'Clear',
                          onPressed: _input.clear,
                        ),
                ),
              ),
              BaseNKeypad(radix: _from.radix, controller: _input),
            ]),
          ),
          if (!isEmpty && value == null)
            ResultCard.error('Not a whole ${_from.label.toLowerCase()} number'),
        ],
        second: [
          SectionCard(
            title: 'Result',
            child: Gaps([
              for (final base in NumberBase.values)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${base.label} (base ${base.radix})',
                      style: TextStyle(fontSize: 12, color: theme.muted),
                    ),
                    SelectableText(
                      value == null ? '–' : base.format(value),
                      key: ValueKey('base ${base.radix}'),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
            ]),
          ),
        ],
      ),
    );
  }
}
