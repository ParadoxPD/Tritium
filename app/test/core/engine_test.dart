import 'dart:math' as math;

import 'package:app/core/engine.dart';
import 'package:app/core/engine/library/standard_library.dart';
import 'package:app/core/engine_result.dart';
import 'package:app/core/eval_context.dart';
import 'package:app/core/eval_types.dart';
import 'package:app/services/logging_service.dart';
import 'package:flutter_test/flutter_test.dart';

const _degrees = EvalContext(angleMode: AngleMode.degrees);

void main() {
  late EvaluationEngine engine;

  setUpAll(() => LoggerService().configure(debug: false, errors: false));
  setUp(() => engine = EvaluationEngine());

  Value eval(String input, [EvalContext context = const EvalContext()]) {
    final result = engine.evaluate(input, context);
    if (result is EngineError) fail('$input gave $result');
    return (result as EngineSuccess).value;
  }

  double number(String input, [EvalContext context = const EvalContext()]) {
    final value = eval(input, context);
    expect(value, isA<NumberValue>(), reason: input);
    return (value as NumberValue).value;
  }

  EngineError error(String input, [EvalContext context = const EvalContext()]) {
    final result = engine.evaluate(input, context);
    expect(result, isA<EngineError>(), reason: input);
    return result as EngineError;
  }

  String shown(String input) => eval(input).toDisplayString();

  /// Checks each expression against its expected value.
  void expectNumbers(
    Map<String, num> cases, [
    EvalContext context = const EvalContext(),
  ]) {
    cases.forEach((input, expected) {
      final tolerance = math.max(1e-12, expected.abs() * 1e-12);
      expect(
        number(input, context),
        closeTo(expected, tolerance),
        reason: input,
      );
    });
  }

  void expectErrors(
    Map<String, ErrorType> cases, [
    EvalContext context = const EvalContext(),
  ]) {
    cases.forEach((input, type) {
      expect(error(input, context).type, type, reason: input);
    });
  }

  group('syntax', () {
    test('precedence and associativity', () {
      expectNumbers({
        '2+3*4': 14,
        '10-4-3': 3,
        '100/10/2': 5,
        '2^3^2': 512,
        '-2^2': -4,
        '(-2)^2': 4,
        '2^-1': 0.5,
        '2^-2^2': 1 / 16,
        '2*-3': -6,
        '--5': 5,
        '+5': 5,
        '-3!': -6,
        '3!!': 720,
        '2^3!': 64,
        '5−2': 3,
        '6÷2×3': 9,
      });
    });

    test('implicit multiplication', () {
      expectNumbers({
        '2(3+4)': 14,
        '(2)3': 6,
        '(1+2)(3+4)': 21,
        '2π': 2 * math.pi,
        'π2': 2 * math.pi,
        '1/2π': 1 / (2 * math.pi),
        '3!2': 12,
        '2sqrt(9)': 6,
        'π(2)': 2 * math.pi,
      });
    });

    test('joined variable names are split when all parts are known', () {
      engine.setVariable('A', const NumberValue(3));
      engine.setVariable('B', const NumberValue(5));
      expectNumbers({
        'AB': 15,
        'AB^2': 75,
        'A2': 6,
        'A(2)': 6,
        'A(2)^2': 12,
        'Asqrt(4)': 6,
      });
      expect(error('Aq').message, contains('Aq'));
      expect(error('log10(100)').type, ErrorType.undefinedFunction);
    });

    test('roots', () {
      expectNumbers({
        '√16': 4,
        '√√16': 2,
        '3√27': 3,
        '3√-8': -2,
        '√9^2': 9,
        '3√8^2': 4,
        '√4!': math.sqrt(24),
        '2π√4': 4 * math.pi,
        '2(3)√8': 4,
        '(1/2)√3': 9,
        '10√1024': 2,
      });
    });

    test('percent is postfix unless a factor follows', () {
      expectNumbers({
        '50%': 0.5,
        '50%+1': 1.5,
        '50%-1': -0.5,
        '200*10%': 20,
        '7%3': 1,
        '-7%3': 2,
        '7%(-3)': 1,
        '7.5%2': 1.5,
        '0.3%0.1': 0,
      });
    });

    test('number literals', () {
      expectNumbers({
        '.5': 0.5,
        '5.': 5,
        '5.+1': 6,
        '1.5e3': 1500,
        '2E-3': 0.002,
        '2e+1': 20,
        '2e': 2 * math.e,
        '2e-π': 2 * math.e - math.pi,
      });
      expectErrors({'1e999': ErrorType.overflow});
    });

    test('blank input is 0', () {
      expect(number(''), 0);
      expect(number('   '), 0);
    });

    test('malformed input is rejected instead of partly evaluated', () {
      expectErrors({
        '2 3': ErrorType.unexpectedToken,
        '(1+2))': ErrorType.unexpectedToken,
        '1..2': ErrorType.unexpectedToken,
        '2 # 3': ErrorType.unexpectedToken,
        '*3': ErrorType.unexpectedToken,
        '(1+2': ErrorType.unexpectedEndOfInput,
        '1+': ErrorType.unexpectedEndOfInput,
        '"abc': ErrorType.unexpectedEndOfInput,
        '[1,2': ErrorType.unexpectedEndOfInput,
        '[1 2]': ErrorType.unexpectedToken,
        '5 →': ErrorType.unexpectedEndOfInput,
        'let 5 = 3': ErrorType.unexpectedToken,
        'sin': ErrorType.invalidSyntax,
      });
      expect(error('2+#').position, 2);
    });

    test('deep nesting does not crash', () {
      final deep = '${'(' * 200}1${')' * 200}';
      expect(number(deep), 1);
      final result = engine.evaluate('(' * 200000, const EvalContext());
      expect(result, isA<EngineError>());
    });

    test('strings and records', () {
      expect(shown('"hi"'), 'hi');
      expect(shown('{a: 1, b: 2+3}'), 'a: 1, b: 5');
      expect(shown('{}'), '');
    });
  });

  group('arithmetic', () {
    test('rounding noise is removed from sums and comparisons', () {
      expect(number('0.1+0.2-0.3'), 0);
      expect(shown('0.1+0.2'), '0.3');
      expect(shown('0.1+0.2=0.3'), 'true');
      expect(shown('0.1+0.2>0.3'), 'false');
      expect(shown('0.1+0.2≤0.3'), 'true');
    });

    test('comparisons', () {
      const cases = {
        '3==3': true,
        '3!=3': false,
        '2<3': true,
        '3<=3': true,
        '2>3': false,
        '3≥4': false,
        '3≠4': true,
        '[1,2]=[1,2]': true,
        '[1,2]=[1,2,3]': false,
        '[1,2;3,4]=[1,2;3,4]': true,
        '[1,2;3,4]=[1,2;3,5]': false,
        '[1,2]=[1,2;3,4]': false,
        '"a"="a"': true,
        '(1=1)=(2=2)': true,
        'i*i=-1': true,
      };
      cases.forEach((input, expected) {
        expect((eval(input) as BooleanValue).value, expected, reason: input);
      });
      expectErrors({'i<1': ErrorType.typeMismatch});
    });

    test('division and modulo by zero', () {
      expectErrors({
        '1/0': ErrorType.divisionByZero,
        '0/0': ErrorType.divisionByZero,
        'i/0': ErrorType.divisionByZero,
        '[1,2]/0': ErrorType.divisionByZero,
        '7%0': ErrorType.divisionByZero,
        '0^-1': ErrorType.divisionByZero,
        '(-1)√0': ErrorType.divisionByZero,
        '0√5': ErrorType.domainError,
      });
    });

    test('overflow is an error rather than infinity', () {
      expectErrors({
        '10^400': ErrorType.overflow,
        '1e300*1e300': ErrorType.overflow,
        'exp(1000)': ErrorType.overflow,
        '171!+1': ErrorType.overflow,
        '1000001!': ErrorType.overflow,
      });
    });

    test('powers of negative numbers', () {
      expectNumbers({
        '(-8)^(1/3)': -2,
        '(-8)^(2/3)': 4,
        '(-32)^0.2': -2,
        '(-2)^3': -8,
        '(-2)^-2': 0.25,
        '0^0': 1,
      });
      final root = eval('(-4)^0.5') as ComplexValue;
      expect(root.real, 0);
      expect(root.imaginary, 2);
    });

    test('factorial', () {
      expectNumbers({
        '0!': 1,
        '5!': 120,
        '25!': 1.5511210043330986e25,
        '170!': 7.257415615307994e306,
        '0.5!': math.sqrt(math.pi) / 2,
        '3.5!': 11.631728396567448,
      });
      expect(shown('200!'), startsWith('7.88657867'));
      expect(shown('200!'), endsWith('e+374'));
      expectErrors({
        '(-1)!': ErrorType.domainError,
        '(2i)!': ErrorType.typeMismatch,
      });
    });

    test('mixing incompatible types', () {
      expectErrors({
        '[1,2]+1': ErrorType.typeMismatch,
        '[1,2]*[3,4]': ErrorType.typeMismatch,
        '"a"*2': ErrorType.typeMismatch,
        '2/[1,2]': ErrorType.typeMismatch,
        '2^[1,2]': ErrorType.typeMismatch,
        '-"a"': ErrorType.typeMismatch,
        '√[1,2]': ErrorType.typeMismatch,
        '[1,2]%2': ErrorType.typeMismatch,
        '"a"%(2)': ErrorType.typeMismatch,
      });
    });
  });

  group('complex numbers', () {
    test('arithmetic and display', () {
      expect(shown('i*i'), '-1');
      expect(shown('(1+2i)(3-i)'), '5+5i');
      expect(shown('(1+i)/(1-i)'), 'i');
      expect(shown('(1+i)^2'), '2i');
      expect(shown('i^-1'), '-i');
      expect(shown('1-2i'), '1-2i');
      expect(shown('√-4'), '2i');
      expect(shown('sqrt(3+4i)'), '2+i');
      expect(shown('e^(iπ)'), '-1');
    });

    test('4th root of a negative number is the principal root', () {
      final z = eval('4√-16') as ComplexValue;
      expect(z.real, closeTo(math.sqrt2, 1e-12));
      expect(z.imaginary, closeTo(math.sqrt2, 1e-12));
    });

    test('i^i is real', () {
      final z = eval('i^i') as ComplexValue;
      expect(z.real, closeTo(math.exp(-math.pi / 2), 1e-12));
      expect(z.imaginary, 0);
    });

    test('helper functions', () {
      expectNumbers({
        'abs(3+4i)': 5,
        're(3+4i)': 3,
        'im(3+4i)': 4,
        'conj(3)': 3,
      });
      expect(number('arg(i)', _degrees), 90);
      expect(shown('conj(3+4i)'), '3-4i');
      expect(shown('exp(iπ)'), '-1');
      expectErrors({
        'arg(0)': ErrorType.domainError,
        '(0i)^i': ErrorType.divisionByZero,
        'sin(1+i)': ErrorType.typeMismatch,
      });
    });
  });

  group('trigonometry', () {
    test('is exact at special angles in degrees', () {
      const exact = {
        'sin(0)': 0,
        'sin(30)': 0.5,
        'sin(90)': 1,
        'sin(180)': 0,
        'sin(210)': -0.5,
        'sin(270)': -1,
        'sin(-90)': -1,
        'sin(3600)': 0,
        'cos(0)': 1,
        'cos(60)': 0.5,
        'cos(90)': 0,
        'cos(120)': -0.5,
        'cos(180)': -1,
        'tan(0)': 0,
        'tan(45)': 1,
        'tan(135)': -1,
        'tan(180)': 0,
      };
      exact.forEach(
        (input, v) => expect(number(input, _degrees), v, reason: input),
      );
    });

    test('general angles', () {
      expectNumbers({
        'sin(1)': math.sin(1),
        'cos(1)': math.cos(1),
        'tan(1)': math.tan(1),
      });
      expectNumbers({
        'sin(45)': math.sqrt1_2,
        'cos(45)': math.sqrt1_2,
        'tan(60)': math.sqrt(3),
      }, _degrees);
    });

    test('is exact at multiples of π in radians', () {
      expect(number('sin(π)'), 0);
      expect(number('cos(π/2)'), 0);
      expect(number('tan(π)'), 0);
      expect(number('sin(1e-20)'), 1e-20);
    });

    test('tan is undefined at its poles', () {
      expect(error('tan(90)', _degrees).type, ErrorType.domainError);
      expect(error('tan(-90)', _degrees).type, ErrorType.domainError);
      expect(error('tan(π/2)').type, ErrorType.domainError);
    });

    test('inverse functions', () {
      expectNumbers({
        'asin(1)': 90,
        'acos(0)': 90,
        'atan(1)': 45,
        'asin(-0.5)': -30,
      }, _degrees);
      expectNumbers({'acos(-1)': math.pi});
      expectErrors({
        'asin(1.1)': ErrorType.domainError,
        'acos(-2)': ErrorType.domainError,
      });
    });

    test('polar and rectangular conversion', () {
      expect(
        eval('Pol(1,1)', _degrees).toDisplayString(),
        'r: 1.41421356237, θ: 45',
      );
      expect(eval('Rec(2,90)', _degrees).toDisplayString(), 'x: 0, y: 2');
    });

    test('non-numeric arguments are rejected, not read as 0', () {
      for (final f in ['sin', 'cos', 'tan', 'sinh', 'asinh', 'asin', 'ln']) {
        expect(error('$f([1,2])').type, ErrorType.typeMismatch, reason: f);
      }
    });
  });

  group('hyperbolic, exponential and logarithmic functions', () {
    test('values', () {
      expectNumbers({
        'sinh(1)': 1.1752011936438014,
        'cosh(1)': 1.5430806348152437,
        'tanh(1)': 0.7615941559557649,
        'asinh(1)': 0.881373587019543,
        'acosh(2)': 1.3169578969248166,
        'atanh(0.5)': 0.5493061443340549,
        'exp(1)': math.e,
        'ln(e)': 1,
        'log(1000)': 3,
        'log(0.001)': -3,
        'log2(8)': 3,
        'logb(3,81)': 4,
        'sqrt(2)': math.sqrt2,
        'cbrt(-27)': -3,
      });
      expect(number('log(1000)'), 3);
    });

    test('extreme arguments', () {
      expect(number('tanh(1000)'), 1);
      expect(number('tanh(-1000)'), -1);
      expect(number('sinh(1e-10)'), closeTo(1e-10, 1e-24));
      expectNumbers({
        'asinh(-1e10)': -23.718998110500402,
        'asinh(1e200)': 461.2101657793691,
        'acosh(1e200)': 461.2101657793691,
        'sinh(asinh(-5))': -5,
      });
      expect(number('cosh(709)'), greaterThan(1e307));
      expect(number('sinh(-709)'), lessThan(-1e307));
    });

    test('domains', () {
      expectErrors({
        'ln(0)': ErrorType.domainError,
        'log(-1)': ErrorType.domainError,
        'log2(0)': ErrorType.domainError,
        'logb(1,5)': ErrorType.domainError,
        'logb(2,-5)': ErrorType.domainError,
        'acosh(0.5)': ErrorType.domainError,
        'atanh(1)': ErrorType.domainError,
      });
      expect(shown('sqrt(-9)'), '3i');
    });
  });

  group('rounding, counting and random functions', () {
    test('values', () {
      expectNumbers({
        'floor(-2.5)': -3,
        'ceil(-2.5)': -2,
        'round(2.5)': 3,
        'trunc(-2.7)': -2,
        'frac(2.75)': 0.75,
        'sign(-4)': -1,
        'min(2,3)': 2,
        'max(2,3)': 3,
        'abs(-3)': 3,
        'nCr(5,2)': 10,
        'nCr(5,0)': 1,
        'nCr(2,5)': 0,
        'nCr(1000,3)': 166167000,
        'nCr(1000,997)': 166167000,
        'nPr(5,2)': 20,
        'nPr(2,5)': 0,
      });
      expectErrors({
        'nCr(-1,2)': ErrorType.domainError,
        'nCr(5,1.5)': ErrorType.typeMismatch,
        'nCr(1000000,500000)': ErrorType.overflow,
        'nPr(1000,900)': ErrorType.overflow,
      });
    });

    test('random numbers stay in range', () {
      for (var i = 0; i < 200; i++) {
        expect(number('ran()'), allOf(greaterThanOrEqualTo(0), lessThan(1)));
        expect(number('ranint(1,6)'), isIn([1, 2, 3, 4, 5, 6]));
      }
      expect(number('ranint(4,4)'), 4);
      expectErrors({
        'ranint(6,1)': ErrorType.domainError,
        'ranint(-9e15,9e15)': ErrorType.domainError,
      });
    });
  });

  group('matrices', () {
    test('arithmetic', () {
      expect(shown('[1,2;3,4]+[[1,1],[1,1]]'), '[2, 3]\n[4, 5]');
      expect(shown('[1,2;3,4]-[1,2;3,4]'), '[0, 0]\n[0, 0]');
      expect(shown('[1,2;3,4]*[5,6;7,8]'), '[19, 22]\n[43, 50]');
      expect(shown('2[1,2;3,4]'), '[2, 4]\n[6, 8]');
      expect(shown('[1,2;3,4]*2'), '[2, 4]\n[6, 8]');
      expect(shown('-[1,2;3,4]'), '[-1, -2]\n[-3, -4]');
      expect(shown('[2,4;6,8]/2'), '[1, 2]\n[3, 4]');
      expect(shown('[1,1;1,0]^10'), '[89, 55]\n[55, 34]');
      expect(shown('[1,2;3,4]^0'), '[1, 0]\n[0, 1]');
      expect(shown('[0,1;1,0]^-1'), '[0, 1]\n[1, 0]');
      expect(shown('[1,2;3,4]*[1,1]'), '(3, 7)');
    });

    test('functions', () {
      expectNumbers({
        'det([[5]])': 5,
        'det([1,2;3,4])': -2,
        'det([0,1;1,0])': -1,
        'det([1,2,3;4,5,6;7,8,9])': 0,
        'det([0.5,1;1,4])': 1,
        'trace([1,2;3,4])': 5,
        'rank([1,2;2,4])': 1,
        'rank([1,2,3;4,5,6;7,8,9])': 2,
        'rank([0,0;0,0])': 0,
        'rank([0.1,0.2;0.3,0.6])': 1,
      });
      expect(shown('inv([0,1;1,0])'), '[0, 1]\n[1, 0]');
      expect(shown('inv([1,2;3,4])'), '[-2, 1]\n[1.5, -0.5]');
      expect(shown('inv([[1e-12]])'), '[1000000000000]');
      expect(shown('transpose([1,2,3;4,5,6])'), '[1, 4]\n[2, 5]\n[3, 6]');
    });

    test('eigenvalues, including complex and repeated ones', () {
      expect(shown('eigenvalues([2,0;0,3])'), '[3, 2]');
      expect(shown('eigenvalues([0,1;1,0])'), '[1, -1]');
      expect(shown('eigenvalues([0,-1;1,0])'), '[i, -i]');
      expect(shown('eigenvalues([2,1;0,2])'), '[2, 2]');
      expect(shown('eigenvalues([1,2,3;4,5,6;7,8,10])'), contains('16.707'));
    });

    test('errors', () {
      expectErrors({
        'inv([1,2;2,4])': ErrorType.domainError,
        '[1,2;2,4]^-1': ErrorType.domainError,
        '[1,2;3,4]^0.5': ErrorType.domainError,
        'inv([1,2,3;4,5,6])': ErrorType.dimensionMismatch,
        '[1,2,3;4,5,6]^2': ErrorType.dimensionMismatch,
        'det(5)': ErrorType.typeMismatch,
        '[1,2;3]': ErrorType.dimensionMismatch,
        '[[],[]]': ErrorType.dimensionMismatch,
        '[1,i;2,3]': ErrorType.typeMismatch,
        '[1,2;3,4]+[1,2,3;4,5,6]': ErrorType.dimensionMismatch,
        '[1,2;3,4]*[1,2,3;4,5,6;7,8,9]': ErrorType.dimensionMismatch,
        '[1,2;3,4]*[1,2,3]': ErrorType.dimensionMismatch,
      });
    });
  });

  group('vectors', () {
    test('arithmetic and functions', () {
      expect(shown('[1,2]+[3,4]'), '(4, 6)');
      expect(shown('[1,2]-[3,4]'), '(-2, -2)');
      expect(shown('3[1,2]'), '(3, 6)');
      expect(shown('[2,4]/2'), '(1, 2)');
      expect(shown('-[1,2]'), '(-1, -2)');
      expect(shown('cross([1,0,0],[0,1,0])'), '(0, 0, 1)');
      expect(shown('unit([3,4])'), '(0.6, 0.8)');
      expectNumbers({
        'dot([1,2,3],[4,5,6])': 32,
        'norm([3,4])': 5,
        'norm([0,0])': 0,
        'norm([1e200,1e200])': math.sqrt2 * 1e200,
      });
      expectNumbers({
        'angle([1,0],[0,1])': 90,
        'angle([1,1],[1,1])': 0,
        'angle([1,2],[-1,-2])': 180,
      }, _degrees);
    });

    test('errors', () {
      expectErrors({
        '[1,2]+[1,2,3]': ErrorType.dimensionMismatch,
        'dot([1],[1,2])': ErrorType.dimensionMismatch,
        'cross([1,2],[3,4])': ErrorType.dimensionMismatch,
        'unit([0,0])': ErrorType.domainError,
        'angle([0,0],[1,0])': ErrorType.domainError,
        'norm(5)': ErrorType.typeMismatch,
      });
    });
  });

  group('number theory', () {
    test('values', () {
      expectNumbers({
        'modinv(3,11)': 4,
        'modinv(-3,11)': 7,
        'modinv(5,1)': 0,
        'modpow(5,117,19)': 1,
        'modpow(3,-1,11)': 4,
        'modpow(2,10,1)': 0,
        'moddiv(4,3,11)': 5,
        'gcd(84,30)': 6,
        'gcd(-84,30)': 6,
        'gcd(0,0)': 0,
        'lcm(21,6)': 42,
        'lcm(-4,6)': 12,
        'lcm(0,5)': 0,
        'phi(1)': 1,
        'phi(9)': 6,
        'phi(97)': 96,
      });
    });

    test('large operands do not overflow', () {
      // Fermat: a^(p-1) = 1 mod p, with a prime p near 2^53.
      expect(
        number('modpow(1234567890123,9007199254740880,9007199254740881)'),
        1,
      );
      expect(number('modinv(2,9007199254740881)'), 4503599627370441);
      expect(number('lcm(4000000007,4000000009)'), closeTo(1.6e19, 1e17));
    });

    test('extgcd satisfies the Bézout identity', () {
      for (final (a, b) in [(240, 46), (-240, 46), (0, 5), (7, 0), (-3, -9)]) {
        final list = eval('extgcd($a,$b)') as ListValue;
        final [g, x, y] = [
          for (final v in list.values) (v as NumberValue).value,
        ];
        expect(a * x + b * y, g, reason: '$a, $b');
        expect(g, a.gcd(b));
      }
    });

    test('modular matrix inverse', () {
      expect(shown('modmatinv([1,2;3,5],26)'), '[21, 2]\n[3, 25]');
      expect(shown('modmatinv([[3]],7)'), '[5]');
      expectErrors({
        'modmatinv([2,4;6,8],26)': ErrorType.domainError,
        'modmatinv([1,2;3,4.5],26)': ErrorType.typeMismatch,
        'modmatinv([1,2,3;4,5,6],26)': ErrorType.dimensionMismatch,
      });
    });

    test('errors', () {
      expectErrors({
        'modinv(2,4)': ErrorType.domainError,
        'modinv(2,0)': ErrorType.domainError,
        'modpow(2,-1,4)': ErrorType.domainError,
        'moddiv(1,2,4)': ErrorType.domainError,
        'phi(0)': ErrorType.domainError,
        'gcd(1.5,2)': ErrorType.typeMismatch,
        'gcd(1e17,2)': ErrorType.domainError,
      });
    });
  });

  group('geometry', () {
    test('values', () {
      expectNumbers({
        'circle_area(2)': 4 * math.pi,
        'circumference(2)': 4 * math.pi,
        'triangle_area(3,4,5)': 6,
        'triangle_area(1,2,3)': 0,
        'rect_area(2,3)': 6,
        'sphere_volume(3)': 36 * math.pi,
        'cylinder_volume(2,3)': 12 * math.pi,
        'distance2d(0,0,3,4)': 5,
        'distance3d(0,0,0,2,3,6)': 7,
        'slope(0,0,2,1)': 0.5,
        'slope(0,0,1e-13,1e-13)': 1,
      });
    });

    test('errors', () {
      expectErrors({
        'triangle_area(1,2,5)': ErrorType.domainError,
        'circle_area(-1)': ErrorType.domainError,
        'slope(1,0,1,5)': ErrorType.domainError,
        'circle_area([1])': ErrorType.typeMismatch,
      });
    });
  });

  group('finance', () {
    test('values', () {
      expectNumbers({
        'pct_of(15,80)': 12,
        'pct_change(50,75)': 50,
        'tax_add(100,8)': 108,
        'discount(100,20)': 80,
        'tip(50,20)': 10,
        'pmt(1200,0,12)': 100,
        'fv(100,10,2)': 121,
        'compound(1000,12,1,12)': 1126.8250301319698,
        'roi(1200,1000)': 20,
        'margin(200,140)': 30,
      });
      expect(number('pmt(200000,6,360)'), closeTo(1199.10, 0.005));
      // Nearly zero interest must approach the interest-free payment.
      expect(number('pmt(1200,1e-9,12)'), closeTo(100, 1e-6));
    });

    test('errors', () {
      expectErrors({
        'pct_change(0,5)': ErrorType.divisionByZero,
        'roi(5,0)': ErrorType.divisionByZero,
        'margin(0,5)': ErrorType.divisionByZero,
        'pmt(1000,5,0)': ErrorType.domainError,
        'pmt(1000,5,1.5)': ErrorType.domainError,
        'compound(1000,5,1,0)': ErrorType.domainError,
        'fv(100,-150,2)': ErrorType.domainError,
      });
    });
  });

  test('every built-in rejects a wrong number of arguments', () {
    StandardLibrary.allFunctions.forEach((name, function) {
      final args = List.filled(function.arity + 1, '1').join(',');
      expect(
        error('$name($args)').type,
        ErrorType.wrongArgumentCount,
        reason: name,
      );
    });
  });

  group('variables', () {
    test('assignment forms and Ans', () {
      expect(number('5→A'), 5);
      expect(number('let B = A+1'), 6);
      expect(number('Ans*2'), 12);
      expect(number('Ans'), 12);
      expect(number('let total = 3'), 3);
      expect(number('total+1'), 4);
    });

    test('a failed evaluation keeps Ans', () {
      number('7');
      error('1/0');
      expect(number('Ans'), 7);
    });

    test('updateAns: false leaves Ans alone', () {
      number('7');
      engine.evaluate('100', const EvalContext(), updateAns: false);
      expect(number('Ans'), 7);
    });

    test('constants and functions cannot be replaced', () {
      expectErrors({
        '5→π': ErrorType.invalidSyntax,
        'let e = 3': ErrorType.invalidSyntax,
        'let sin = 3': ErrorType.invalidSyntax,
      });
      engine.setVariable('π', const NumberValue(3));
      expect(number('π'), math.pi);
    });

    test('clearing removes variables but not constants', () {
      number('5→A');
      engine.clearVariables();
      expect(error('A').type, ErrorType.undefinedVariable);
      expect(number('Ans'), 0);
      expect(number('π'), math.pi);
      expect(engine.getVariable('A'), isNull);
    });

    test('context variables hide engine variables', () {
      number('5→X');
      const context = EvalContext(
        variables: {'x': NumberValue(3), 'X': NumberValue(4)},
      );
      expect(number('x^2', context), 9);
      expect(number('X', context), 4);
      expect(number('X'), 5);
      expect(error('x').type, ErrorType.undefinedVariable);
    });
  });

  group('user functions', () {
    setUp(() {
      engine.setUserFunctions(const {
        'f': UserFunction(['x'], 'x^2+1'),
        'g': UserFunction(['x', 'y'], 'f(x)+y'),
        'loop': UserFunction(['x'], 'loop(x)'),
        's': UserFunction(['x'], 'sin(x)'),
        'sin': UserFunction(['x'], '0'),
      });
    });

    test('can be called and composed', () {
      expectNumbers({'f(3)': 10, 'g(2,3)': 8, '2f(1)': 4, 'f(f(1))': 5});
      expect(number('s(90)', _degrees), 1);
    });

    test('cannot replace built-ins', () {
      expect(engine.isReservedName('sin'), isTrue);
      expect(engine.isReservedName('f'), isFalse);
      expect(number('sin(90)', _degrees), 1);
    });

    test('errors', () {
      expectErrors({
        'f(1,2)': ErrorType.wrongArgumentCount,
        'loop(1)': ErrorType.recursionLimit,
        'h(1)': ErrorType.undefinedFunction,
        'f(1/0)': ErrorType.divisionByZero,
      });
      expect(number('f(3)'), 10, reason: 'usable again after an error');
    });
  });
}
