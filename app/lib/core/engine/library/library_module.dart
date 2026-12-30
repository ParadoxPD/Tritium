import 'package:app/core/engine/evaluator/runtime_errors.dart';
import 'package:app/core/engine_result.dart';
import 'package:app/core/eval_context.dart';
import 'package:app/core/eval_types.dart';
import 'package:app/core/math/real_math.dart' show maxSafeInteger;

/// A built-in function with a fixed number of arguments.
class NativeFunction {
  final int arity;
  final Value Function(List<Value> args, EvalContext context) execute;

  const NativeFunction(this.arity, this.execute);
}

/// A group of related built-ins. To add functions to the calculator, extend
/// this class and list the module in `StandardLibrary`.
abstract class LibraryModule {
  Map<String, NativeFunction> get functions;
  Map<String, Value> get constants => const {};
}

/// Reports an argument outside a function's domain.
Never domainError(String message, {String? hint}) => throw RuntimeError(
  message: message,
  type: ErrorType.domainError,
  hint: hint,
);

/// Reads [value] as a real number, or throws a type error naming [argument].
double numberArg(Value value, [String argument = 'Argument']) {
  final number = value is NumberValue || value is ComplexValue
      ? value.toDouble()
      : null;
  if (number == null) {
    throw RuntimeError(
      message: '$argument must be a real number',
      type: ErrorType.typeMismatch,
    );
  }
  return number;
}

/// Reads [value] as an exactly representable integer.
int integerArg(Value value, [String argument = 'Argument']) {
  final number = numberArg(value, argument);
  if (number % 1 != 0) {
    throw RuntimeError(
      message: '$argument must be an integer',
      type: ErrorType.typeMismatch,
      hint: 'Use a whole number.',
    );
  }
  if (number.abs() > maxSafeInteger) {
    domainError('$argument is too large for exact integer arithmetic');
  }
  return number.toInt();
}

MatrixValue matrixArg(Value value, {bool square = false}) {
  if (value is! MatrixValue) {
    throw RuntimeError(
      message: 'Expected a matrix, got a ${value.type().name}',
      type: ErrorType.typeMismatch,
    );
  }
  if (square && value.rows != value.cols) {
    throw RuntimeError(
      message: 'Matrix must be square',
      type: ErrorType.dimensionMismatch,
    );
  }
  return value;
}

VectorValue vectorArg(Value value) {
  if (value is VectorValue) return value;
  throw RuntimeError(
    message: 'Expected a vector, got a ${value.type().name}',
    type: ErrorType.typeMismatch,
  );
}
