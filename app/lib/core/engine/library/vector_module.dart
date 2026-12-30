import 'dart:math' as math;

import 'package:app/core/engine/evaluator/runtime_errors.dart';
import 'package:app/core/engine/library/library_module.dart';
import 'package:app/core/engine_result.dart';
import 'package:app/core/eval_context.dart';
import 'package:app/core/eval_types.dart';
import 'package:app/core/math/linear_algebra.dart' as la;
import 'package:app/core/math/real_math.dart';

/// Dot and cross products, length, direction and angle of vectors.
class VectorModule extends LibraryModule {
  @override
  Map<String, NativeFunction> get functions => {
    'dot': NativeFunction(2, (args, _) {
      final (a, b) = _pair(args);
      return NumberValue(la.dot(a, b));
    }),
    'cross': NativeFunction(2, (args, _) {
      final (a, b) = _pair(args);
      if (a.length != 3) {
        throw RuntimeError(
          message: 'Cross product needs 3D vectors',
          type: ErrorType.dimensionMismatch,
        );
      }
      return VectorValue([
        addSnapped(a[1] * b[2], -a[2] * b[1]),
        addSnapped(a[2] * b[0], -a[0] * b[2]),
        addSnapped(a[0] * b[1], -a[1] * b[0]),
      ]);
    }),
    'norm': NativeFunction(
      1,
      (args, _) => NumberValue(hypot(vectorArg(args[0]).components)),
    ),
    'unit': NativeFunction(
      1,
      (args, _) => VectorValue(_unit(vectorArg(args[0]).components)),
    ),
    'angle': NativeFunction(2, (args, context) {
      final (a, b) = _pair(args);
      final (u, v) = (_unit(a), _unit(b));
      // Kahan's formula: acos(u·v) loses half its digits for nearly parallel
      // vectors, and rounding can push u·v past 1.
      final radians =
          2 *
          math.atan2(
            hypot([for (var i = 0; i < u.length; i++) addSnapped(u[i], -v[i])]),
            hypot([for (var i = 0; i < u.length; i++) addSnapped(u[i], v[i])]),
          );
      return NumberValue(
        context.angleMode == AngleMode.degrees
            ? radians * 180 / math.pi
            : radians,
      );
    }),
  };

  static List<double> _unit(List<double> v) {
    final length = hypot(v);
    if (length == 0) domainError('A zero vector has no direction');
    return [for (final x in v) x / length];
  }

  static (List<double>, List<double>) _pair(List<Value> args) {
    final a = vectorArg(args[0]).components;
    final b = vectorArg(args[1]).components;
    if (a.length != b.length) {
      throw RuntimeError(
        message: 'Vector dimensions must match',
        type: ErrorType.dimensionMismatch,
      );
    }
    return (a, b);
  }
}
