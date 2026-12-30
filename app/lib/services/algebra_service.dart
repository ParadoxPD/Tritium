import 'dart:math' as math;

class Fraction {
  final int numerator;
  final int denominator;

  const Fraction(this.numerator, this.denominator)
      : assert(denominator != 0, 'Denominator cannot be zero');

  Fraction simplify() {
    final sign = denominator < 0 ? -1 : 1;
    final gcdValue = _gcd(numerator.abs(), denominator.abs());
    return Fraction(
      sign * (numerator ~/ gcdValue),
      denominator.abs() ~/ gcdValue,
    );
  }

  Fraction add(Fraction other) {
    return Fraction(
      numerator * other.denominator + other.numerator * denominator,
      denominator * other.denominator,
    ).simplify();
  }

  Fraction subtract(Fraction other) {
    return Fraction(
      numerator * other.denominator - other.numerator * denominator,
      denominator * other.denominator,
    ).simplify();
  }

  Fraction multiply(Fraction other) {
    return Fraction(
      numerator * other.numerator,
      denominator * other.denominator,
    ).simplify();
  }

  Fraction divide(Fraction other) {
    if (other.numerator == 0) {
      throw ArgumentError('Cannot divide by zero fraction');
    }
    return Fraction(
      numerator * other.denominator,
      denominator * other.numerator,
    ).simplify();
  }

  double toDouble() => numerator / denominator;

  static Fraction fromMixedNumber(int whole, int num, int den) {
    final sign = whole < 0 ? -1 : 1;
    final absWhole = whole.abs();
    return Fraction(sign * (absWhole * den + num), den).simplify();
  }

  static (int, int, int) toMixedNumber(Fraction fraction) {
    final f = fraction.simplify();
    final whole = f.numerator ~/ f.denominator;
    final remainder = (f.numerator % f.denominator).abs();
    return (whole, remainder, f.denominator);
  }

  static Fraction fromDecimal(double value, {int precision = 1000000}) {
    final numerator = (value * precision).round();
    return Fraction(numerator, precision).simplify();
  }

  static int compare(Fraction a, Fraction b) {
    final lhs = a.numerator * b.denominator;
    final rhs = b.numerator * a.denominator;
    return lhs.compareTo(rhs);
  }

  static int _gcd(int a, int b) {
    while (b != 0) {
      final t = b;
      b = a % b;
      a = t;
    }
    return a;
  }
}

class AlgebraService {
  double xIsWhatPercentOfY(double x, double y) => (x / y) * 100;

  double whatIsXPercentOfY(double xPercent, double y) => (xPercent / 100) * y;

  double xIsYPercentOfWhat(double x, double yPercent) => x / (yPercent / 100);

  double percentageIncrease(double oldValue, double newValue) {
    return ((newValue - oldValue) / oldValue) * 100;
  }

  double percentageDecrease(double oldValue, double newValue) {
    return ((oldValue - newValue) / oldValue) * 100;
  }

  double percentageChange(double oldValue, double newValue) {
    return ((newValue - oldValue) / oldValue).abs() * 100;
  }

  (int, int) simplifyRatio(int a, int b) {
    final g = gcdMany([a.abs(), b.abs()]);
    return (a ~/ g, b ~/ g);
  }

  (double, double) divideQuantityByRatio(double quantity, int partA, int partB) {
    final total = partA + partB;
    return (quantity * partA / total, quantity * partB / total);
  }

  double crossMultiply(double a, double b, double c) => (b * c) / a;

  double directProportion(double x1, double y1, double x2) => (x2 * y1) / x1;

  double inverseProportion(double x1, double y1, double x2) => (x1 * y1) / x2;

  double goldenRatio() => (1 + math.sqrt(5)) / 2;

  double mean(List<double> values) {
    return values.reduce((a, b) => a + b) / values.length;
  }

  double median(List<double> values) {
    final sorted = [...values]..sort();
    final mid = sorted.length ~/ 2;
    if (sorted.length.isOdd) {
      return sorted[mid];
    }
    return (sorted[mid - 1] + sorted[mid]) / 2;
  }

