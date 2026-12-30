/// The arithmetic behind `+ - * / ^ % ! √` for every kind of [Value].
library;

import 'package:app/core/engine/binder/bound_ast.dart';
import 'package:app/core/engine/evaluator/runtime_errors.dart';
import 'package:app/core/engine_result.dart';
import 'package:app/core/eval_types.dart';
import 'package:app/core/math/complex_math.dart';
import 'package:app/core/math/linear_algebra.dart' as la;
import 'package:app/core/math/number_theory.dart' as nt;
import 'package:app/core/math/real_math.dart';

/// Largest factorial that fits in a double.
const _maxDoubleFactorial = 170;

/// Above this, the mantissa of a factorial is no longer accurate.
const _maxFactorial = 1000000;

Value binary(BoundBinaryOperator op, Value a, Value b) => switch (op) {
  BoundBinaryOperator.add => _add(a, b, 'add'),
  BoundBinaryOperator.subtract => _add(a, _negate(b), 'subtract'),
  BoundBinaryOperator.multiply => _multiply(a, b),
  BoundBinaryOperator.divide => _divide(a, b),
  BoundBinaryOperator.power => _power(a, b),
  BoundBinaryOperator.modulo => _modulo(a, b),
  BoundBinaryOperator.equals => BooleanValue(_equals(a, b)),
  BoundBinaryOperator.notEquals => BooleanValue(!_equals(a, b)),
  BoundBinaryOperator.lessThan => BooleanValue(_compare(a, b) < 0),
  BoundBinaryOperator.greaterThan => BooleanValue(_compare(a, b) > 0),
  BoundBinaryOperator.lessOrEqual => BooleanValue(_compare(a, b) <= 0),
  BoundBinaryOperator.greaterOrEqual => BooleanValue(_compare(a, b) >= 0),
};

Value unary(BoundUnaryOperator op, Value v) => switch (op) {
  BoundUnaryOperator.identity => v,
  BoundUnaryOperator.negate => _negate(v),
  BoundUnaryOperator.factorial => _factorial(v),
  BoundUnaryOperator.percent => _divide(v, const NumberValue(100)),
};

/// The [index]th root of [radicand].
///
/// Odd roots of negative numbers are real, `3√-8 = -2`; even ones are the
/// principal complex root.
Value root(Value radicand, Value index) {
  final n = index.toDouble();
  final z = _complex(radicand);
  if (n == null || z == null) throw _mismatch('take a root of', radicand);
  if (n == 0) {
    throw RuntimeError(
      message: '0th root is undefined',
      type: ErrorType.domainError,
    );
  }
  if (radicand is NumberValue) {
    if (radicand.value == 0 && n < 0) throw _divisionByZero();
    final real = nthRoot(radicand.value, n);
    if (!real.isNaN) return NumberValue(real);
  }
  return _fromPair(n == 2 ? complexSqrt(z) : complexPow(z, (1 / n, 0)));
}

Value _add(Value a, Value b, String verb) {
  if (a is NumberValue && b is NumberValue) {
    return NumberValue(addSnapped(a.value, b.value));
  }
  if (a is MatrixValue && b is MatrixValue) {
    if (a.rows != b.rows || a.cols != b.cols) {
      throw _dimensions('Matrices must have the same size');
    }
    return MatrixValue([
      for (var i = 0; i < a.rows; i++) _addLists(a.data[i], b.data[i]),
    ]);
  }
  if (a is VectorValue && b is VectorValue) {
    if (a.dimension != b.dimension) {
      throw _dimensions('Vector dimensions must match');
    }
    return VectorValue(_addLists(a.components, b.components));
  }
  final (x, y) = (_complex(a), _complex(b));
  if (x == null || y == null) throw _mismatch(verb, a, b);
  return ComplexValue(addSnapped(x.$1, y.$1), addSnapped(x.$2, y.$2));
}

List<double> _addLists(List<double> a, List<double> b) => [
  for (var i = 0; i < a.length; i++) addSnapped(a[i], b[i]),
];

