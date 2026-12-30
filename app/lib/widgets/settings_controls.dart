import 'dart:convert';

import 'package:app/widgets/themed_card.dart';
import 'package:flutter/material.dart';

/// A card with a heading for one group of settings.
class SettingsSection extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const SettingsSection({
    super.key,
    required this.title,
    required this.children,
  });

  @override
  Widget build(BuildContext context) => ThemedCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        ...children,
      ],
    ),
  );
}

/// A dropdown with all [values] of an enum.
class EnumSetting<T extends Enum> extends StatelessWidget {
  final String label;
  final T value;
  final List<T> values;
  final ValueChanged<T> onChanged;

  /// Text of a value; its name in the code by default.
  final String Function(T value)? describe;

  const EnumSetting({
    super.key,
    required this.label,
    required this.value,
    required this.values,
    required this.onChanged,
    this.describe,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: DropdownButtonFormField<T>(
      // The field keeps its first value; a new key makes it follow [value].
      key: ValueKey(value),
      isExpanded: true,
      initialValue: value,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final v in values)
          DropdownMenuItem(value: v, child: Text(describe?.call(v) ?? v.name)),
      ],
      onChanged: (v) => onChanged(v!),
    ),
  );
}

/// A slider with its name above it.
class SliderSetting extends StatelessWidget {
  final String title;
  final double value;
  final double min;
  final double max;
  final int divisions;

  /// Text shown while dragging.
  final String label;
  final ValueChanged<double> onChanged;

  const SliderSetting({
    super.key,
    required this.title,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.label,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title),
      Slider(
        value: value,
        min: min,
        max: max,
        divisions: divisions,
        label: label,
        onChanged: onChanged,
      ),
    ],
  );
}

/// Shows [json] in a readable form that can be selected and copied.
Future<void> showJsonDialog(BuildContext context, String title, String json) =>
    showDialog<void>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: SelectableText(
              const JsonEncoder.withIndent('  ').convert(jsonDecode(json)),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Close'),
          ),
        ],
      ),
    );

/// Asks for JSON to import; null when cancelled.
Future<String?> askForJson(BuildContext context, String title) {
  var text = '';
  return showDialog<String>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text(title),
      content: TextField(
        onChanged: (value) => text = value,
        maxLines: 8,
        decoration: const InputDecoration(
          hintText: 'Paste JSON',
          border: OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(dialog, text),
          child: const Text('Apply'),
        ),
      ],
    ),
  );
}

/// Whether the user agrees to [question].
Future<bool> askToConfirm(BuildContext context, String question) async =>
    await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        content: Text(question),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    ) ??
    false;

void showMessage(BuildContext context, String message) => ScaffoldMessenger.of(
  context,
).showSnackBar(SnackBar(content: Text(message)));
