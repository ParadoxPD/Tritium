/// Descriptive statistics and regression on weighted samples.
library;

import 'dart:math' as math;

import 'package:app/core/math/linear_algebra.dart';

/// A data point that occurs [frequency] times. [y] is 0 for single-variable
/// data.
class Sample {
  final double x;
  final double y;
  final int frequency;

  const Sample(this.x, {this.y = 0, this.frequency = 1});
}

/// Summary of one variable.
class Summary {
  final int count;
  final double sum;
  final double sumOfSquares;
  final double mean;

  /// Standard deviation of a whole population (σ).
  final double populationDeviation;

  /// Standard deviation estimated from a sample (s); null for a single value.
  final double? sampleDeviation;
  final double minimum;
  final double firstQuartile;
  final double median;
  final double thirdQuartile;
  final double maximum;

  const Summary._({
    required this.count,
    required this.sum,
    required this.sumOfSquares,
    required this.mean,
    required this.populationDeviation,
    required this.sampleDeviation,
    required this.minimum,
    required this.firstQuartile,
    required this.median,
    required this.thirdQuartile,
    required this.maximum,
  });

  /// Summarizes values paired with their frequencies; null without data.
  static Summary? of(Iterable<(double, int)> data) {
    final sorted = data.where((d) => d.$2 > 0).toList()
      ..sort((a, b) => a.$1.compareTo(b.$1));
    if (sorted.isEmpty) return null;

    var count = 0;
    var sum = 0.0;
    var squares = 0.0;
    // Welford's method. The textbook Σx²/n - x̄² can turn out negative.
    var mean = 0.0;
    var spread = 0.0;
    for (final (x, f) in sorted) {
      count += f;
      sum += x * f;
      squares += x * x * f;
      final delta = x - mean;
      mean += delta * f / count;
      spread += f * delta * (x - mean);
    }

    /// The value at [index] if every repetition were written out.
    double at(int index) {
      for (final (x, f) in sorted) {
        if (index < f) return x;
        index -= f;
      }
      return sorted.last.$1;
    }

    /// Median of the [length] values that start at [from].
    double middle(int from, int length) =>
        (at(from + (length - 1) ~/ 2) + at(from + length ~/ 2)) / 2;

    // Quartiles are the medians of both halves, without the middle value.
    final half = count ~/ 2;
    return Summary._(
      count: count,
      sum: sum,
      sumOfSquares: squares,
      mean: mean,
      populationDeviation: math.sqrt(spread / count),
      sampleDeviation: count > 1 ? math.sqrt(spread / (count - 1)) : null,
      minimum: sorted.first.$1,
      firstQuartile: half == 0 ? at(0) : middle(0, half),
      median: middle(0, count),
      thirdQuartile: half == 0 ? at(0) : middle(count - half, half),
      maximum: sorted.last.$1,
    );
  }
}

enum RegressionType {
  linear('Linear', 'y = a + bx'),
  quadratic('Quadratic', 'y = a + bx + cx²'),
  exponential('Exponential', 'y = a·e^(bx)'),
  power('Power', 'y = a·x^b'),
  logarithmic('Logarithmic', 'y = a + b·ln(x)');

  final String label;
  final String formula;

  const RegressionType(this.label, this.formula);
}

/// A curve fitted by least squares.
class Regression {
  final RegressionType type;

  /// a, b and, for a quadratic, c.
  final List<double> coefficients;

  /// Coefficient of determination; null when every y is the same.
  final double? rSquared;

  /// Correlation coefficient, for the types that have one.
  final double? r;

  const Regression._(this.type, this.coefficients, this.rSquared, this.r);

  /// Fits [type] to [samples].
  ///
  /// Throws an [ArgumentError] with a message for the user when the data does
  /// not determine the curve. Exponential, power and logarithmic curves are
  /// fitted as straight lines through the logarithms, as calculators do.
  factory Regression.fit(RegressionType type, List<Sample> samples) {
    final data = samples.where((s) => s.frequency > 0).toList();
    final logX =
        type == RegressionType.power || type == RegressionType.logarithmic;
    final logY =
        type == RegressionType.power || type == RegressionType.exponential;
    if (logX && data.any((s) => s.x <= 0)) {
      throw ArgumentError('${type.label} regression needs x values above 0');
    }
    if (logY && data.any((s) => s.y <= 0)) {
      throw ArgumentError('${type.label} regression needs y values above 0');
    }
    final terms = type == RegressionType.quadratic ? 3 : 2;
    if (data.map((s) => s.x).toSet().length < terms) {
      throw ArgumentError(
        '${type.label} regression needs at least $terms different x values',
      );
    }

    final xs = [for (final s in data) logX ? math.log(s.x) : s.x];
    final ys = [for (final s in data) logY ? math.log(s.y) : s.y];
    final weights = [for (final s in data) s.frequency];
    final meanX = _mean(xs, weights);
    final meanY = _mean(ys, weights);

    // Centered sums keep the equations well conditioned.
    double sum(double Function(double dx, double dy) f) {
      var total = 0.0;
      for (var i = 0; i < xs.length; i++) {
        total += weights[i] * f(xs[i] - meanX, ys[i] - meanY);
      }
      return total;
    }

    final sxx = sum((x, y) => x * x);
    final sxy = sum((x, y) => x * y);
    final syy = sum((x, y) => y * y);

    if (type == RegressionType.quadratic) {
      final n = weights.fold(0, (a, b) => a + b).toDouble();
      final x3 = sum((x, y) => x * x * x);
      final solution = solve(
        [
          [n, 0, sxx],
          [0, sxx, x3],
          [sxx, x3, sum((x, y) => x * x * x * x)],
        ],
        [
          [0],
          [sxy],
          [sum((x, y) => x * x * y)],
        ],
      );
      if (solution == null) {
        throw ArgumentError('The data does not determine a quadratic curve');
      }
      final [[p], [q], [c]] = solution;
      final residual = sum((x, y) {
        final error = y - (p + q * x + c * x * x);
        return error * error;
      });
      return Regression._(
        type,
        // Undo the centering.
        [meanY + p - q * meanX + c * meanX * meanX, q - 2 * c * meanX, c],
        syy == 0 ? null : (1 - residual / syy).clamp(0.0, 1.0),
        null,
      );
    }

    final slope = sxy / sxx;
    final intercept = meanY - slope * meanX;
    final r = syy == 0
        ? null
        : (sxy / (math.sqrt(sxx) * math.sqrt(syy))).clamp(-1.0, 1.0);
    return Regression._(
      type,
      [logY ? math.exp(intercept) : intercept, slope],
      r == null ? null : r * r,
      r,
    );
  }

  /// The fitted y at [x]; NaN outside the domain of the curve.
  double predict(double x) {
    final [a, b, ...rest] = coefficients;
    return switch (type) {
      RegressionType.linear => a + b * x,
      RegressionType.quadratic => a + (b + rest.first * x) * x,
      RegressionType.exponential => a * math.exp(b * x),
      RegressionType.power => x > 0 ? a * math.pow(x, b) : double.nan,
      RegressionType.logarithmic => x > 0 ? a + b * math.log(x) : double.nan,
    };
  }

  static double _mean(List<double> values, List<int> weights) {
    var count = 0;
    var mean = 0.0;
    for (var i = 0; i < values.length; i++) {
      count += weights[i];
      mean += (values[i] - mean) * weights[i] / count;
    }
    return mean;
  }
}
