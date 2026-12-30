import 'package:app/widgets/common.dart';
import 'package:app/widgets/function_card.dart';
import 'package:app/widgets/function_test_dialog.dart';
import 'package:app/widgets/themed_card.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/custom_function.dart';
import '../services/function_service.dart';
import '../widgets/app_page.dart';
import '../theme/theme_provider.dart';

/// Creates, edits, tests and deletes the user's own functions.
class CustomFunctionsPage extends StatefulWidget {
  const CustomFunctionsPage({super.key});

  @override
  State<CustomFunctionsPage> createState() => _CustomFunctionsPageState();
}

class _CustomFunctionsPageState extends State<CustomFunctionsPage> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _formulaController = TextEditingController();
  final TextEditingController _paramController = TextEditingController();
  final List<String> _parameters = [];

  void _addParameter() {
    final param = _paramController.text.trim();
    if (param.isEmpty) return;
    final problem = _parameters.contains(param)
        ? 'Parameter "$param" already added'
        : context.read<FunctionService>().nameError(param);
    if (problem != null) return _showError(problem);

    setState(() {
      _parameters.add(param);
      _paramController.clear();
    });
  }

  void _removeParameter(String param) {
    setState(() {
      _parameters.remove(param);
    });
  }

  void _saveFunction() {
    _unfocusInputs();
    final name = _nameController.text.trim();
    final formula = _formulaController.text.trim();

    final functionService = context.read<FunctionService>();
    if (name.isEmpty) return _showError('Please enter a function name');
    final problem = functionService.isDefined(name)
        ? 'Function "$name" already exists'
        : functionService.nameError(name);
    if (problem != null) return _showError(problem);
    if (formula.isEmpty) return _showError('Please enter a formula');
    if (_parameters.isEmpty) {
      return _showError('Please add at least one parameter');
    }
    final invalid = functionService.getValidationError(formula, _parameters);
    if (invalid != null) return _showError('Invalid formula: $invalid');

    final newFunc = CustomFunction(
      name: name,
      parameters: List.from(_parameters),
      formula: formula,
    );

    final updated = [...functionService.currentFunctions, newFunc];
    functionService.setFunctions(updated);

    // Clear form
    setState(() {
      _nameController.clear();
      _formulaController.clear();
      _parameters.clear();
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Function "$name" saved successfully!'),
        backgroundColor: context.read<ThemeProvider>().currentTheme.success,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _deleteFunction(int index) {
    final theme = context.read<ThemeProvider>().currentTheme;
    final functionService = context.read<FunctionService>();
    final functions = functionService.currentFunctions;

    final funcName = functions[index].name;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.surface,
        title: Text(
          'Delete Function',
          style: TextStyle(color: theme.foreground),
        ),
        content: Text(
          'Are you sure you want to delete "$funcName"?',
          style: TextStyle(color: theme.foreground),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: TextStyle(color: theme.muted)),
          ),
          TextButton(
            onPressed: () {
              functionService.deleteFunction(index);
              Navigator.pop(ctx);

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Function "$funcName" deleted'),
                  backgroundColor: theme.success,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            style: TextButton.styleFrom(foregroundColor: theme.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _testFunction(CustomFunction func) {
    showDialog(
      context: context,
      builder: (_) => FunctionTestDialog(function: func),
    );
  }

  void _showError(String message) {
    final theme = context.read<ThemeProvider>().currentTheme;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: theme.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final functionService = context.watch<FunctionService>();
    final functions = functionService.currentFunctions;
    final theme = context.watch<ThemeProvider>().currentTheme;

    return AppPage(
      title: 'Custom Functions',
      child: TwoPane(
        first: [
          // Create Function Section
          ThemedCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.add_circle, color: theme.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Create New Function',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: theme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Function Name
                TextField(
                  controller: _nameController,
                  style: TextStyle(color: theme.foreground),
                  decoration: InputDecoration(
                    labelText: 'Function Name',
                    hintText: 'e.g., myFunc, quadratic',
                    prefixIcon: Icon(Icons.functions, color: theme.primary),
                    helperText: 'Letters, numbers, and underscores only',
                    helperStyle: TextStyle(color: theme.muted, fontSize: 11),
                  ),
                ),

                const SizedBox(height: 12),

                // Parameters
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _paramController,
                        style: TextStyle(color: theme.foreground),
                        decoration: InputDecoration(
                          labelText: 'Parameter',
                          hintText: 'e.g., x, y, z',
                          prefixIcon: Icon(Icons.input, color: theme.primary),
                        ),
                        onSubmitted: (_) => _addParameter(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: _addParameter,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.primary,
                        foregroundColor: theme.background,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                      ),
                      child: const Text('Add'),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                // Parameter Chips
                if (_parameters.isNotEmpty)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _parameters.map((p) {
                      return Chip(
                        label: Text(p),
                        backgroundColor: theme.primary.withValues(alpha: 0.2),
                        deleteIconColor: theme.primary,
                        side: BorderSide(color: theme.primary),
                        onDeleted: () => _removeParameter(p),
                      );
                    }).toList(),
                  ),

                const SizedBox(height: 12),

                // Formula
                TextField(
                  controller: _formulaController,
                  maxLines: 3,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    color: theme.foreground,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Formula',
                    hintText: 'e.g., x^2 + 2*x + 1',
                    prefixIcon: Icon(Icons.code, color: theme.primary),
                    alignLabelWithHint: true,
                    helperText: 'Use parameters defined above',
                    helperStyle: TextStyle(color: theme.muted, fontSize: 11),
                  ),
                ),

                const SizedBox(height: 16),

                // Save Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _saveFunction,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.success,
                      foregroundColor: theme.background,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.save, color: theme.background),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Save Function',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: theme.background,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        second: [
          // Saved Functions Section
          Text(
            'Saved Functions (${functions.length})',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: theme.foreground,
            ),
          ),
          if (functions.isEmpty)
            ThemedCard(
              child: Column(
                children: [
                  Icon(Icons.functions, size: 64, color: theme.muted),
                  const SizedBox(height: 16),
                  Text(
                    'No custom functions yet',
                    style: TextStyle(fontSize: 16, color: theme.muted),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Create your first function above!',
                    style: TextStyle(fontSize: 14, color: theme.muted),
                  ),
                ],
              ),
            )
          else
            for (final (index, function) in functions.indexed)
              FunctionCard(
                function: function,
                onTest: () => _testFunction(function),
                onDelete: () => _deleteFunction(index),
              ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _formulaController.dispose();
    _paramController.dispose();
    super.dispose();
  }

  void _unfocusInputs() {
    FocusScope.of(context).unfocus();
  }
}
