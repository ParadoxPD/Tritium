import 'package:app/core/eval_context.dart';
import 'package:app/models/app_settings.dart';
import 'package:app/pages/equation_page.dart';
import 'package:app/pages/statistics_page.dart';
import 'package:app/pages/table_page.dart';
import 'package:app/pages/tool_page.dart';
import 'package:app/pages/vector_page.dart';
import 'package:app/tools/tool_catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_driver.dart';

void main() {
  Future<AppDriver> startOn(
    WidgetTester tester,
    CalculatorPageId page, {
    AppSettings settings = const AppSettings(),
  }) async {
    final app = await AppDriver.start(tester, settings: settings);
    await app.open(page);
    return app;
  }

  Future<AppDriver> startMode(
    WidgetTester tester,
    Widget page, {
    AppSettings settings = const AppSettings(),
  }) async {
    final app = await AppDriver.start(tester, settings: settings);
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(MaterialPageRoute<void>(builder: (_) => page));
    await tester.pumpAndSettle();
    return app;
  }

  group('modulo', () {
    testWidgets('keypad and modulus', (tester) async {
      final app = await startOn(tester, CalculatorPageId.modulo);
      Future<void> press(String keys) async {
        for (final key in keys.split(' ')) {
          await app.tap(find.widgetWithText(InkWell, key));
        }
      }

      await app.enter('Modulus', '11');
      await press('9 × 8 =');
      expect(app.text('modulo display'), '6');
      await press('AC 5 ± mod');
      expect(app.text('modulo display'), '6');
      await press('AC 1 2 ⌫ ^ 2 + 3 − 1 ÷ 1 =');
      expect(app.text('modulo display'), '3');
      await app.enter('Modulus', '0');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      app.sees('Modulus must be');
    });

    testWidgets('dialogs validate before they close', (tester) async {
      final app = await startOn(tester, CalculatorPageId.modulo);
      await app.tapText('GCD');
      await app.enter('a', '12');
      await app.tapText('Run');
      app.sees('Enter a whole number');
      await app.enter('b', '18');
      await app.tapText('Run');
      app.sees('GCD(12, 18) = 6');

      for (final (action, fields, result) in [
        ('a⁻¹ mod m', {'a': '3'}, '= 5'),
        ('a^b mod m', {'Base a': '2', 'Exponent b': '5'}, '= 4'),
        ('LCM', {'a': '4', 'b': '6'}, 'LCM(4, 6) = 12'),
        ('Ext GCD', {'a': '4', 'b': '6'}, 'GCD(4, 6) = 2'),
        ('Congruence', {'a': '1', 'b': '8'}, 'Congruent'),
        ('φ(n)', {'n': '9'}, 'φ(9) = 6'),
      ]) {
        await app.tap(find.widgetWithText(ActionChip, action));
        for (final MapEntry(:key, :value) in fields.entries) {
          await app.enter(key, value);
        }
        await app.tapText('Run');
        app.sees(result);
      }
      await app.tapText('Matrix Inv');
      await app.tapText('Run');
      app.sees('Inverse mod 7');
      await app.tapText('Matrix Inv');
      await app.tapText('Cancel');
      await app.tapText('GCD');
      await app.tapText('Cancel');
    });
  });

  testWidgets('matrix', (tester) async {
    final app = await startOn(tester, CalculatorPageId.matrix);
    Finder cell(String name) => find.byKey(ValueKey(name));
    Future<void> fill(String name, String text) async {
      await tester.enterText(cell(name), text);
      await tester.pumpAndSettle();
    }

    await app.choose(find.byKey(const ValueKey('rows A')), '2');
    await app.choose(find.byKey(const ValueKey('columns A')), '2');
    for (final (i, v) in ['1', '2', '3', '4'].indexed) {
      await fill('A${i ~/ 2},${i % 2}', v);
    }
    await app.tapText('det(A)');
    app.sees('-2');
    await app.tapText('Aᵀ');
    expect(find.byType(Table), findsOneWidget);
    await app.tapText('A + B');
    expect(find.text('Error'), findsOneWidget); // B is still 3 × 3.

    await fill('A0,0', 'x');
    await app.tapText('trace(A)');
    app.sees('not a number');
    await fill('A0,0', '5');
    await app.enter('Scalar', '2');
    await app.tapText('Scalar × A');
    app.sees('10');

    await app.choose(find.byKey(const ValueKey('columns A')), '10');
    expect(tester.getSize(cell('A0,0')).width, greaterThan(40));
    expect(
      find.descendant(of: cell('A0,0'), matching: find.text('5')),
      findsOneWidget,
    );
    await app.choose(find.byKey(const ValueKey('columns B')), '1');
    await app.choose(find.byKey(const ValueKey('rows B')), '1');
    await fill('B0,0', '7');
  });

  group('base N', () {
    testWidgets('converts, rejects and clears', (tester) async {
      final app = await startOn(tester, CalculatorPageId.baseN);
      await app.enter('Number', '255');
      expect(app.text('base 2'), '11111111');
      expect(app.text('base 8'), '377');
      expect(app.text('base 16'), 'FF');
      await app.enter('Number', '-18446744073709551616');
      expect(app.text('base 16'), '-10000000000000000');
      await app.enter('Number', '12.5');
      app.sees('Not a whole decimal number');
      await app.tapTooltip('Clear');
      expect(app.text('base 2'), '–');

      await app.choose(
        find.byWidgetPredicate((w) => w is DropdownButtonFormField),
        'Hexadecimal (16)',
      );
      await app.enter('Number', '0xff ff');
      expect(app.text('base 10'), '65535');
      await app.enter('Number', '--1');
      app.sees('Not a whole');
    });

    testWidgets('the keypad offers only the digits of the base', (
      tester,
    ) async {
      final app = await startOn(tester, CalculatorPageId.baseN);
      Finder key(String label) => find.byKey(ValueKey('base key $label'));
      Future<void> press(String labels) async {
        for (final label in labels.split(' ')) {
          await app.tap(key(label));
        }
      }

      Future<void> choose(String base) => app.choose(
        find.byWidgetPredicate((w) => w is DropdownButtonFormField),
        base,
      );
      String number() =>
          tester.widget<TextField>(app.field('Number')).controller!.text;

      expect(
        tester.widget<TextField>(app.field('Number')).keyboardType,
        TextInputType.none,
      );
      const digits = '0123456789ABCDEF';
      for (final (name, radix) in [
        ('Binary (2)', 2),
        ('Octal (8)', 8),
        ('Hexadecimal (16)', 16),
        ('Decimal (10)', 10),
      ]) {
        await choose(name);
        for (var i = 0; i < 16; i++) {
          expect(
            key(digits[i]),
            i < radix ? findsOneWidget : findsNothing,
            reason: '$name ${digits[i]}',
          );
        }
      }

      await press('2 5 5 ±');
      expect(app.text('base 16'), '-FF');
      await choose('Hexadecimal (16)');
      expect(number(), '-FF');
      await press('± DEL A');
      expect(app.text('base 10'), '250');

      // Keys act at the cursor, and replace a selection.
      final controller = tester
          .widget<TextField>(app.field('Number'))
          .controller!;
      controller.selection = const TextSelection.collapsed(offset: 0);
      await press('1');
      expect(number(), '1FA');
      controller.selection = const TextSelection(
        baseOffset: 0,
        extentOffset: 2,
      );
      await press('DEL');
      expect(number(), 'A');
      await press('AC DEL');
      expect(number(), '');
    });

    testWidgets('starts in the preferred base', (tester) async {
      for (final base in BaseMode.values) {
        final app = await startOn(
          tester,
          CalculatorPageId.baseN,
          settings: AppSettings(
            calculator: CalculatorPreferences(defaultBaseMode: base),
          ),
        );
        await app.enter('Number', '10');
        final value = switch (base) {
          BaseMode.binary => '2',
          BaseMode.octal => '8',
          BaseMode.decimal => '10',
          BaseMode.hexadecimal => '16',
        };
        expect(app.text('base 10'), value);
        await tester.pumpWidget(const SizedBox());
      }
    });
  });

  testWidgets('conversion', (tester) async {
    final app = await startOn(
      tester,
      CalculatorPageId.conversion,
      settings: const AppSettings(
        units: UnitPreferences(favoriteConversions: ['Temperature']),
      ),
    );
    await app.tap(find.byKey(const ValueKey('category')));
    await app.tapText('Temperature');
    final input = find.byType(TextField).hitTestable().first;
    await tester.enterText(input, '212');
    await tester.pumpAndSettle();
    expect(app.text('converted'), '100');
    await app.tapTooltip('Swap units');
    expect(app.text('converted'), '212');

    // The cursor stays where the user put it.
    final field = tester.widget<TextField>(input);
    field.controller!.selection = const TextSelection.collapsed(offset: 1);
    await tester.pumpAndSettle();
    expect(field.controller!.selection.baseOffset, 1);

    await app.tap(find.byKey(const ValueKey('category')));
    await tester.enterText(find.byType(TextField).hitTestable().last, 'leng');
    await tester.pumpAndSettle();
    await app.tapText('Length');
    expect(app.text('converted'), '0.00');
  });

  testWidgets('custom function form explains every mistake', (tester) async {
    final app = await startOn(tester, CalculatorPageId.functions);
    Future<void> rejects(String message) async {
      await app.tapText('Save Function');
      app.sees(message);
      ScaffoldMessenger.of(
        tester.element(find.text('Save Function')),
      ).clearSnackBars();
      await tester.pumpAndSettle();
    }

    await app.enter('Function Name', '2x');
    await rejects('2x');
    await app.enter('Function Name', 'twice');
    await rejects('Please enter a formula');
    await app.enter('Formula', 'n * 2');
    await rejects('Please add at least one parameter');
    for (final name in ['n', 'k']) {
      await app.enter('Parameter', name);
      await app.tapText('Add');
    }
    await app.tap(
      find.descendant(
        of: find.widgetWithText(Chip, 'k'),
        matching: find.byTooltip('Delete'),
      ),
    );
    expect(find.byType(Chip), findsOneWidget);
    await app.enter('Formula', 'n * k');
    await rejects('Invalid formula');
    await app.enter('Formula', 'n * 2');
    await app.tapText('Save Function');
    app.sees('twice(n)');

    await app.tapText('Test');
    await app.enter('n', '21');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    app.sees('42');
    await app.tapText('Close');
    await app.tap(find.text('Delete'));
    await app.tapText('Cancel');
    app.sees('twice(n)');
  });

  testWidgets('custom functions', (tester) async {
    final app = await startOn(tester, CalculatorPageId.functions);
    final fields = find.byType(TextField).hitTestable();
    Future<void> enter(int i, String text) async {
      await tester.enterText(fields.at(i), text);
      await tester.pumpAndSettle();
    }

    final create = find.ancestor(
      of: find.textContaining(RegExp('Create Function|Save Function')),
      matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
    );
    await app.tap(create);
    app.sees('Please enter a function name');
    ScaffoldMessenger.of(tester.element(create)).clearSnackBars();
    await tester.pumpAndSettle();

    await enter(0, 'double');
    await enter(1, 'n');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    if (find.byType(Chip).evaluate().isEmpty) {
      await app.tap(find.byIcon(Icons.add));
    }
    await enter(2, 'n * 2');
    await app.tap(create);
    app.sees('double(n)');

    await app.open(CalculatorPageId.scientific);
    await tester.enterText(
      find.byKey(const ValueKey('expression')),
      'double(21)',
    );
    await app.keys('=');
    expect(app.text('result'), '42');
  });

  group('equations', () {
    testWidgets('polynomials', (tester) async {
      final app = await startMode(tester, const EquationPage());
      Future<void> solve(List<String> values) async {
        final fields = find.byType(TextField).hitTestable();
        for (final (i, v) in values.indexed) {
          await tester.enterText(fields.at(i), v);
        }
        await app.tapText('SOLVE');
      }

      await solve(['1', '-5', '6']);
      app.sees('x₁ = 2');
      app.sees('x₂ = 3');
      await solve(['1', '-2', '1']);
      app.sees('repeated');
      await solve(['1', '0', '1']);
      app.sees('i');
      await solve(['0', '2', '-4']);
      app.sees('degree 1');
      await solve(['0', '0', '5']);
      app.sees('No solution');
      await solve(['0', '', '0']);
      app.sees('Every x');
      await solve(['1', 'b', '1']);
      app.sees('"b" is not a number');
      await app.tapText('Cubic');
      await solve(['1', '-6', '11', '-6']);
      app.sees('x₃ = 3');
    });

    testWidgets('systems', (tester) async {
      final app = await startMode(tester, const EquationPage());
      Future<void> solve(List<String> values) async {
        final fields = find.byType(TextField).hitTestable();
        for (final (i, v) in values.indexed) {
          await tester.enterText(fields.at(i), v);
        }
        await app.tapText('SOLVE');
      }

      await app.tapText('2 unknowns');
      await solve(['1', '1', '3', '1', '-1', '1']);
      app.sees('x = 2');
      app.sees('y = 1');
      await solve(['1', '1', '3', '2', '2', '7']);
      app.sees('No solution');
      await solve(['1', '1', '3', '2', '2', '6']);
      app.sees('Infinitely many');
      await app.tapText('3 unknowns');
      await solve([
        '1', '0', '0', '1', '0', '1', '0', '2', '0', '0', '1', '3', //
      ]);
      app.sees('z = 3');
    });
  });

  group('statistics', () {
    testWidgets('one variable with frequencies', (tester) async {
      final app = await startMode(tester, const StatisticsPage());
      await app.tapText('Add data');
      app.sees('Enter a number for x');
      for (final x in ['1', '2', '3']) {
        await app.enter('x', x);
        await app.tapText('Add data');
      }
      app.sees('Median');
      await app.tapText('Frequency');
      await app.enter('x', '9');
      await app.enter('Frequency of this value', '0');
      await app.tapText('Add data');
      app.sees('whole number above 0');
      await app.enter('Frequency of this value', '2');
      await app.tapText('Add data');
      app.sees('9 × 2');
      app.sees('Data (4)');
      await app.tap(find.byIcon(Icons.clear));
      app.sees('Data (3)');
      await app.tapTooltip('Clear data');
      app.sees('Enter data');
    });

    testWidgets('two variables with regression', (tester) async {
      final app = await startMode(tester, const StatisticsPage());
      await app.tapText('2-VAR');
      await app.enter('x', '1');
      await app.tapText('Add data');
      app.sees('Enter a number for y');
      await app.enter('y', '3');
      await app.tapText('Add data');
      app.sees('needs at least');
      for (final (x, y) in [('2', '5'), ('3', '7')]) {
        await app.enter('x', x);
        await app.enter('y', y);
        await app.tapText('Add data');
      }
      await app.enter('Predict y at x =', '10');
      app.sees('y = 21');
      await app.choose(
        find.byWidgetPredicate((w) => w is DropdownButtonFormField),
        'Logarithmic: y = a + b·ln(x)',
      );
      await app.enter('Predict y at x =', '-1');
      app.sees('undefined');
    });
  });

  group('table', () {
    testWidgets('one and two functions', (tester) async {
      final app = await startMode(tester, const TablePage());
      await app.tapText('GENERATE TABLE');
      app.sees('Enter f(x)');
      await app.enter('f(x)', '1/x');
      await app.enter('End', '1');
      await app.enter('Step', '0.1');
      await app.tapText('GENERATE TABLE');
      app.sees('undefined');
      expect(find.text('0.3'), findsOneWidget);
      expect(find.text('1'), findsWidgets);
      await app.tapText('Two functions');
      await app.enter('g(x)', 'x^2');
      await app.tapText('GENERATE TABLE');
      expect(find.text('0.09'), findsOneWidget);
    });

    testWidgets('counts down and explains mistakes', (tester) async {
      final app = await startMode(tester, const TablePage());
      Future<void> expectMessage(Map<String, String> input, String text) async {
        for (final MapEntry(:key, :value) in input.entries) {
          await app.enter(key, value);
        }
        await app.tapText('GENERATE TABLE');
        app.sees(text);
      }

      await expectMessage({'f(x)': 'x +'}, 'f(x):');
      await expectMessage({'f(x)': 'x', 'Step': '0'}, 'must not be 0');
      await expectMessage({'Step': '-1'}, 'leads away');
      await expectMessage({'Step': '0.0001'}, 'At most');
      await expectMessage({'Step': '?'}, 'Step is not');
      await expectMessage({'Start': '', 'Step': '1'}, 'Start is not');
      await expectMessage({'Start': '3', 'End': ''}, 'End is not');
      await expectMessage({'End': '-2', 'Step': '-1'}, '-2');
    });
  });

  testWidgets('vectors', (tester) async {
    final app = await startMode(
      tester,
      const VectorPage(),
      settings: const AppSettings(
        calculator: CalculatorPreferences(defaultAngleMode: AngleMode.degrees),
      ),
    );
    final fields = find.byType(TextField).hitTestable();
    Future<void> fill(List<String> values) async {
      for (final (i, v) in values.indexed) {
        await tester.enterText(fields.at(i), v);
      }
    }

    await fill(['1', '0', '0', '0', '1', '0', '3']);
    for (final (operation, result) in [
      ('A + B', '1, 1, 0'),
      ('A - B', '1, -1, 0'),
      ('k × A', '3, 0, 0'),
      ('A · B', '0'),
      ('A × B', '0, 0, 1'),
      ('|A|', '1'),
      ('|B|', '1'),
      ('Unit vector of A', '1, 0, 0'),
      ('Angle(A, B)', '90°'),
    ]) {
      await app.tap(find.widgetWithText(ActionChip, operation));
      app.sees(result);
      expect(find.text('Error'), findsNothing, reason: operation);
    }
    await app.tapText('2D');
    await fill(['3', '4', '0', '0']);
    await app.tap(find.widgetWithText(ActionChip, '|A|'));
    app.sees('5');
    await app.tap(find.widgetWithText(ActionChip, 'Angle(A, B)'));
    expect(find.text('Error'), findsOneWidget); // B is the zero vector.
    await fill(['x']);
    await app.tap(find.widgetWithText(ActionChip, '|A|'));
    app.sees('x of A is not a number');
  });

  testWidgets('tools', (tester) async {
    final app = await startOn(tester, CalculatorPageId.tools);
    await app.enter('Search tools', 'zzz');
    app.sees('No tools found');
    await app.enter('Search tools', 'bmi');
    await app.tapText('BMI');
    await app.tapText('CALCULATE');
    app.sees('22.857');
    app.sees('not medical advice');
    await app.enter('Weight', '');
    await app.tapText('CALCULATE');
    app.sees('Weight must be a number');
    await app.back();

    await app.enter('Search tools', '');
    app.sees('Recent');
    await app.tapTooltip('Favorite Circle');
    app.sees('Favorites');
    await app.tap(find.byKey(const ValueKey('Favorites geometry.circle')));
    await app.tapText('CALCULATE');
    app.sees('78.539');
    await app.back();

    await app.enter('Search tools', 'weekday');
    await app.tapText('Weekday & Week Number');
    await app.tapTooltip('Pick a date');
    await app.tapText('OK');
    await app.tapText('CALCULATE');
    app.sees('ISO week');
    await app.back();

    await app.enter('Search tools', 'uuid');
    await app.tapText('UUID');
    await app.tapText('GENERATE');
    app.sees('UUID v4');
  });

  testWidgets('units are chosen from the lists', (tester) async {
    final app = await startOn(tester, CalculatorPageId.conversion);
    final units = find.byWidgetPredicate(
      (w) => w is DropdownButton && w.items!.length > 1,
    );
    final count = units.evaluate().length;
    await app.choose(units.at(count - 2), 'km');
    await app.choose(units.at(count - 1), 'cm');
    await tester.enterText(find.byType(TextField).hitTestable().first, '2');
    await tester.pumpAndSettle();
    expect(app.text('converted').replaceAll(',', ''), '200000');
  });

  group('Enter on the keyboard submits', () {
    Future<void> enterKey(WidgetTester tester) async {
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
    }

    testWidgets('equations', (tester) async {
      final app = await startMode(tester, const EquationPage());
      final fields = find.byType(TextField).hitTestable();
      for (final (i, v) in ['1', '-5', '6'].indexed) {
        await tester.enterText(fields.at(i), v);
      }
      await enterKey(tester);
      app.sees('x₁ = 2');
    });

    testWidgets('statistics', (tester) async {
      final app = await startMode(tester, const StatisticsPage());
      await app.enter('x', '4');
      await enterKey(tester);
      app.sees('Data (1)');
    });

    testWidgets('tables', (tester) async {
      final app = await startMode(tester, const TablePage());
      await app.enter('f(x)', 'x^2');
      await app.enter('End', '7');
      await enterKey(tester);
      expect(find.text('49'), findsOneWidget);
    });

    testWidgets('tools', (tester) async {
      final app = await startMode(
        tester,
        ToolPage(
          tool: allTools.firstWhere((t) => t.name == 'Primes in a Range'),
        ),
      );
      await app.enter('To', '20000');
      await enterKey(tester);
      app.sees('must not span more than 10000');
      await app.enter('To', '11');
      await enterKey(tester);
      app.sees('2, 3, 5, 7, 11');
    });
  });
}