Value _multiply(Value a, Value b) {
  if (a is NumberValue && b is NumberValue) {
    return NumberValue(a.value * b.value);
  }
  if (a is NumberValue && (b is MatrixValue || b is VectorValue)) {
    return _scale(b, a.value);
  }
  if (b is NumberValue && (a is MatrixValue || a is VectorValue)) {
    return _scale(a, b.value);
  }
  if (a is MatrixValue && b is MatrixValue) {
    if (a.cols != b.rows) {
      throw _dimensions(
        'Cannot multiply ${a.rows}×${a.cols} by ${b.rows}×${b.cols}',
      );
    }
    return MatrixValue(la.multiply(a.data, b.data));
  }
  if (a is MatrixValue && b is VectorValue) {
    if (a.cols != b.dimension) {
      throw _dimensions('Vector length must equal the number of columns');
    }
    return VectorValue([for (final row in a.data) la.dot(row, b.components)]);
  }
  if (a is VectorValue && b is VectorValue) {
    throw RuntimeError(
      message: 'The product of two vectors is ambiguous',
      type: ErrorType.typeMismatch,
      hint: 'Use dot(a, b) or cross(a, b).',
    );
  }
  final (x, y) = (_complex(a), _complex(b));
  if (x == null || y == null) throw _mismatch('multiply', a, b);
  return _fromPair(complexMultiply(x, y));
}

Value _divide(Value a, Value b) {
  if (b is NumberValue) {
    if (b.value == 0) throw _divisionByZero();
    if (a is NumberValue) return NumberValue(a.value / b.value);
    if (a is VectorValue) {
      return VectorValue([for (final v in a.components) v / b.value]);
    }
    if (a is MatrixValue) {
      return MatrixValue([
        for (final row in a.data) [for (final v in row) v / b.value],
      ]);
    }
  }
  final (x, y) = (_complex(a), _complex(b));
  if (x == null || y == null) throw _mismatch('divide', a, b);
  return _fromPair(complexDivide(x, y));
}

Value _power(Value a, Value b) {
  if (a is MatrixValue && b is NumberValue) return _matrixPower(a, b.value);

  if (a is NumberValue && b is NumberValue) {
    if (a.value == 0 && b.value < 0) throw _divisionByZero();
    final real = realPow(a.value, b.value);
    if (!real.isNaN) return NumberValue(real);
  }
  final (x, y) = (_complex(a), _complex(b));
  if (x == null || y == null) throw _mismatch('raise', a, b);
  return _fromPair(complexPow(x, y));
}

Value _matrixPower(MatrixValue m, double exponent) {
  if (m.rows != m.cols) {
    throw _dimensions('Only a square matrix can be raised to a power');
  }
  if (exponent % 1 != 0 || exponent.abs() > 1024) {
    throw RuntimeError(
      message: 'Matrix power must be a whole number up to 1024',
      type: ErrorType.domainError,
    );
  }
  var square = exponent < 0 ? la.inverse(m.data) : m.data;
  if (square == null) {
    throw RuntimeError(
      message: 'Matrix is singular and cannot be inverted',
      type: ErrorType.domainError,
    );
  }
  // Repeated squaring.
  var result = la.identity(m.rows);
  for (var n = exponent.abs().toInt(); n > 0; n >>= 1) {
    if (n.isOdd) result = la.multiply(result, square!);
    if (n > 1) square = la.multiply(square!, square);
  }
  return MatrixValue(result);
}

/// Floored modulo: the result is in `[0, |b|)`, even for negative [a].
Value _modulo(Value a, Value b) {
  final (x, m) = (_real(a), _real(b));
  if (x == null || m == null) throw _mismatch('take the modulo of', a, b);
  if (m == 0) {
    throw RuntimeError(
      message: 'Modulo by zero is undefined',
      type: ErrorType.divisionByZero,
      hint: 'Use a non-zero modulus.',
    );
  }
  return NumberValue(floorMod(x, m));
}

