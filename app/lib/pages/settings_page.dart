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
import 'package:app/widgets/settings_controls.dart';
import 'package:app/widgets/theme_settings.dart';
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

    return SettingsSection(
      title: 'Theme Settings',
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            Icons.palette_outlined,
            color: themeProvider.currentTheme.primary,
          ),
          title: const Text('Theme'),
          subtitle: Text(themeName(themeProvider.themeType)),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => showThemeSettings(context),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton(
              onPressed: () => showJsonDialog(
                context,
                'Theme Export',
                themeProvider.exportThemeJson(),
              ),
              child: const Text('Export Theme'),
            ),
            OutlinedButton(
              onPressed: () async {
                final raw = await askForJson(context, 'Import Theme JSON');
                if (raw == null) return;
                try {
                  await themeProvider.importThemeJson(raw);
                  if (!context.mounted) return;
                  showMessage(context, 'Theme imported');
                } catch (_) {
                  if (!context.mounted) return;
                  showMessage(context, 'This is not a valid theme export');
                }
              },
              child: const Text('Import Theme'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _calculatorPreferencesSection(
    BuildContext context,
    AppSettings settings,
  ) {
    final service = context.read<AppSettingsService>();

    return SettingsSection(
      title: 'Calculator Preferences',
      children: [
        EnumSetting(
          label: 'Default angle mode',
          value: settings.calculator.defaultAngleMode,
          values: AngleMode.values,
          onChanged: (value) => service.updateCalculator(
            (current) => current.copyWith(defaultAngleMode: value),
          ),
        ),
        EnumSetting(
          label: 'Default base mode',
          value: settings.calculator.defaultBaseMode,
          values: BaseMode.values,
          onChanged: (value) => service.updateCalculator(
            (current) => current.copyWith(defaultBaseMode: value),
          ),
        ),
        const SizedBox(height: 8),
        SliderSetting(
          title: 'Decimal precision',
          value: settings.calculator.decimalPrecision.toDouble(),
          min: 2,
          max: 16,
          divisions: 14,
          label: settings.calculator.decimalPrecision.toString(),
          onChanged: (value) => service.updateCalculator(
            (current) => current.copyWith(decimalPrecision: value.round()),
          ),
        ),
        SliderSetting(
          title: 'Scientific threshold (10^x)',
          value: settings.calculator.scientificThresholdPower.toDouble(),
          min: 6,
          max: 18,
          divisions: 12,
          label: settings.calculator.scientificThresholdPower.toString(),
          onChanged: (value) => service.updateCalculator(
            (current) =>
                current.copyWith(scientificThresholdPower: value.round()),
          ),
        ),
        SwitchListTile(
          title: const Text('Thousands separator'),
          value: settings.calculator.thousandSeparator,
          onChanged: (value) => service.updateCalculator(
            (current) => current.copyWith(thousandSeparator: value),
          ),
        ),
        SwitchListTile(
          title: const Text('Auto-close parentheses'),
          value: settings.calculator.autoCloseParentheses,
          onChanged: (value) => service.updateCalculator(
            (current) => current.copyWith(autoCloseParentheses: value),
          ),
        ),
      ],
    );
  }

  Widget _pageManagementSection(BuildContext context, AppSettings settings) {
    final service = context.read<AppSettingsService>();
    final ordered = settings.pages.pageOrder;

    return SettingsSection(
      title: 'Page Management',
      children: [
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
                onPressed: i == 0 ? null : () => service.movePage(page, i - 1),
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
    );
  }

  Widget _memorySection(BuildContext context) {
    final settings = context.read<AppSettingsService>();
    final engine = context.read<EvaluationEngine>();

    return SettingsSection(
      title: 'Memory Management',
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ElevatedButton(
              onPressed: () async {
                if (!await askToConfirm(
                  context,
                  'Delete all memory variables?',
                )) {
                  return;
                }
                if (!context.mounted) return;
                await settings.clearAllMemory(engine);
                if (!context.mounted) return;
                showMessage(context, 'Memory variables reset');
              },
              child: const Text('Clear Memory Variables'),
            ),
            ElevatedButton(
              onPressed: () {
                final raw = settings.exportMemoryVariables(engine);
                showJsonDialog(context, 'Memory Export', raw);
              },
              child: const Text('Export Memory'),
            ),
            ElevatedButton(
              onPressed: () async {
                final raw = await askForJson(context, 'Import Memory JSON');
                if (raw == null) return;
                try {
                  settings.importMemoryVariables(engine, raw);
                  await settings.saveMemory(engine);
                  if (!context.mounted) return;
                  showMessage(context, 'Memory imported');
                } catch (_) {
                  if (!context.mounted) return;
                  showMessage(context, 'This is not a valid export');
                }
              },
              child: const Text('Import Memory'),
            ),
            OutlinedButton(
              onPressed: () async {
                await context.read<QuickAccessService>().clearCache();
                if (!context.mounted) return;
                showMessage(context, 'Cached recent tools & searches cleared');
              },
              child: const Text('Clear Cached Data'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _dataPrivacySection(BuildContext context) {
    final settings = context.read<AppSettingsService>();
    final functionService = context.read<FunctionService>();

    return SettingsSection(
      title: 'Data & Privacy',
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ElevatedButton(
              onPressed: () async {
                if (!await askToConfirm(
                  context,
                  'Delete the calculation history?',
                )) {
                  return;
                }
                if (!context.mounted) return;
                await context.read<CalculatorState>().clearHistory();
                if (!context.mounted) return;
                showMessage(context, 'Calculation history cleared');
              },
              child: const Text('Clear History'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (!await askToConfirm(
                  context,
                  'Delete all custom functions?',
                )) {
                  return;
                }
                if (!context.mounted) return;
                await functionService.setFunctions([]);
                if (!context.mounted) return;
                showMessage(context, 'Custom functions cleared');
              },
              child: const Text('Clear Custom Functions'),
            ),
            ElevatedButton(
              onPressed: () {
                showJsonDialog(
                  context,
                  'Settings Export',
                  settings.exportSettingsJson(),
                );
              },
              child: const Text('Export Settings'),
            ),
            ElevatedButton(
              onPressed: () async {
                final raw = await askForJson(context, 'Import Settings JSON');
                if (raw == null) return;
                try {
                  await settings.importSettingsJson(raw);
                  if (!context.mounted) return;
                  showMessage(context, 'Settings imported');
                } catch (_) {
                  if (!context.mounted) return;
                  showMessage(context, 'This is not a valid export');
                }
              },
              child: const Text('Import Settings'),
            ),
            ElevatedButton(
              onPressed: () async {
                final ok = await askToConfirm(
                  context,
                  'This clears all app data, are you sure?',
                );
                if (!ok) return;
                if (!context.mounted) return;
                await _clearEverything(context);
                if (!context.mounted) return;
                showMessage(context, 'All app data cleared');
              },
              child: const Text('Clear All App Data'),
            ),
          ],
        ),
      ],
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

    return SettingsSection(
      title: 'Display Settings',
      children: [
        SliderSetting(
          title: 'Font scale',
          value: settings.display.fontScale,
          min: 0.8,
          max: 1.5,
          divisions: 7,
          label: settings.display.fontScale.toStringAsFixed(2),
          onChanged: (value) => service.updateDisplay(
            (current) => current.copyWith(fontScale: value),
          ),
        ),
        SliderSetting(
          title: 'Button scale',
          value: settings.display.buttonScale,
          min: 0.8,
          max: 1.5,
          divisions: 7,
          label: settings.display.buttonScale.toStringAsFixed(2),
          onChanged: (value) => service.updateDisplay(
            (current) => current.copyWith(buttonScale: value),
          ),
        ),
        EnumSetting(
          label: 'Animation speed',
          value: settings.display.animationSpeed,
          values: AnimationSpeed.values,
          onChanged: (value) => service.updateDisplay(
            (current) => current.copyWith(animationSpeed: value),
          ),
        ),
      ],
    );
  }

  Widget _inputSection(BuildContext context, AppSettings settings) {
    final service = context.read<AppSettingsService>();

    return SettingsSection(
      title: 'Input Settings',
      children: [
        SwitchListTile(
          title: const Text('Vibration on press'),
          value: settings.input.vibrationOnPress,
          onChanged: (value) => service.updateInput(
            (current) => current.copyWith(vibrationOnPress: value),
          ),
        ),
        SwitchListTile(
          title: const Text('Key click sound'),
          value: settings.input.keyClickSound,
          onChanged: (value) => service.updateInput(
            (current) => current.copyWith(keyClickSound: value),
          ),
        ),
        SwitchListTile(
          title: const Text('Swipe gestures'),
          subtitle: const Text('Swipe the display up for =, down for AC'),
          value: settings.input.swipeGestures,
          onChanged: (value) => service.updateInput(
            (current) => current.copyWith(swipeGestures: value),
          ),
        ),
        SwitchListTile(
          title: const Text('Long-press actions'),
          subtitle: const Text(
            'Hold the result to copy, DEL to clear, = for a fraction',
          ),
          value: settings.input.longPressActions,
          onChanged: (value) => service.updateInput(
            (current) => current.copyWith(longPressActions: value),
          ),
        ),
      ],
    );
  }

  Widget _unitSection(BuildContext context, AppSettings settings) {
    final service = context.read<AppSettingsService>();

    return SettingsSection(
      title: 'Unit Preferences',
      children: [
        EnumSetting(
          label: 'Default unit system',
          value: settings.units.defaultUnitSystem,
          values: UnitSystem.values,
          onChanged: (value) => service.updateUnits(
            (current) => current.copyWith(defaultUnitSystem: value),
          ),
        ),
        EnumSetting(
          label: 'Temperature preference',
          value: settings.units.temperaturePreference,
          values: TemperaturePreference.values,
          onChanged: (value) => service.updateUnits(
            (current) => current.copyWith(temperaturePreference: value),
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
    );
  }

  Widget _developerSection(BuildContext context, AppSettings settings) {
    final service = context.read<AppSettingsService>();

    return SettingsSection(
      title: 'Developer Options',
      children: [
        SwitchListTile(
          title: const Text('Debug mode'),
          value: settings.developer.debugMode,
          onChanged: (value) => service.updateDeveloper(
            (current) => current.copyWith(debugMode: value),
          ),
        ),
        SwitchListTile(
          title: const Text('Show calculation steps'),
          value: settings.developer.showCalculationSteps,
          onChanged: (value) => service.updateDeveloper(
            (current) => current.copyWith(showCalculationSteps: value),
          ),
        ),
        SwitchListTile(
          title: const Text('Show expression tree'),
          value: settings.developer.showExpressionTree,
          onChanged: (value) => service.updateDeveloper(
            (current) => current.copyWith(showExpressionTree: value),
          ),
        ),
        SwitchListTile(
          title: const Text('Show performance metrics'),
          value: settings.developer.showPerformanceMetrics,
          onChanged: (value) => service.updateDeveloper(
            (current) => current.copyWith(showPerformanceMetrics: value),
          ),
        ),
        SwitchListTile(
          title: const Text('Error logging'),
          value: settings.developer.errorLogging,
          onChanged: (value) => service.updateDeveloper(
            (current) => current.copyWith(errorLogging: value),
          ),
        ),
      ],
    );
  }

  Widget _accessibilitySection(BuildContext context, AppSettings settings) {
    final service = context.read<AppSettingsService>();

    return SettingsSection(
      title: 'Accessibility',
      children: [
        SwitchListTile(
          title: const Text('Announce results'),
          subtitle: const Text('Screen readers read out every new result'),
          value: settings.accessibility.screenReaderSupport,
          onChanged: (value) => service.updateAccessibility(
            (current) => current.copyWith(screenReaderSupport: value),
          ),
        ),
        SwitchListTile(
          title: const Text('Large text mode'),
          value: settings.accessibility.largeText,
          onChanged: (value) => service.updateAccessibility(
            (current) => current.copyWith(largeText: value),
          ),
        ),
        SwitchListTile(
          title: const Text('High contrast'),
          value: settings.accessibility.highContrast,
          onChanged: (value) => service.updateAccessibility(
            (current) => current.copyWith(highContrast: value),
          ),
        ),
        SwitchListTile(
          title: const Text('Color blind mode'),
          subtitle: const Text('Blue and orange instead of green and red'),
          value: settings.accessibility.colorBlindMode,
          onChanged: (value) => service.updateAccessibility(
            (current) => current.copyWith(colorBlindMode: value),
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () async {
            await service.resetToDefaults();
            if (!context.mounted) return;
            showMessage(context, 'Settings reset to defaults');
          },
          child: const Text('Reset Settings to Defaults'),
        ),
      ],
    );
  }
}
