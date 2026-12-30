import 'dart:math' as math;

import 'package:app/core/math/number_theory.dart' as nt;
import 'package:app/services/validation.dart';

/// An exact fraction. Results of arithmetic are always in lowest terms with a
/// positive denominator.
class Fraction {
  final int numerator;
  final int denominator;

  const Fraction(this.numerator, this.denominator)
    : assert(denominator != 0, 'Denominator cannot be zero');

  /// Reduces `n/d`, computed in [BigInt] so cross products cannot overflow.
  factory Fraction._reduced(BigInt n, BigInt d) {
    if (d == BigInt.zero) throw ArgumentError('Denominator must not be 0');
    final divisor = d.isNegative ? -n.gcd(d) : n.gcd(d);
    final (top, bottom) = (n ~/ divisor, d ~/ divisor);
    if (!top.isValidInt || !bottom.isValidInt) {
      throw ArgumentError('Fraction is too large');
    }
    return Fraction(top.toInt(), bottom.toInt());
  }

  BigInt get _n => BigInt.from(numerator);
  BigInt get _d => BigInt.from(denominator);

  Fraction simplify() => Fraction._reduced(_n, _d);

  Fraction add(Fraction other) =>
      Fraction._reduced(_n * other._d + other._n * _d, _d * other._d);

  Fraction subtract(Fraction other) =>
      Fraction._reduced(_n * other._d - other._n * _d, _d * other._d);

  Fraction multiply(Fraction other) =>
      Fraction._reduced(_n * other._n, _d * other._d);

  Fraction divide(Fraction other) {
    if (other.numerator == 0) throw ArgumentError('Cannot divide by zero');
    return Fraction._reduced(_n * other._d, _d * other._n);
  }

  double toDouble() => numerator / denominator;

  @override
  String toString() =>
      denominator == 1 ? '$numerator' : '$numerator/$denominator';

  /// Builds `whole num/den`. The sign belongs to the first non-zero part, so
  /// -1 1/2 is (-1, 1, 2) and -1/2 is (0, -1, 2).
  static Fraction fromMixedNumber(int whole, int num, int den) {
    positive(den, 'Denominator');
    if (whole != 0) nonNegative(num, 'Numerator');
    final sign = whole < 0 ? -BigInt.one : BigInt.one;
    final top = BigInt.from(whole).abs() * BigInt.from(den) + BigInt.from(num);
    return Fraction._reduced(sign * top, BigInt.from(den));
  }

  /// Inverse of [fromMixedNumber], with the same sign convention.
  static (int, int, int) toMixedNumber(Fraction fraction) {
    final f = fraction.simplify();
    final whole = f.numerator ~/ f.denominator;
    final rest = f.numerator.remainder(f.denominator);
    return (whole, whole == 0 ? rest : rest.abs(), f.denominator);
  }

  /// The closest fraction to [value] with a denominator up to
  /// [maxDenominator], so 0.333333333333 becomes 1/3.
  static Fraction fromDecimal(double value, {int maxDenominator = 1000000}) {
    if (!value.isFinite || value.abs() > 1e15) {
      throw ArgumentError('Value is too large');
    }
    // Continued-fraction expansion.
    var (h0, h1) = (0, 1);
    var (k0, k1) = (1, 0);
    var x = value.abs();
    while (true) {
      final whole = x.floor();
      final h = whole * h1 + h0;
      final k = whole * k1 + k0;
      if (k > maxDenominator) break;
      (h0, h1) = (h1, h);
      (k0, k1) = (k1, k);
      final error = (h / k - value.abs()).abs();
      if (x == whole || error <= 1e-15 * value.abs()) break;
      x = 1 / (x - whole);
      if (x > 1e15) break; // Only rounding noise is left.
    }
    return Fraction(value < 0 ? -h1 : h1, k1);
  }

  static int compare(Fraction a, Fraction b) =>
      a.subtract(b).numerator.compareTo(0);
}

/// Percentages, proportions, averages, number properties and counting.
class AlgebraService {
  /// Factorials past this have over 16,000 digits and would stall the UI.
  static const maxFactorial = 5000;

  // --- Percentages and proportions ------------------------------------------

  double xIsWhatPercentOfY(double x, double y) => x / nonZero(y, 'y') * 100;

  double whatIsXPercentOfY(double xPercent, double y) => xPercent / 100 * y;

  double xIsYPercentOfWhat(double x, double yPercent) =>
      x / (nonZero(yPercent, 'Percent') / 100);

