/// Argument checks shared by the calculator services.
///
/// Each returns its argument, so a check can sit inside a formula. A failure
/// throws an [ArgumentError] whose message is suitable for the user.
library;

/// Reads the user-facing text of an error thrown by these checks.
String validationMessage(ArgumentError error) => '${error.message}';

T positive<T extends num>(T value, String name) =>
    value > 0 && value.isFinite ? value : _fail('$name must be greater than 0');

T nonNegative<T extends num>(T value, String name) =>
    value >= 0 && value.isFinite ? value : _fail('$name must not be negative');

T nonZero<T extends num>(T value, String name) =>
    value != 0 && value.isFinite ? value : _fail('$name must not be 0');

T inRange<T extends num>(T value, num low, num high, String name) =>
    value >= low && value <= high
    ? value
    : _fail('$name must be between $low and $high');

List<T> notEmpty<T>(List<T> values, [String name = 'The list']) =>
    values.isNotEmpty ? values : _fail('$name must not be empty');

void sameLength(List<Object> a, List<Object> b) {
  if (a.length != b.length) _fail('Both lists must have the same length');
}

Never _fail(String message) => throw ArgumentError(message);