  List<double> mode(List<double> values) {
    final counts = <double, int>{};
    for (final value in values) {
      counts[value] = (counts[value] ?? 0) + 1;
    }
    final maxCount = counts.values.reduce(math.max);
    return counts.entries
        .where((entry) => entry.value == maxCount)
        .map((entry) => entry.key)
        .toList()
      ..sort();
  }

  double range(List<double> values) {
    final sorted = [...values]..sort();
    return sorted.last - sorted.first;
  }

  double variance(List<double> values, {bool sample = false}) {
    final m = mean(values);
    final sumSq = values.fold<double>(0, (acc, v) => acc + math.pow(v - m, 2));
    final divisor = sample ? values.length - 1 : values.length;
    return sumSq / divisor;
  }

  double weightedAverage(List<double> values, List<double> weights) {
    if (values.length != weights.length || values.isEmpty) {
      throw ArgumentError('Values and weights must have same non-zero length');
    }
    final weightedSum =
        Iterable<int>.generate(values.length).fold<double>(0, (acc, i) {
      return acc + values[i] * weights[i];
    });
    final totalWeight = weights.reduce((a, b) => a + b);
    return weightedSum / totalWeight;
  }

  List<double> movingAverage(List<double> values, int window) {
    if (window <= 0 || window > values.length) {
      throw ArgumentError('Invalid moving average window size');
    }
    final result = <double>[];
    for (int i = 0; i <= values.length - window; i++) {
      final slice = values.sublist(i, i + window);
      result.add(mean(slice));
    }
    return result;
  }

  double percentile(List<double> values, double percentile) {
    if (percentile < 0 || percentile > 100) {
      throw ArgumentError('Percentile must be between 0 and 100');
    }
    final sorted = [...values]..sort();
    final rank = (percentile / 100) * (sorted.length - 1);
    final low = rank.floor();
    final high = rank.ceil();
    if (low == high) {
      return sorted[low];
    }
    final weight = rank - low;
    return sorted[low] * (1 - weight) + sorted[high] * weight;
  }

  int gcdMany(List<int> values) {
    return values.reduce((a, b) => _gcd(a.abs(), b.abs()));
  }

  int lcmMany(List<int> values) {
    return values.reduce((a, b) => _lcm(a.abs(), b.abs()));
  }

  List<String> gcdSteps(int a, int b) {
    final steps = <String>[];
    int x = a.abs();
    int y = b.abs();
    while (y != 0) {
      steps.add('$x = ${x ~/ y} * $y + ${x % y}');
      final temp = y;
      y = x % y;
      x = temp;
    }
    steps.add('gcd($a, $b) = $x');
    return steps;
  }

  bool isPrime(int n) {
    if (n < 2) return false;
    if (n == 2) return true;
    if (n.isEven) return false;
    for (int i = 3; i * i <= n; i += 2) {
      if (n % i == 0) return false;
    }
    return true;
  }

  Map<int, int> primeFactorization(int n) {
    int value = n.abs();
    final factors = <int, int>{};
    while (value % 2 == 0) {
      factors[2] = (factors[2] ?? 0) + 1;
      value ~/= 2;
    }
    int p = 3;
    while (p * p <= value) {
      while (value % p == 0) {
        factors[p] = (factors[p] ?? 0) + 1;
        value ~/= p;
      }
      p += 2;
    }
    if (value > 1) {
      factors[value] = (factors[value] ?? 0) + 1;
    }
    return factors;
  }

  List<int> primesInRange(int start, int end) {
    final low = math.min(start, end);
    final high = math.max(start, end);
    return [for (int i = low; i <= high; i++) if (isPrime(i)) i];
  }

  int nthPrime(int n) {
    if (n <= 0) throw ArgumentError('n must be positive');
    int count = 0;
    int current = 1;
    while (count < n) {
      current++;
      if (isPrime(current)) {
        count++;
      }
    }
    return current;
  }