  double percentageIncrease(double oldValue, double newValue) =>
      (newValue - oldValue) / nonZero(oldValue, 'Old value') * 100;

  double percentageDecrease(double oldValue, double newValue) =>
      -percentageIncrease(oldValue, newValue);

  /// Size of the change, ignoring its direction.
  double percentageChange(double oldValue, double newValue) =>
      percentageIncrease(oldValue, newValue).abs();

  (int, int) simplifyRatio(int a, int b) {
    final divisor = nonZero(nt.gcd(a, b), 'At least one part');
    return (a ~/ divisor, b ~/ divisor);
  }

  (double, double) divideQuantityByRatio(double quantity, int a, int b) {
    final total = positive(
      nonNegative(a, 'Part A') + nonNegative(b, 'Part B'),
      'The sum of the parts',
    );
    return (quantity * a / total, quantity * b / total);
  }

  /// Solves `a / b = c / x` for x.
  double crossMultiply(double a, double b, double c) => b * c / nonZero(a, 'a');

  double directProportion(double x1, double y1, double x2) =>
      x2 * y1 / nonZero(x1, 'x1');

  double inverseProportion(double x1, double y1, double x2) =>
      x1 * y1 / nonZero(x2, 'x2');

  double goldenRatio() => (1 + math.sqrt(5)) / 2;

  // --- Averages -------------------------------------------------------------

  double mean(List<double> values) =>
      notEmpty(values).reduce((a, b) => a + b) / values.length;

  double median(List<double> values) => percentile(values, 50);

  /// Every value that occurs most often, in ascending order.
  List<double> mode(List<double> values) {
    final counts = <double, int>{};
    for (final value in notEmpty(values)) {
      counts[value] = (counts[value] ?? 0) + 1;
    }
    final most = counts.values.reduce(math.max);
    return [
      for (final MapEntry(:key, :value) in counts.entries)
        if (value == most) key,
    ]..sort();
  }

  double range(List<double> values) =>
      notEmpty(values).reduce(math.max) - values.reduce(math.min);

  double variance(List<double> values, {bool sample = false}) {
    if (sample && values.length < 2) {
      throw ArgumentError('A sample needs at least 2 values');
    }
    final average = mean(values);
    final squares = values.fold(
      0.0,
      (sum, v) => sum + (v - average) * (v - average),
    );
    return squares / (sample ? values.length - 1 : values.length);
  }

  double standardDeviation(List<double> values, {bool sample = false}) =>
      math.sqrt(variance(values, sample: sample));

  double weightedAverage(List<double> values, List<double> weights) {
    sameLength(notEmpty(values), weights);
    var sum = 0.0;
    var total = 0.0;
    for (var i = 0; i < values.length; i++) {
      sum += values[i] * nonNegative(weights[i], 'Weight');
      total += weights[i];
    }
    return sum / nonZero(total, 'Total weight');
  }

  List<double> movingAverage(List<double> values, int window) {
    inRange(window, 1, notEmpty(values).length, 'Window');
    return [
      for (var i = 0; i <= values.length - window; i++)
        mean(values.sublist(i, i + window)),
    ];
  }

  /// Linear interpolation between the closest ranks.
  double percentile(List<double> values, double percentile) {
    inRange(percentile, 0, 100, 'Percentile');
    final sorted = [...notEmpty(values)]..sort();
    final rank = percentile / 100 * (sorted.length - 1);
    final (low, high) = (sorted[rank.floor()], sorted[rank.ceil()]);
    return low + (high - low) * (rank - rank.floor());
  }

  // --- Number properties ----------------------------------------------------

  int gcdMany(List<int> values) => notEmpty(values).fold(0, nt.gcd);

  int lcmMany(List<int> values) => notEmpty(values).fold(1, (a, b) {
    final result = nt.lcm(a, b);
    if (!result.isValidInt) throw ArgumentError('Result is too large');
    return result.toInt();
  });

  /// The lines of Euclid's algorithm for [a] and [b].
  List<String> gcdSteps(int a, int b) {
    final steps = <String>[];
    var (x, y) = (a.abs(), b.abs());
    while (y != 0) {
      steps.add('$x = ${x ~/ y} * $y + ${x % y}');
      (x, y) = (y, x % y);
    }
    return steps..add('gcd($a, $b) = $x');
  }

  bool isPrime(int n) => nt.isPrime(n);

  /// Maps each prime factor of |[n]| to its exponent.
  Map<int, int> primeFactorization(int n) {
    final factors = <int, int>{};
    for (final p in nt.primeFactors(nonZero(n, 'n'))) {
      factors[p] = (factors[p] ?? 0) + 1;
    }
    return factors;
  }

