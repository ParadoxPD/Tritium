import 'package:app/core/engine.dart';
import 'package:app/core/eval_context.dart';
import 'package:app/core/eval_types.dart';
import 'package:app/services/logging_service.dart';
import 'package:app/state/matrix_calculator_state.dart';
import 'package:app/state/modulo_calculator_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  LoggerService().configure(debug: false, errors: false);

  group('ModuloCalculatorState', () {
    late EvaluationEngine engine;
    late ModuloCalculatorState state;
    BigInt big(int n) => BigInt.from(n);

    setUp(() {
      engine = EvaluationEngine();
      state = ModuloCalculatorState(engine);
    });

    void type(String number) {
      for (final c in number.replaceFirst('-', '').split('')) {
        state.appendDigit(c);
      }
      if (number.startsWith('-')) state.toggleSign();
    }

    String compute(String a, ModuloOperation op, String b) {
      state.clear();
      type(a);
      state.performOperation(op);
      type(b);
      state.equals();
      return state.error ?? state.display;
    }

    test('computes modulo 7', () {
      expect(compute('5', ModuloOperation.add, '4'), '2');
      expect(compute('2', ModuloOperation.subtract, '5'), '4');
      expect(compute('5', ModuloOperation.multiply, '6'), '2');
      expect(compute('3', ModuloOperation.divide, '5'), '2');
      expect(compute('3', ModuloOperation.power, '4'), '4');
      expect(compute('3', ModuloOperation.power, '-1'), '5');
      expect(compute('-3', ModuloOperation.add, '1'), '5');
      expect(state.result, contains('mod 7'));
    });

    test('reduces a number without an operation', () {
      type('-10');
      state.equals();
      expect(state.display, '4');
      expect(state.result, '-10 mod 7 = 4');
    });

    test('is exact for numbers beyond 64 bits', () {
      state.updateModulusFromInput('1000000007');
      final a = BigInt.parse('123456789012345678901234567890');
      expect(
        compute('$a', ModuloOperation.multiply, '$a'),
        '${a * a % big(1000000007)}',
      );
    });

    test('edits numbers', () {
      type('0');
      type('12');
      expect(state.display, '12');
      state.toggleSign();
      state.backspace();
      expect(state.display, '-1');
      state.backspace();
      expect(state.display, '0'); // Not a lone minus sign.
      state.toggleSign();
      state.backspace();
      expect(state.display, '0');
      type('9' * 100);
      expect(state.display.length, 60);
    });

    test('chains operations and lets the operator be changed', () {
      type('5');
      state.performOperation(ModuloOperation.add);
      state.performOperation(ModuloOperation.multiply);
      expect(state.expression, '5 ×');
      type('3');
      state.performOperation(ModuloOperation.add); // 15 mod 7 = 1
      expect(state.expression, '1 +');
      type('1');
      state.equals();
      expect(state.display, '2');
      type('6'); // Starts a new number after a result.
      expect(state.display, '6');
    });

    test('drops a failed operation', () {
      state.updateModulusFromInput('6');
      expect(compute('1', ModuloOperation.divide, '2'), contains('no inverse'));
      expect(state.expression, '');
      expect(
        compute('2', ModuloOperation.power, '-1'),
        contains('2 has no inverse'),
      );
      type('1');
      state.performOperation(ModuloOperation.divide);
      type('2');
      state.performOperation(ModuloOperation.add);
      expect(state.error, isNotNull);
      type('4');
      expect(state.error, isNull);
      expect(state.display, '4');
    });

    test('validates the modulus', () {
      state.updateModulusFromInput('');
      expect((state.modulus, state.error), (big(7), null));
      state.setModulusFromInput('abc');
      expect(state.error, isNotNull);
      state.setModulusFromInput('0');
      expect(state.error, isNotNull);
      state.setModulusFromInput('-5');
      expect((state.modulus, state.error), (big(5), null));
    });

    test('advanced operations', () {
      state.calculateModularInverseFor(big(3));
      expect(state.result, endsWith('= 5'));
      state.calculateModularInverseFor(big(14));
      expect(state.error, contains('no inverse'));
      state.calculateModPowerFor(big(2), big(10));
      expect(state.display, '2');
      state.calculateModPowerFor(big(7), big(-1));
      expect(state.error, isNotNull);
      state.calculateGCDFor(big(-12), big(18));
      expect(state.display, '6');
      state.calculateLCMFor(big(4), big(6));
      expect(state.display, '12');
      state.calculateLCMFor(big(4), big(0));
      expect(state.display, '0');
      state.calculateExtendedGCDFor(big(240), big(46));
      expect(state.result, contains('2 = 240 × (-9) + 46 × (47)'));
      state.calculateExtendedGCDFor(big(2).pow(70), big(2));
      expect(state.error, contains('too large'));
      state.checkCongruenceFor(big(-1), big(6));
      expect(state.result, contains('-1 ≡ 6'));
      state.checkCongruenceFor(big(1), big(6));
      expect(state.result, contains('Not congruent'));
      state.calculateEulerTotientFor(big(36));
      expect(state.display, '12');
      state.calculateEulerTotientFor(big(0));
      expect(state.error, isNotNull);
      state.calculateMatrixInverseModulo('[[1,2],[3,5]]');
      expect(state.result, contains('Inverse mod 7'));
      state.calculateMatrixInverseModulo('[[1,2],[2,4]]');
      expect(state.error, isNotNull);
      state.calculateMatrixInverseModulo('nonsense[');
      expect(state.error, isNotNull);
      expect(state.result, isNull);
    });

    test('leaves Ans alone', () {
      engine.evaluate('42', const EvalContext());
      state.calculateMatrixInverseModulo('[[1,2],[3,5]]');
      expect(engine.getVariable('Ans')?.toDisplayString(), '42');
    });
  });

  group('MatrixCalculatorState', () {
    late EvaluationEngine engine;
    late MatrixCalculatorState state;

    setUp(() {
      engine = EvaluationEngine();
      state = MatrixCalculatorState(engine)
        ..resizeMatrixA(2, 2)
        ..resizeMatrixB(2, 2);
      for (final (i, v) in [1.0, 2.0, 3.0, 4.0].indexed) {
        state.updateA(i ~/ 2, i % 2, v);
        state.updateB(i ~/ 2, i % 2, v * 2);
      }
    });

    Object? calculate(MatrixOperation op) {
      state.calculate(op);
      return switch (state.result) {
        MatrixValue(:final data) => data,
        NumberValue(:final value) => value,
        null => state.error,
        final other => other.toDisplayString(),
      };
    }

    test('performs every operation', () {
      state.updateScalar(3);
      expect(calculate(MatrixOperation.add), [
        [3, 6],
        [9, 12],
      ]);
      expect(calculate(MatrixOperation.subtract), [
        [-1, -2],
        [-3, -4],
      ]);
      expect(calculate(MatrixOperation.multiply), [
        [14, 20],
        [30, 44],
      ]);
      expect(calculate(MatrixOperation.scalarMultiply), [
        [3, 6],
        [9, 12],
      ]);
      expect(calculate(MatrixOperation.determinant), closeTo(-2, 1e-12));
      expect(calculate(MatrixOperation.transpose), [
        [1, 3],
        [2, 4],
      ]);
      expect(calculate(MatrixOperation.rank), 2);
      expect(calculate(MatrixOperation.trace), 5);
      expect(calculate(MatrixOperation.eigen), contains('5.37'));
      final inverse = calculate(MatrixOperation.inverse)! as List<List<double>>;
      expect(inverse[0][0], closeTo(-2, 1e-12));
      expect(inverse[1][1], closeTo(-0.5, 1e-12));
    });

    test('reports impossible operations', () {
      state.resizeMatrixB(3, 3);
      expect(calculate(MatrixOperation.add), isA<String>());
      expect(calculate(MatrixOperation.multiply), isA<String>());
      state.resizeMatrixA(2, 3);
      expect(calculate(MatrixOperation.determinant), isA<String>());
      state.resizeMatrixA(2, 2);
      state.updateA(1, 0, 2);
      state.updateA(1, 1, 4);
      expect(calculate(MatrixOperation.inverse), isA<String>());
    });

    test('keeps entries when resized', () {
      state.resizeMatrixA(3, 1);
      expect(state.matrixA, [
        [1],
        [3],
        [0],
      ]);
      expect((state.rowsA, state.colsA), (3, 1));
      expect((state.rowsB, state.colsB), (2, 2));
    });

    test('rejects invalid entries only where they matter', () {
      state.updateB(0, 0, double.nan);
      expect(calculate(MatrixOperation.add), contains('Matrix B'));
      expect(calculate(MatrixOperation.trace), 5);
      state.updateScalar(double.nan);
      expect(calculate(MatrixOperation.scalarMultiply), contains('scalar'));
      state.updateA(0, 0, double.nan);
      expect(calculate(MatrixOperation.trace), contains('Matrix A'));
    });

    test('removes an outdated result and leaves Ans alone', () {
      engine.evaluate('42', const EvalContext());
      calculate(MatrixOperation.trace);
      expect(engine.getVariable('Ans')?.toDisplayString(), '42');
      state.updateA(0, 0, 9);
      expect((state.result, state.operation), (null, null));
    });
  });
}
