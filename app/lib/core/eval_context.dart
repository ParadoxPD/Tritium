import 'package:app/core/eval_types.dart';

enum AngleMode { radians, degrees }

enum BaseMode { decimal, binary, octal, hexadecimal }

/// Settings and local variables for a single evaluation.
///
/// Persistent state (memory, `Ans`, custom functions) lives in the engine.
class EvalContext {
  /// Values visible to this evaluation only, such as a function's parameters.
  /// They take precedence over engine variables of the same name.
  final Map<String, Value> variables;

  /// Unit of angles passed to, and returned by, trigonometric functions.
  final AngleMode angleMode;

  const EvalContext({
    this.variables = const {},
    this.angleMode = AngleMode.radians,
  });

  EvalContext copyWith({Map<String, Value>? variables, AngleMode? angleMode}) {
    return EvalContext(
      variables: variables ?? this.variables,
      angleMode: angleMode ?? this.angleMode,
    );
  }
}