Value _negate(Value v) => switch (v) {
  NumberValue() => NumberValue(-v.value),
  ComplexValue() => ComplexValue(-v.real, -v.imaginary),
  MatrixValue() || VectorValue() => _scale(v, -1),
  _ => throw _mismatch('negate', v),
};

/// Factorial, extended to positive non-integers with the gamma function.
Value _factorial(Value v) {
  final n = _real(v);
  if (n == null) throw _mismatch('take the factorial of', v);
  if (n < 0) {
    throw RuntimeError(
      message: 'Factorial requires a non-negative number',
      type: ErrorType.domainError,
    );
  }
  if (n > _maxFactorial) {
    throw RuntimeError(
      message: 'Factorial is too large',
      type: ErrorType.overflow,
      hint: 'Use a number up to $_maxFactorial.',
    );
  }
  if (n % 1 != 0) return NumberValue(gamma(n + 1));
  if (n <= _maxDoubleFactorial) {
    return NumberValue(nt.factorial(n.toInt()).toDouble());
  }
  final exponent = log10Factorial(n);
  final whole = exponent.floor();
  return NumberValueSci(realPow(10, exponent - whole), whole);
}

Value _scale(Value v, double factor) => switch (v) {
  VectorValue() => VectorValue([for (final x in v.components) x * factor]),
  MatrixValue() => MatrixValue([
    for (final row in v.data) [for (final x in row) x * factor],
  ]),
  _ => throw _mismatch('scale', v),
};

bool _equals(Value a, Value b) {
  if (a is BooleanValue && b is BooleanValue) return a.value == b.value;
  if (a is StringValue && b is StringValue) return a.value == b.value;
  if (a is VectorValue && b is VectorValue) {
    return _listsEqual(a.components, b.components);
  }
  if (a is MatrixValue && b is MatrixValue) {
    if (a.rows != b.rows || a.cols != b.cols) return false;
    for (var i = 0; i < a.rows; i++) {
      if (!_listsEqual(a.data[i], b.data[i])) return false;
    }
    return true;
  }
  final (x, y) = (_complex(a), _complex(b));
  if (x == null || y == null) return false;
  return nearlyEqual(x.$1, y.$1) && nearlyEqual(x.$2, y.$2);
}

bool _listsEqual(List<double> a, List<double> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (!nearlyEqual(a[i], b[i])) return false;
  }
  return true;
}

int _compare(Value a, Value b) {
  final (x, y) = (_real(a), _real(b));
  if (x == null || y == null) throw _mismatch('compare', a, b);
  return nearlyEqual(x, y) ? 0 : x.compareTo(y);
}

// --- Conversions ------------------------------------------------------------

/// [v] as a complex pair, or null when it is not a number.
(double, double)? _complex(Value v) => switch (v) {
  NumberValue() => (v.value, 0),
  ComplexValue() => (v.real, v.imaginary),
  _ => null,
};

/// [v] as a real number, or null when it is not one.
double? _real(Value v) =>
    v is NumberValue || v is ComplexValue ? v.toDouble() : null;

/// Wraps a complex result; null marks a division by zero.
Value _fromPair((double, double)? z) =>
    z == null ? throw _divisionByZero() : ComplexValue(z.$1, z.$2);

// --- Errors -----------------------------------------------------------------

RuntimeError _divisionByZero() => RuntimeError(
  message: 'Division by zero',
  type: ErrorType.divisionByZero,
);

RuntimeError _dimensions(String message) =>
    RuntimeError(message: message, type: ErrorType.dimensionMismatch);

RuntimeError _mismatch(String verb, Value a, [Value? b]) {
  if (a is NumberValueSci || b is NumberValueSci) {
    return RuntimeError(
      message: 'Number is too large for further calculation',
      type: ErrorType.overflow,
    );
  }
  final other = b == null ? '' : ' and a ${b.type().name}';
  return RuntimeError(
    message: 'Cannot $verb a ${a.type().name}$other',
    type: ErrorType.typeMismatch,
  );
}
