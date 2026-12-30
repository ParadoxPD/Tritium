/// Converts doubles to the text shown on a calculator display.
class NumberFormatOptions {
  /// Significant digits kept in the output.
  final int significantDigits;

  /// Maximum digits after the decimal point; null leaves them unlimited.
  final int? maxDecimals;

  /// Values of at least `10^upperExponent` use scientific notation.
  final int upperExponent;

  /// Non-zero values below `10^lowerExponent` use scientific notation.
  final int lowerExponent;

  /// Groups integer digits in threes: `1,234,567`.
  final bool groupThousands;

  const NumberFormatOptions({
    this.significantDigits = 12,
    this.maxDecimals,
    this.upperExponent = 15,
    this.lowerExponent = -6,
    this.groupThousands = false,
  });
}

String formatNumber(
  double value, [
  NumberFormatOptions options = const NumberFormatOptions(),
]) {
  if (value.isNaN) return 'NaN';
  if (value.isInfinite) return value.isNegative ? '-∞' : '∞';
  if (value == 0) return '0'; // Also normalises -0.0.

  final abs = value.abs();
  final digits = options.significantDigits;

  final isLarge = abs >= double.parse('1e${options.upperExponent}');
  final isSmall = abs < double.parse('1e${options.lowerExponent}');
  if (isLarge || isSmall) return _scientific(value, digits);

  String text;
  if (value % 1 == 0) {
    // Integers in this range are exact, so print every digit.
    text = value.toStringAsFixed(0);
  } else {
    text = value.toStringAsPrecision(digits);
    // Rounding can carry into exponent form: 999999999999.9 -> 1.0e+12.
    if (text.contains('e')) text = value.toStringAsFixed(0);
    final maxDecimals = options.maxDecimals;
    final point = text.indexOf('.');
    if (maxDecimals != null &&
        point >= 0 &&
        text.length - point - 1 > maxDecimals) {
      final rounded = value.toStringAsFixed(maxDecimals);
      // Never round a non-zero value to 0; show it scientifically instead.
      if (double.parse(rounded) == 0) return _scientific(value, digits);
      text = rounded;
    }
    text = _trimZeros(text);
  }
  return options.groupThousands ? _group(text) : text;
}

String _scientific(double value, int digits) {
  final parts = value.toStringAsExponential(digits - 1).split('e');
  return '${_trimZeros(parts[0])}e${parts[1]}';
}

/// Drops trailing zeros after the decimal point only: `10.50 -> 10.5`.
String _trimZeros(String text) => text.contains('.')
    ? text.replaceFirst(RegExp(r'\.?0+$'), '')
    : text;

String _group(String text) {
  final parts = text.split('.');
  parts[0] = parts[0].replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+$)'),
    (m) => '${m[1]},',
  );
  return parts.join('.');
}
