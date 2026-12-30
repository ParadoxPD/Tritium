/// Complex arithmetic on `(real, imaginary)` pairs.
library;

import 'dart:math' as math;

import 'package:app/core/math/linear_algebra.dart' show ComplexPair;
import 'package:app/core/math/real_math.dart';

ComplexPair complexMultiply(ComplexPair a, ComplexPair b) => (
  addSnapped(a.$1 * b.$1, -(a.$2 * b.$2)),
  addSnapped(a.$1 * b.$2, a.$2 * b.$1),
);

/// Quotient [a] / [b], or null when [b] is zero.
///
/// Uses Smith's method, which avoids overflow in `|b|²`.
ComplexPair? complexDivide(ComplexPair a, ComplexPair b) {
  final (ar, ai) = a;
  final (br, bi) = b;
  if (br == 0 && bi == 0) return null;
  if (br.abs() >= bi.abs()) {
    final ratio = bi / br;
    final denominator = br + bi * ratio;
    return (
      addSnapped(ar, ai * ratio) / denominator,
      addSnapped(ai, -ar * ratio) / denominator,
    );
  }
  final ratio = br / bi;
  final denominator = br * ratio + bi;
  return (
    addSnapped(ar * ratio, ai) / denominator,
    addSnapped(ai * ratio, -ar) / denominator,
  );
}

double complexAbs(ComplexPair z) => hypot([z.$1, z.$2]);

/// Argument of [z] in radians, in `(-π, π]`.
double complexArg(ComplexPair z) => math.atan2(z.$2, z.$1);

ComplexPair complexExp(ComplexPair z) => _polar(math.exp(z.$1), z.$2);

/// Principal natural logarithm; [z] must not be zero.
ComplexPair complexLog(ComplexPair z) =>
    (math.log(complexAbs(z)), complexArg(z));

/// Principal square root.
ComplexPair complexSqrt(ComplexPair z) {
  final (re, im) = z;
  if (im == 0) return re >= 0 ? (math.sqrt(re), 0) : (0, math.sqrt(-re));
  final magnitude = complexAbs(z);
  final real = math.sqrt((magnitude + re.abs()) / 2);
  final other = im.abs() / (2 * real);
  final sign = im < 0 ? -1.0 : 1.0;
  return re >= 0 ? (real, sign * other) : (other, sign * real);
}

/// Principal value of [base] ^ [exponent], or null for `0 ^ w` with
/// `Re(w) <= 0` and `w != 0`, which is undefined.
ComplexPair? complexPow(ComplexPair base, ComplexPair exponent) {
  if (exponent == (0.0, 0.0)) return (1, 0);
  if (base == (0.0, 0.0)) return exponent.$1 > 0 ? (0, 0) : null;

  final n = exponent.$1;
  if (exponent.$2 == 0 && n % 1 == 0 && n.abs() <= 1024) {
    // Whole powers by repeated squaring, so (1+i)^2 is exactly 2i.
    ComplexPair result = (1, 0);
    var square = base;
    for (var k = n.abs().toInt(); k > 0; k >>= 1) {
      if (k.isOdd) result = complexMultiply(result, square);
      square = complexMultiply(square, square);
    }
    return n < 0 ? complexDivide((1, 0), result) : result;
  }
  if (exponent == (0.5, 0.0)) return complexSqrt(base);
  return complexExp(complexMultiply(exponent, complexLog(base)));
}

/// `magnitude * e^(i*angle)` without the rounding noise near the axes.
ComplexPair _polar(double magnitude, double angle) {
  double clean(double v) => v.abs() < 4 * machineEpsilon ? 0 : v;
  return (
    magnitude * clean(cosine(angle)),
    magnitude * clean(sine(angle)),
  );
}
