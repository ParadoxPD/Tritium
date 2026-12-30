import 'package:app/core/eval_context.dart';
import 'package:app/models/app_settings.dart';
import 'package:app/services/app_settings_service.dart';
import 'package:app/widgets/scientific_calculator_page/calculator_display.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:provider/provider.dart';

import 'app_driver.dart';

void main() {
  /// Starts with the scientific keypad showing.
  Future<AppDriver> scientific(
    WidgetTester tester, {
    AppSettings settings = const AppSettings(),
    Size size = tabletLandscape,
  }) => AppDriver.start(
    tester,
    settings: settings,
    size: size,
    saved: {'ui_mode': 'scientific'},
  );

  testWidgets('basic calculation, error and clear', (tester) async {
    final app = await AppDriver.start(tester, size: phone);
    await app.keys('1 2 × 3 =');
    expect(app.text('expression'), '12×3');
    expect(app.text('result'), '36');
    await app.keys('AC 1 ÷ 0 =');
    expect(app.text('result'), startsWith('Error'));
    await app.keys('DEL 4 =');
    expect(app.text('result'), '0.25');
    await app.keys('AC');
    expect((app.text('expression'), app.text('result')), ('', '0'));
  });

  testWidgets('SHIFT, ALPHA and HYP select other functions', (tester) async {
    final app = await scientific(tester);
    await app.keys('SHIFT sin');
    expect(app.text('expression'), 'sin⁻¹(');
    await app.keys('AC HYP sinh');
    expect(app.text('expression'), 'sinh(');
    await app.keys('AC ALPHA sin');
    expect(app.text('expression'), 'A');
    await app.tapTooltip('Shift');
    await app.keys('4');
    await app.tapText('Close');
    await app.tapTooltip('Alpha');
    await app.tapTooltip('Hyperbolic');
    await app.tapTooltip('Angle unit');
    app.sees('DEG');
    await app.tapTooltip('Keypad mode');
    app.sees('BASIC');
  });

  testWidgets('store and recall a variable', (tester) async {
    final app = await scientific(tester);
    await app.keys('4 2 SHIFT RCL sin =');
    expect(app.text('expression'), '42 → A');
    await app.keys('AC RCL');
    await app.tapText('A = 42');
    await app.keys('+ 1 =');
    expect(app.text('result'), '43');
  });

  testWidgets('history on a tablet and on a phone', (tester) async {
    final app = await AppDriver.start(tester);
    app.sees('No calculations yet');
    await app.keys('2 + 3 =');
    app.sees('= 5');
    await app.keys('AC');
    await app.tapText('2+3');
    expect(app.text('expression'), '2+3');

    tester.view.physicalSize = phone;
    await tester.pumpAndSettle();
    await app.keys('AC');
    await app.tapTooltip('History');
    await app.tapText('2+3');
    expect(app.text('expression'), '2+3');
    await app.tapTooltip('History');
    await app.tapText('Clear history');
    app.sees('No calculations yet');
  });

  testWidgets('constants', (tester) async {
    final app = await scientific(tester);
    await app.keys('SHIFT 7');
    await app.tapText('Planck constant (h)');
    expect(app.text('expression'), '(6.62607015×10^-34)');
    await app.keys('=');
    expect(app.text('result'), isNot(startsWith('Error')));
  });

  group('calculus', () {
    testWidgets('integral is inserted into the expression', (tester) async {
      final app = await scientific(tester);
      await app.keys('SHIFT 4');
      await app.enter('f(X)', 'X^2');
      await app.enter('Lower limit', '0');
      await app.enter('Upper limit', '3');
      await app.tapText('Calculate');
      app.sees('= 9');
      await app.tapText('Insert');
      expect(app.text('expression'), '9');
    });

    testWidgets('derivative and its mistakes', (tester) async {
      final app = await scientific(tester);
      await app.keys('SHIFT 5');
      await app.tapText('Calculate');
      expect(find.text('Insert'), findsNothing);
      await app.enter('f(X)', '1/X');
      await app.enter('At x =', '0');
      await app.tapText('Calculate');
      app.sees('undefined');
      await app.enter('At x =', '2');
      await app.tapText('Calculate');
      app.sees('= -0.25');
      await app.tapText('Insert');
      expect(app.text('expression'), startsWith('(-0.25'));
    });

    testWidgets('limits must be numbers', (tester) async {
      final app = await scientific(tester);
      await app.keys('SHIFT 4');
      await app.enter('f(X)', 'X');
      await app.enter('Upper limit', '1');
      for (final (from, message) in [
        ('', 'Lower limit is empty'),
        ('1/0', 'Lower limit: '),
        ('sqrt(-4)', 'Lower limit must be a number'),
        ('0', '= 0.5'),
      ]) {
        await app.enter('Lower limit', from);
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
        app.sees(message);
      }
    });

    testWidgets('sum checks its limits', (tester) async {
      final app = await scientific(tester);
      await app.keys('SHIFT 6');
      await app.enter('f(X)', 'X');
      for (final (from, to, message) in [
        ('0.5', '2', 'whole numbers'),
        ('3', '1', 'must not be below'),
        ('1', '1000000', 'At most'),
        ('1', '100', '= 5050'),
      ]) {
        await app.enter('From x =', from);
        await app.enter('To x =', to);
        await app.tapText('Calculate');
        app.sees(message);
      }
    });
  });

  testWidgets('keys and the menu open every mode', (tester) async {
    final app = await scientific(tester);
    for (final (keys, title) in [
      ('SHIFT 1', 'Statistics'),
      ('SHIFT 2', 'Table Generator'),
      ('SHIFT 3', 'Equation Solver'),
      ('ALPHA 3', 'Vector Calculator'),
      ('SHIFT 8', 'Precision Converter'),
    ]) {
      await app.keys(keys);
      app.sees(title);
      await app.back();
    }
    for (final title in ['Equation Solver', 'Statistics', 'Table', 'Vector']) {
      await app.keys('MODE');
      await app.tap(find.widgetWithText(ListTile, title));
      await app.back();
    }
    await app.tapTooltip('Mode Menu');
    await app.tapText('DEG');
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    await app.keys('sin 9 0 =');
    expect(app.text('result'), '1');
  });

  testWidgets('swiping the display evaluates and clears', (tester) async {
    final app = await AppDriver.start(tester, size: phone);
    await app.keys('4 + 4');
    final display = find.byType(CalculatorDisplay);
    await tester.fling(display, const Offset(0, -100), 1000);
    await tester.pumpAndSettle();
    expect(app.text('result'), '8');
    await tester.fling(display, const Offset(0, 100), 1000);
    await tester.pumpAndSettle();
    expect(app.text('expression'), '');
  });

  testWidgets('long presses', (tester) async {
    final app = await AppDriver.start(
      tester,
      settings: const AppSettings(input: InputPreferences(keyClickSound: true)),
    );
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    Future<void> hold(String key) async {
      await tester.longPress(find.byKey(ValueKey(key)));
      await tester.pumpAndSettle();
    }

    await app.keys('3 ÷ 4');
    await hold('key =');
    expect(app.text('result'), '3/4');
    await hold('result');
    expect(copied, '3/4');
    await hold('key 7');
    expect(app.text('expression'), '3÷47');
    await hold('key DEL');
    expect(app.text('expression'), '');
  });

  testWidgets('developer information', (tester) async {
    final app = await AppDriver.start(
      tester,
      settings: const AppSettings(
        developer: DeveloperPreferences(
          showCalculationSteps: true,
          showExpressionTree: true,
          showPerformanceMetrics: true,
        ),
      ),
    );
    await app.keys('1 + 2 × 3 =');
    final info = app.text('developer info');
    expect(info, contains('2 × 3 = 6'));
    expect(info, contains('Tree'));
    expect(info, contains('Evaluated in'));
  });

  testWidgets('themes can be searched, chosen and customized', (tester) async {
    final app = await AppDriver.start(tester);
    await app.tapTooltip('Themes');
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'dracula',
    );
    await tester.pumpAndSettle();
    await app.tapText('Dracula');
    expect(tester.takeException(), isNull);
  });

  testWidgets('history can be searched, copied and recalled', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    final app = await AppDriver.start(tester, size: phone);
    await app.keys('7 + 1 = AC 9 + 5 =');
    await app.tapTooltip('History');
    final search = find.byKey(const ValueKey('history search'));
    await tester.enterText(search, '= 8');
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ListTile, '9+5'), findsNothing);
    await app.tapText('Copy list');
    expect(copied, '7+1 = 8');
    await tester.enterText(search, 'zzz');
    await tester.pumpAndSettle();
    app.sees('No matches');
    app.doesNotSee('Copy list');
    await tester.enterText(search, '');
    await tester.pumpAndSettle();
    await app.tap(find.widgetWithText(ListTile, '7+1'));
    expect(app.text('expression'), '7+1');
  });

  testWidgets('a hardware Enter key evaluates and keeps the focus', (
    tester,
  ) async {
    final app = await scientific(tester);
    final field = find.byKey(const ValueKey('expression'));
    await tester.showKeyboard(field);
    await tester.enterText(field, '6*7');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(app.text('result'), '42');
    expect(tester.widget<TextField>(field).focusNode!.hasFocus, isTrue);
  });

  testWidgets('labels are centered on their keys and hints are smaller', (
    tester,
  ) async {
    final app = await AppDriver.start(tester, size: phone);
    if (find.byKey(const ValueKey('key Sci')).evaluate().isNotEmpty) {
      await app.keys('Sci');
    }
    for (final label in ['7', 'DEL', 'sin', '×', '3']) {
      final key = find.byKey(ValueKey('key $label'));
      final text = find.descendant(of: key, matching: find.text(label));
      final offset = tester.getCenter(text) - tester.getCenter(key);
      expect(offset.distance, lessThan(1), reason: label);
    }
    final seven = find.byKey(const ValueKey('key 7'));
    double height(String text) => tester
        .getRect(find.descendant(of: seven, matching: find.text(text)))
        .height;
    expect(height('CONST'), lessThan(height('7') * 0.7));
  });

  testWidgets('MODE and SHIFT SETUP open different menus', (tester) async {
    final app = await AppDriver.start(tester, size: phone);
    if (find.byKey(const ValueKey('key Sci')).evaluate().isNotEmpty) {
      await app.keys('Sci');
    }
    await app.keys('MODE');
    app.sees('Mode Settings');
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await app.keys('SHIFT MODE');
    app.sees('Calculator Setup');
    app.sees('Angle Unit');
    await app.tapText('Angle Unit');
    expect(
      tester
          .element(find.byType(Scaffold).first)
          .read<AppSettingsService>()
          .settings
          .calculator
          .defaultAngleMode,
      AngleMode.degrees,
    );
  });
}
