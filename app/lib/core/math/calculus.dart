/// Numerical calculus on plain functions.
///
/// Functions return NaN where they are undefined, and so do these routines
/// when they meet such a point or cannot reach a reliable answer.
library;

import 'dart:math' as math;

typedef RealFunction = double Function(double x);

/// Integral of [f] from [a] to [b] by adaptive Simpson quadrature.
double integrate(RealFunction f, double a, double b) {
  if (!a.isFinite || !b.isFinite) return double.nan;
  if (a == b) return 0;
  if (a > b) return -integrate(f, b, a);

  // Several starting panels, so a narrow peak or a period that matches the
  // interval is not mistaken for a flat function.
  const panels = 23;
  const tolerance = 1e-11;
  var evaluations = 0;

  double at(double x) => ++evaluations > 60000 ? double.nan : f(x);

  double refine(
    double lo,
    double fLo,
    double hi,
    double fHi,
    double fMid,
    double whole,
    double tolerance,
    int depth,
  ) {
    final mid = (lo + hi) / 2;
    final fLeft = at((lo + mid) / 2);
    final fRight = at((mid + hi) / 2);
    final left = (mid - lo) / 6 * (fLo + 4 * fLeft + fMid);
    final right = (hi - mid) / 6 * (fMid + 4 * fRight + fHi);
    final error = left + right - whole;
    if (error.isNaN) return double.nan;
    final limit = math.max(tolerance, 1e-14 * (left + right).abs());
    if (error.abs() <= 15 * limit) return left + right + error / 15;
    // Still changing at this depth: the integral most likely diverges.
    if (depth == 0) return double.nan;
    return refine(lo, fLo, mid, fMid, fLeft, left, tolerance / 2, depth - 1) +
        refine(mid, fMid, hi, fHi, fRight, right, tolerance / 2, depth - 1);
  }

  var sum = 0.0;
  var lo = a;
  var fLo = at(a);
  for (var i = 1; i <= panels; i++) {
    final hi = i == panels ? b : a + (b - a) * i / panels;
    final fHi = at(hi);
    final fMid = at((lo + hi) / 2);
    final whole = (hi - lo) / 6 * (fLo + 4 * fMid + fHi);
    sum += refine(lo, fLo, hi, fHi, fMid, whole, tolerance / panels, 40);
    if (sum.isNaN) return double.nan;
    (lo, fLo) = (hi, fHi);
  }
  return sum;
}

/// Derivative of [f] at [x], from central differences refined by Richardson
/// extrapolation. NaN at a corner or jump, where the two sides disagree.
double differentiate(RealFunction f, double x) {
  final fx = f(x);
  if (!fx.isFinite) return double.nan;
  final scale = math.max(1.0, x.abs());

  final small = scale * 1e-6;
  final right = (f(x + small) - fx) / small;
  final left = (fx - f(x - small)) / small;
  final size = math.max(1.0, math.max(right.abs(), left.abs()));
  if (!((right - left).abs() <= 1e-2 * size)) return double.nan;

  // table[j] holds the j-th extrapolation for the current step size.
  var step = scale * 0.05;
  var previous = <double>[];
  var best = double.nan;
  var bestError = double.infinity;
  for (var i = 0; i < 10; i++) {
    final row = [(f(x + step) - f(x - step)) / (2 * step)];
    var factor = 4.0;
    for (var j = 1; j <= i; j++) {
      row.add(row[j - 1] + (row[j - 1] - previous[j - 1]) / (factor - 1));
      final error = math.max(
        (row[j] - row[j - 1]).abs(),
        (row[j] - previous[j - 1]).abs(),
      );
      if (error < bestError) {
        bestError = error;
        best = row[j];
      }
      factor *= 4;
    }
    previous = row;
    step /= 2;
  }
  return best;
}

/// Sum of `f(n)` for every integer n from [from] to [to], both included.
double summation(RealFunction f, int from, int to) {
  if (to - from >= 100000) return double.nan;
  // Kahan summation keeps small terms from being lost.
  var sum = 0.0;
  var lost = 0.0;
  for (var n = from; n <= to; n++) {
    final term = f(n.toDouble()) - lost;
    final next = sum + term;
    lost = (next - sum) - term;
    sum = next;
  }
  return sum.isFinite ? sum : double.nan;
}
