import 'dart:convert';

import 'package:app/core/engine.dart';
import 'package:app/core/eval_context.dart';
import 'package:app/models/app_settings.dart';
import 'package:app/pages/help_page.dart';
import 'package:app/services/app_settings_service.dart';
import 'package:app/pages/page_info.dart';
import 'package:app/services/function_service.dart';
import 'package:app/services/quick_access_service.dart';
import 'package:app/state/calculator_state.dart';
import 'package:app/theme/theme_provider.dart';
import 'package:app/widgets/app_page.dart';
import 'package:app/widgets/common.dart';
import 'package:app/widgets/themed_card.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Everything the user can configure, saved as soon as it changes.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final appSettings = context.watch<AppSettingsService>();
    final settings = appSettings.settings;

    return AppPage(
      title: 'Settings',
      actions: [
        IconButton(
          tooltip: 'Help & Guide',
          icon: const Icon(Icons.help_outline),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => const HelpPage()),
          ),
        ),
      ],
      child: TwoPane(
        first: [
          _themeSection(context),
          _calculatorPreferencesSection(context, settings),
          _displaySection(context, settings),
          _inputSection(context, settings),
          _accessibilitySection(context, settings),
        ],
        second: [
          _pageManagementSection(context, settings),
          _unitSection(context, settings),
          _memorySection(context),
          _dataPrivacySection(context),
          _developerSection(context, settings),
        ],
      ),
    );
  }

  Widget _themeSection(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();

    return ThemedCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Theme Settings',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<ThemeType>(
            key: ValueKey(themeProvider.themeType),
            isExpanded: true,
            initialValue: themeProvider.themeType,
            items: ThemeType.values
                .map(
                  (theme) => DropdownMenuItem(
                    value: theme,
                    child: Text(themeName(theme)),
                  ),
                )
                .toList(),
            onChanged: (theme) async {
              if (theme == null) return;
              await context.read<ThemeProvider>().setTheme(theme);
            },
            decoration: const InputDecoration(labelText: 'Theme'),
          ),
        ],
      ),
    );
  }

  Widget _calculatorPreferencesSection(
    BuildContext context,
    AppSettings settings,
  ) {
    final service = context.read<AppSettingsService>();

    return ThemedCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Calculator Preferences',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<AngleMode>(
            key: ValueKey(settings.calculator.defaultAngleMode),
            isExpanded: true,
            initialValue: settings.calculator.defaultAngleMode,
            items: AngleMode.values
                .map(
                  (mode) =>
                      DropdownMenuItem(value: mode, child: Text(mode.name)),
                )
                .toList(),
            decoration: const InputDecoration(labelText: 'Default angle mode'),
            onChanged: (mode) async {
              if (mode == null) return;
              await service.updateCalculator((current) {
                return current.copyWith(defaultAngleMode: mode);
              });
            },
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<BaseMode>(
            key: ValueKey(settings.calculator.defaultBaseMode),
            isExpanded: true,
            initialValue: settings.calculator.defaultBaseMode,
            items: BaseMode.values
                .map(
                  (mode) =>
                      DropdownMenuItem(value: mode, child: Text(mode.name)),
                )
                .toList(),
            decoration: const InputDecoration(labelText: 'Default base mode'),
            onChanged: (mode) async {
              if (mode == null) return;
              await service.updateCalculator((current) {
                return current.copyWith(defaultBaseMode: mode);
              });
            },
          ),
          const SizedBox(height: 8),
          _sliderRow(
            title: 'Decimal precision',
            value: settings.calculator.decimalPrecision.toDouble(),
            min: 2,
            max: 16,
            divisions: 14,
            label: settings.calculator.decimalPrecision.toString(),
            onChanged: (value) async {
              await service.updateCalculator((current) {
                return current.copyWith(decimalPrecision: value.round());
              });
            },
          ),
          _sliderRow(
            title: 'Scientific threshold (10^x)',
            value: settings.calculator.scientificThresholdPower.toDouble(),
            min: 6,
            max: 18,
            divisions: 12,
            label: settings.calculator.scientificThresholdPower.toString(),
            onChanged: (value) async {
              await service.updateCalculator((current) {
                return current.copyWith(
                  scientificThresholdPower: value.round(),
                );
              });
            },
          ),
          SwitchListTile(
            title: const Text('Thousands separator'),
            value: settings.calculator.thousandSeparator,
            onChanged: (value) async {
              await service.updateCalculator((current) {
                return current.copyWith(thousandSeparator: value);
              });
            },
          ),
          SwitchListTile(
            title: const Text('Auto-close parentheses'),
            value: settings.calculator.autoCloseParentheses,
            onChanged: (value) async {
              await service.updateCalculator((current) {
                return current.copyWith(autoCloseParentheses: value);
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _pageManagementSection(BuildContext context, AppSettings settings) {
    final service = context.read<AppSettingsService>();
    final ordered = settings.pages.pageOrder;

    return ThemedCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Page Management',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text('Pinned pages come first, then favorites.'),
          for (final (i, page) in ordered.indexed) ...[
            SwitchListTile(
              key: ValueKey('show ${page.name}'),
              contentPadding: EdgeInsets.zero,
              secondary: Icon(page.icon),
              title: Text(page.label),
              value:
                  page == CalculatorPageId.settings ||
                  !settings.pages.hiddenPages.contains(page),
              onChanged: page == CalculatorPageId.settings
                  ? null // Hiding it would leave no way back.
                  : (enabled) => service.setPageEnabled(page, enabled),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  tooltip: 'Move ${page.label} up',
                  onPressed: i == 0
                      ? null
                      : () => service.movePage(page, i - 1),
                  icon: const Icon(Icons.arrow_upward),
                ),
                IconButton(
                  tooltip: 'Move ${page.label} down',
                  onPressed: i == ordered.length - 1
                      ? null
                      : () => service.movePage(page, i + 1),
                  icon: const Icon(Icons.arrow_downward),
                ),
                IconButton(
                  tooltip: 'Favorite ${page.label}',
                  onPressed: () => service.toggleFavoritePage(page),
                  icon: Icon(
                    settings.pages.favoritePages.contains(page)
                        ? Icons.star
                        : Icons.star_border,
                  ),
                ),
                IconButton(
                  tooltip: 'Pin ${page.label}',
                  onPressed: () => service.togglePinnedPage(page),
                  icon: Icon(
                    settings.pages.pinnedPages.contains(page)
                        ? Icons.push_pin
                        : Icons.push_pin_outlined,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _memorySection(BuildContext context) {
    final settings = context.read<AppSettingsService>();
    final engine = context.read<EvaluationEngine>();

    return ThemedCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Memory Management',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ElevatedButton(
                onPressed: () async {
                  if (!await _confirm(
                    context,
                    'Delete all memory variables?',
                  )) {
                    return;
                  }
                  if (!context.mounted) return;
                  await settings.clearAllMemory(engine);
                  if (!context.mounted) return;
                  _showInfo(context, 'Memory variables reset');
                },
                child: const Text('Clear Memory Variables'),
              ),
              ElevatedButton(
                onPressed: () {
                  final raw = settings.exportMemoryVariables(engine);
                  _showLargeDialog(context, 'Memory Export', raw);
                },
                child: const Text('Export Memory'),
              ),
              ElevatedButton(
                onPressed: () async {
                  final raw = await _askInput(context, 'Import Memory JSON');
                  if (raw == null) return;
                  try {
                    settings.importMemoryVariables(engine, raw);
                    await settings.saveMemory(engine);
                    if (!context.mounted) return;
                    _showInfo(context, 'Memory imported');
                  } catch (_) {
                    if (!context.mounted) return;
                    _showInfo(context, 'This is not a valid export');
                  }
                },
                child: const Text('Import Memory'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dataPrivacySection(BuildContext context) {
    final settings = context.read<AppSettingsService>();
    final functionService = context.read<FunctionService>();

    return ThemedCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Data & Privacy',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ElevatedButton(
                onPressed: () async {
                  if (!await _confirm(
                    context,
                    'Delete the calculation history?',
                  )) {
                    return;
                  }
                  if (!context.mounted) return;
                  await context.read<CalculatorState>().clearHistory();
                  if (!context.mounted) return;
                  _showInfo(context, 'Calculation history cleared');
                },
                child: const Text('Clear History'),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (!await _confirm(
                    context,
                    'Delete all custom functions?',
                  )) {
                    return;
                  }
                  if (!context.mounted) return;
                  await functionService.setFunctions([]);
                  if (!context.mounted) return;
                  _showInfo(context, 'Custom functions cleared');
                },
                child: const Text('Clear Custom Functions'),
              ),
              ElevatedButton(
                onPressed: () {
                  _showLargeDialog(
                    context,
                    'Settings Export',
                    settings.exportSettingsJson(),
                  );
                },
                child: const Text('Export Settings'),
              ),
              ElevatedButton(
                onPressed: () async {
                  final raw = await _askInput(context, 'Import Settings JSON');
                  if (raw == null) return;
                  try {
                    await settings.importSettingsJson(raw);
                    if (!context.mounted) return;
                    _showInfo(context, 'Settings imported');
                  } catch (_) {
                    if (!context.mounted) return;
                    _showInfo(context, 'This is not a valid export');
                  }
                },
                child: const Text('Import Settings'),
              ),
              ElevatedButton(
                onPressed: () async {
                  final ok = await _confirm(
                    context,
                    'This clears all app data, are you sure?',
                  );
                  if (!ok) return;
                  if (!context.mounted) return;
                  await _clearEverything(context);
                  if (!context.mounted) return;
                  _showInfo(context, 'All app data cleared');
                },
                child: const Text('Clear All App Data'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Deletes the stored data and brings everything in memory in line with it.
  Future<void> _clearEverything(BuildContext context) async {
    final engine = context.read<EvaluationEngine>();
    final functions = context.read<FunctionService>();
    final theme = context.read<ThemeProvider>();
    final calculator = context.read<CalculatorState>();
    final quickAccess = context.read<QuickAccessService>();
    engine.clearVariables();
    await context.read<AppSettingsService>().clearAllAppData();
    await functions.restore();
    await theme.reload();
    await quickAccess.load();
    await calculator.reset();
  }

  Widget _displaySection(BuildContext context, AppSettings settings) {
    final service = context.read<AppSettingsService>();

    return ThemedCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Display Settings',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          _sliderRow(
            title: 'Font scale',
            value: settings.display.fontScale,
            min: 0.8,
            max: 1.5,
            divisions: 7,
            label: settings.display.fontScale.toStringAsFixed(2),
            onChanged: (value) async {
              await service.updateDisplay((current) {
                return current.copyWith(fontScale: value);
              });
            },
          ),
          _sliderRow(
            title: 'Button scale',
            value: settings.display.buttonScale,
            min: 0.8,
            max: 1.5,
            divisions: 7,
            label: settings.display.buttonScale.toStringAsFixed(2),
            onChanged: (value) async {
              await service.updateDisplay((current) {
                return current.copyWith(buttonScale: value);
              });
            },
          ),
          DropdownButtonFormField<AnimationSpeed>(
            key: ValueKey(settings.display.animationSpeed),
            isExpanded: true,
            initialValue: settings.display.animationSpeed,
            items: AnimationSpeed.values
                .map((v) => DropdownMenuItem(value: v, child: Text(v.name)))
                .toList(),
            onChanged: (v) async {
              if (v == null) return;
              await service.updateDisplay((current) {
                return current.copyWith(animationSpeed: v);
              });
            },
            decoration: const InputDecoration(labelText: 'Animation speed'),
          ),
        ],
      ),
    );
  }

  Widget _inputSection(BuildContext context, AppSettings settings) {
    final service = context.read<AppSettingsService>();

    return ThemedCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Input Settings',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          SwitchListTile(
            title: const Text('Vibration on press'),
            value: settings.input.vibrationOnPress,
            onChanged: (value) async {
              await service.updateInput((current) {
                return current.copyWith(vibrationOnPress: value);
              });
            },
          ),
          SwitchListTile(
            title: const Text('Key click sound'),
            value: settings.input.keyClickSound,
            onChanged: (value) async {
              await service.updateInput((current) {
                return current.copyWith(keyClickSound: value);
              });
            },
          ),
          SwitchListTile(
            title: const Text('Swipe gestures'),
            subtitle: const Text('Swipe the display up for =, down for AC'),
            value: settings.input.swipeGestures,
            onChanged: (value) async {
              await service.updateInput((current) {
                return current.copyWith(swipeGestures: value);
              });
            },
          ),
          SwitchListTile(
            title: const Text('Long-press actions'),
            subtitle: const Text(
              'Hold the result to copy, DEL to clear, = for a fraction',
            ),
            value: settings.input.longPressActions,
            onChanged: (value) async {
              await service.updateInput((current) {
                return current.copyWith(longPressActions: value);
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _unitSection(BuildContext context, AppSettings settings) {
    final service = context.read<AppSettingsService>();

    return ThemedCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Unit Preferences',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          DropdownButtonFormField<UnitSystem>(
            key: ValueKey(settings.units.defaultUnitSystem),
            isExpanded: true,
            initialValue: settings.units.defaultUnitSystem,
            items: UnitSystem.values
                .map((v) => DropdownMenuItem(value: v, child: Text(v.name)))
                .toList(),
            onChanged: (v) async {
              if (v == null) return;
              await service.updateUnits((current) {
                return current.copyWith(defaultUnitSystem: v);
              });
            },
            decoration: const InputDecoration(labelText: 'Default unit system'),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<TemperaturePreference>(
            key: ValueKey(settings.units.temperaturePreference),
            isExpanded: true,
            initialValue: settings.units.temperaturePreference,
            items: TemperaturePreference.values
                .map((v) => DropdownMenuItem(value: v, child: Text(v.name)))
                .toList(),
            onChanged: (v) async {
              if (v == null) return;
              await service.updateUnits((current) {
                return current.copyWith(temperaturePreference: v);
              });
            },
            decoration: const InputDecoration(
              labelText: 'Temperature preference',
            ),
          ),
          const SizedBox(height: 8),
          TextFormField(
            key: ValueKey(settings.units.preferredCurrency),
            initialValue: settings.units.preferredCurrency,
            decoration: const InputDecoration(labelText: 'Preferred currency'),
            onFieldSubmitted: (value) async {
              final normalized = value.trim().toUpperCase();
              if (normalized.isEmpty) return;
              await service.updateUnits((current) {
                return current.copyWith(preferredCurrency: normalized);
              });
            },
          ),
          const SizedBox(height: 8),
          TextFormField(
            key: ValueKey(settings.units.favoriteConversions.join(', ')),
            initialValue: settings.units.favoriteConversions.join(', '),
            decoration: const InputDecoration(
              labelText: 'Favorite conversions (comma-separated)',
              helperText: 'Category names, e.g. Length, Temperature',
            ),
            onFieldSubmitted: (value) async {
              final items = value
                  .split(',')
                  .map((e) => e.trim())
                  .where((e) => e.isNotEmpty)
                  .toList();
              await service.updateUnits((current) {
                return current.copyWith(favoriteConversions: items);
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _developerSection(BuildContext context, AppSettings settings) {
    final service = context.read<AppSettingsService>();

    return ThemedCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Developer Options',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          SwitchListTile(
            title: const Text('Debug mode'),
            value: settings.developer.debugMode,
            onChanged: (value) async {
              await service.updateDeveloper((current) {
                return current.copyWith(debugMode: value);
              });
            },
          ),
          SwitchListTile(
            title: const Text('Show calculation steps'),
            value: settings.developer.showCalculationSteps,
            onChanged: (value) async {
              await service.updateDeveloper((current) {
                return current.copyWith(showCalculationSteps: value);
              });
            },
          ),
          SwitchListTile(
            title: const Text('Show expression tree'),
            value: settings.developer.showExpressionTree,
            onChanged: (value) async {
              await service.updateDeveloper((current) {
                return current.copyWith(showExpressionTree: value);
              });
            },
          ),
          SwitchListTile(
            title: const Text('Show performance metrics'),
            value: settings.developer.showPerformanceMetrics,
            onChanged: (value) async {
              await service.updateDeveloper((current) {
                return current.copyWith(showPerformanceMetrics: value);
              });
            },
          ),
          SwitchListTile(
            title: const Text('Error logging'),
            value: settings.developer.errorLogging,
            onChanged: (value) async {
              await service.updateDeveloper((current) {
                return current.copyWith(errorLogging: value);
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _accessibilitySection(BuildContext context, AppSettings settings) {
    final service = context.read<AppSettingsService>();

    return ThemedCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Accessibility',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          SwitchListTile(
            title: const Text('Announce results'),
            subtitle: const Text('Screen readers read out every new result'),
            value: settings.accessibility.screenReaderSupport,
            onChanged: (value) async {
              await service.updateAccessibility((current) {
                return current.copyWith(screenReaderSupport: value);
              });
            },
          ),
          SwitchListTile(
            title: const Text('Large text mode'),
            value: settings.accessibility.largeText,
            onChanged: (value) async {
              await service.updateAccessibility((current) {
                return current.copyWith(largeText: value);
              });
            },
          ),
          SwitchListTile(
            title: const Text('High contrast'),
            value: settings.accessibility.highContrast,
            onChanged: (value) async {
              await service.updateAccessibility((current) {
                return current.copyWith(highContrast: value);
              });
            },
          ),
          SwitchListTile(
            title: const Text('Color blind mode'),
            subtitle: const Text('Blue and orange instead of green and red'),
            value: settings.accessibility.colorBlindMode,
            onChanged: (value) async {
              await service.updateAccessibility((current) {
                return current.copyWith(colorBlindMode: value);
              });
            },
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () async {
              await service.resetToDefaults();
              if (!context.mounted) return;
              _showInfo(context, 'Settings reset to defaults');
            },
            child: const Text('Reset Settings to Defaults'),
          ),
        ],
      ),
    );
  }

  Widget _sliderRow({
    required String title,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required String label,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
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

  Future<void> _showLargeDialog(
    BuildContext context,
    String title,
    String body,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: SelectableText(
              const JsonEncoder.withIndent('  ').convert(jsonDecode(body)),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<String?> _askInput(BuildContext context, String title) async {
    var text = '';
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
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
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(text),
            child: const Text('Apply'),
          ),
        ],
      ),
    );
  }

  Future<bool> _confirm(BuildContext context, String message) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  void _showInfo(BuildContext context, String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}
