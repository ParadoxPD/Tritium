import 'dart:math' as math;

import 'package:app/core/math/calculus.dart';
import 'package:app/core/math/equations.dart';
import 'package:app/core/math/statistics.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('integrate', () {
    test('matches known integrals', () {
      expect(integrate((x) => x * x, 0, 3), closeTo(9, 1e-10));
      expect(integrate(math.sin, 0, math.pi), closeTo(2, 1e-10));
      expect(integrate(math.exp, 0, 1), closeTo(math.e - 1, 1e-10));
      expect(
        integrate((x) => math.exp(-x * x), -10, 10),
        closeTo(math.sqrt(math.pi), 1e-9),
      );
    });

    test('handles reversed and equal limits', () {
      expect(integrate((x) => x, 2, 0), closeTo(-2, 1e-12));
      expect(integrate((x) => x, 2, 2), 0);
    });

    test('is not fooled by a period that matches the interval', () {
      final result = integrate(
        (x) => math.pow(math.sin(math.pi * x), 2).toDouble(),
        0,
        8,
      );
      expect(result, closeTo(4, 1e-9));
    });

    test('is NaN for undefined, divergent or infinite cases', () {
      expect(integrate((x) => math.log(x), -1, 1), isNaN);
      expect(integrate((x) => 1 / x, 0, 1), isNaN);
      expect(integrate((x) => 1 / (x * x), -1, 1), isNaN);
      expect(integrate((x) => x, 0, double.infinity), isNaN);
    });
  });

  group('differentiate', () {
    test('matches known derivatives', () {
      expect(differentiate((x) => x * x * x, 2), closeTo(12, 1e-8));
      expect(differentiate(math.sin, 0), closeTo(1, 1e-9));
      expect(differentiate(math.exp, 1), closeTo(math.e, 1e-8));
      expect(differentiate((_) => 5, 3), closeTo(0, 1e-12));
    });

    test('is NaN where no derivative exists', () {
      expect(differentiate((x) => x.abs(), 0), isNaN);
      expect(differentiate((x) => x < 0 ? 0 : 1, 0), isNaN);
      expect(differentiate((x) => 1 / x, 0), isNaN);
    });
  });

  group('summation', () {
    test('includes both ends', () {
      expect(summation((n) => n, 1, 100), 5050);
      expect(summation((n) => n, 3, 3), 3);
      expect(summation((n) => n, 3, 2), 0);
    });

    test('does not lose small terms', () {
      expect(summation((_) => 0.1, 1, 1000), 100);
    });

    test('is NaN when a term is undefined or there are too many', () {
      expect(summation((n) => 1 / n, 0, 3), isNaN);
      expect(summation((n) => n, 0, 100000), isNaN);
    });
  });

  group('solvePolynomial', () {
    void expectRoots(List<double> c, List<(double, double)> expected) {
      final roots = solvePolynomial(c).roots;
      expect(roots.length, expected.length, reason: '$c gave $roots');
      for (var i = 0; i < roots.length; i++) {
        expect(roots[i].$1, closeTo(expected[i].$1, 1e-7), reason: '$c');
        expect(roots[i].$2, closeTo(expected[i].$2, 1e-7), reason: '$c');
      }
    }

    test('solves quadratics', () {
      expectRoots([1, -5, 6], [(2, 0), (3, 0)]);
      expectRoots([1, -2, 1], [(1, 0)]);
      expectRoots([1, 0, 1], [(0, 1), (0, -1)]);
      expectRoots([-1, 0, 4], [(-2, 0), (2, 0)]);
    });

    test('keeps small roots next to large ones exact', () {
      final roots = solvePolynomial([1, -1e9, 1]).roots;
      expect(roots.first.$1, closeTo(1e-9, 1e-20));
      expect(roots.last.$1, closeTo(1e9, 1));
    });

    test('does not split a double root through rounding', () {
      expect(solvePolynomial([0.1, 0.2, 0.1]).roots, hasLength(1));
    });

    test('solves cubics', () {
      expectRoots([1, -6, 11, -6], [(1, 0), (2, 0), (3, 0)]);
      expectRoots([1, -3, 3, -1], [(1, 0)]);
      expectRoots([1, -4, 5, -2], [(1, 0), (2, 0)]);
      expectRoots(
        [1, 0, 0, -8],
        [(2, 0), (-1, math.sqrt(3)), (-1, -math.sqrt(3))],
      );
      expectRoots([1, 0, -1, 0], [(-1, 0), (0, 0), (1, 0)]);
      expectRoots([1, 0, 0, 0], [(0, 0)]);
    });

    test('finds every root of generated cubics', () {
      final random = math.Random(1);
      for (var i = 0; i < 500; i++) {
        final r = [for (var k = 0; k < 3; k++) random.nextInt(41) - 20.0];
        final roots = solvePolynomial([
          1,
          -(r[0] + r[1] + r[2]),
          r[0] * r[1] + r[0] * r[2] + r[1] * r[2],
          -r[0] * r[1] * r[2],
        ]).roots;
        final expected = r.toSet().toList()..sort();
        expect(roots.length, expected.length, reason: '$r gave $roots');
        for (var k = 0; k < roots.length; k++) {
          expect(roots[k].$1, closeTo(expected[k], 1e-6), reason: '$r');
          expect(roots[k].$2, 0);
        }
      }
    });

    test('lowers the degree for leading zeros', () {
      final linear = solvePolynomial([0, 2, -4]);
      expect(linear.degree, 1);
      expect(linear.roots, [(2.0, 0.0)]);
      expect(solvePolynomial([0, 0, 5]).roots, isEmpty);
      expect(solvePolynomial([0, 0, 0]).isIdentity, isTrue);
    });

    test('copes with extreme coefficients', () {
      expectRoots([1e200, -3e200, 2e200], [(1, 0), (2, 0)]);
      expect(() => solvePolynomial([1, 1, 1, 1, 1]), throwsArgumentError);
    });
  });

  group('solveSystem', () {
    test('finds the unique solution', () {
      final s = solveSystem(
        [
          [2, 1],
          [1, -1],
        ],
        [5, 1],
      );
      expect(s.kind, SystemKind.unique);
      expect(s.values![0], closeTo(2, 1e-12));
      expect(s.values![1], closeTo(1, 1e-12));
    });

    test('tells no solution from infinitely many', () {
      const a = [
        [1.0, 1.0],
        [2.0, 2.0],
      ];
      expect(solveSystem(a, [1, 3]).kind, SystemKind.none);
      expect(solveSystem(a, [1, 2]).kind, SystemKind.infinite);
    });
  });

  group('Summary', () {
    test('describes a data set', () {
      final s = Summary.of([
        for (final x in [2, 4, 4, 4, 5, 5, 7, 9]) (x.toDouble(), 1),
      ])!;
      expect(s.count, 8);
      expect(s.sum, 40);
      expect(s.sumOfSquares, 232);
      expect(s.mean, 5);
      expect(s.populationDeviation, 2);
      expect(s.sampleDeviation, closeTo(math.sqrt(32 / 7), 1e-12));
      expect([s.minimum, s.firstQuartile, s.median], [2, 4, 4.5]);
      expect([s.thirdQuartile, s.maximum], [6, 9]);
    });

    test('treats a frequency like repeated values', () {
      final weighted = Summary.of([(1, 3), (5, 2)])!;
      final repeated = Summary.of([(1, 1), (1, 1), (1, 1), (5, 1), (5, 1)])!;
      expect(weighted.mean, closeTo(repeated.mean, 1e-12));
      expect(weighted.median, repeated.median);
      expect(weighted.thirdQuartile, repeated.thirdQuartile);
      expect(
        weighted.sampleDeviation,
        closeTo(repeated.sampleDeviation!, 1e-12),
      );
    });

    test('handles no data, one value and large offsets', () {
      expect(Summary.of([]), isNull);
      expect(Summary.of([(3, 0)]), isNull);
      final one = Summary.of([(3, 1)])!;
      expect(one.sampleDeviation, isNull);
      expect([one.firstQuartile, one.median, one.thirdQuartile], [3, 3, 3]);
      final offset = Summary.of([(1e9 + 1, 1), (1e9 + 2, 1), (1e9 + 3, 1)])!;
      expect(offset.sampleDeviation, closeTo(1, 1e-9));
    });
  });

  group('Regression', () {
    /// Fits points of a known curve and expects its coefficients back.
    void recovers(RegressionType type, List<double> expected, RealFunction f) {
      final fit = Regression.fit(type, [
        for (var x = 1.0; x <= 6; x++) Sample(x, y: f(x)),
      ]);
      for (var i = 0; i < expected.length; i++) {
        expect(
          fit.coefficients[i],
          closeTo(expected[i], 1e-8),
          reason: type.name,
        );
      }
      expect(fit.rSquared, closeTo(1, 1e-9), reason: type.name);
      expect(fit.predict(10), closeTo(f(10), 1e-6 * f(10).abs()));
    }

    test('recovers every kind of curve', () {
      recovers(RegressionType.linear, [1, 2], (x) => 1 + 2 * x);
      recovers(RegressionType.quadratic, [
        1,
        -2,
        3,
      ], (x) => 1 - 2 * x + 3 * x * x);
      recovers(RegressionType.exponential, [
        2,
        0.5,
      ], (x) => 2 * math.exp(0.5 * x));
      recovers(RegressionType.power, [
        3,
        1.5,
      ], (x) => 3 * math.pow(x, 1.5).toDouble());
      recovers(RegressionType.logarithmic, [1, 4], (x) => 1 + 4 * math.log(x));
    });

    test('has no correlation for constant y', () {
      final fit = Regression.fit(RegressionType.linear, const [
        Sample(1, y: 5),
        Sample(2, y: 5),
      ]);
      expect(fit.r, isNull);
      expect(fit.predict(9), 5);
    });

    test('rejects data that does not fit the curve', () {
      const same = [Sample(1, y: 1), Sample(1, y: 2)];
      const negative = [Sample(-1, y: -1), Sample(2, y: 3)];
      expect(
        () => Regression.fit(RegressionType.linear, same),
        throwsArgumentError,
      );
      expect(
        () => Regression.fit(RegressionType.power, negative),
        throwsArgumentError,
      );
      expect(
        () => Regression.fit(RegressionType.exponential, negative),
        throwsArgumentError,
      );
      expect(
        () => Regression.fit(RegressionType.quadratic, negative),
        throwsArgumentError,
      );
    });

    test('is undefined outside the domain of the curve', () {
      const data = [Sample(1, y: 1), Sample(2, y: 3)];
      for (final type in [RegressionType.power, RegressionType.logarithmic]) {
        expect(Regression.fit(type, data).predict(-1), isNaN);
      }
    });
  });

  test('a quadratic curve needs three different x values', () {
    expect(
      () => Regression.fit(RegressionType.quadratic, const [
        Sample(1, y: 1),
        Sample(1, y: 2),
        Sample(2, y: 3),
        Sample(2, y: 5),
      ]),
      throwsArgumentError,
    );
  });
}
