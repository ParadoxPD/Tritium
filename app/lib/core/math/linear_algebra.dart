/// Dense linear algebra on `List<List<double>>` (row-major).
///
/// Matrices must be rectangular; callers check shapes and report errors.
/// Integer matrices take an exact path so that `det` and singularity checks
/// are not at the mercy of rounding.
library;

import 'dart:math' as math;

import 'package:app/core/math/number_theory.dart' as nt;
import 'package:app/core/math/real_math.dart';

typedef Matrix = List<List<double>>;

/// A complex number as `(real, imaginary)`.
typedef ComplexPair = (double, double);

Matrix identity(int n) => [
  for (var i = 0; i < n; i++) [for (var j = 0; j < n; j++) i == j ? 1.0 : 0.0],
];

Matrix transpose(Matrix a) => [
  if (a.isNotEmpty)
    for (var j = 0; j < a.first.length; j++) [for (final row in a) row[j]],
];

/// Product of [a] and [b]; requires `a.cols == b.rows`.
Matrix multiply(Matrix a, Matrix b) {
  final columns = transpose(b);
  return [
    for (final row in a) [for (final column in columns) dot(row, column)],
  ];
}

double dot(List<double> a, List<double> b) {
  var sum = 0.0;
  for (var i = 0; i < a.length; i++) {
    sum = addSnapped(sum, a[i] * b[i]);
  }
  return sum;
}

double determinant(Matrix a) {
  final exact = _asIntegers(a);
  if (exact != null) return nt.determinantExact(exact).toDouble();

  final m = _copy(a);
  final n = m.length;
  var det = 1.0;
  for (var k = 0; k < n; k++) {
    final p = _pivotRow(m, k, k);
    if (m[p][k] == 0) return 0;
    if (p != k) {
      _swapRows(m, p, k);
      det = -det;
    }
    det *= m[k][k];
    for (var i = k + 1; i < n; i++) {
      final factor = m[i][k] / m[k][k];
      for (var j = k; j < n; j++) {
        m[i][j] = addSnapped(m[i][j], -factor * m[k][j]);
      }
    }
  }
  return det;
}

/// Inverse of square [a], or null when it is singular.
Matrix? inverse(Matrix a) => solve(a, identity(a.length));

/// LU decomposition with partial pivoting: `P * a = L * U`.
///
/// Returns null when [a] is singular.
({Matrix p, Matrix l, Matrix u})? luDecomposition(Matrix a) {
  final n = a.length;
  final u = _copy(a);
  final l = identity(n);
  final p = identity(n);
  for (var k = 0; k < n; k++) {
    final pivot = _pivotRow(u, k, k);
    if (u[pivot][k].abs() <= n * machineEpsilon) return null;
    if (pivot != k) {
      _swapRows(u, pivot, k);
      _swapRows(p, pivot, k);
      for (var j = 0; j < k; j++) {
        final swap = l[pivot][j];
        l[pivot][j] = l[k][j];
        l[k][j] = swap;
      }
    }
    for (var i = k + 1; i < n; i++) {
      final factor = u[i][k] / u[k][k];
      l[i][k] = factor;
      u[i][k] = 0;
      for (var j = k + 1; j < n; j++) {
        u[i][j] = addSnapped(u[i][j], -factor * u[k][j]);
      }
    }
  }
  return (p: p, l: l, u: u);
}

/// Solves `a * x = b` for square [a], or returns null when [a] is singular.
///
/// [b] may have several columns, one per right-hand side. Rows are first
/// scaled to a largest entry of 1, so a system with tiny coefficients is not
/// mistaken for a singular one.
Matrix? solve(Matrix a, Matrix b) {
  final n = a.length;
  final exact = _asIntegers(a);
  if (exact != null && nt.determinantExact(exact) == BigInt.zero) return null;

  final m = <List<double>>[];
  for (var i = 0; i < n; i++) {
    final scale = _maxAbs(a[i]);
    if (scale == 0) return null;
    m.add([for (final v in a[i]) v / scale, for (final v in b[i]) v / scale]);
  }

  final width = n + (n == 0 ? 0 : b.first.length);
  for (var k = 0; k < n; k++) {
    final p = _pivotRow(m, k, k);
    // An integer matrix is already known to be regular at this point.
    final limit = exact == null ? n * machineEpsilon : 0.0;
    if (m[p][k].abs() <= limit) return null;
    _swapRows(m, p, k);
    final pivot = m[k][k];
    for (var j = k; j < width; j++) {
      m[k][j] /= pivot;
    }
    for (var i = 0; i < n; i++) {
      final factor = m[i][k];
      if (i == k || factor == 0) continue;
      for (var j = k; j < width; j++) {
        m[i][j] = addSnapped(m[i][j], -factor * m[k][j]);
      }
    }
  }
  return [for (final row in m) row.sublist(n)];
}

