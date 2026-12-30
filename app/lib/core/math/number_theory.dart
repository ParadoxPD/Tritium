/// Exact integer mathematics.
///
/// Intermediate products use [BigInt]: `a * b mod m` overflows a 64-bit `int`
/// once `m` passes about 3e9, and on the web an `int` is only exact to 2^53.
library;

import 'dart:math' as math;

int gcd(int a, int b) => a.gcd(b);

/// Least common multiple; 0 when either input is 0.
BigInt lcm(int a, int b) {
  if (a == 0 || b == 0) return BigInt.zero;
  return (BigInt.from(a) * BigInt.from(b)).abs() ~/ BigInt.from(a.gcd(b));
}

/// Extended Euclid: returns `(g, x, y)` with `a*x + b*y == g` and `g >= 0`.
(int, int, int) extendedGcd(int a, int b) {
  var (oldR, r) = (a, b);
  var (oldS, s) = (1, 0);
  var (oldT, t) = (0, 1);
  while (r != 0) {
    final q = oldR ~/ r;
    (oldR, r) = (r, oldR - q * r);
    (oldS, s) = (s, oldS - q * s);
    (oldT, t) = (t, oldT - q * t);
  }
  return oldR < 0 ? (-oldR, -oldS, -oldT) : (oldR, oldS, oldT);
}

/// Inverse of [a] modulo [m], or null when they are not coprime.
BigInt? modInverse(BigInt a, BigInt m) {
  if (m <= BigInt.zero) return null;
  if (m == BigInt.one) return BigInt.zero;
  final reduced = a % m;
  if (reduced.gcd(m) != BigInt.one) return null;
  return reduced.modInverse(m);
}

/// `base^exponent mod m`. A negative [exponent] uses the modular inverse and
/// returns null when that inverse does not exist.
BigInt? modPow(BigInt base, BigInt exponent, BigInt m) {
  if (m <= BigInt.zero) return null;
  if (exponent.isNegative) {
    final inverse = modInverse(base, m);
    return inverse?.modPow(-exponent, m);
  }
  return (base % m).modPow(exponent, m);
}

/// Prime factors of |[n]| in ascending order; empty for 0 and ±1.
List<int> primeFactors(int n) {
  var rest = n.abs();
  final factors = <int>[];
  if (rest < 2) return factors;
  void divideOut(int p) {
    while (rest % p == 0) {
      factors.add(p);
      rest ~/= p;
    }
  }

  divideOut(2);
  divideOut(3);
  // Every prime above 3 has the form 6k ± 1.
  for (var p = 5; p * p <= rest; p += 6) {
    divideOut(p);
    divideOut(p + 2);
  }
  if (rest > 1) factors.add(rest);
  return factors;
}

bool isPrime(int n) {
  if (n < 2) return false;
  if (n < 4) return true;
  if (n.isEven || n % 3 == 0) return false;
  for (var p = 5; p * p <= n; p += 6) {
    if (n % p == 0 || n % (p + 2) == 0) return false;
  }
  return true;
}

/// Euler's totient: how many of `1..n` are coprime to [n].
int eulerTotient(int n) {
  var result = n;
  for (final p in primeFactors(n).toSet()) {
    result -= result ~/ p;
  }
  return result;
}

/// Exact [n]! for non-negative [n].
BigInt factorial(int n) {
  var result = BigInt.one;
  for (var i = 2; i <= n; i++) {
    result *= BigInt.from(i);
  }
  return result;
}

/// Bits in the largest finite double; longer results become infinite anyway.
const _maxDoubleBits = 1024;

/// Ways to choose [k] of [n]; 0 when `k > n`.
///
/// Returns null once the value exceeds the double range, so that a huge input
/// cannot hang the app.
BigInt? combinations(int n, int k) {
  if (k < 0 || k > n) return BigInt.zero;
  final steps = math.min(k, n - k);
  var result = BigInt.one;
  for (var i = 1; i <= steps; i++) {
    result = result * BigInt.from(n - steps + i) ~/ BigInt.from(i);
    if (result.bitLength > _maxDoubleBits) return null;
  }
  return result;
}

/// Ordered arrangements of [k] from [n]; see [combinations] for null.
BigInt? permutations(int n, int k) {
  if (k < 0 || k > n) return BigInt.zero;
  var result = BigInt.one;
  for (var i = 0; i < k; i++) {
    result *= BigInt.from(n - i);
    if (result.bitLength > _maxDoubleBits) return null;
  }
  return result;
}

/// Determinant of an integer matrix by fraction-free (Bareiss) elimination.
BigInt determinantExact(List<List<BigInt>> matrix) {
  final n = matrix.length;
  if (n == 0) return BigInt.one;
  final a = [for (final row in matrix) List.of(row)];
  var sign = BigInt.one;
  var previous = BigInt.one;
  for (var k = 0; k < n - 1; k++) {
    final pivot = [
      for (var i = k; i < n; i++) i,
    ].where((i) => a[i][k] != BigInt.zero).firstOrNull;
    if (pivot == null) return BigInt.zero;
    if (pivot != k) {
      final swap = a[k];
      a[k] = a[pivot];
      a[pivot] = swap;
      sign = -sign;
    }
    for (var i = k + 1; i < n; i++) {
      for (var j = k + 1; j < n; j++) {
        // Bareiss guarantees this division leaves no remainder.
        a[i][j] = (a[i][j] * a[k][k] - a[i][k] * a[k][j]) ~/ previous;
      }
    }
    previous = a[k][k];
  }
  return sign * a[n - 1][n - 1];
}

/// Inverse of a square integer [matrix] modulo [m], or null when its
/// determinant is not coprime to [m].
List<List<BigInt>>? modMatrixInverse(List<List<BigInt>> matrix, BigInt m) {
  final n = matrix.length;
  final detInverse = modInverse(determinantExact(matrix), m);
  if (detInverse == null) return null;

  BigInt cofactor(int row, int col) {
    final minor = [
      for (var i = 0; i < n; i++)
        if (i != row)
          [
            for (var j = 0; j < n; j++)
              if (j != col) matrix[i][j],
          ],
    ];
    final det = determinantExact(minor);
    return (row + col).isEven ? det : -det;
  }

  // The adjugate is the transpose of the cofactor matrix.
  return [
    for (var i = 0; i < n; i++)
      [for (var j = 0; j < n; j++) (cofactor(j, i) * detInverse) % m],
  ];
}
