import 'dart:math' as math;

import 'package:app/core/engine/evaluator/runtime_errors.dart';
import 'package:app/core/engine/library/library_module.dart';
import 'package:app/core/engine_result.dart';
import 'package:app/core/eval_context.dart';
import 'package:app/core/eval_types.dart';
import 'package:app/core/math/complex_math.dart';
import 'package:app/core/math/number_theory.dart' as nt;
import 'package:app/core/math/real_math.dart' as rm;

/// Trigonometry, logarithms, rounding, combinatorics and complex helpers.
class CoreMathModule extends LibraryModule {
  final math.Random _random = math.Random();

  @override
  Map<String, Value> get constants => const {
    'π': NumberValue(math.pi),
    'e': NumberValue(math.e),
    'i': ComplexValue(0, 1),
  };

  @override
  Map<String, NativeFunction> get functions => {
    ..._trigonometry,
    ..._hyperbolic,
    ..._exponential,
    ..._rounding,
    ..._complex,
    'nCr': _counting(nt.combinations),
    'nPr': _counting(nt.permutations),
    'ran': NativeFunction(0, (_, _) => NumberValue(_random.nextDouble())),
    'ranint': NativeFunction(2, (args, _) {
      final low = integerArg(args[0], 'Lower bound');
      final high = integerArg(args[1], 'Upper bound');
      if (low > high) domainError('Lower bound must not exceed upper bound');
      final span = high - low + 1;
      if (span > rm.maxSafeInteger) domainError('Range is too large');
      final offset = (_random.nextDouble() * span).floor();
      return NumberValue((low + offset).toDouble());
    }),
  };

  Map<String, NativeFunction> get _trigonometry => {
    'sin': _angleIn(rm.sine),
    'cos': _angleIn(rm.cosine),
    'tan': _angleIn(rm.tangent),
    'asin': _angleOut(math.asin),
    'acos': _angleOut(math.acos),
    'atan': _angleOut(math.atan),
    // Cartesian to polar: Pol(x, y).
    'Pol': NativeFunction(2, (args, context) {
      final x = numberArg(args[0], 'x');
      final y = numberArg(args[1], 'y');
      return RecordValue({
        'r': NumberValue(rm.hypot([x, y])),
        'θ': NumberValue(_fromRadians(math.atan2(y, x), context)),
      });
    }),
    // Polar to Cartesian: Rec(r, θ).
    'Rec': NativeFunction(2, (args, context) {
      final r = numberArg(args[0], 'r');
      final angle = numberArg(args[1], 'θ');
      final degrees = _isDegrees(context);
      return RecordValue({
        'x': NumberValue(r * rm.cosine(angle, degrees: degrees)),
        'y': NumberValue(r * rm.sine(angle, degrees: degrees)),
      });
    }),
  };

  Map<String, NativeFunction> get _hyperbolic => {
    'sinh': _real(rm.sinh),
    'cosh': _real(rm.cosh),
    'tanh': _real(rm.tanh),
    'asinh': _real(rm.asinh),
    'acosh': _real(rm.acosh, domain: 'x ≥ 1'),
    'atanh': _real(rm.atanh, domain: '-1 < x < 1'),
  };

  Map<String, NativeFunction> get _exponential => {
    'exp': NativeFunction(1, (args, _) {
      final z = args[0];
      if (z is ComplexValue) return _fromPair(complexExp(_toPair(z)));
      return NumberValue(math.exp(numberArg(z)));
    }),
    'ln': _logarithm(math.log),
    'log': _logarithm(rm.log10),
    'log2': _logarithm((x) => rm.logBase(x, 2)),
    // Logarithm in any base: logb(base, x).
    'logb': NativeFunction(2, (args, _) {
      final base = numberArg(args[0], 'Base');
      final x = numberArg(args[1], 'x');
      if (base <= 0 || base == 1) {
        domainError('Base must be positive and not 1');
      }
      if (x <= 0) domainError('Only defined for positive values');
      return NumberValue(rm.logBase(x, base));
    }),
    'sqrt': NativeFunction(1, (args, _) {
      final z = args[0];
      if (z is ComplexValue) return _fromPair(complexSqrt(_toPair(z)));
      final x = numberArg(z);
      return x < 0 ? ComplexValue(0, math.sqrt(-x)) : NumberValue(math.sqrt(x));
    }),
    'cbrt': _real((x) => rm.nthRoot(x, 3)),
  };