  List<int> primesInRange(int start, int end) {
    final low = math.max(2, math.min(start, end));
    final high = math.max(start, end);
    return [
      for (var i = low; i <= high; i++)
        if (nt.isPrime(i)) i,
    ];
  }

  int nthPrime(int n) {
    var remaining = positive(n, 'n');
    var candidate = 1;
    while (remaining > 0) {
      candidate++;
      if (nt.isPrime(candidate)) remaining--;
    }
    return candidate;
  }

  List<(int, int)> twinPrimesInRange(int start, int end) {
    final primes = primesInRange(start, end);
    return [
      for (var i = 0; i + 1 < primes.length; i++)
        if (primes[i + 1] - primes[i] == 2) (primes[i], primes[i + 1]),
    ];
  }

  bool isEven(int n) => n.isEven;

  bool isOdd(int n) => n.isOdd;

  /// Negative numbers are never perfect squares.
  bool isPerfectSquare(int n) => n >= 0 && _isPower(n, 2);

  /// Negative cubes count: -8 is (-2)³.
  bool isPerfectCube(int n) => _isPower(n.abs(), 3);

  static bool _isPower(int n, int exponent) {
    final root = math.pow(n, 1 / exponent).round();
    // Check the neighbours too, because the root of a large n is inexact.
    return [
      root - 1,
      root,
      root + 1,
    ].any((r) => r >= 0 && BigInt.from(r).pow(exponent) == BigInt.from(n));
  }

  bool isFibonacci(int n) {
    var (a, b) = (BigInt.zero, BigInt.one);
    final target = BigInt.from(n);
    while (a < target) {
      (a, b) = (b, a + b);
    }
    return a == target;
  }

  /// Whether [n] equals the sum of its digits raised to the digit count.
  bool isArmstrong(int n) {
    if (n < 0) return false;
    final digits = '$n'.split('');
    final sum = digits.fold(
      BigInt.zero,
      (total, d) => total + BigInt.parse(d).pow(digits.length),
    );
    return sum == BigInt.from(n);
  }

  bool isPalindromeNumber(int n) =>
      n >= 0 && '$n' == '$n'.split('').reversed.join();

  // --- Counting -------------------------------------------------------------

  BigInt factorial(int n) => nt.factorial(inRange(n, 0, maxFactorial, 'n'));

  BigInt permutations(int n, int r) {
    inRange(n, 0, maxFactorial, 'n');
    inRange(r, 0, n, 'r');
    return factorial(n) ~/ factorial(n - r);
  }

  BigInt combinations(int n, int r) => permutations(n, r) ~/ factorial(r);

  /// Arrangements of [n] items around a circle.
  BigInt circularPermutations(int n) => factorial(positive(n, 'n') - 1);

  /// Arrangements of [n] items where groups of [repeats] are identical.
  BigInt permutationsWithRepetition(int n, List<int> repeats) {
    final total = repeats.fold(0, (sum, r) => sum + nonNegative(r, 'Repeat'));
    if (total > n) throw ArgumentError('Repeats must not add up to over n');
    return repeats.fold(factorial(n), (result, r) => result ~/ factorial(r));
  }

  /// Permutations of [n] items that leave none in its original place.
  BigInt derangements(int n) {
    inRange(n, 0, maxFactorial, 'n');
    var (previous, current) = (BigInt.zero, BigInt.one); // D(-1), D(0)
    for (var i = 1; i <= n; i++) {
      (previous, current) = (
        current,
        BigInt.from(i - 1) * (current + previous),
      );
    }
    return current;
  }

  /// Ways to choose [r] of [n] kinds when repeats are allowed.
  BigInt multisetCombinations(int n, int r) {
    nonNegative(n, 'n');
    nonNegative(r, 'r');
    if (r == 0) return BigInt.one;
    return n == 0 ? BigInt.zero : combinations(n + r - 1, r);
  }

  /// Ways to put [stars] identical items into [bins] distinct bins.
  BigInt starsAndBars(int stars, int bins) => multisetCombinations(bins, stars);

  BigInt doubleFactorial(int n) {
    inRange(n, 0, maxFactorial, 'n');
    var result = BigInt.one;
    for (var i = n; i >= 2; i -= 2) {
      result *= BigInt.from(i);
    }
    return result;
  }

  double stirlingApproximation(int n) =>
      math.sqrt(2 * math.pi * positive(n, 'n')) * math.pow(n / math.e, n);
}
