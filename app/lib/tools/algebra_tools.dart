import 'package:app/services/algebra_service.dart';
import 'package:app/tools/tool.dart';

final _service = AlgebraService();

Tool _tool(
  String id,
  String name,
  List<ToolField> fields,
  Map<String, Object?> Function(ToolInput) compute,
) => Tool('algebra.$id', name, ToolCategory.algebra, fields, compute);

/// Percentages, ratios, fractions, averages, primes and counting.
final algebraTools = [
  _tool(
    'percentage',
    'Percentage',
    const [ToolField.number('x', '25'), ToolField.number('y', '200')],
    (i) {
      final (x, y) = (i.number(0), i.number(1));
      return {
        'x% of y': _service.whatIsXPercentOfY(x, y),
        'y increased by x%': y * (1 + x / 100),
        'y decreased by x%': y * (1 - x / 100),
        if (y != 0) ...{
          'x as a percentage of y': Percent(_service.xIsWhatPercentOfY(x, y)),
          'x is y% of': _service.xIsYPercentOfWhat(x, y),
        },
      };
    },
  ),
  _tool(
    'percentage_change',
    'Percentage Change',
    const [
      ToolField.number('Old value', '80'),
      ToolField.number('New value', '100'),
    ],
    (i) => {
      'Change': Percent(_service.percentageChange(i.number(0), i.number(1))),
      'Difference': i.number(1) - i.number(0),
    },
  ),
  _tool(
    'ratio',
    'Ratio',
    const [
      ToolField.whole('a', '12'),
      ToolField.whole('b', '18'),
      ToolField.number('Quantity to divide', '100'),
    ],
    (i) {
      final (a, b) = (i.whole(0), i.whole(1));
      final (x, y) = _service.simplifyRatio(a, b);
      final (first, second) = _service.divideQuantityByRatio(i.number(2), a, b);
      return {
        'Simplified': '$x : $y',
        'First share': first,
        'Second share': second,
      };
    },
  ),
  _tool(
    'proportion',
    'Proportion',
    const [
      ToolField.number('x₁', '2'),
      ToolField.number('y₁', '10'),
      ToolField.number('x₂', '5'),
    ],
    (i) {
      final (x1, y1, x2) = (i.number(0), i.number(1), i.number(2));
      return {
        'y₂ if directly proportional': _service.directProportion(x1, y1, x2),
        if (x2 != 0)
          'y₂ if inversely proportional': _service.inverseProportion(
            x1,
            y1,
            x2,
          ),
        'Golden ratio, for reference': _service.goldenRatio(),
      };
    },
  ),
  _tool(
    'fractions',
    'Fractions',
    [
      const ToolField.whole('Numerator 1', '1'),
      const ToolField.whole('Denominator 1', '2'),
      ToolField.choice('Operation', ['+', '−', '×', '÷']),
      const ToolField.whole('Numerator 2', '1'),
      const ToolField.whole('Denominator 2', '3'),
    ],
    (i) {
      if (i.whole(1) == 0 || i.whole(4) == 0) {
        throw ArgumentError('A denominator must not be 0');
      }
      final a = Fraction(i.whole(0), i.whole(1));
      final b = Fraction(i.whole(3), i.whole(4));
      final result = switch (i.choice(2)) {
        0 => a.add(b),
        1 => a.subtract(b),
        2 => a.multiply(b),
        _ => a.divide(b),
      };
      final comparison = Fraction.compare(a, b);
      return {
        'Result': result,
        'Mixed number': _mixed(result),
        'Decimal': result.toDouble(),
        'Comparison': comparison == 0
            ? 'Both are equal'
            : 'The ${comparison > 0 ? 'first' : 'second'} is larger',
      };
    },
  ),
  _tool(
    'decimal_to_fraction',
    'Decimal to Fraction',
    const [ToolField.number('Decimal', '2.75')],
    (i) {
      final fraction = Fraction.fromDecimal(i.number(0));
      return {'Fraction': fraction, 'Mixed number': _mixed(fraction)};
    },
  ),
  _tool(
    'mixed_number',
    'Mixed Number to Fraction',
    const [
      ToolField.whole('Whole part', '2'),
      ToolField.whole('Numerator', '3'),
      ToolField.whole('Denominator', '4'),
    ],
    (i) {
      if (i.whole(2) == 0) throw ArgumentError('Denominator must not be 0');
      final fraction = Fraction.fromMixedNumber(
        i.whole(0),
        i.whole(1),
        i.whole(2),
      );
      return {'Fraction': fraction, 'Decimal': fraction.toDouble()};
    },
  ),
  _tool(
    'averages',
    'Averages & Spread',
    const [
      ToolField.numbers('Values', '2, 4, 4, 5, 7, 9'),
      ToolField.number('Percentile', '90'),
    ],
    (i) {
      final values = i.numbers(0);
      return {
        'Count': values.length,
        'Mean': _service.mean(values),
        'Median': _service.median(values),
        'Mode': _service.mode(values),
        'Range': _service.range(values),
        'Percentile': _service.percentile(values, i.number(1)),
        'Population variance': _service.variance(values),
        'Population SD': _service.standardDeviation(values),
        if (values.length > 1) ...{
          'Sample variance': _service.variance(values, sample: true),
          'Sample SD': _service.standardDeviation(values, sample: true),
        },
      };
    },
  ),
  _tool(
    'weighted_average',
    'Weighted Average',
    const [
      ToolField.numbers('Values', '80, 90, 70'),
      ToolField.numbers('Weights', '2, 3, 1'),
    ],
    (i) => {
      'Weighted average': _service.weightedAverage(i.numbers(0), i.numbers(1)),
    },
  ),
  _tool(
    'moving_average',
    'Moving Average',
    const [
      ToolField.numbers('Values', '1, 2, 3, 4, 5'),
      ToolField.whole('Window', '3'),
    ],
    (i) => {'Averages': _service.movingAverage(i.numbers(0), i.whole(1))},
  ),
  _tool('gcd_lcm', 'GCD & LCM', const [ToolField.wholes('Numbers', '12, 18')], (
    i,
  ) {
    final values = i.wholes(0);
    return {
      'GCD': _service.gcdMany(values),
      'LCM': _service.lcmMany(values),
      if (values.length == 2)
        'Steps': _service.gcdSteps(values[0], values[1]).join('\n'),
    };
  }),
  _tool(
    'number_facts',
    'Number Properties',
    const [ToolField.whole('n', '28')],
    (i) {
      final n = i.whole(0);
      return {
        'Prime': _service.isPrime(n),
        'Parity': _service.isEven(n) ? 'Even' : 'Odd',
        if (n != 0) 'Prime factors': _factors(n),
        'Perfect square': _service.isPerfectSquare(n),
        'Perfect cube': _service.isPerfectCube(n),
        'Fibonacci number': _service.isFibonacci(n),
        'Armstrong number': _service.isArmstrong(n),
        'Palindrome': _service.isPalindromeNumber(n),
      };
    },
  ),
  _tool(
    'primes',
    'Primes in a Range',
    const [
      ToolField.whole('From', '1', min: 0, max: 1000000000),
      ToolField.whole('To', '50', min: 0, max: 1000000000),
    ],
    (i) {
      final (from, to) = (i.whole(0), i.whole(1));
      if ((to - from).abs() > 10000) {
        throw ArgumentError('The range must not span more than 10000');
      }
      final twins = _service.twinPrimesInRange(from, to);
      return {
        'Primes': _service.primesInRange(from, to),
        'Twin primes': [for (final (p, q) in twins) '($p, $q)'],
      };
    },
  ),
  _tool('nth_prime', 'n-th Prime', const [
    ToolField.whole('n', '100', min: 1, max: 50000),
  ], (i) => {'Prime': _service.nthPrime(i.whole(0))}),
  _tool(
    'counting',
    'Permutations & Combinations',
    const [
      ToolField.whole('n', '5', min: 0, max: 170),
      ToolField.whole('r', '2', min: 0, max: 170),
    ],
    (i) {
      final (n, r) = (i.whole(0), i.whole(1));
      return {
        'Permutations nPr': _service.permutations(n, r),
        'Combinations nCr': _service.combinations(n, r),
        if (n + r <= 171)
          'Combinations with repetition': _service.multisetCombinations(n, r),
        if (n > 0) 'Around a circle': _service.circularPermutations(n),
        'Derangements': _service.derangements(n),
      };
    },
  ),
  _tool(
    'repeated_permutations',
    'Permutations with Repeats',
    const [
      ToolField.whole('Total items', '11', min: 0, max: 170),
      ToolField.wholes('Sizes of identical groups', '4, 4, 2'),
    ],
    (i) => {
      'Arrangements': _service.permutationsWithRepetition(
        i.whole(0),
        i.wholes(1),
      ),
    },
  ),
  _tool(
    'stars_and_bars',
    'Stars and Bars',
    const [
      ToolField.whole('Identical items', '5', min: 0, max: 85),
      ToolField.whole('Bins', '3', min: 0, max: 85),
    ],
    (i) => {'Ways': _service.starsAndBars(i.whole(0), i.whole(1))},
  ),
  _tool(
    'factorial',
    'Factorial',
    const [ToolField.whole('n', '10', min: 0, max: 170)],
    (i) {
      final n = i.whole(0);
      return {
        'n!': _service.factorial(n),
        'n!!': _service.doubleFactorial(n),
        if (n > 0)
          "Stirling's approximation": _service.stirlingApproximation(n),
      };
    },
  ),
];

/// `11/4` as `2 3/4`.
String _mixed(Fraction fraction) {
  final (whole, numerator, denominator) = Fraction.toMixedNumber(fraction);
  if (numerator == 0) return '$whole';
  return whole == 0
      ? '$numerator/$denominator'
      : '$whole ${numerator.abs()}/$denominator';
}

String _factors(int n) {
  final factors = _service.primeFactorization(n);
  if (factors.isEmpty) return 'None';
  return [
    for (final MapEntry(key: p, value: power) in factors.entries)
      power == 1 ? '$p' : '$p^$power',
  ].join(' × ');
}
