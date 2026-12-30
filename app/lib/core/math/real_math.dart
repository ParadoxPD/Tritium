/// Numerically careful real-valued functions.
///
/// `dart:math` covers the basics but has no `expm1`, `log1p`, hyperbolics or
/// gamma, and its trigonometry cannot return an exact zero for `sin(180°)`.
/// Everything here is pure: no engine types, no Flutter, no state.
///
/// Out-of-domain input returns `double.nan`; callers turn that into a
/// user-facing error.
library;

import 'dart:math' as math;

/// Distance between 1.0 and the next representable double.
const double machineEpsilon = 2.220446049250313e-16;

/// Largest integer below which every integer is exactly representable.
const int maxSafeInteger = 9007199254740991;

/// Whether [a] and [b] differ only by a few units of rounding error.
bool nearlyEqual(double a, double b) {
  if (a == b) return true;
  if (!a.isFinite || !b.isFinite) return false;
  return (a - b).abs() <= 4 * machineEpsilon * math.max(a.abs(), b.abs());
}

/// [a] + [b], returning exactly 0 when the operands cancel to rounding noise.
///
/// Makes `0.1 + 0.2 - 0.3` equal 0 instead of 5.6e-17.
double addSnapped(double a, double b) => nearlyEqual(a, -b) ? 0 : a + b;

/// Remainder of [a] / [m] in the range `[0, |m|)`; NaN when [m] is 0.
double floorMod(double a, double m) {
  final modulus = m.abs();
  if (modulus == 0) return double.nan;
  final r = a % modulus;
  // `r` can round up to the modulus (-1e-20 % 5), or land just below it when
  // the true remainder is 0 (0.3 % 0.1).
  if (r >= modulus || modulus - r <= 4 * machineEpsilon * a.abs()) return 0;
  return r;
}

// --- Exponentials and logarithms --------------------------------------------

/// `e^x - 1` without cancellation for small [x].
double expm1(double x) {
  if (x.abs() > 0.5) return math.exp(x) - 1;
  final u = math.exp(x);
  if (u == 1) return x;
  return (u - 1) * x / math.log(u);
}

/// `ln(1 + x)` without cancellation for small [x].
double log1p(double x) {
  if (x.abs() > 0.5) return math.log(1 + x);
  final u = 1 + x;
  if (u == 1) return x;
  return math.log(u) * x / (u - 1);
}

/// Logarithm of [x] in [base]; exact when [x] is an integer power of [base].
double logBase(double x, double base) {
  if (x <= 0 || base <= 0 || base == 1) return double.nan;
  final raw = math.log(x) / math.log(base);
  final rounded = raw.roundToDouble();
  if ((raw - rounded).abs() < 1e-9 && math.pow(base, rounded) == x) {
    return rounded;
  }
  return raw;
}

double log10(double x) => logBase(x, 10);

// --- Powers and roots -------------------------------------------------------

/// The real [n]th root of [x]; exact for perfect powers.
///
/// Odd integer roots of negative numbers are real (`∛-8 = -2`). Any other root
/// of a negative number has no real value and returns NaN.
double nthRoot(double x, double n) {
  if (n == 0) return double.nan;
  if (x < 0) {
    return n % 2 == 1 ? -nthRoot(-x, n) : double.nan;
  }
  if (n == 2) return math.sqrt(x);
  final raw = math.pow(x, 1 / n).toDouble();
  final rounded = raw.roundToDouble();
  if (raw.isFinite && math.pow(rounded, n) == x) return rounded;
  return raw;
}

/// Real power, extended so odd roots of negatives work: `(-8)^(1/3) = -2`.
///
/// Returns NaN when the result is not real, such as `(-4)^0.5`.
double realPow(double base, double exponent) {
  if (base >= 0 || exponent % 1 == 0) {
    return math.pow(base, exponent).toDouble();
  }
  // A negative base has a real result only for p/q in lowest terms, q odd.
  final fraction = _asSmallFraction(exponent);
  if (fraction == null || fraction.$2.isEven) return double.nan;
  final magnitude = math.pow(-base, exponent).toDouble();
  final rounded = magnitude.roundToDouble();
  final exact = nearlyEqual(magnitude, rounded) ? rounded : magnitude;
  return fraction.$1.isOdd ? -exact : exact;
}

/// Finds p/q == [x] to rounding error with q < 100, or null.
(int, int)? _asSmallFraction(double x) {
  for (var q = 1; q < 100; q++) {
    final p = x * q;
    if (p.abs() > maxSafeInteger) return null;
    if (nearlyEqual(p, p.roundToDouble())) return (p.round(), q);
  }
  return null;
}

// --- Trigonometry -----------------------------------------------------------