/// Number of linearly independent rows.
int rank(Matrix a) {
  if (a.isEmpty || a.first.isEmpty) return 0;
  final m = [
    for (final row in a)
      if (_maxAbs(row) > 0) [for (final v in row) v / _maxAbs(row)],
  ];
  final cols = a.first.length;
  final tolerance = 8 * math.max(a.length, cols) * machineEpsilon;
  var rank = 0;
  for (var col = 0; col < cols && rank < m.length; col++) {
    final p = _pivotRow(m, rank, col);
    if (m[p][col].abs() <= tolerance) continue;
    _swapRows(m, p, rank);
    for (var i = rank + 1; i < m.length; i++) {
      final factor = m[i][col] / m[rank][col];
      for (var j = col; j < cols; j++) {
        m[i][j] -= factor * m[rank][j];
      }
    }
    rank++;
  }
  return rank;
}

/// All eigenvalues of square [a], including complex ones.
///
/// Reduces to Hessenberg form, then runs the shifted QR algorithm (the EISPACK
/// `elmhes`/`hqr` pair). Returns null if it does not converge.
List<ComplexPair>? eigenvalues(Matrix a) {
  final h = _copy(a);
  _reduceToHessenberg(h);
  final values = _hessenbergQr(h);
  if (values == null) return null;

  // Remove rounding noise relative to the size of the matrix.
  final scale = a.fold(0.0, (m, row) => math.max(m, _maxAbs(row)));
  final noise = 16 * a.length * machineEpsilon * scale;
  double clean(double v) {
    if (v.abs() <= noise) return 0;
    final rounded = v.roundToDouble();
    return (v - rounded).abs() <= noise ? rounded : v;
  }

  return [
    for (final (re, im) in values) (clean(re), clean(im)),
  ]..sort((x, y) => x.$1 != y.$1 ? y.$1.compareTo(x.$1) : y.$2.compareTo(x.$2));
}

void _reduceToHessenberg(Matrix a) {
  final n = a.length;
  for (var m = 1; m < n - 1; m++) {
    final p = _pivotRow(a, m, m - 1);
    final pivot = a[p][m - 1];
    if (pivot == 0) continue;
    if (p != m) {
      // A similarity transform: swap the rows and the matching columns.
      _swapRows(a, p, m);
      for (final row in a) {
        final swap = row[p];
        row[p] = row[m];
        row[m] = swap;
      }
    }
    for (var i = m + 1; i < n; i++) {
      final factor = a[i][m - 1] / pivot;
      if (factor == 0) continue;
      for (var j = m - 1; j < n; j++) {
        a[i][j] -= factor * a[m][j];
      }
      for (var j = 0; j < n; j++) {
        a[j][m] += factor * a[j][i];
      }
      a[i][m - 1] = 0;
    }
  }
}

