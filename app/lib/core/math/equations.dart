/// Polynomial equations and systems of linear equations.
library;

import 'dart:math' as math;

import 'package:app/core/math/linear_algebra.dart';
import 'package:app/core/math/real_math.dart';

/// Solutions of an equation of degree 1 to 3.
class PolynomialSolution {
  /// Roots as (real, imaginary), real roots first in ascending order. A
  /// repeated root is listed once; conjugate pairs are listed as two.
  final List<ComplexPair> roots;

  /// Degree after dropping leading zero coefficients.
  final int degree;

  /// True for `0 = 0`, which every x satisfies.
  final bool isIdentity;

  const PolynomialSolution(
    this.roots, {
    required this.degree,
    this.isIdentity = false,
  });
}

/// Solves the polynomial with [coefficients], highest power first.
///
/// Leading zeros lower the degree, so `0x² + 2x - 4` is solved as linear.
PolynomialSolution solvePolynomial(List<double> coefficients) {
  final c = coefficients.skipWhile((x) => x == 0).toList();
  if (c.isEmpty) {
    return const PolynomialSolution([], degree: 0, isIdentity: true);
  }
  // Scale by the largest coefficient, so squares cannot overflow.
  final scale = c.map((x) => x.abs()).reduce(math.max);
  final [a, ...rest] = [for (final x in c) x / scale];
  final roots = switch (rest) {
    [] => <ComplexPair>[],
    [final b] => <ComplexPair>[(-b / a + 0.0, 0)],
    [final b, final c] => _quadratic(a, b, c),
    [final b, final c, final d] => _cubic(a, b, c, d),
    _ => throw ArgumentError('Only degrees up to 3 are supported'),
  };
  return PolynomialSolution(roots, degree: rest.length);
}

List<ComplexPair> _quadratic(double a, double b, double c) {
  final product = 4 * a * c;
  var discriminant = b * b - product;
  // Rounding noise must not split a double root or make it complex.
  if (discriminant.abs() <=
      4 * machineEpsilon * math.max(b * b, product.abs())) {
    discriminant = 0;
  }
  if (discriminant == 0) return [(-b / (2 * a) + 0.0, 0)];
  if (discriminant < 0) {
    final real = -b / (2 * a) + 0.0;
    final imaginary = (math.sqrt(-discriminant) / (2 * a)).abs();
    return [(real, imaginary), (real, -imaginary)];
  }
  // Adding numbers of equal sign avoids cancellation when b² ≫ 4ac.
  final root = math.sqrt(discriminant);
  final q = -(b + (b < 0 ? -root : root)) / 2;
  final x1 = q / a + 0.0;
  final x2 = c / q + 0.0;
  return x1 < x2 ? [(x1, 0), (x2, 0)] : [(x2, 0), (x1, 0)];
}

List<ComplexPair> _cubic(double a, double b, double c, double d) {
  if (d == 0) {
    // x is a factor; solving the rest exactly beats the general formula.
    final others = _quadratic(a, b, c);
    if (others.any((r) => r.$1 == 0 && r.$2 == 0)) return _sorted(others);
    return _sorted([(0, 0), ...others]);
  }
  // With x = t - b/3a the equation becomes t³ + pt + q = 0.
  final shift = b / (3 * a);
  var p = c / a - 3 * shift * shift;
  var q = 2 * shift * shift * shift - shift * c / a + d / a;
  // Rounding error in p and q, judged by the size of the terms they consist
  // of. It must not turn a repeated root into two different ones.
  const noise = 8 * machineEpsilon;
  final pNoise = noise * ((c / a).abs() + 3 * shift * shift);
  final qNoise =
      noise *
      ((2 * shift * shift * shift).abs() +
          (shift * c / a).abs() +
          (d / a).abs());
  if (p.abs() <= pNoise) p = 0;
  if (q.abs() <= qNoise) q = 0;
  final half = q / 2;
  final third = p / 3;
  var discriminant = half * half + third * third * third;
  final uncertainty = half.abs() * qNoise + third * third * pNoise;
  if (discriminant.abs() <= uncertainty) discriminant = 0;

  double polish(double x) {
    // Newton's method removes the error left by the subtraction of the shift.
    for (var i = 0; i < 3; i++) {
      final slope = (3 * a * x + 2 * b) * x + c;
      if (slope == 0) break;
      final next = x - (((a * x + b) * x + c) * x + d) / slope;
      if (!next.isFinite || (next - x).abs() > 1e-4 * (1 + x.abs())) break;
      x = next;
    }
    final whole = x.roundToDouble();
    final isWhole = ((a * whole + b) * whole + c) * whole + d == 0;
    return isWhole && (x - whole).abs() < 1e-6 ? whole + 0.0 : x;
  }

  if (discriminant < 0) {
    // Three different real roots.
    final radius = 2 * math.sqrt(-third);
    final angle = math.acos((3 * q / (p * radius)).clamp(-1.0, 1.0)) / 3;
    return _sorted([
      for (var k = 0; k < 3; k++)
        (polish(radius * math.cos(angle - 2 * math.pi * k / 3) - shift), 0),
    ]);
  }
  if (discriminant == 0) {
    // A double root, or a triple one when half is 0 too. Newton's method is
    // unstable at a repeated root, so only round-off is removed.
    final u = nthRoot(-half, 3);
    if (u == 0) return [(-shift + 0.0, 0)];
    return _sorted([(polish(2 * u - shift), 0), (-u - shift + 0.0, 0)]);
  }
  final root = math.sqrt(discriminant);
  final u = nthRoot(half > 0 ? -half - root : -half + root, 3);
  final x = polish(u - third / u - shift);
  // Divide the real root out; the other two are a conjugate pair.
  final e = a * x + b;
  final f = e * x + c;
  final pair = _quadratic(a, e, f);
  return [
    (x, 0),
    for (final r in pair)
      if (r.$2 != 0) r,
  ];
}

List<ComplexPair> _sorted(List<ComplexPair> roots) => roots
  ..sort((x, y) {
    if ((x.$2 == 0) != (y.$2 == 0)) return x.$2 == 0 ? -1 : 1;
    final byReal = x.$1.compareTo(y.$1);
    return byReal != 0 ? byReal : y.$2.compareTo(x.$2);
  });

enum SystemKind { unique, none, infinite }

/// Solves the square system `a · x = b`. The values are set only when there
/// is exactly one solution.
({SystemKind kind, List<double>? values}) solveSystem(
  Matrix a,
  List<double> b,
) {
  final values = solve(a, [
    for (final x in b) [x],
  ]);
  if (values != null) {
    return (
      kind: SystemKind.unique,
      values: [for (final row in values) row.first],
    );
  }
  final augmented = [
    for (var i = 0; i < a.length; i++) [...a[i], b[i]],
  ];
  return (
    kind: rank(augmented) > rank(a) ? SystemKind.none : SystemKind.infinite,
    values: null,
  );
}
