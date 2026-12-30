import 'package:app/core/eval_context.dart';
import 'package:app/models/app_settings.dart';
import 'package:app/pages/calculator_home.dart';
import 'package:app/services/app_settings_service.dart';
import 'package:app/services/function_service.dart';
import 'package:app/services/quick_access_service.dart';
import 'package:app/state/calculator_state.dart';
import 'package:app/theme/theme_data.dart';
import 'package:app/theme/theme_provider.dart';
import 'package:app/widgets/theme_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'app_driver.dart';

void main() {
  const functions = '[{"name":"twice","params":["n"],"body":"n*2"}]';

  T read<T>(WidgetTester tester) =>
      tester.element(find.byType(CalculatorHome)).read<T>();

  AppSettings settings(WidgetTester tester) =>
      read<AppSettingsService>(tester).settings;

  Finder dropdown(String label) => find.byWidgetPredicate(
    (w) => w is DropdownButtonFormField && w.decoration.labelText == label,
  );

  /// Confirms or fills in the dialog on top.
  Future<void> answer(AppDriver app, String button, [String? text]) async {
    final dialog = find.byType(AlertDialog);
    if (text != null) {
      await app.tester.enterText(
        find.descendant(of: dialog, matching: find.byType(TextField)),
        text,
      );
    }
    await app.tap(find.descendant(of: dialog, matching: find.text(button)));
  }

  testWidgets('every switch changes its setting', (tester) async {
    final app = await AppDriver.start(tester);
    await app.open(CalculatorPageId.settings);
    final switches = <String, bool Function(AppSettings)>{
      'Thousands separator': (s) => s.calculator.thousandSeparator,
      'Auto-close parentheses': (s) => s.calculator.autoCloseParentheses,
      'Vibration on press': (s) => s.input.vibrationOnPress,
      'Key click sound': (s) => s.input.keyClickSound,
      'Swipe gestures': (s) => s.input.swipeGestures,
      'Long-press actions': (s) => s.input.longPressActions,
      'Debug mode': (s) => s.developer.debugMode,
      'Show calculation steps': (s) => s.developer.showCalculationSteps,
      'Show expression tree': (s) => s.developer.showExpressionTree,
      'Show performance metrics': (s) => s.developer.showPerformanceMetrics,
      'Error logging': (s) => s.developer.errorLogging,
      'Announce results': (s) => s.accessibility.screenReaderSupport,
      'Large text mode': (s) => s.accessibility.largeText,
      'High contrast': (s) => s.accessibility.highContrast,
      'Color blind mode': (s) => s.accessibility.colorBlindMode,
    };
    for (final MapEntry(:key, :value) in switches.entries) {
      final before = value(settings(tester));
      await app.tap(find.widgetWithText(SwitchListTile, key));
      expect(value(settings(tester)), !before, reason: key);
    }
    await app.tapText('Reset Settings to Defaults');
    for (final MapEntry(:key, :value) in switches.entries) {
      expect(value(settings(tester)), value(const AppSettings()), reason: key);
    }
  });

  testWidgets('dropdowns, sliders and text fields', (tester) async {
    final app = await AppDriver.start(tester);
    await app.open(CalculatorPageId.settings);
    await app.choose(dropdown('Default angle mode'), 'degrees');
    await app.choose(dropdown('Default base mode'), 'octal');
    await app.choose(dropdown('Animation speed'), 'fast');
    await app.choose(dropdown('Default unit system'), 'imperial');
    await app.choose(dropdown('Temperature preference'), 'kelvin');
    for (var i = 0; i < find.byType(Slider).evaluate().length; i++) {
      await app.tap(find.byType(Slider).at(i));
    }
    await app.enter('Preferred currency', 'eur');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await app.enter('Favorite conversions (comma-separated)', 'Speed, ,Area');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    final s = settings(tester);
    expect(s.calculator.defaultAngleMode, AngleMode.degrees);
    expect(s.calculator.defaultBaseMode, BaseMode.octal);
    expect(s.display.animationSpeed, AnimationSpeed.fast);
    expect(s.units.defaultUnitSystem, UnitSystem.imperial);
    expect(s.units.temperaturePreference, TemperaturePreference.kelvin);
    expect(s.units.preferredCurrency, 'EUR');
    expect(s.units.favoriteConversions, ['Speed', 'Area']);
    expect(s.calculator.decimalPrecision, 9); // The middle of 2 to 16.

    // Fields show the defaults again after a reset.
    await app.tapText('Reset Settings to Defaults');
    expect(find.text('EUR'), findsNothing);
  });

  testWidgets('pages can be hidden, moved, pinned and favored', (tester) async {
    final app = await AppDriver.start(tester);
    await app.open(CalculatorPageId.settings);
    List<CalculatorPageId> pages() =>
        read<AppSettingsService>(tester).visiblePages();

    await app.tap(find.byKey(const ValueKey('show modulo')));
    expect(pages(), isNot(contains(CalculatorPageId.modulo)));
    // Hiding an earlier page must not switch to another one.
    app.sees('Page Management');
    await app.tap(find.byKey(const ValueKey('show settings')));
    expect(pages(), contains(CalculatorPageId.settings));

    await app.tapTooltip('Pin Tools');
    expect(pages().first, CalculatorPageId.tools);
    await app.tapTooltip('Favorite Matrix');
    expect(pages()[1], CalculatorPageId.matrix);
    await app.tapTooltip('Move Calculator down');
    await app.tapTooltip('Move Calculator up');
    expect(pages()[2], CalculatorPageId.scientific);
    app.sees('Page Management');
  });

  testWidgets('a hidden page falls back to the first one', (tester) async {
    final app = await AppDriver.start(tester);
    await app.open(CalculatorPageId.matrix);
    await read<AppSettingsService>(
      tester,
    ).setPageEnabled(CalculatorPageId.matrix, false);
    await tester.pumpAndSettle();
    await app.keys('1 + 1 =');
    expect(app.text('result'), '2');
  });

  testWidgets('few pages fit the bottom bar without "More"', (tester) async {
    final app = await AppDriver.start(tester, size: phone);
    final service = read<AppSettingsService>(tester);
    for (final page in CalculatorPageId.values.skip(1)) {
      await service.setPageEnabled(page, false);
    }
    await tester.pumpAndSettle();
    expect(find.text('More'), findsNothing);
    await service.setPageEnabled(CalculatorPageId.scientific, false);
    await tester.pumpAndSettle();
    expect(find.byType(BottomNavigationBar), findsNothing);
    app.sees('Page Management');
  });

  testWidgets('memory and settings can be exported and imported', (
    tester,
  ) async {
    final app = await AppDriver.start(tester);
    await app.open(CalculatorPageId.settings);
    await app.tapText('Import Memory');
    await answer(app, 'Apply', '{"A": 5}');
    expect(read<CalculatorState>(tester).getValue('A'), '5');
    ScaffoldMessenger.of(
      tester.element(find.byType(CalculatorHome)),
    ).clearSnackBars();
    await app.tapText('Export Memory');
    app.sees('"A": 5');
    await answer(app, 'Close');
    await app.tapText('Import Memory');
    await answer(app, 'Apply', 'nonsense');
    app.sees('not a valid export');
    await app.tapText('Clear Memory Variables');
    await answer(app, 'Cancel');
    expect(read<CalculatorState>(tester).getValue('A'), '5');
    await app.tapText('Clear Memory Variables');
    await answer(app, 'Confirm');
    expect(read<CalculatorState>(tester).getValue('A'), '');

    final exported = read<AppSettingsService>(tester).exportSettingsJson();
    await app.tapText('Export Settings');
    await answer(app, 'Close');
    await app.tap(find.widgetWithText(SwitchListTile, 'High contrast'));
    await app.tapText('Import Settings');
    await answer(app, 'Apply', exported);
    expect(settings(tester).accessibility.highContrast, isFalse);
    await app.tapText('Import Settings');
    await answer(app, 'Apply', '[]');
    expect(tester.takeException(), isNull);
    await app.tapText('Import Settings');
    await answer(app, 'Cancel');
  });

  testWidgets('clearing history, functions and everything', (tester) async {
    final app = await AppDriver.start(
      tester,
      saved: {'custom_functions': functions},
    );
    final functionService = read<FunctionService>(tester);
    expect(functionService.isDefined('twice'), isTrue);
    await app.keys('1 + 1 =');
    await app.open(CalculatorPageId.settings);
    await app.tapText('Clear History');
    await answer(app, 'Confirm');
    expect(read<CalculatorState>(tester).history, isEmpty);
    await app.tapText('Clear Custom Functions');
    await answer(app, 'Confirm');
    expect(functionService.currentFunctions, isEmpty);

    await read<QuickAccessService>(tester).toggleFavorite('health.bmi');
    await app.tap(find.widgetWithText(SwitchListTile, 'High contrast'));
    await app.tapText('Clear All App Data');
    await answer(app, 'Confirm');
    expect(settings(tester).accessibility.highContrast, isFalse);
    expect(read<QuickAccessService>(tester).favorites, isEmpty);
    expect(read<CalculatorState>(tester).display, '0');
  });

  testWidgets('every theme works, with and without accessible colors', (
    tester,
  ) async {
    await AppDriver.start(tester);
    final provider = read<ThemeProvider>(tester);
    double contrast(Color a, Color b) {
      final (x, y) = (a.computeLuminance(), b.computeLuminance());
      return ((x > y ? x : y) + 0.05) / ((x > y ? y : x) + 0.05);
    }

    for (final type in ThemeType.values) {
      provider.setTheme(type);
      for (final highContrast in [false, true]) {
        await read<AppSettingsService>(tester).updateAccessibility(
          (a) => a.copyWith(
            highContrast: highContrast,
            colorBlindMode: highContrast,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(tester.takeException(), isNull, reason: type.name);
        final theme = provider.currentTheme;
        if (highContrast) {
          expect(
            contrast(theme.foreground, theme.background),
            greaterThanOrEqualTo(7),
            reason: type.name,
          );
        }
      }
      expect(themeName(type), matches(r'^[A-Z]'));
    }
  });

  for (final size in [tabletLandscape, const Size(640, 360)]) {
    testWidgets('a custom pastel theme is created and kept at $size', (
      tester,
    ) async {
      final app = await AppDriver.start(tester, size: size);
      final provider = read<ThemeProvider>(tester);
      await app.tapTooltip('Themes');
      await app.tapText('Light');
      app.sees('Github Light');
      await app.tapTooltip('Create pastel theme');
      final swatch = find.byType(CircleAvatar).last;
      final seed = tester.widget<CircleAvatar>(swatch).backgroundColor!;
      await app.tap(swatch);

      expect(provider.themeType, ThemeType.customPastel);
      final created = provider.currentTheme.background;
      expect(created, PastelGeneratedTheme(seed).background);

      // Another selection does not change how the custom theme is previewed.
      await provider.setTheme(ThemeType.nord);
      expect(provider.preview(ThemeType.customPastel).background, created);

      await provider.setTheme(ThemeType.customPastel);
      final restarted = ThemeProvider();
      await tester.pumpAndSettle();
      expect(restarted.themeType, ThemeType.customPastel);
      expect(restarted.currentTheme.background, created);
      await app.tapText('Close');
    });
  }

  testWidgets('an unknown saved theme falls back to the default', (
    tester,
  ) async {
    await AppDriver.start(tester, saved: {'selected_theme': 'removedTheme'});
    expect(read<ThemeProvider>(tester).themeType, ThemeType.oneDarkPro);
  });

  testWidgets('functions can be tested and deleted', (tester) async {
    final app = await AppDriver.start(tester);
    await app.open(CalculatorPageId.functions);
    final fields = find.byType(TextField).hitTestable();
    await tester.enterText(fields.at(0), 'inverse');
    await tester.enterText(fields.at(1), 'n');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tester.enterText(fields.at(2), '1/n');
    await app.tapText('Save Function');
    expect(
      read<FunctionService>(tester).getFunction('inverse')?.formula,
      '1/n',
    );

    await app.tapText('Test');
    final input = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    final run = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byWidgetPredicate(
        (w) => w is ElevatedButton || w is FilledButton,
      ),
    );
    for (final (text, shown) in [
      ('', 'Please fill'),
      ('x', 'Invalid number'),
      ('0', 'zero'),
      ('4', '0.25'),
    ]) {
      await tester.enterText(input, text);
      await app.tap(run);
      expect(find.textContaining(shown), findsWidgets, reason: text);
    }
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    await app.tapText('Delete');
    final confirm = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text('Delete'),
    );
    if (confirm.evaluate().isNotEmpty) await app.tap(confirm);
    expect(read<FunctionService>(tester).currentFunctions, isEmpty);
  });

  testWidgets('every slider changes its setting', (tester) async {
    final app = await AppDriver.start(tester);
    await app.open(CalculatorPageId.settings);
    final before = settings(tester);
    final sliders = find.byType(Slider);
    for (var i = 0; i < sliders.evaluate().length; i++) {
      await tester.ensureVisible(sliders.at(i));
      await tester.pumpAndSettle();
      await tester.tapAt(
        tester.getBottomRight(sliders.at(i)) -
            Offset(30, tester.getSize(sliders.at(i)).height / 2),
      );
      await tester.pumpAndSettle();
    }
    final after = settings(tester);
    expect(after.calculator.decimalPrecision, 16);
    expect(after.calculator.scientificThresholdPower, 18);
    expect(after.display.fontScale, greaterThan(before.display.fontScale));
    expect(after.display.buttonScale, greaterThan(before.display.buttonScale));
  });

  testWidgets('settings open the same theme picker as the calculator', (
    tester,
  ) async {
    final app = await AppDriver.start(tester);
    await app.open(CalculatorPageId.settings);
    await app.tap(find.widgetWithText(ListTile, 'Theme'));
    expect(find.byType(ThemeSettingsDialog), findsOneWidget);
    await app.tapText('Nord');
    await app.tapText('Close');
    expect(read<ThemeProvider>(tester).themeType, ThemeType.nord);
    expect(
      find.descendant(
        of: find.widgetWithText(ListTile, 'Theme'),
        matching: find.text('Nord'),
      ),
      findsOneWidget,
    );
  });
}
