import 'package:app/core/engine/binder/bound_ast.dart';
import 'package:app/core/eval_types.dart';

/// A record of one evaluation, for the developer options.
class EvaluationTrace {
  static const _maxSteps = 100;

  final List<String> _steps = [];
  String _tree = '';

  /// Every operation with its result, in the order it was computed.
  List<String> get steps => List.unmodifiable(_steps);

  /// The parsed expression, one node per line, indented by depth.
  String get tree => _tree;

  void setTree(BoundStatement statement) {
    final buffer = StringBuffer();
    void write(BoundExpression node, int depth) {
      buffer.writeln('${'  ' * depth}${_label(node)}');
      for (final child in _children(node)) {
        write(child, depth + 1);
      }
    }

    switch (statement) {
      case BoundExpressionStatement(:final expression):
        write(expression, 0);
      case BoundLetStatement(:final name, :final value):
        buffer.writeln('store in $name');
        write(value, 1);
    }
    _tree = buffer.toString().trimRight();
  }

  void addStep(BoundExpression node, Value value) {
    if (_children(node).isEmpty || _steps.length >= _maxSteps) return;
    _steps.add('${describe(node)} = ${value.toDisplayString()}');
  }

  /// [node] as text, with parentheses around every nested operation.
  static String describe(BoundExpression node) {
    String nested(BoundExpression child) =>
        child is BoundBinaryOperation || child is BoundUnaryOperation
        ? '(${describe(child)})'
        : describe(child);
    String list(Iterable<BoundExpression> items) =>
        items.map(describe).join(', ');

    return switch (node) {
      BoundBinaryOperation(:final left, :final right) =>
        '${nested(left)} ${_label(node)} ${nested(right)}',
      BoundUnaryOperation(:final operator, :final operand) =>
        switch (operator) {
          BoundUnaryOperator.identity ||
          BoundUnaryOperator.negate => '${_label(node)}${nested(operand)}',
          _ => '${nested(operand)}${_label(node)}',
        },
      BoundRoot(:final index, :final radicand) =>
        '${index == null ? '' : nested(index)}√${nested(radicand)}',
      BoundFunctionCall(:final functionName, :final arguments) =>
        '$functionName(${list(arguments)})',
      BoundMatrixLiteral(:final rows) =>
        '[${rows.map((row) => '[${list(row)}]').join(', ')}]',
      BoundVectorLiteral(:final components) => '[${list(components)}]',
      _ => _label(node),
    };
  }

  static List<BoundExpression> _children(BoundExpression node) =>
      switch (node) {
        BoundBinaryOperation(:final left, :final right) => [left, right],
        BoundUnaryOperation(:final operand) => [operand],
        BoundRoot(:final index, :final radicand) => [?index, radicand],
        BoundFunctionCall(:final arguments) => arguments,
        BoundMatrixLiteral(:final rows) => [...rows.expand((row) => row)],
        BoundVectorLiteral(:final components) => components,
        BoundRecordLiteral(:final fields) => [...fields.values],
        _ => const [],
      };

  static String _label(BoundExpression node) => switch (node) {
    BoundNumberLiteral(:final value) => NumberValue(value).toDisplayString(),
    BoundStringLiteral(:final value) => '"$value"',
    BoundVariable(:final name) => name,
    BoundBinaryOperation(:final operator) => switch (operator) {
      BoundBinaryOperator.add => '+',
      BoundBinaryOperator.subtract => '−',
      BoundBinaryOperator.multiply => '×',
      BoundBinaryOperator.divide => '÷',
      BoundBinaryOperator.power => '^',
      BoundBinaryOperator.modulo => 'mod',
      BoundBinaryOperator.equals => '==',
      BoundBinaryOperator.notEquals => '!=',
      BoundBinaryOperator.lessThan => '<',
      BoundBinaryOperator.greaterThan => '>',
      BoundBinaryOperator.lessOrEqual => '<=',
      BoundBinaryOperator.greaterOrEqual => '>=',
    },
    BoundUnaryOperation(:final operator) => switch (operator) {
      BoundUnaryOperator.identity => '+',
      BoundUnaryOperator.negate => '−',
      BoundUnaryOperator.factorial => '!',
      BoundUnaryOperator.percent => '%',
    },
    BoundRoot() => '√',
    BoundFunctionCall(:final functionName) => '$functionName()',
    BoundMatrixLiteral() => 'matrix',
    BoundVectorLiteral() => 'vector',
    BoundRecordLiteral() => 'record',
  };
}
