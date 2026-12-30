import 'package:app/services/app_settings_service.dart';
import 'package:app/services/quick_access_service.dart';
import 'package:app/services/validation.dart';
import 'package:app/theme/theme_provider.dart';
import 'package:app/tools/tool.dart';
import 'package:app/widgets/common.dart';
import 'package:app/widgets/themed_card.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Opens [tool] and remembers it as recently used.
void openTool(BuildContext context, Tool tool) {
  context.read<QuickAccessService>().markUsed(tool.id);
  Navigator.push(
    context,
    MaterialPageRoute<void>(builder: (_) => ToolPage(tool: tool)),
  );
}

/// The form and results of any [Tool].
class ToolPage extends StatefulWidget {
  final Tool tool;

  const ToolPage({super.key, required this.tool});

  @override
  State<ToolPage> createState() => _ToolPageState();
}

class _ToolPageState extends State<ToolPage> {
  late final _controllers = [
    for (final field in widget.tool.fields)
      TextEditingController(
        text: field.kind == FieldKind.date
            ? Tool.formatDate(DateTime.now())
            : field.initial,
      ),
  ];
  Map<String, String>? _results;
  String? _error;

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _run() {
    FocusScope.of(context).unfocus();
    final settings = context.read<AppSettingsService>().settings;
    setState(() {
      _results = _error = null;
      try {
        _results = widget.tool.run(
          [for (final c in _controllers) c.text],
          format: settings.numberFormat,
          currency: settings.units.preferredCurrency,
        );
      } on ArgumentError catch (e) {
        _error = validationMessage(e);
      }
    });
  }

  Future<void> _pickDate(TextEditingController controller) async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime(2200),
    );
    if (date != null) controller.text = Tool.formatDate(date);
  }

  void _showHelp() {
    final fields = [
      for (final f in widget.tool.fields) '• ${f.label} (e.g. ${f.initial})',
    ].join('\n');
    showDialog<void>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(widget.tool.name),
        content: SingleChildScrollView(
          child: Text(
            'Category: ${widget.tool.category.name}\n\n'
            'Inputs:\n${fields.isEmpty ? 'None' : fields}',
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
  }

  @override
  Widget build(BuildContext context) {
    final isRandom = widget.tool.category == ToolCategory.random;
    return ModePage(
      title: widget.tool.name,
      actions: [
        IconButton(
          icon: const Icon(Icons.info_outline),
          tooltip: 'Tool help',
          onPressed: _showHelp,
        ),
      ],
      child: TwoPane(
        first: [
          if (_controllers.isNotEmpty)
            ThemedCard(
              child: Gaps([
                for (final (i, field) in widget.tool.fields.indexed)
                  _input(field, _controllers[i]),
              ]),
            ),
          FilledButton(
            onPressed: _run,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(isRandom ? 'GENERATE' : 'CALCULATE'),
            ),
          ),
          if (widget.tool.category == ToolCategory.health)
            const Text(
              'Estimates for general information, not medical advice.',
              textAlign: TextAlign.center,
            ),
        ],
        second: [
          if (_error != null) ResultCard.error(_error!),
          if (_results != null) _resultCard(_results!),
        ],
      ),
    );
  }

  Widget _input(ToolField field, TextEditingController controller) {
    if (field.kind == FieldKind.choice) {
      return DropdownButtonFormField<String>(
        initialValue: controller.text,
        isExpanded: true,
        decoration: InputDecoration(labelText: field.label),
        items: [
          for (final option in field.options)
            DropdownMenuItem(value: option, child: Text(option)),
        ],
        onChanged: (option) => controller.text = option!,
      );
    }
    return TextField(
      controller: controller,
      keyboardType: switch (field.kind) {
        FieldKind.number || FieldKind.whole =>
          const TextInputType.numberWithOptions(decimal: true, signed: true),
        FieldKind.date || FieldKind.time => TextInputType.datetime,
        _ => TextInputType.text,
      },
      decoration: InputDecoration(
        labelText: field.label,
        helperText: switch (field.kind) {
          FieldKind.numbers || FieldKind.wholes => 'Separated by commas',
          FieldKind.date => 'Year-month-day',
          _ => null,
        },
        suffixIcon: field.kind == FieldKind.date
            ? IconButton(
                icon: const Icon(Icons.calendar_today),
                tooltip: 'Pick a date',
                onPressed: () => _pickDate(controller),
              )
            : null,
      ),
      onSubmitted: (_) => _run(),
    );
  }

  Widget _resultCard(Map<String, String> results) {
    final theme = context.read<ThemeProvider>().currentTheme;
    return Semantics(
      liveRegion: true,
      child: SectionCard(
        title: 'Result',
        child: Gaps([
          for (final MapEntry(:key, :value) in results.entries)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(key, style: TextStyle(fontSize: 13, color: theme.muted)),
                SelectableText(
                  value,
                  style: const TextStyle(fontSize: 18, fontFamily: 'monospace'),
                ),
              ],
            ),
        ]),
      ),
    );
  }
}