/// Sine of [angle], exact at every multiple of 30° in degree mode.
double sine(double angle, {bool degrees = false}) {
  if (!degrees) return _snapToZero(math.sin(angle), angle);
  final d = angle % 360;
  return switch (d) {
    0 || 180 => 0,
    30 || 150 => 0.5,
    90 => 1,
    210 || 330 => -0.5,
    270 => -1,
    _ => math.sin(d * math.pi / 180),
  };
}

/// Cosine of [angle], exact at every multiple of 60° and 90° in degree mode.
double cosine(double angle, {bool degrees = false}) {
  if (!degrees) return _snapToZero(math.cos(angle), angle);
  final d = angle % 360;
  return switch (d) {
    90 || 270 => 0,
    60 || 300 => 0.5,
    0 => 1,
    120 || 240 => -0.5,
    180 => -1,
    _ => math.cos(d * math.pi / 180),
  };
}

/// Tangent of [angle]; NaN at its poles (90°, 270°, π/2, ...).
double tangent(double angle, {bool degrees = false}) {
  if (degrees) {
    final d = angle % 180;
    return switch (d) {
      0 => 0,
      45 => 1,
      90 => double.nan,
      135 => -1,
      _ => math.tan(d * math.pi / 180),
    };
  }
  if (cosine(angle) == 0) return double.nan;
  return _snapToZero(math.tan(angle), angle);
}

/// Zeroes a trig result smaller than the error already present in [angle].
///
/// `math.pi` is not exactly π, so `sin(math.pi)` is about 1.2e-16. A result
/// below the spacing of doubles near the angle carries no information.
double _snapToZero(double result, double angle) =>
    result.abs() < 2 * machineEpsilon * angle.abs() && angle.abs() > 1
    ? 0
    : result;

// --- Hyperbolics ------------------------------------------------------------

double sinh(double x) {
  final a = x.abs();
  if (a > 700) {
    // Split the exponent so results near the double limit do not overflow.
    final half = math.exp(a / 2);
    return x.sign * (half / 2) * half;
  }
  final e = expm1(a);
  return x.sign * (e + e / (e + 1)) / 2;
}

double cosh(double x) {
  final a = x.abs();
  if (a > 700) {
    final half = math.exp(a / 2);
    return (half / 2) * half;
  }
  return (math.exp(a) + math.exp(-a)) / 2;
}

double tanh(double x) {
  final a = x.abs();
  if (a > 20) return x.sign; // Closer to ±1 than a double can express.
  final e = expm1(2 * a);
  return x.sign * e / (e + 2);
}

double asinh(double x) {
  final a = x.abs();
  if (a > 1e150) return x.sign * (math.log(a) + math.ln2); // a² overflows.
  return x.sign * log1p(a + a * a / (1 + math.sqrt(a * a + 1)));
}

double acosh(double x) {
  if (x < 1) return double.nan;
  if (x > 1e150) return math.log(x) + math.ln2;
  final t = x - 1;
  return log1p(t + math.sqrt(2 * t + t * t));
}

double atanh(double x) {
  if (x.abs() >= 1) return double.nan;
  final a = x.abs();
  return x.sign * 0.5 * log1p(2 * a / (1 - a));
}

// --- Gamma ------------------------------------------------------------------

const _lanczos = [
  0.99999999999980993,
  676.5203681218851,
  -1259.1392167224028,
  771.32342877765313,
  -176.61502916214059,
  12.507343278686905,
  -0.13857109526572012,
  9.9843695780195716e-6,
  1.5056327351493116e-7,
];

/// Gamma function for real [x] (Lanczos approximation, about 14 digits).
double gamma(double x) {
  if (x <= 0 && x % 1 == 0) return double.nan;
  if (x < 0.5) {
    return math.pi / (math.sin(math.pi * x) * gamma(1 - x));
  }
  final y = x - 1;
  var sum = _lanczos[0];
  for (var i = 1; i < _lanczos.length; i++) {
    sum += _lanczos[i] / (y + i);
  }
  final t = y + 7.5;
  // Two half powers, because t^(y+0.5) alone overflows before gamma does.
  final half = math.pow(t, (y + 0.5) / 2);
  return math.sqrt(2 * math.pi) * half * math.exp(-t) * half * sum;
}

/// log10(n!) for large [n], from Stirling's series.
double log10Factorial(double n) {
  final ln =
      n * math.log(n) -
      n +
      0.5 * math.log(2 * math.pi * n) +
      1 / (12 * n) -
      1 / (360 * n * n * n);
  return ln / math.ln10;
}

/// Length of the vector [v], scaled so it neither overflows nor underflows.
double hypot(Iterable<double> v) {
  final largest = v.fold(0.0, (m, x) => math.max(m, x.abs()));
  if (largest == 0 || !largest.isFinite) return largest;
  var sum = 0.0;
  for (final x in v) {
    sum += (x / largest) * (x / largest);
  }
  return largest * math.sqrt(sum);
}
