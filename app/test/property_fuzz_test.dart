import 'dart:math' as math;

import 'package:app/core/engine.dart';
import 'package:app/core/engine_result.dart';
import 'package:app/core/eval_context.dart';
import 'package:app/core/eval_types.dart';
import 'package:app/services/algebra_service.dart';
import 'package:app/services/geometry_service.dart';
import 'package:app/services/logging_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:math_expressions/math_expressions.dart' as mexp;

void main() {
  group('Property/Fuzz - Engine/Core', () {
    late EvaluationEngine engine;
    late math.Random rng;

    setUpAll(() {
      LoggerService().enabled = false;
    });

    setUp(() {
      engine = EvaluationEngine();
      rng = math.Random(20260325);
    });

    double randDouble(double min, double max) {
      return min + rng.nextDouble() * (max - min);
    }

    int randInt(int min, int max) {
      return min + rng.nextInt(max - min + 1);
    }

    NumberValue evalNumber(
      String expr, {
      EvalContext context = const EvalContext(),
    }) {
      final result = engine.evaluate(expr, context);
      expect(
        result,
        isA<EngineSuccess>(),
        reason: 'Expected success for: $expr',
      );
      final value = (result as EngineSuccess).value;
      expect(
        value,
        isA<NumberValue>(),
        reason: 'Expected NumberValue for: $expr',
      );
      return value as NumberValue;
    }

    test('differential arithmetic fuzz vs math_expressions', () {
      final parser = mexp.GrammarParser();
      final evaluator = mexp.RealEvaluator();

      for (int i = 0; i < 500; i++) {
        final a = randDouble(-1e4, 1e4);
        final b = randDouble(-1e4, 1e4);
        final c = randDouble(-1e4, 1e4);
        final d = randDouble(-1e4, 1e4);

        final safeB = b.abs() < 1e-6 ? (b < 0 ? -1e-3 : 1e-3) : b;
        final safeD = d.abs() < 1e-6 ? (d < 0 ? -1e-3 : 1e-3) : d;

        final expr = '(($a + $safeB) * ($c - $safeD)) / ($safeB)';

        final appValue = evalNumber(expr).value;
        final refExpr = parser.parse(expr);
        final refValue = evaluator.evaluate(refExpr);

        if (appValue.isFinite && refValue.isFinite) {
          expect(
            appValue,
            closeTo(refValue, 1e-6),
            reason: 'Expr mismatch: $expr',
          );
        }
      }
    });

    test('algebraic identities fuzz', () {
      for (int i = 0; i < 600; i++) {
        final a = randDouble(-1e5, 1e5);
        final b = randDouble(-1e5, 1e5);

        final commAdd1 = evalNumber('$a + $b').value;
        final commAdd2 = evalNumber('$b + $a').value;
        expect(commAdd1, closeTo(commAdd2, 1e-9));

        final commMul1 = evalNumber('$a * $b').value;
        final commMul2 = evalNumber('$b * $a').value;
        expect(commMul1, closeTo(commMul2, 1e-6));

        final identity = evalNumber('($a + $b) - $b').value;
        expect(identity, closeTo(a, 1e-6));
      }
    });

    test('modulo invariants fuzz', () {
      for (int i = 0; i < 700; i++) {
        final a = randInt(-1000000, 1000000);
        final m = randInt(1, 10000);

        final value = evalNumber('$a % $m').value;
        expect(value >= 0, true, reason: '$a % $m produced $value');
        expect(value < m, true, reason: '$a % $m produced $value');
      }
    });

    test('trigonometric identity fuzz (radians)', () {
      for (int i = 0; i < 400; i++) {
        final x = randDouble(-1000, 1000);
        final sinX = evalNumber('sin($x)').value;
        final cosX = evalNumber('cos($x)').value;
        final lhs = sinX * sinX + cosX * cosX;
        expect(lhs, closeTo(1, 1e-8));
      }
    });

    test('sqrt/abs consistency fuzz', () {
      for (int i = 0; i < 500; i++) {
        final x = randDouble(-1e6, 1e6);
        final sqRoot = evalNumber('sqrt(($x)^2)').value;
        expect(sqRoot, closeTo(x.abs(), 1e-5));
      }
    });

    test('expression crash-resistance fuzz', () {
      const ops = ['+', '-', '*', '/', '^'];

      String buildExpr(int depth) {
        if (depth <= 0) {
          final n = randDouble(-200, 200);
          return n.toStringAsFixed(3);
        }

        final roll = rng.nextInt(8);
        if (roll == 0) return 'sin(${buildExpr(depth - 1)})';
        if (roll == 1) return 'cos(${buildExpr(depth - 1)})';
        if (roll == 2) return 'sqrt((${buildExpr(depth - 1)})^2)';

        final left = buildExpr(depth - 1);
        final right = buildExpr(depth - 1);
        final op = ops[rng.nextInt(ops.length)];
        return '($left $op $right)';
      }

      for (int i = 0; i < 500; i++) {
        final expr = buildExpr(3 + rng.nextInt(3));

        expect(
          () => engine.evaluate(expr, const EvalContext()),
          returnsNormally,
          reason: 'Engine threw unexpectedly for $expr',
        );

        final result = engine.evaluate(expr, const EvalContext());
        expect(result is EngineSuccess || result is EngineError, true);
      }
    });

    test('service-level invariants fuzz (gcd + distance symmetry)', () {
      final algebra = AlgebraService();
      final geometry = GeometryService();

      for (int i = 0; i < 500; i++) {
        final a = randInt(1, 100000);
        final b = randInt(1, 100000);
        final g = algebra.gcdMany([a, b]);

        expect(a % g, 0, reason: 'gcd does not divide a: gcd($a,$b)=$g');
        expect(b % g, 0, reason: 'gcd does not divide b: gcd($a,$b)=$g');

        final x1 = randDouble(-1000, 1000);
        final y1 = randDouble(-1000, 1000);
        final x2 = randDouble(-1000, 1000);
        final y2 = randDouble(-1000, 1000);

        final d1 = geometry.distance2D(x1, y1, x2, y2);
        final d2 = geometry.distance2D(x2, y2, x1, y1);
        expect(d1, closeTo(d2, 1e-10));
      }
    });
  });
}
