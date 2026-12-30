import 'dart:math' as math;

import 'package:app/core/engine/library/library_module.dart';
import 'package:app/core/eval_types.dart';
import 'package:app/core/math/real_math.dart';

/// Area, volume and distance formulas.
class GeometryModule extends LibraryModule {
  @override
  Map<String, NativeFunction> get functions => {
    'circle_area': _measure(['Radius'], (v) => math.pi * v[0] * v[0]),
    'circumference': _measure(['Radius'], (v) => 2 * math.pi * v[0]),
    'triangle_area': _measure(['a', 'b', 'c'], (v) {
      final area = heronArea(v[0], v[1], v[2]);
      if (area.isNaN) {
        domainError(
          'These sides cannot form a triangle',
          hint: 'No side may exceed the sum of the other two.',
        );
      }
      return area;
    }),
    'rect_area': _measure(['Length', 'Width'], (v) => v[0] * v[1]),
    'sphere_volume': _measure([
      'Radius',
    ], (v) => 4 / 3 * math.pi * v[0] * v[0] * v[0]),
    'cylinder_volume': _measure([
      'Radius',
      'Height',
    ], (v) => math.pi * v[0] * v[0] * v[1]),
    // Arguments are x1, y1, x2, y2.
    'distance2d': _onNumbers(4, (v) => hypot([v[2] - v[0], v[3] - v[1]])),
    // Arguments are x1, y1, z1, x2, y2, z2.
    'distance3d': _onNumbers(
      6,
      (v) => hypot([v[3] - v[0], v[4] - v[1], v[5] - v[2]]),
    ),
    // Arguments are x1, y1, x2, y2.
    'slope': _onNumbers(4, (v) {
      if (v[2] == v[0]) domainError('Slope is undefined for a vertical line');
      return (v[3] - v[1]) / (v[2] - v[0]);
    }),
  };

  static NativeFunction _onNumbers(
    int arity,
    double Function(List<double>) formula,
  ) => NativeFunction(
    arity,
    (args, _) => NumberValue(formula([for (final a in args) numberArg(a)])),
  );

  /// A formula whose arguments, named by [names], are non-negative lengths.
  static NativeFunction _measure(
    List<String> names,
    double Function(List<double>) formula,
  ) => _onNumbers(names.length, (values) {
    for (var i = 0; i < names.length; i++) {
      if (values[i] < 0) domainError('${names[i]} must not be negative');
    }
    return formula(values);
  });
}

/// Triangle area from its sides, or NaN when they cannot form a triangle.
///
/// Kahan's arrangement of Heron's formula, accurate for needle-like triangles.
double heronArea(double a, double b, double c) {
  final [z, y, x] = [a, b, c]..sort(); // Now x >= y >= z.
  if (z < 0 || z - (x - y) < 0) return double.nan;
  return math.sqrt(
        (x + (y + z)) * (z - (x - y)) * (z + (x - y)) * (x + (y - z)),
      ) /
      4;
}
