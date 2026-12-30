import 'package:app/core/engine.dart';
import 'package:app/core/engine_result.dart';
import 'package:app/core/eval_context.dart';
import 'package:app/core/eval_types.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('EvaluationEngine e2e', () {
    late EvaluationEngine engine;

    setUp(() {
      engine = EvaluationEngine();
    });

    NumberValue evaluateNumber(
      String expression, {
      EvalContext context = const EvalContext(),
    }) {
      final result = engine.evaluate(expression, context);
      expect(result, isA<EngineSuccess>(), reason: 'Expression: $expression');
      final value = (result as EngineSuccess).value;
      expect(value, isA<NumberValue>(), reason: 'Expression: $expression');
      return value as NumberValue;
    }

    EngineError evaluateError(
      String expression, {
      EvalContext context = const EvalContext(),
    }) {
      final result = engine.evaluate(expression, context);
      expect(result, isA<EngineError>(), reason: 'Expression: $expression');
      return result as EngineError;
    }

    test('arithmetic precedence and implicit multiplication', () {
      expect(evaluateNumber('2 + 3 * 4').value, 14);
      expect(evaluateNumber('2(3+4)').value, 14);
      expect(evaluateNumber('3(2+2)').value, 12);
    });

    test('factorial and root paths', () {
      expect(evaluateNumber('5!').value, 120);
      expect(evaluateNumber('√16').value, 4);
      expect(evaluateNumber('3√27').value, closeTo(3, 1e-10));
    });

    test('trigonometric functions obey angle mode', () {
      final degCtx = const EvalContext(angleMode: AngleMode.degrees);
      expect(
        evaluateNumber('sin(90)', context: degCtx).value,
        closeTo(1, 1e-10),
      );

      final radCtx = const EvalContext(angleMode: AngleMode.radians);
      expect(
        evaluateNumber('sin(1.57079632679)', context: radCtx).value,
        closeTo(1, 1e-6),
      );
    });

    test('domain errors bubble up as engine errors', () {
      expect(evaluateError('ln(0)').type, ErrorType.domainError);
      expect(evaluateError('acos(2)').type, ErrorType.domainError);
      expect(evaluateError('1 / 0').type, ErrorType.divisionByZero);
      expect(evaluateError('7 % 0').type, ErrorType.divisionByZero);
    });

    test('complex arithmetic works', () {
      final result = engine.evaluate('i*i', const EvalContext());
      expect(result, isA<EngineSuccess>());
      final value = (result as EngineSuccess).value;
      expect(value, isA<ComplexValue>());
      final complex = value as ComplexValue;
      expect(complex.real, closeTo(-1, 1e-10));
      expect(complex.imaginary, closeTo(0, 1e-10));
    });

    test('matrix operations work end-to-end', () {
      final det = evaluateNumber('det([[1,2],[3,4]])').value;
      expect(det, closeTo(-2, 1e-10));

      final result = engine.evaluate('inv([[1,2],[3,4]])', const EvalContext());
      expect(result, isA<EngineSuccess>());
      final matrix = (result as EngineSuccess).value as MatrixValue;
      expect(matrix.rows, 2);
      expect(matrix.cols, 2);
      expect(matrix.data[0][0], closeTo(-2, 1e-10));
    });

    test('modulo and number theory functions', () {
      expect(evaluateNumber('modpow(5, 117, 19)').value, 1);
      expect(evaluateNumber('modinv(3, 11)').value, 4);
      expect(evaluateNumber('gcd(84, 30)').value, 6);
      expect(evaluateNumber('lcm(21, 6)').value, 42);
      expect(evaluateNumber('phi(9)').value, 6);
    });

    test('geometry module functions', () {
      expect(evaluateNumber('circle_area(2)').value, closeTo(12.56637, 1e-4));
      expect(evaluateNumber('distance2d(0,0,3,4)').value, 5);
      expect(evaluateNumber('sphere_volume(3)').value, closeTo(113.0973, 1e-3));
    });

    test('finance module functions', () {
      expect(evaluateNumber('pct_of(15, 80)').value, 12);
      expect(evaluateNumber('discount(100, 20)').value, 80);
      expect(evaluateNumber('tip(120, 18)').value, closeTo(21.6, 1e-10));
      expect(evaluateNumber('roi(1200, 1000)').value, 20);
      expect(evaluateNumber('margin(200, 140)').value, closeTo(30, 1e-10));
    });

    test('assignment, stored variables, and Ans update', () {
      final first = engine.evaluate('let A = 42', const EvalContext());
      expect(first, isA<EngineSuccess>());
      expect((first as EngineSuccess).value.toDisplayString(), '42');

      expect(evaluateNumber('A + 8').value, 50);
      expect(evaluateNumber('Ans + 1').value, 51);
    });

    test('boolean comparisons evaluate correctly', () {
      final eq =
          engine.evaluate('3 == 3', const EvalContext()) as EngineSuccess;
      final lt = engine.evaluate('3 < 2', const EvalContext()) as EngineSuccess;
      expect((eq.value as BooleanValue).value, true);
      expect((lt.value as BooleanValue).value, false);
    });

    test('unknown identifiers and functions return engine errors', () {
      expect(
        evaluateError('undefinedVar + 2').type,
        ErrorType.undefinedVariable,
      );
      expect(evaluateError('unknownFn(2)').type, ErrorType.undefinedFunction);
    });
  });
}
