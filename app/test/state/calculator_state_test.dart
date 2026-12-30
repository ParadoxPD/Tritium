import 'package:app/core/engine.dart';
import 'package:app/core/engine_result.dart';
import 'package:app/core/eval_context.dart';
import 'package:app/services/app_settings_service.dart';
import 'package:app/services/logging_service.dart';
import 'package:app/state/calculator_keys.dart';
import 'package:app/state/calculator_state.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  LoggerService().configure(debug: false, errors: false);

  late EvaluationEngine engine;
  late AppSettingsService settings;
  late CalculatorState state;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    engine = EvaluationEngine();
    settings = AppSettingsService();
    state = CalculatorState(engine, settings);
    await pumpEventQueue();
  });

  void type(String keys) => keys.split(' ').forEach(state.press);

  /// Types [keys] on an empty display and returns the result.
  String result(String keys) {
    state.clear();
    type(keys);
    state.evaluate();
    return state.display;
  }

  CalculatorKey key(String label) =>
      scientificKeys(hyp: state.isHyp).firstWhere((k) => k.label == label);

  group('typing', () {
    test('inserts and deletes at the cursor', () {
      type('1 2 3 ← ← 9');
      expect(state.controller.text, '1923');
      type('DEL');
      expect(state.controller.text, '123');
      type('→ → → → 4');
      expect(state.controller.text, '1234');
      type('← ← ← ← ← DEL');
      expect(state.controller.text, '1234');
    });

    test('replaces the selection', () {
      type('1 2 3');
      state.controller.selection = const TextSelection(
        baseOffset: 0,
        extentOffset: 2,
      );
      type('9');
      expect(state.controller.text, '93');
      state.controller.selection = const TextSelection(
        baseOffset: 0,
        extentOffset: 2,
      );
      type('DEL');
      expect(state.controller.text, '');
    });

    test('DEL removes whole functions', () {
      for (final label in ['sin', 'sin⁻¹', 'log', 'Ans', 'nCr', ',']) {
        state.clear();
        type('1 $label DEL');
        expect(state.controller.text, '1', reason: label);
      }
    });
  });

  group('results', () {
    test('evaluates keypad input', () {
      expect(result('1 + 2 × 3'), '7');
      expect(result('√ ( 9 ) + 2 x³'), '11');
      expect(result('5 x!'), '120');
      expect(result('2 ×10ˣ 3'), '2000');
      expect(result('5 0 %'), '0.5');
      expect(result('2 x⁻¹'), '0.5');
      expect(result('8 ³√ DEL DEL 3 √ 2 7').isNotEmpty, isTrue);
    });

    test('closes parentheses only when asked to', () async {
      expect(result('sin 0'), '0');
      await settings.updateCalculator(
        (c) => c.copyWith(autoCloseParentheses: false),
      );
      expect(result('sin 0'), startsWith('Error'));
    });

    test('shows errors and recovers', () {
      expect(result('1 ÷ 0'), startsWith('Error'));
      expect(state.hasError, isTrue);
      expect(result('1 + 1'), '2');
      expect(state.hasError, isFalse);
      state.clear();
      state.evaluate();
      expect(state.display, '0');
    });

    test('reuses the last answer', () {
      result('6 × 7');
      expect(result('Ans + 1'), '43');
    });

    test('follows changed number settings', () async {
      result('1 0 0 0 ÷ 3');
      await settings.updateCalculator(
        (c) => c.copyWith(decimalPrecision: 4, thousandSeparator: true),
      );
      expect(state.display, '333.3333');
      expect(result('1 2 3 4 5 × 1'), contains(','));
    });

    test('shows fractions', () {
      result('3 ÷ 4');
      type('a/b');
      expect(state.display, '3/4');
      type('a/b');
      expect(state.display, '0.75');
      result('π');
      type('a/b');
      expect(state.display, startsWith('≈ '));
      result('1 ×10ˣ 3 0');
      type('a/b');
      expect(state.display, isNot(contains('/')));
    });
  });

  group('modifiers', () {
    test('SHIFT and ALPHA apply to one key', () {
      state.press('SHIFT');
      expect(state.take(key('sin')), 'sin⁻¹');
      expect(state.take(key('sin')), 'sin');
      state.press('ALPHA');
      expect(state.take(key('sin')), 'A');
      expect(state.isAlpha, isFalse);
    });

    test('SHIFT and ALPHA exclude each other', () {
      state.press('SHIFT');
      state.press('ALPHA');
      expect((state.isShift, state.isAlpha), (false, true));
      state.press('SHIFT');
      expect((state.isShift, state.isAlpha), (true, false));
      state.press('SHIFT');
      expect(state.isShift, isFalse);
    });

    test('HYP lasts until a hyperbolic function is used', () {
      state.press('HYP');
      expect(state.take(key('7')), '7');
      expect(state.isHyp, isTrue);
      state.press('SHIFT');
      expect(state.take(key('sinh')), 'sinh⁻¹');
      expect(state.isHyp, isFalse);
    });

    test('DRG switches the angle unit and saves it', () async {
      expect(result('sin 9 0'), isNot('1'));
      type('DRG');
      await pumpEventQueue();
      expect(state.angleMode, AngleMode.degrees);
      expect(result('sin 9 0'), '1');
      final restarted = AppSettingsService();
      await restarted.load();
      expect(restarted.settings.calculator.defaultAngleMode, AngleMode.degrees);
    });
  });

  group('memory', () {
    test('STO stores in the chosen variable', () {
      type('4 2 STO');
      expect(state.isStoreMode, isTrue);
      expect(state.isEnabled(key('7')), isFalse);
      expect(state.isEnabled(key('sin')), isTrue);
      expect(state.isEnabled(key('AC')), isTrue);
      state.press(state.take(key('sin')));
      expect(state.controller.text, '42 → A');
      state.evaluate();
      expect(state.getValue('A'), '42');
      expect(result('A + 1'), '43');
      expect(state.getValue('B'), '');
    });

    test('stores in A as well as X with open parentheses', () {
      type('sin 0');
      state.insertAtCursor(' → X');
      state.evaluate();
      expect(state.getValue('X'), '0');
    });

    test('M+ and M- add up', () {
      type('5 M+');
      expect(state.getValue('M'), '5');
      state.clear();
      type('2 M-');
      expect(state.getValue('M'), '3');
      state.clear();
      type('M+'); // Uses the last answer, 2.
      expect(state.getValue('M'), '5');
      state.clear();
      type('1 ÷ 0 M+');
      expect(state.getValue('M'), '5');
    });

    test('is kept across restarts and removed by RESET', () async {
      type('5 M+');
      await pumpEventQueue();
      final restarted = EvaluationEngine();
      await settings.restoreMemory(restarted);
      expect(restarted.getVariable('M')?.toDisplayString(), '5');
      type('RESET');
      await pumpEventQueue();
      expect(state.getValue('M'), '');
      expect(state.controller.text, '');
    });
  });

  group('history', () {
    test('keeps successful calculations, newest first', () {
      result('1 + 1');
      result('1 ÷ 0');
      result('2 + 2');
      result('2 + 2');
      expect(state.history, [
        (expression: '2+2', result: '4'),
        (expression: '1+1', result: '2'),
      ]);
      state.recall(state.history.last);
      expect(state.controller.text, '1+1');
    });

    test('is limited, saved and can be cleared', () async {
      for (var i = 0; i < 60; i++) {
        state.clear();
        state.insertAtCursor('$i+1');
        state.evaluate();
      }
      expect(state.history, hasLength(50));
      await pumpEventQueue();
      final restarted = CalculatorState(engine, settings);
      await pumpEventQueue();
      expect(restarted.history.first, (expression: '59+1', result: '60'));
      restarted.dispose();
      await state.clearHistory();
      final empty = CalculatorState(engine, settings);
      await pumpEventQueue();
      expect(empty.history, isEmpty);
      empty.dispose();
    });

    test('survives unreadable data', () async {
      SharedPreferences.setMockInitialValues({'calculation_history': 'oops'});
      final other = CalculatorState(engine, settings);
      await pumpEventQueue();
      expect(other.history, isEmpty);
      other.dispose();
    });
  });

  test('remembers the keypad mode', () async {
    expect(state.uiMode, CalculatorUIMode.basic);
    type('Sci');
    await pumpEventQueue();
    final restarted = CalculatorState(engine, settings);
    await pumpEventQueue();
    expect(restarted.uiMode, CalculatorUIMode.scientific);
    restarted.dispose();
    SharedPreferences.setMockInitialValues({});
    await state.reset();
    expect(state.uiMode, CalculatorUIMode.basic);
  });

  test('traces only its own calculations, and only on request', () async {
    result('1 + 2 × 3');
    expect(state.trace, isNull);
    await settings.updateDeveloper(
      (d) => d.copyWith(showCalculationSteps: true),
    );
    result('1 + 2 × 3');
    expect(state.trace!.steps, ['2 × 3 = 6', '1 + (2 × 3) = 7']);
    expect(state.trace!.tree, '+\n  1\n  ×\n    2\n    3');
    engine.evaluate('9*9', const EvalContext());
    expect(state.trace!.steps, hasLength(2));
    state.clear();
    expect(state.trace, isNull);
  });

  test('the engine understands every key', () {
    // Something sensible around each key's text.
    const surroundings = {
      ',': ('max(1', '2)'),
      '^': ('2', '2'),
      'xⁿ': ('2', '2'),
      '×10ˣ': ('2', '2'),
      '√': ('', '4'),
      '³√': ('', '8'),
      'ⁿ√': ('3', '8'),
      '10ˣ': ('', '2'),
      'eˣ': ('', '2'),
      '(': ('', '1)'),
      ')': ('(1', ''),
      '.': ('1', '5'),
      'x²': ('3', ''),
      'x³': ('3', ''),
      'x⁻¹': ('3', ''),
      'x!': ('3', ''),
      '%': ('3', ''),
      '+': ('1', '1'),
      '-': ('1', '1'),
      '×': ('1', '1'),
      '÷': ('1', '1'),
      'nCr': ('', '5,2)'),
      'nPr': ('', '5,2)'),
      'Pol': ('', '3,4)'),
      'Rec': ('', '3,4)'),
      'RanInt': ('', '1,6)'),
      'cosh⁻¹': ('', '2)'),
      'tanh⁻¹': ('', '0.5)'),
    };
    const actions = {
      'SHIFT', 'ALPHA', 'HYP', 'MODE', 'SETUP', '←', '→', 'RCL', 'STO', //
      'DEL', 'AC', 'RESET', '=', 'a/b', 'DRG', 'M+', 'M-', 'Sci', 'CONST',
      'CONV', 'STAT', 'TABL', 'EQN', 'VECTOR', '∫dx', 'd/dx', 'Σ',
    };
    for (final name in storableVariables) {
      state.clear();
      state.insertAtCursor('2 → $name');
      state.evaluate();
    }
    final labels = {
      for (final k in [
        ...basicKeys,
        ...scientificKeys(hyp: false),
        ...scientificKeys(hyp: true),
      ])
        for (final label in [k.label, k.shift, k.alpha]) ?label,
    }.difference(actions);
    expect(labels.length, greaterThan(50));

    for (final label in labels) {
      final (before, after) =
          surroundings[label] ??
          (keyText[label]?.endsWith('(') ?? false ? ('', '1)') : ('', ''));
      state.clear();
      state.insertAtCursor(before);
      state.press(label);
      state.insertAtCursor(after);
      state.evaluate();
      expect(
        state.hasError,
        isFalse,
        reason: '$label: ${state.controller.text} gave ${state.display}',
      );
    }
  });

  test('developer tracing covers every kind of expression', () {
    engine.traceEnabled = true;
    for (final input in [
      '-3!+50%',
      '3√8',
      '√(4)',
      'det([[1,2],[3,4]])',
      'dot([1,2],[3,4])',
      '5 % 3 == 2',
      '1 != 2',
      '1 < 2',
      '1 > 2',
      '1 <= 2',
      '1 >= 2',
      '2^3 - 6/3',
      '7 → A',
    ]) {
      final outcome = engine.evaluate(input, const EvalContext());
      expect(outcome, isA<EngineSuccess>(), reason: input);
      expect(engine.lastTrace!.tree, isNotEmpty, reason: input);
    }
  });
}