  Map<String, NativeFunction> get _rounding => {
    'floor': _real((x) => x.floorToDouble()),
    'ceil': _real((x) => x.ceilToDouble()),
    'round': _real((x) => x.roundToDouble()),
    'trunc': _real((x) => x.truncateToDouble()),
    'frac': _real((x) => x - x.truncateToDouble()),
    'sign': _real((x) => x.sign),
    'min': _realPair(math.min),
    'max': _realPair(math.max),
  };

  Map<String, NativeFunction> get _complex => {
    'abs': NativeFunction(1, (args, _) {
      final z = args[0];
      if (z is ComplexValue) return NumberValue(complexAbs(_toPair(z)));
      return NumberValue(numberArg(z).abs());
    }),
    'arg': NativeFunction(1, (args, context) {
      final z = _toPair(args[0]);
      if (z == (0.0, 0.0)) domainError('The argument of 0 is undefined');
      return NumberValue(_fromRadians(complexArg(z), context));
    }),
    'conj': NativeFunction(1, (args, _) {
      final (re, im) = _toPair(args[0]);
      return im == 0 ? NumberValue(re) : ComplexValue(re, -im);
    }),
    're': NativeFunction(1, (args, _) => NumberValue(_toPair(args[0]).$1)),
    'im': NativeFunction(1, (args, _) => NumberValue(_toPair(args[0]).$2)),
  };

  // --- Function builders ----------------------------------------------------

  /// A real function that signals invalid input by returning NaN.
  static NativeFunction _real(double Function(double) f, {String? domain}) =>
      NativeFunction(1, (args, _) {
        final result = f(numberArg(args[0]));
        if (result.isNaN) {
          domainError(
            'Input is outside the domain',
            hint: domain == null ? null : 'Use $domain.',
          );
        }
        return NumberValue(result);
      });

  static NativeFunction _realPair(double Function(double, double) f) =>
      NativeFunction(
        2,
        (args, _) => NumberValue(f(numberArg(args[0]), numberArg(args[1]))),
      );

  static NativeFunction _angleIn(double Function(double, {bool degrees}) f) =>
      NativeFunction(1, (args, context) {
        final result = f(numberArg(args[0]), degrees: _isDegrees(context));
        if (result.isNaN) domainError('Undefined at this angle');
        return NumberValue(result);
      });

  static NativeFunction _angleOut(double Function(double) f) =>
      NativeFunction(1, (args, context) {
        final radians = f(numberArg(args[0]));
        if (radians.isNaN) {
          domainError(
            'Input must be between -1 and 1',
            hint: 'Use a value in the range [-1, 1].',
          );
        }
        return NumberValue(_fromRadians(radians, context));
      });

  static NativeFunction _logarithm(double Function(double) f) =>
      NativeFunction(1, (args, _) {
        final x = numberArg(args[0]);
        if (x <= 0) {
          domainError('Only defined for positive values', hint: 'Use x > 0.');
        }
        return NumberValue(f(x));
      });

  static NativeFunction _counting(BigInt? Function(int n, int r) f) =>
      NativeFunction(2, (args, _) {
        final n = integerArg(args[0], 'n');
        final r = integerArg(args[1], 'r');
        if (n < 0 || r < 0) domainError('n and r must not be negative');
        final result = f(n, r);
        if (result == null) {
          throw RuntimeError(
            message: 'Result is too large',
            type: ErrorType.overflow,
          );
        }
        return NumberValue(result.toDouble());
      });

  // --- Conversions ----------------------------------------------------------

  static bool _isDegrees(EvalContext context) =>
      context.angleMode == AngleMode.degrees;

  static double _fromRadians(double radians, EvalContext context) =>
      _isDegrees(context) ? radians * 180 / math.pi : radians;

  static (double, double) _toPair(Value value) => value is ComplexValue
      ? (value.real, value.imaginary)
      : (numberArg(value), 0);

  static ComplexValue _fromPair((double, double) z) => ComplexValue(z.$1, z.$2);
}
