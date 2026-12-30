import 'package:app/core/engine/binder/bound_ast.dart';
import 'package:app/core/engine/binder/symbol_table.dart';
import 'package:app/core/engine/library/standard_library.dart';
import 'package:app/core/engine/parser/ast.dart';
import 'package:app/core/engine/parser/token.dart';
import 'package:app/core/engine_result.dart';
import 'package:app/core/eval_types.dart';

/// Checks that every name in an AST exists and annotates nodes with types.
///
/// Built-ins, constants and assigned variables live in the global scope. Each
/// [bind] call adds a temporary scope for that evaluation's local variables.
class Binder {
  final SymbolTable _globals = SymbolTable();

  Binder() {
    StandardLibrary.allConstants.forEach((name, value) {
      _globals.define(name, value.type(), isConstant: true);
    });
    for (final name in StandardLibrary.allFunctions.keys) {
      _globals.define(name, ValueType.function, isConstant: true);
    }
    _globals.define('Ans', ValueType.any);
  }

  bool isVariable(String name) {
    final symbol = _globals.lookup(name);
    return symbol != null && symbol.type != ValueType.function;
  }

  bool isFunction(String name) =>
      _globals.lookup(name)?.type == ValueType.function;

  /// Whether [name] is a constant or a built-in function.
  bool isReserved(String name) => _globals.lookup(name)?.isConstant ?? false;

  void defineVariable(String name, ValueType type) {
    if (!isReserved(name)) _globals.define(name, type);
  }

  void clearVariables() => _globals.removeWhere(
    (symbol) => !symbol.isConstant && symbol.name != 'Ans',
  );

  /// Resolves [statement]; throws [EngineError] on an unknown name.
  BoundStatement bind(
    Statement statement, {
    Map<String, Value> locals = const {},
    Iterable<String> userFunctions = const [],
  }) {
    final scope = _globals.createChild();
    for (final name in userFunctions) {
      scope.define(name, ValueType.function);
    }
    locals.forEach((name, value) => scope.define(name, value.type()));

    switch (statement) {
      case ExpressionStatement():
        final expression = _bind(statement.expression, scope);
        return BoundExpressionStatement(
          expression,
          expression.type,
          expression.position,
        );

      case LetStatement(:final name, :final position):
        if (isReserved(name)) {
          throw EngineError(
            ErrorType.invalidSyntax,
            'Cannot assign to $name',
            position: position,
            hint: '$name is built in. Choose another name.',
          );
        }
        final value = _bind(statement.value, scope);
        return BoundLetStatement(name, value, value.type, position);
    }
  }

  BoundExpression _bind(Expression expr, SymbolTable scope) {
    List<BoundExpression> bindAll(List<Expression> items) => [
      for (final item in items) _bind(item, scope),
    ];

    switch (expr) {
      case NumberLiteral():
        return BoundNumberLiteral(expr.value, expr.position);

      case StringLiteral():
        return BoundStringLiteral(expr.value, expr.position);

      case IdentifierExpression(:final name):
        final symbol = scope.lookup(name);
        if (symbol == null) {
          throw EngineError(
            ErrorType.undefinedVariable,
            'Undefined variable: $name',
            position: expr.position,
            hint: 'Store a value first, for example: 5 → $name',
          );
        }
        if (symbol.type == ValueType.function) {
          throw EngineError(
            ErrorType.invalidSyntax,
            '$name is a function and needs arguments',
            position: expr.position,
            hint: 'Write $name(...).',
          );
        }
        return BoundVariable(name, symbol.type, expr.position);

      case BinaryExpression():
        final left = _bind(expr.left, scope);
        final right = _bind(expr.right, scope);
        final op = _binaryOperator(expr.operator);
        final type = _binaryType(left.type, op, right.type);
        return BoundBinaryOperation(left, op, right, type, expr.position);

      case UnaryExpression():
        final operand = _bind(expr.operand, scope);
        final op = _unaryOperator(expr.operator);
        return BoundUnaryOperation(op, operand, operand.type, expr.position);

      case CallExpression(functionName: final name):
        if (scope.lookup(name)?.type != ValueType.function) {
          throw EngineError(
            ErrorType.undefinedFunction,
            'Undefined function: $name',
            position: expr.position,
          );
        }
        return BoundFunctionCall(
          name,
          bindAll(expr.arguments),
          ValueType.any,
          expr.position,
        );

      case RootExpression(:final index):
        return BoundRoot(
          _bind(expr.radicand, scope),
          index == null ? null : _bind(index, scope),
          expr.position,
        );

      case MatrixLiteral():
        return BoundMatrixLiteral(
          expr.rows.map(bindAll).toList(),
          expr.position,
        );

      case VectorLiteral():
        return BoundVectorLiteral(bindAll(expr.components), expr.position);

      case RecordLiteral():
        return BoundRecordLiteral(
          expr.fields.map((key, v) => MapEntry(key, _bind(v, scope))),
          expr.position,
        );
    }
  }

  static BoundUnaryOperator _unaryOperator(TokenType type) => switch (type) {
    TokenType.plus => BoundUnaryOperator.identity,
    TokenType.minus => BoundUnaryOperator.negate,
    TokenType.factorial => BoundUnaryOperator.factorial,
    TokenType.percent => BoundUnaryOperator.percent,
    _ => throw ArgumentError('Invalid unary operator: $type'),
  };

  static BoundBinaryOperator _binaryOperator(TokenType type) => switch (type) {
    TokenType.plus => BoundBinaryOperator.add,
    TokenType.minus => BoundBinaryOperator.subtract,
    TokenType.multiply => BoundBinaryOperator.multiply,
    TokenType.divide => BoundBinaryOperator.divide,
    TokenType.power => BoundBinaryOperator.power,
    TokenType.percent => BoundBinaryOperator.modulo,
    TokenType.equals => BoundBinaryOperator.equals,
    TokenType.notEquals => BoundBinaryOperator.notEquals,
    TokenType.lessThan => BoundBinaryOperator.lessThan,
    TokenType.greaterThan => BoundBinaryOperator.greaterThan,
    TokenType.lessOrEqual => BoundBinaryOperator.lessOrEqual,
    TokenType.greaterOrEqual => BoundBinaryOperator.greaterOrEqual,
    _ => throw ArgumentError('Invalid binary operator: $type'),
  };

  /// Result type when it is certain. The evaluator does the real checking,
  /// because a power or root of two numbers may turn out complex.
  static ValueType _binaryType(
    ValueType left,
    BoundBinaryOperator op,
    ValueType right,
  ) => switch (op) {
    BoundBinaryOperator.equals ||
    BoundBinaryOperator.notEquals ||
    BoundBinaryOperator.lessThan ||
    BoundBinaryOperator.greaterThan ||
    BoundBinaryOperator.lessOrEqual ||
    BoundBinaryOperator.greaterOrEqual => ValueType.boolean,
    BoundBinaryOperator.add ||
    BoundBinaryOperator.subtract when left == right => left,
    _ => ValueType.any,
  };
}
