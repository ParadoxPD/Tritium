/// A function the user defined, such as `f(x, y) = x^2 + y`.
class CustomFunction {
  final String name;
  final List<String> parameters;

  /// Expression in terms of [parameters].
  final String formula;

  CustomFunction({
    required this.name,
    required this.parameters,
    required this.formula,
  });
}
