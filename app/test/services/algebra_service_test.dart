import 'package:app/services/algebra_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final s = AlgebraService();
  BigInt big(int n) => BigInt.from(n);

  group('Fraction', () {
    const half = Fraction(1, 2);
    const third = Fraction(1, 3);

    test('arithmetic reduces the result', () {
      expect('${half.add(third)}', '5/6');
      expect('${half.subtract(half)}', '0');
      expect('${half.multiply(const Fraction(2, 3))}', '1/3');
      expect('${half.divide(const Fraction(-1, 4))}', '-2');
      expect('${const Fraction(-6, -8).simplify()}', '3/4');
      expect('${const Fraction(6, -8).simplify()}', '-3/4');
      expect(half.toDouble(), 0.5);
      expect(() => half.divide(const Fraction(0, 5)), throwsArgumentError);
    });

    test('large cross products do not overflow', () {
      const big = Fraction(4000000000, 4000000001);
      expect('${big.multiply(const Fraction(4000000001, 4000000000))}', '1');
      const huge = Fraction(9007199254740991, 1);
      expect(() => huge.multiply(huge), throwsArgumentError);
    });

    test('mixed numbers keep their sign', () {
      expect('${Fraction.fromMixedNumber(-1, 1, 2)}', '-3/2');
      expect('${Fraction.fromMixedNumber(0, -1, 2)}', '-1/2');
      expect(Fraction.toMixedNumber(const Fraction(-3, 2)), (-1, 1, 2));
      expect(Fraction.toMixedNumber(const Fraction(-1, 2)), (0, -1, 2));
      expect(Fraction.toMixedNumber(const Fraction(4, 2)), (2, 0, 1));
      expect(() => Fraction.fromMixedNumber(1, 1, 0), throwsArgumentError);
      expect(() => Fraction.fromMixedNumber(1, -1, 2), throwsArgumentError);
    });

    test('decimals become the closest simple fraction', () {
      for (final (value, expected) in [
        (0.0, '0'),
        (0.75, '3/4'),
        (-2.5, '-5/2'),
        (1 / 3, '1/3'),
        (0.1 + 0.2, '3/10'),
        (7.0, '7'),
      ]) {
        expect('${Fraction.fromDecimal(value)}', expected);
      }
      expect('${Fraction.fromDecimal(3.14159, maxDenominator: 10)}', '22/7');
      expect(() => Fraction.fromDecimal(double.nan), throwsArgumentError);
      expect(() => Fraction.fromDecimal(1e16), throwsArgumentError);
    });

    test('compare', () {
      expect(Fraction.compare(half, third), 1);
      expect(Fraction.compare(third, half), -1);
      expect(Fraction.compare(half, const Fraction(2, 4)), 0);
    });
  });

  test('percentages', () {
    expect(s.xIsWhatPercentOfY(25, 200), 12.5);
    expect(s.whatIsXPercentOfY(15, 200), 30);
    expect(s.xIsYPercentOfWhat(30, 15), closeTo(200, 1e-9));
    expect(s.percentageIncrease(50, 75), 50);
    expect(s.percentageDecrease(80, 60), 25);
    expect(s.percentageChange(80, 60), 25);
    expect(() => s.xIsWhatPercentOfY(1, 0), throwsArgumentError);
    expect(() => s.xIsYPercentOfWhat(1, 0), throwsArgumentError);
    expect(() => s.percentageIncrease(0, 1), throwsArgumentError);
  });

  test('ratios and proportions', () {
    expect(s.simplifyRatio(12, 18), (2, 3));
    expect(s.simplifyRatio(0, 5), (0, 1));
    expect(() => s.simplifyRatio(0, 0), throwsArgumentError);
    expect(s.divideQuantityByRatio(100, 1, 3), (25, 75));
    expect(() => s.divideQuantityByRatio(1, 0, 0), throwsArgumentError);
    expect(() => s.divideQuantityByRatio(1, -1, 2), throwsArgumentError);
    expect(s.crossMultiply(2, 3, 4), 6);
    expect(s.directProportion(2, 10, 5), 25);
    expect(s.inverseProportion(2, 10, 5), 4);
    expect(s.goldenRatio(), closeTo(1.6180339887, 1e-10));
  });

  test('averages', () {
    final values = [4.0, 1.0, 3.0, 2.0];
    expect(s.mean(values), 2.5);
    expect(s.median(values), 2.5);
    expect(s.median([3, 1, 2]), 2);
    expect(s.mode([1, 2, 2, 3, 3]), [2, 3]);
    expect(s.range(values), 3);
    expect(s.variance(values), 1.25);
    expect(s.variance(values, sample: true), closeTo(5 / 3, 1e-12));
    expect(s.standardDeviation([2, 4, 4, 4, 5, 5, 7, 9]), 2);
    expect(s.weightedAverage([80, 90], [1, 3]), 87.5);
    expect(s.movingAverage(values, 2), [2.5, 2, 2.5]);
    expect(s.percentile(values, 0), 1);
    expect(s.percentile(values, 100), 4);
    expect(values, [4, 1, 3, 2], reason: 'the input must not be sorted');
  });

  test('averages reject bad input', () {
    expect(() => s.mean([]), throwsArgumentError);
    expect(() => s.median([]), throwsArgumentError);
    expect(() => s.mode([]), throwsArgumentError);
    expect(() => s.range([]), throwsArgumentError);
    expect(() => s.variance([1], sample: true), throwsArgumentError);
    expect(() => s.weightedAverage([1], [1, 2]), throwsArgumentError);
    expect(() => s.weightedAverage([1], [0]), throwsArgumentError);
    expect(() => s.movingAverage([1], 2), throwsArgumentError);
    expect(() => s.percentile([1], 101), throwsArgumentError);
  });

  test('divisors and primes', () {
    expect(s.gcdMany([12, 18, 24]), 6);
    expect(s.lcmMany([4, 6, 10]), 60);
    expect(
      () => s.lcmMany([9007199254740881, 9007199254740847]),
      throwsArgumentError,
    );
    expect(s.gcdSteps(12, 8), [
      '12 = 1 * 8 + 4',
      '8 = 2 * 4 + 0',
      'gcd(12, 8) = 4',
    ]);
    expect(s.isPrime(97), isTrue);
    expect(s.isPrime(1), isFalse);
    expect(s.primeFactorization(360), {2: 3, 3: 2, 5: 1});
    expect(s.primeFactorization(1), isEmpty);
    expect(() => s.primeFactorization(0), throwsArgumentError);
    expect(s.primesInRange(10, -5), [2, 3, 5, 7]);
    expect(s.nthPrime(1), 2);
    expect(s.nthPrime(25), 97);
    expect(() => s.nthPrime(0), throwsArgumentError);
    expect(s.twinPrimesInRange(1, 20), [(3, 5), (5, 7), (11, 13), (17, 19)]);
  });

  test('number properties', () {
    expect(s.isEven(-2), isTrue);
    expect(s.isOdd(-3), isTrue);
    expect([0, 1, 49].every(s.isPerfectSquare), isTrue);
    expect([-4, 2, 50].any(s.isPerfectSquare), isFalse);
    expect(s.isPerfectSquare(94906265 * 94906265), isTrue);
    expect(s.isPerfectSquare(94906265 * 94906265 - 1), isFalse);
    expect([0, 1, -8, 27, 1000000].every(s.isPerfectCube), isTrue);
    expect(s.isPerfectCube(9), isFalse);
    expect([0, 1, 2, 21].every(s.isFibonacci), isTrue);
    expect([-1, 4, 22].any(s.isFibonacci), isFalse);
    expect([0, 153, 9474].every(s.isArmstrong), isTrue);
    expect([-153, 154].any(s.isArmstrong), isFalse);
    expect([0, 121].every(s.isPalindromeNumber), isTrue);
    expect([-121, 10].any(s.isPalindromeNumber), isFalse);
  });

  test('counting', () {
    expect(s.factorial(0), BigInt.one);
    expect(s.factorial(25), BigInt.parse('15511210043330985984000000'));
    expect(s.permutations(5, 2), big(20));
    expect(s.combinations(5, 2), big(10));
    expect(s.combinations(5, 0), BigInt.one);
    expect(s.circularPermutations(5), big(24));
    expect(s.permutationsWithRepetition(11, [4, 4, 2]), big(34650));
    expect([
      for (var i = 0; i < 6; i++) s.derangements(i),
    ], [1, 0, 1, 2, 9, 44].map(big));
    expect(s.multisetCombinations(3, 2), big(6));
    expect(s.multisetCombinations(0, 0), BigInt.one);
    expect(s.multisetCombinations(0, 2), BigInt.zero);
    expect(s.starsAndBars(5, 3), big(21));
    expect(s.doubleFactorial(7), big(105));
    expect(s.doubleFactorial(8), big(384));
    expect(s.doubleFactorial(0), BigInt.one);
    expect(s.stirlingApproximation(10), closeTo(3598695.6, 0.1));
  });

  test('counting rejects bad input', () {
    expect(() => s.factorial(-1), throwsArgumentError);
    expect(() => s.factorial(5001), throwsArgumentError);
    expect(() => s.permutations(3, 4), throwsArgumentError);
    expect(() => s.circularPermutations(0), throwsArgumentError);
    expect(() => s.permutationsWithRepetition(3, [2, 2]), throwsArgumentError);
    expect(() => s.derangements(-1), throwsArgumentError);
    expect(() => s.stirlingApproximation(0), throwsArgumentError);
  });
}
