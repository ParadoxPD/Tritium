import 'dart:math' as math;

import 'package:app/core/eval_types.dart';
import 'package:app/core/math/complex_math.dart';
import 'package:app/core/math/linear_algebra.dart' as la;
import 'package:app/core/math/number_theory.dart' as nt;
import 'package:app/core/math/real_math.dart';
import 'package:app/core/number_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('real_math', () {
    test('nearlyEqual', () {
      expect(nearlyEqual(0.1 + 0.2, 0.3), isTrue);
      expect(nearlyEqual(1, 1 + 1e-12), isFalse);
      expect(nearlyEqual(0, 1e-300), isFalse);
      expect(nearlyEqual(double.infinity, double.infinity), isTrue);
      expect(nearlyEqual(double.infinity, 1), isFalse);
    });

    test('expm1 and log1p keep small values', () {
      expect(expm1(1e-15), closeTo(1e-15, 1e-28));
      expect(log1p(1e-15), closeTo(1e-15, 1e-28));
      expect(expm1(0), 0);
      expect(log1p(0), 0);
      expect(expm1(2), closeTo(math.exp(2) - 1, 1e-12));
      expect(log1p(2), closeTo(math.log(3), 1e-15));
    });

    test('floorMod', () {
      expect(floorMod(-7, 3), 2);
      expect(floorMod(-1e-20, 5), 0);
      expect(floorMod(1, 0), isNaN);
    });

    test('nthRoot and realPow', () {
      expect(nthRoot(-8, 3), -2);
      expect(nthRoot(-8, 2), isNaN);
      expect(nthRoot(5, 0), isNaN);
      expect(realPow(-8, 1 / 3), -2);
      expect(realPow(-8, math.pi), isNaN);
      expect(realPow(-2, 0.5), isNaN);
    });

    test('gamma', () {
      expect(gamma(5), closeTo(24, 1e-10));
      expect(gamma(0.5), closeTo(math.sqrt(math.pi), 1e-12));
      expect(gamma(-0.5), closeTo(-2 * math.sqrt(math.pi), 1e-11));
      expect(gamma(0), isNaN);
      expect(gamma(-3), isNaN);
    });

    test('hypot does not overflow or underflow', () {
      expect(hypot([3e200, 4e200]), closeTo(5e200, 1e186));
      expect(hypot([3e-200, 4e-200]), closeTo(5e-200, 1e-214));
      expect(hypot([]), 0);
    });

    test('logBase rejects invalid bases', () {
      expect(logBase(8, 2), 3);
      expect(logBase(8, 1), isNaN);
      expect(logBase(-8, 2), isNaN);
    });
  });

  group('complex_math', () {
    test('square root is principal in every quadrant', () {
      for (final z in [(3.0, 4.0), (-3.0, 4.0), (-3.0, -4.0), (3.0, -4.0)]) {
        final root = complexSqrt(z);
        final squared = complexMultiply(root, root);
        expect(root.$1, greaterThanOrEqualTo(0));
        expect(squared.$1, closeTo(z.$1, 1e-12));
        expect(squared.$2, closeTo(z.$2, 1e-12));
      }
    });

    test('division avoids overflow', () {
      final q = complexDivide((1e200, 1e200), (1e200, 1e200))!;
      expect(q, (1.0, 0.0));
      expect(complexDivide((1, 1), (0, 2)), (0.5, -0.5));
      expect(complexDivide((1, 1), (0, 0)), isNull);
    });

    test('powers of zero', () {
      expect(complexPow((0, 0), (0, 0)), (1.0, 0.0));
      expect(complexPow((0, 0), (2, 0)), (0.0, 0.0));
      expect(complexPow((0, 0), (-1, 0)), isNull);
    });
  });

  group('linear_algebra', () {
    final random = math.Random(7);
    la.Matrix randomMatrix(int n) => [
      for (var i = 0; i < n; i++)
        [for (var j = 0; j < n; j++) random.nextDouble() * 20 - 10],
    ];

    test('inverse times matrix is the identity', () {
      for (var n = 1; n <= 10; n++) {
        final a = randomMatrix(n);
        final product = la.multiply(a, la.inverse(a)!);
        for (var i = 0; i < n; i++) {
          for (var j = 0; j < n; j++) {
            expect(product[i][j], closeTo(i == j ? 1 : 0, 1e-8));
          }
        }
      }
    });

    test('eigenvalues match the trace and determinant', () {
      for (var n = 1; n <= 10; n++) {
        for (var round = 0; round < 10; round++) {
          final a = randomMatrix(n);
          final values = la.eigenvalues(a)!;
          var trace = 0.0;
          for (var i = 0; i < n; i++) {
            trace += a[i][i];
          }
          final sum = values.fold(0.0, (s, z) => s + z.$1);
          final product = values.fold((1.0, 0.0), complexMultiply);
          final det = la.determinant(a);
          expect(sum, closeTo(trace, 1e-7));
          expect(product.$1, closeTo(det, det.abs() * 1e-6 + 1e-6));
          expect(product.$2, closeTo(0, det.abs() * 1e-6 + 1e-6));
        }
      }
    });

    test('a 4-cycle permutation has the 4th roots of unity', () {
      final values = la.eigenvalues([
        [0, 1, 0, 0],
        [0, 0, 1, 0],
        [0, 0, 0, 1],
        [1, 0, 0, 0],
      ])!;
      expect(values, hasLength(4));
      for (final z in values) {
        expect(complexAbs(z), closeTo(1, 1e-9));
      }
      expect(values.first.$1, closeTo(1, 1e-9));
    });

    test('singular systems are detected at any scale', () {
      expect(
        la.inverse([
          [0.1, 0.2],
          [0.3, 0.6],
        ]),
        isNull,
      );
      expect(
        la.inverse([
          [0, 0],
          [0, 1.5],
        ]),
        isNull,
      );
      expect(
        la.inverse([
          [1, 0],
          [0, 1e-20],
        ]),
        isNotNull,
      );
    });

    test('empty matrices', () {
      expect(la.rank([]), 0);
      expect(la.determinant([]), 1);
      expect(la.transpose([]), isEmpty);
    });
  });

  group('number_theory', () {
    test('primes agree with a sieve', () {
      const limit = 2000;
      final composite = List.filled(limit, false);
      for (var p = 2; p < limit; p++) {
        expect(nt.isPrime(p), !composite[p], reason: '$p');
        for (var k = p * 2; k < limit; k += p) {
          composite[k] = true;
        }
      }
      expect(nt.isPrime(1), isFalse);
      expect(nt.isPrime(-7), isFalse);
    });

    test('prime factors multiply back', () {
      for (var n = 2; n < 2000; n++) {
        final factors = nt.primeFactors(n);
        expect(factors.reduce((a, b) => a * b), n);
        expect(factors.every(nt.isPrime), isTrue, reason: '$n');
      }
      expect(nt.primeFactors(0), isEmpty);
      expect(nt.primeFactors(1), isEmpty);
      expect(nt.primeFactors(-12), [2, 2, 3]);
    });

    test('totient counts coprime numbers', () {
      for (var n = 1; n < 200; n++) {
        var count = 0;
        for (var k = 1; k <= n; k++) {
          if (k.gcd(n) == 1) count++;
        }
        expect(nt.eulerTotient(n), count, reason: '$n');
      }
    });

    test('exact determinant', () {
      BigInt det(List<List<int>> m) => nt.determinantExact([
        for (final row in m) row.map(BigInt.from).toList(),
      ]);
      expect(
        det([
          [0, 2, 1],
          [3, 0, 1],
          [1, 1, 0],
        ]),
        BigInt.from(5),
      );
      expect(
        det([
          [0, 1],
          [0, 2],
        ]),
        BigInt.zero,
      );
    });

    test('invalid moduli', () {
      expect(nt.modInverse(BigInt.one, BigInt.zero), isNull);
      expect(nt.modPow(BigInt.one, BigInt.one, BigInt.zero), isNull);
    });
  });

  group('formatNumber', () {
    test('defaults', () {
      expect(formatNumber(0), '0');
      expect(formatNumber(-0.0), '0');
      final cases = {
        5.0: '5',
        100.0: '100',
        -2.5: '-2.5',
        0.1: '0.1',
        10.05: '10.05',
        1099511627776.0: '1099511627776',
        99999999999.96: '100000000000',
        999999999999.9: '1000000000000',
        1e15: '1e+15',
        1.5e20: '1.5e+20',
        0.000001: '0.000001',
        1.5e-7: '1.5e-7',
        1 / 3: '0.333333333333',
      };
      cases.forEach((value, text) => expect(formatNumber(value), text));
      expect(formatNumber(double.nan), 'NaN');
      expect(formatNumber(double.infinity), '∞');
      expect(formatNumber(double.negativeInfinity), '-∞');
    });

    test('options', () {
      String f(
        double v, {
        int digits = 12,
        int? decimals,
        int upper = 15,
        bool group = false,
      }) => formatNumber(
        v,
        NumberFormatOptions(
          significantDigits: digits,
          maxDecimals: decimals,
          upperExponent: upper,
          groupThousands: group,
        ),
      );
      expect(f(math.pi, decimals: 2), '3.14');
      expect(f(2, decimals: 2), '2');
      expect(f(0.004, decimals: 2), '4e-3');
      expect(f(1.999, decimals: 2), '2');
      expect(f(1234567.891, group: true), '1,234,567.891');
      expect(f(-1234, group: true), '-1,234');
      expect(f(123, group: true), '123');
      expect(f(123456, upper: 5), '1.23456e+5');
    });

    test('other value types', () {
      expect(const FractionValue(3, 4).toDisplayString(), '3/4');
      expect(const FractionValue(3, 1).toDisplayString(), '3');
      expect(const FractionValue(3, 4).toDouble(), 0.75);
      expect(const ComplexValue(1, 1e-20).toDisplayString(), '1');
      expect(const ComplexValue(1e-20, -1).toDisplayString(), '-i');
      expect(const ComplexValue(1, 1e-3).toDisplayString(), '1+0.001i');
      expect(const StringValue('2.5').toDouble(), 2.5);
      expect(const BooleanValue(true).toDouble(), isNull);
    });
  });
}