/// Francis double-shift QR on upper Hessenberg [a], which it overwrites.
///
/// Variable names follow the published `hqr` routine to ease comparison.
List<ComplexPair>? _hessenbergQr(Matrix a) {
  final n = a.length;
  final result = List<ComplexPair>.filled(n, (0, 0));
  double withSign(double magnitude, double sign) =>
      sign >= 0 ? magnitude.abs() : -magnitude.abs();

  var norm = 0.0;
  for (var i = 0; i < n; i++) {
    for (var j = math.max(i - 1, 0); j < n; j++) {
      norm += a[i][j].abs();
    }
  }

  var nn = n - 1;
  var t = 0.0; // Total of the exceptional shifts applied so far.
  while (nn >= 0) {
    var iterations = 0;
    int l;
    do {
      // Look for a negligible subdiagonal entry that splits the matrix.
      for (l = nn; l > 0; l--) {
        var s = a[l - 1][l - 1].abs() + a[l][l].abs();
        if (s == 0) s = norm;
        if (a[l][l - 1].abs() <= machineEpsilon * s) {
          a[l][l - 1] = 0;
          break;
        }
      }
      var x = a[nn][nn];
      if (l == nn) {
        result[nn] = (x + t, 0); // One real root found.
        nn--;
        continue;
      }
      var y = a[nn - 1][nn - 1];
      var w = a[nn][nn - 1] * a[nn - 1][nn];
      if (l == nn - 1) {
        // Two roots found, from the trailing 2x2 block.
        final p = 0.5 * (y - x);
        final q = p * p + w;
        final root = math.sqrt(q.abs());
        x += t;
        if (q >= 0) {
          final z = p + withSign(root, p);
          result[nn - 1] = (x + z, 0);
          result[nn] = (z == 0 ? x : x - w / z, 0);
        } else {
          result[nn - 1] = (x + p, root);
          result[nn] = (x + p, -root);
        }
        nn -= 2;
        continue;
      }

      if (iterations == 60) return null;
      if (iterations > 0 && iterations % 10 == 0) {
        // Exceptional shift, to escape a cycle.
        t += x;
        for (var i = 0; i <= nn; i++) {
          a[i][i] -= x;
        }
        final s = a[nn][nn - 1].abs() + a[nn - 1][nn - 2].abs();
        x = y = 0.75 * s;
        w = -0.4375 * s * s;
      }
      iterations++;

      var p = 0.0, q = 0.0, r = 0.0, z = 0.0;
      int m;
      for (m = nn - 2; m >= l; m--) {
        z = a[m][m];
        r = x - z;
        var s = y - z;
        p = (r * s - w) / a[m + 1][m] + a[m][m + 1];
        q = a[m + 1][m + 1] - z - r - s;
        r = a[m + 2][m + 1];
        s = p.abs() + q.abs() + r.abs();
        if (s != 0) {
          p /= s;
          q /= s;
          r /= s;
        }
        if (m == l) break;
        final u = a[m][m - 1].abs() * (q.abs() + r.abs());
        final v =
            p.abs() * (a[m - 1][m - 1].abs() + z.abs() + a[m + 1][m + 1].abs());
        if (u <= machineEpsilon * v) break;
      }
      for (var i = m; i < nn - 1; i++) {
        a[i + 2][i] = 0;
        if (i != m) a[i + 2][i - 1] = 0;
      }

      for (var k = m; k < nn; k++) {
        final hasThird = k + 1 != nn;
        if (k != m) {
          p = a[k][k - 1];
          q = a[k + 1][k - 1];
          r = hasThird ? a[k + 2][k - 1] : 0;
          x = p.abs() + q.abs() + r.abs();
          if (x != 0) {
            p /= x;
            q /= x;
            r /= x;
          }
        }
        final s = withSign(math.sqrt(p * p + q * q + r * r), p);
        if (s == 0) continue;
        if (k == m) {
          if (l != m) a[k][k - 1] = -a[k][k - 1];
        } else {
          a[k][k - 1] = -s * x;
        }
        p += s;
        x = p / s;
        y = q / s;
        z = r / s;
        q /= p;
        r /= p;
        for (var j = k; j <= nn; j++) {
          p = a[k][j] + q * a[k + 1][j];
          if (hasThird) {
            p += r * a[k + 2][j];
            a[k + 2][j] -= p * z;
          }
          a[k + 1][j] -= p * y;
          a[k][j] -= p * x;
        }
        for (var i = l; i <= math.min(nn, k + 3); i++) {
          p = x * a[i][k] + y * a[i][k + 1];
          if (hasThird) {
            p += z * a[i][k + 2];
            a[i][k + 2] -= p * r;
          }
          a[i][k + 1] -= p * q;
          a[i][k] -= p;
        }
      }
    } while (l < nn - 1);
  }
  return result;
}

// --- Helpers ----------------------------------------------------------------

Matrix _copy(Matrix a) => [for (final row in a) List.of(row)];

double _maxAbs(List<double> row) =>
    row.fold(0.0, (m, v) => math.max(m, v.abs()));

/// Row at or below [from] with the largest entry in [col].
int _pivotRow(Matrix a, int from, int col) {
  var best = from;
  for (var i = from + 1; i < a.length; i++) {
    if (a[i][col].abs() > a[best][col].abs()) best = i;
  }
  return best;
}

void _swapRows(Matrix a, int i, int j) {
  if (i == j) return;
  final swap = a[i];
  a[i] = a[j];
  a[j] = swap;
}

/// [a] as exact integers, or null when any entry is not one.
List<List<BigInt>>? _asIntegers(Matrix a) {
  for (final row in a) {
    for (final v in row) {
      if (v % 1 != 0 || v.abs() > maxSafeInteger) return null;
    }
  }
  return [
    for (final row in a) [for (final v in row) BigInt.from(v)],
  ];
}
