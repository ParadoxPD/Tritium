import 'dart:math' as math;

import 'package:app/core/engine/evaluator/evaluator.dart';
import 'package:app/core/engine/evaluator/runtime_errors.dart';
import 'package:app/core/engine/library/library_module.dart';
import 'package:app/core/eval_types.dart';

class GeometryModule extends LibraryModule {
  @override
  Map<String, Value> get constants => {};

  @override
  Map<String, NativeFunction> get functions => {
    'circle_area': NativeFunction(1, (args, context) {
      final r = _asNumber(args[0], 'radius', 'circle_area');
      return NumberValue(math.pi * r * r);
    }),
    'circumference': NativeFunction(1, (args, context) {
      final r = _asNumber(args[0], 'radius', 'circumference');
      return NumberValue(2 * math.pi * r);
    }),
    'triangle_area': NativeFunction(3, (args, context) {
      final a = _asNumber(args[0], 'a', 'triangle_area');
      final b = _asNumber(args[1], 'b', 'triangle_area');
      final c = _asNumber(args[2], 'c', 'triangle_area');
      final s = (a + b + c) / 2;
      final term = s * (s - a) * (s - b) * (s - c);
      if (term < 0) {
        throw RuntimeError(
          message: 'Invalid triangle sides',
          operation: 'triangle_area',
        );
      }
      return NumberValue(math.sqrt(term));
    }),
    'rect_area': NativeFunction(2, (args, context) {
      final l = _asNumber(args[0], 'length', 'rect_area');
      final w = _asNumber(args[1], 'width', 'rect_area');
      return NumberValue(l * w);
    }),
    'sphere_volume': NativeFunction(1, (args, context) {
      final r = _asNumber(args[0], 'radius', 'sphere_volume');
      return NumberValue((4 / 3) * math.pi * math.pow(r, 3));
    }),
    'cylinder_volume': NativeFunction(2, (args, context) {
      final r = _asNumber(args[0], 'radius', 'cylinder_volume');
      final h = _asNumber(args[1], 'height', 'cylinder_volume');
      return NumberValue(math.pi * r * r * h);
    }),
    'distance2d': NativeFunction(4, (args, context) {
      final x1 = _asNumber(args[0], 'x1', 'distance2d');
      final y1 = _asNumber(args[1], 'y1', 'distance2d');
      final x2 = _asNumber(args[2], 'x2', 'distance2d');
      final y2 = _asNumber(args[3], 'y2', 'distance2d');
      final dx = x2 - x1;
      final dy = y2 - y1;
      return NumberValue(math.sqrt(dx * dx + dy * dy));
    }),
    'distance3d': NativeFunction(6, (args, context) {
      final x1 = _asNumber(args[0], 'x1', 'distance3d');
      final y1 = _asNumber(args[1], 'y1', 'distance3d');
      final z1 = _asNumber(args[2], 'z1', 'distance3d');
      final x2 = _asNumber(args[3], 'x2', 'distance3d');
      final y2 = _asNumber(args[4], 'y2', 'distance3d');
      final z2 = _asNumber(args[5], 'z2', 'distance3d');
      final dx = x2 - x1;
      final dy = y2 - y1;
      final dz = z2 - z1;
      return NumberValue(math.sqrt(dx * dx + dy * dy + dz * dz));
    }),
    'slope': NativeFunction(4, (args, context) {
      final x1 = _asNumber(args[0], 'x1', 'slope');
      final y1 = _asNumber(args[1], 'y1', 'slope');
      final x2 = _asNumber(args[2], 'x2', 'slope');
      final y2 = _asNumber(args[3], 'y2', 'slope');
      final dx = x2 - x1;
      if (dx.abs() < 1e-12) {
        throw RuntimeError(
          message: 'Slope undefined for vertical line',
          operation: 'slope',
        );
      }
      return NumberValue((y2 - y1) / dx);
    }),
  };

  double _asNumber(Value value, String argName, String operation) {
    if (value is! NumberValue) {
      throw RuntimeError(
        message: '$argName must be numeric',
        operation: operation,
      );
    }
    return value.value;
  }
}
