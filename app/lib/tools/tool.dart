import 'package:app/core/number_format.dart';

enum ToolCategory {
  algebra('Numbers & Algebra'),
  geometry('Geometry'),
  finance('Finance'),
  health('Health & Fitness'),
  date('Date & Time'),
  random('Random'),
  science('Science & Tech');

  final String label;

  const ToolCategory(this.label);
}

enum FieldKind { number, whole, numbers, wholes, text, date, time, choice }

/// One input of a [Tool].
class ToolField {
  /// Whole numbers beyond this are not exact on every platform.
  static const maxWhole = 1000000000000000;

  final String label;
  final FieldKind kind;

  /// Example value shown at first; dates start at today.
  final String initial;

  /// Choices of a [FieldKind.choice].
  final List<String> options;

  /// Bounds of whole numbers. They also keep slow calculations responsive.
  final int min;
  final int max;

  const ToolField._(
    this.label,
    this.kind,
    this.initial, {
    this.options = const [],
    this.min = -maxWhole,
    this.max = maxWhole,
  });

  const ToolField.number(String label, String initial)
    : this._(label, FieldKind.number, initial);

  const ToolField.whole(
    String label,
    String initial, {
    int min = -maxWhole,
    int max = maxWhole,
  }) : this._(label, FieldKind.whole, initial, min: min, max: max);

  /// Several numbers, separated by commas or spaces.
  const ToolField.numbers(String label, String initial)
    : this._(label, FieldKind.numbers, initial);

  const ToolField.wholes(String label, String initial)
    : this._(label, FieldKind.wholes, initial);

  const ToolField.text(String label, String initial)
    : this._(label, FieldKind.text, initial);

  const ToolField.date(String label) : this._(label, FieldKind.date, '');

  const ToolField.time(String label, String initial)
    : this._(label, FieldKind.time, initial);

  ToolField.choice(String label, List<String> options)
    : this._(label, FieldKind.choice, options.first, options: options);

  static const yesNo = ['No', 'Yes'];

  /// Reads [text]; throws an [ArgumentError] with a message for the user.
  Object parse(String text) {
    final input = text.trim();
    switch (kind) {
      case FieldKind.text:
        return text;
      case FieldKind.choice:
        return options.indexOf(text);
      case FieldKind.number:
        return _number(input);
      case FieldKind.whole:
        return _whole(input);
      case FieldKind.numbers:
        return [for (final part in _split(input)) _number(part)];
      case FieldKind.wholes:
        return [for (final part in _split(input)) _whole(part)];
      case FieldKind.date:
        final match = RegExp(r'^(\d{4})-(\d\d?)-(\d\d?)$').firstMatch(input);
        if (match != null) {
          final [year, month, day] = [
            for (var i = 1; i <= 3; i++) int.parse(match[i]!),
          ];
          final date = DateTime(year, month, day);
          // DateTime turns February 30 into March 2.
          if (date.month == month && date.day == day) return date;
        }
        throw ArgumentError('$label must be a date like 2024-02-29');
      case FieldKind.time:
        final match = RegExp(r'^(\d\d?):(\d\d)$').firstMatch(input);
        final hour = int.parse(match?[1] ?? '99');
        final minute = int.parse(match?[2] ?? '99');
        if (hour > 23 || minute > 59) {
          throw ArgumentError('$label must be a time like 09:30');
        }
        return Duration(hours: hour, minutes: minute);
    }
  }

  static List<String> _split(String text) =>
      text.split(RegExp(r'[\s,;]+')).where((part) => part.isNotEmpty).toList();

  double _number(String text) {
    final value = double.tryParse(text);
    if (value == null || !value.isFinite) {
      throw ArgumentError('$label must be a number');
    }
    return value;
  }

  int _whole(String text) {
    final value = int.tryParse(text);
    if (value == null) throw ArgumentError('$label must be a whole number');
    if (value < min || value > max) {
      throw ArgumentError('$label must be between $min and $max');
    }
    return value;
  }
}

/// The parsed inputs of a [Tool], by position.
class ToolInput {
  final List<Object> _values;

  const ToolInput(this._values);

  double number(int i) => _values[i] as double;
  int whole(int i) => _values[i] as int;
  List<double> numbers(int i) => _values[i] as List<double>;
  List<int> wholes(int i) => _values[i] as List<int>;
  String text(int i) => _values[i] as String;
  DateTime date(int i) => _values[i] as DateTime;
  Duration time(int i) => _values[i] as Duration;

  /// Position of the selected option.
  int choice(int i) => _values[i] as int;

  /// Whether the second of two options is selected, as in [ToolField.yesNo].
  bool flag(int i) => choice(i) == 1;
}

/// An amount of money, shown with two decimals and the user's currency.
class Money {
  final double amount;

  const Money(this.amount);
}

/// A percentage, shown with a percent sign.
class Percent {
  final double value;

  const Percent(this.value);
}

/// A small calculator: labelled inputs and a function to labelled results.
///
/// The page builds its form from [fields], so adding a tool takes no UI code.
class Tool {
  /// Name in the saved favorites; must not change.
  final String id;
  final String name;
  final ToolCategory category;
  final List<ToolField> fields;

  /// Computes the results. Throws an [ArgumentError] for invalid input.
  ///
  /// Values may be anything [describe] can show.
  final Map<String, Object?> Function(ToolInput input) compute;

  const Tool(this.id, this.name, this.category, this.fields, this.compute);

  /// Parses [texts], one per field, and computes the results as text.
  Map<String, String> run(
    List<String> texts, {
    NumberFormatOptions format = const NumberFormatOptions(),
    String currency = 'USD',
  }) {
    final input = ToolInput([
      for (final (i, field) in fields.indexed) field.parse(texts[i]),
    ]);
    return {
      for (final MapEntry(:key, :value) in compute(input).entries)
        key: describe(value, format, currency),
    };
  }

  static String describe(
    Object? value,
    NumberFormatOptions format,
    String currency,
  ) => switch (value) {
    null => 'None',
    double() => value.isFinite ? formatNumber(value, format) : 'Undefined',
    Money(:final amount) =>
      amount.isFinite ? '${_grouped(amount)} $currency' : 'Undefined',
    Percent(:final value) =>
      value.isFinite ? '${formatNumber(value, format)}%' : 'Undefined',
    bool() => value ? 'Yes' : 'No',
    DateTime() => formatDate(value),
    List() =>
      value.isEmpty
          ? 'None'
          : value.map((v) => describe(v, format, currency)).join(', '),
    _ => '$value',
  };

  static String formatDate(DateTime d) =>
      '${'${d.year}'.padLeft(4, '0')}-'
      '${'${d.month}'.padLeft(2, '0')}-${'${d.day}'.padLeft(2, '0')}';

  /// `1234567.891` as `1,234,567.89`.
  static String _grouped(double amount) {
    if (amount.abs() >= 1e21) return '$amount'; // toStringAsFixed gives up.
    final text = amount.toStringAsFixed(2);
    final shown = double.parse(text) == 0 ? text.replaceFirst('-', '') : text;
    return shown.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+\.)'),
      (m) => '${m[1]},',
    );
  }
}
