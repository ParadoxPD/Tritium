import 'package:app/core/engine/binder/bound_ast.dart';
import 'package:app/core/engine/evaluator/operators.dart' as ops;
import 'package:app/core/engine/evaluator/runtime_errors.dart';
import 'package:app/core/engine/library/standard_library.dart';
import 'package:app/core/engine_result.dart';
import 'package:app/core/eval_context.dart';
import 'package:app/core/eval_types.dart';

/// Computes the value of a bound tree and stores variables.
///
/// Operators on values live in `operators.dart`; built-in functions live in
/// the library modules.
class Evaluator {
  /// Runs a user-defined function. Supplied by the engine, which owns the
  /// definitions and the parsing pipeline.
  final Value Function(String name, List<Value> args, EvalContext context)
  callUserFunction;

  final Map<String, Value> _variables = {};

  /// Called with every computed operation, innermost first.
  void Function(BoundExpression expression, Value value)? onStep;

  Evaluator({required this.callUserFunction}) {
    clearUserVariables();
  }

  /// Stores a variable. Constants such as `π` cannot be overwritten.
  void setVariable(String name, Value value) {
    if (!StandardLibrary.allConstants.containsKey(name)) {
      _variables[name] = value;
    }
  }

  Value? getVariable(String name) => _variables[name];

  void clearUserVariables() {
    _variables
      ..clear()
      ..addAll(StandardLibrary.allConstants)
      ..['Ans'] = const NumberValue(0);
  }

  /// Evaluates [statement]; throws [RuntimeError] when it has no value.
  Value evaluate(BoundStatement statement, EvalContext context) {
    switch (statement) {
      case BoundExpressionStatement():
        return _evaluate(statement.expression, context);
      case BoundLetStatement():
        final value = _evaluate(statement.value, context);
        setVariable(statement.name, value);
        return value;
    }
  }

  Value _evaluate(BoundExpression expr, EvalContext context) {
    final value = _compute(expr, context);
    onStep?.call(expr, value);
    return value;
  }

  Value _compute(BoundExpression expr, EvalContext context) {
    switch (expr) {
      case BoundNumberLiteral():
        return NumberValue(expr.value);

      case BoundStringLiteral():
        return StringValue(expr.value);

      case BoundVariable(:final name):
        final value = context.variables[name] ?? _variables[name];
        if (value == null) {
          throw RuntimeError(
            message: 'Undefined variable: $name',
            type: ErrorType.undefinedVariable,
            position: expr.position,
          );
        }
        return value;

      case BoundBinaryOperation():
        final left = _evaluate(expr.left, context);
        final right = _evaluate(expr.right, context);
        return _checked(ops.binary(expr.operator, left, right));

      case BoundUnaryOperation():
        final operand = _evaluate(expr.operand, context);
        return _checked(ops.unary(expr.operator, operand));

      case BoundRoot(:final index):
        final radicand = _evaluate(expr.radicand, context);
        final degree = index == null
            ? const NumberValue(2)
            : _evaluate(index, context);
        return _checked(ops.root(radicand, degree));

      case BoundFunctionCall():
        return _call(expr, context);

      case BoundMatrixLiteral():
        return _matrix(expr, context);

      case BoundVectorLiteral():
        return VectorValue(_numbers(expr.components, context));

      case BoundRecordLiteral():
        return RecordValue(
          expr.fields.map((key, v) => MapEntry(key, _evaluate(v, context))),
        );
    }
  }

  MatrixValue _matrix(BoundMatrixLiteral expr, EvalContext context) {
    final rows = [for (final row in expr.rows) _numbers(row, context)];
    final width = rows.first.length;
    if (width == 0 || rows.any((row) => row.length != width)) {
      throw RuntimeError(
        message: 'Matrix rows must be non-empty and equally long',
        type: ErrorType.dimensionMismatch,
        position: expr.position,
      );
    }
    return MatrixValue(rows);
  }

  List<double> _numbers(List<BoundExpression> items, EvalContext context) => [
    for (final item in items)
      _evaluate(item, context).toDouble() ??
          (throw RuntimeError(
            message: 'Elements must be real numbers',
            type: ErrorType.typeMismatch,
            position: item.position,
          )),
  ];

  Value _call(BoundFunctionCall call, EvalContext context) {
    final name = call.functionName;
    final args = [for (final arg in call.arguments) _evaluate(arg, context)];
    final native = StandardLibrary.allFunctions[name];
    if (native == null) return callUserFunction(name, args, context);

    if (args.length != native.arity) {
      throw RuntimeError(
        message: '$name expects ${native.arity} arguments, got ${args.length}',
        type: ErrorType.wrongArgumentCount,
        position: call.position,
      );
    }
    try {
      return _checked(native.execute(args, context));
    } on RuntimeError catch (e) {
      // Library functions do not know their own name or place in the input.
      throw RuntimeError(
        message: e.message,
        type: e.type,
        hint: e.hint,
        cause: e.cause,
        operation: name,
        position: call.position,
      );
    }
  }

  /// Turns NaN and infinity into errors, so they never reach the display or
  /// spread silently through later calculations.
  static Value _checked(Value value) {
    final Iterable<double> numbers = switch (value) {
      NumberValue() => [value.value],
      ComplexValue() => [value.real, value.imaginary],
      VectorValue() => value.components,
      MatrixValue() => value.data.expand((row) => row),
      _ => const [],
    };
    if (numbers.any((x) => x.isNaN)) {
      throw RuntimeError(
        message: 'Result is undefined',
        type: ErrorType.domainError,
      );
    }
    if (numbers.any((x) => x.isInfinite)) {
      throw RuntimeError(
        message: 'Result is too large',
        type: ErrorType.overflow,
      );
    }
    return value;
  }
}
