import 'package:app/core/engine/binder/symbol_table.dart';
import 'package:app/core/number_format.dart';

/// Represents all possible value types in the calculator
sealed class Value {
  const Value();

  /// Text for the calculator display, formatted according to [format].
  String toDisplayString([
    NumberFormatOptions format = const NumberFormatOptions(),
  ]);

  /// Convert to double if possible (for compatibility)
  double? toDouble();

  ValueType type();
}

class NumberValue extends Value {
  final double value;
  const NumberValue(this.value);

  @override
  String toDisplayString([
    NumberFormatOptions format = const NumberFormatOptions(),
  ]) => formatNumber(value, format);

  @override
  double toDouble() => value;

  @override
  ValueType type() => ValueType.number;
}

class ComplexValue extends Value {
  final double real;
  final double imaginary;
  const ComplexValue(this.real, this.imaginary);

  @override
  String toDisplayString([
    NumberFormatOptions format = const NumberFormatOptions(),
  ]) {
    // Hide a part that is only rounding noise next to the other one.
    if (_isNegligible(imaginary, real)) return formatNumber(real, format);
    final size = imaginary.abs() == 1
        ? 'i'
        : '${formatNumber(imaginary.abs(), format)}i';
    final sign = imaginary < 0 ? '-' : '+';
    if (_isNegligible(real, imaginary)) return imaginary < 0 ? '-$size' : size;
    return '${formatNumber(real, format)}$sign$size';
  }

  static bool _isNegligible(double part, double other) =>
      part.abs() <= 1e-14 * other.abs();

  @override
  double? toDouble() => _isNegligible(imaginary, real) ? real : null;

  @override
  ValueType type() {
    return ValueType.complex;
  }
}

class MatrixValue extends Value {
  final List<List<double>> data;
  final int rows;
  final int cols;

  MatrixValue(this.data)
    : rows = data.length,
      cols = data.isEmpty ? 0 : data[0].length;

  @override
  String toDisplayString([
    NumberFormatOptions format = const NumberFormatOptions(),
  ]) {
    return data
        .map((row) => '[${row.map((v) => formatNumber(v, format)).join(', ')}]')
        .join('\n');
  }

  @override
  double? toDouble() => rows == 1 && cols == 1 ? data[0][0] : null;

  @override
  ValueType type() {
    return ValueType.matrix;
  }
}

class VectorValue extends Value {
  final List<double> components;
  const VectorValue(this.components);

  int get dimension => components.length;

  @override
  String toDisplayString([
    NumberFormatOptions format = const NumberFormatOptions(),
  ]) {
    return '(${components.map((c) => formatNumber(c, format)).join(', ')})';
  }

  @override
  double? toDouble() => null;

  @override
  ValueType type() {
    return ValueType.vector;
  }
}

class FractionValue extends Value {
  final int numerator;
  final int denominator;
  const FractionValue(this.numerator, this.denominator);

  @override
  String toDisplayString([
    NumberFormatOptions format = const NumberFormatOptions(),
  ]) {
    if (denominator == 1) return '$numerator';
    return '$numerator/$denominator';
  }

  @override
  double toDouble() => numerator / denominator;

  @override
  ValueType type() {
    return ValueType.fraction;
  }
}

class BooleanValue extends Value {
  final bool value;
  const BooleanValue(this.value);

  @override
  String toDisplayString([
    NumberFormatOptions format = const NumberFormatOptions(),
  ]) => value ? 'true' : 'false';

  @override
  double? toDouble() => null;

  @override
  ValueType type() {
    return ValueType.boolean;
  }
}

class StringValue extends Value {
  final String value;
  const StringValue(this.value);

  @override
  String toDisplayString([
    NumberFormatOptions format = const NumberFormatOptions(),
  ]) => value;

  @override
  double? toDouble() => double.tryParse(value);

  @override
  ValueType type() {
    return ValueType.string;
  }
}

/// Named values, such as the roots of an equation.
class RecordValue extends Value {
  final Map<String, Value> fields;
  const RecordValue(this.fields);

  @override
  String toDisplayString([
    NumberFormatOptions format = const NumberFormatOptions(),
  ]) {
    return fields.entries
        .map((e) => '${e.key}: ${e.value.toDisplayString(format)}')
        .join(', ');
  }

  @override
  double? toDouble() => null;

  @override
  ValueType type() {
    return ValueType.record;
  }
}

class ListValue extends Value {
  final List<Value> values;
  const ListValue(this.values);

  @override
  String toDisplayString([
    NumberFormatOptions format = const NumberFormatOptions(),
  ]) {
    return '[${values.map((v) => v.toDisplayString(format)).join(', ')}]';
  }

  @override
  double? toDouble() => null;

  @override
  ValueType type() {
    return ValueType.list;
  }
}

/// A number too large for a double, held as `mantissa * 10^exponent`.
///
/// Only factorials above 170! produce one. It can be displayed but not used in
/// further arithmetic, so [toDouble] is null.
class NumberValueSci extends Value {
  final double mantissa;
  final int exponent;

  const NumberValueSci(this.mantissa, this.exponent);

  @override
  String toDisplayString([
    NumberFormatOptions format = const NumberFormatOptions(),
  ]) => '${formatNumber(mantissa, format)}e+$exponent';

  @override
  double? toDouble() => null;

  @override
  ValueType type() => ValueType.number;
}