  List<(int, int)> twinPrimesInRange(int start, int end) {
    final primes = primesInRange(start, end);
    final twins = <(int, int)>[];
    for (int i = 0; i < primes.length - 1; i++) {
      if (primes[i + 1] - primes[i] == 2) {
        twins.add((primes[i], primes[i + 1]));
      }
    }
    return twins;
  }

  bool isEven(int n) => n.isEven;

  bool isOdd(int n) => n.isOdd;

  bool isPerfectSquare(int n) {
    final root = math.sqrt(n.abs()).round();
    return root * root == n.abs();
  }

  bool isPerfectCube(int n) {
    final root = math.pow(n.abs(), 1 / 3).round();
    return root * root * root == n.abs();
  }

  bool isFibonacci(int n) {
    final x = 5 * n * n;
    return isPerfectSquare(x + 4) || isPerfectSquare(x - 4);
  }

  bool isArmstrong(int n) {
    final digits = n.abs().toString().split('').map(int.parse).toList();
    final power = digits.length;
    final sum = digits.fold<int>(0, (acc, d) => acc + math.pow(d, power) as int);
    return sum == n.abs();
  }

  bool isPalindromeNumber(int n) {
    final s = n.abs().toString();
    return s == s.split('').reversed.join();
  }

  BigInt factorial(int n) {
    if (n < 0) throw ArgumentError('n must be non-negative');
    BigInt result = BigInt.one;
    for (int i = 2; i <= n; i++) {
      result *= BigInt.from(i);
    }
    return result;
  }

  BigInt permutations(int n, int r) {
    if (n < 0 || r < 0 || r > n) {
      throw ArgumentError('Expected n >= 0 and 0 <= r <= n');
    }
    BigInt result = BigInt.one;
    for (int i = 0; i < r; i++) {
      result *= BigInt.from(n - i);
    }
    return result;
  }

  BigInt combinations(int n, int r) {
    if (n < 0 || r < 0 || r > n) {
      throw ArgumentError('Expected n >= 0 and 0 <= r <= n');
    }
    final optimizedR = math.min(r, n - r);
    BigInt numerator = BigInt.one;
    BigInt denominator = BigInt.one;
    for (int i = 1; i <= optimizedR; i++) {
      numerator *= BigInt.from(n - optimizedR + i);
      denominator *= BigInt.from(i);
    }
    return numerator ~/ denominator;
  }

  BigInt circularPermutations(int n) {
    if (n <= 0) throw ArgumentError('n must be positive');
    return factorial(n - 1);
  }

  BigInt permutationsWithRepetition(int n, List<int> repeats) {
    BigInt denominator = BigInt.one;
    for (final rep in repeats) {
      denominator *= factorial(rep);
    }
    return factorial(n) ~/ denominator;
  }

  int derangements(int n) {
    if (n < 0) throw ArgumentError('n must be non-negative');
    if (n == 0) return 1;
    if (n == 1) return 0;
    int prev2 = 1;
    int prev1 = 0;
    for (int i = 2; i <= n; i++) {
      final current = (i - 1) * (prev1 + prev2);
      prev2 = prev1;
      prev1 = current;
    }
    return prev1;
  }

  BigInt multisetCombinations(int n, int r) {
    return combinations(n + r - 1, r);
  }

  BigInt starsAndBars(int stars, int bins) {
    return combinations(stars + bins - 1, bins - 1);
  }

  BigInt doubleFactorial(int n) {
    if (n < 0) throw ArgumentError('n must be non-negative');
    BigInt result = BigInt.one;
    for (int i = n; i >= 2; i -= 2) {
      result *= BigInt.from(i);
    }
    return result;
  }

  double stirlingApproximation(int n) {
    if (n <= 0) throw ArgumentError('n must be positive');
    return math.sqrt(2 * math.pi * n) * math.pow(n / math.e, n);
  }

  int _gcd(int a, int b) {
    while (b != 0) {
      final t = b;
      b = a % b;
      a = t;
    }
    return a;
  }

  int _lcm(int a, int b) {
    if (a == 0 || b == 0) return 0;
    return (a ~/ _gcd(a, b)) * b;
  }
}
