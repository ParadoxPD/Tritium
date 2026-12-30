import 'package:app/core/engine.dart';
import 'package:app/core/engine_result.dart';
import 'package:app/core/eval_context.dart';
import 'package:app/core/eval_types.dart';
import 'package:app/core/math/linear_algebra.dart' show Matrix;
import 'package:flutter/foundation.dart';

enum MatrixOperation {
  add('A + B', 'A + B', usesB: true),
  subtract('A - B', 'A - B', usesB: true),
  multiply('A × B', 'A * B', usesB: true),
  scalarMultiply('Scalar × A', 'k * A'),
  determinant('det(A)', 'det(A)'),
  inverse('A⁻¹', 'inv(A)'),
  transpose('Aᵀ', 'transpose(A)'),
  rank('rank(A)', 'rank(A)'),
  trace('trace(A)', 'trace(A)'),
  eigen('eigenvalues(A)', 'eigenvalues(A)');

  final String label;

  /// What the engine evaluates, with the inputs bound to A, B and k.
  final String formula;
  final bool usesB;

  const MatrixOperation(this.label, this.formula, {this.usesB = false});
}

/// State of the matrix calculator: two matrices, a scalar and the outcome.
///
/// Entries that are not numbers are kept as NaN and reported on [calculate],
/// rather than being silently read as 0.
class MatrixCalculatorState extends ChangeNotifier {
  static const maxSize = 10;

  final EvaluationEngine _engine;

  Matrix matrixA = _zeros(3, 3);
  Matrix matrixB = _zeros(3, 3);
  double scalar = 1;

  MatrixOperation? operation;

  /// Outcome of [operation]; at most one of [result] and [error] is set.
  Value? result;
  String? error;

  MatrixCalculatorState(this._engine);

  int get rowsA => matrixA.length;
  int get colsA => matrixA.first.length;
  int get rowsB => matrixB.length;
  int get colsB => matrixB.first.length;

  static Matrix _zeros(int rows, int columns) =>
      List.generate(rows, (_) => List.filled(columns, 0.0));

  // --- Input ----------------------------------------------------------------

  void updateA(int row, int column, double value) =>
      _update(() => matrixA[row][column] = value);

  void updateB(int row, int column, double value) =>
      _update(() => matrixB[row][column] = value);

  void updateScalar(double value) => _update(() => scalar = value);

  void resizeMatrixA(int rows, int columns) =>
      _update(() => matrixA = _resized(matrixA, rows, columns));

  void resizeMatrixB(int rows, int columns) =>
      _update(() => matrixB = _resized(matrixB, rows, columns));

  /// An old result would no longer match the inputs, so it is removed.
  void _update(VoidCallback change) {
    change();
    result = error = operation = null;
    notifyListeners();
  }

  /// Keeps the entries that exist in both sizes.
  static Matrix _resized(Matrix old, int rows, int columns) => [
    for (var i = 0; i < rows; i++)
      [
        for (var j = 0; j < columns; j++)
          i < old.length && j < old.first.length ? old[i][j] : 0.0,
      ],
  ];

  // --- Calculation ----------------------------------------------------------

  void calculate(MatrixOperation op) {
    operation = op;
    result = null;
    error = _inputError(op);
    if (error == null) {
      final outcome = _engine.evaluate(
        op.formula,
        EvalContext(
          variables: {
            'A': MatrixValue(matrixA),
            'B': MatrixValue(matrixB),
            'k': NumberValue(scalar),
          },
        ),
        updateAns: false,
      );
      switch (outcome) {
        case EngineSuccess(:final value):
          result = value;
        case EngineError(:final message):
          error = message;
      }
    }
    notifyListeners();
  }

  String? _inputError(MatrixOperation op) {
    bool isInvalid(Matrix m) => m.any((row) => row.any((x) => x.isNaN));
    if (isInvalid(matrixA)) return 'Matrix A has an entry that is not a number';
    if (op.usesB && isInvalid(matrixB)) {
      return 'Matrix B has an entry that is not a number';
    }
    if (op == MatrixOperation.scalarMultiply && scalar.isNaN) {
      return 'The scalar is not a number';
    }
    return null;
  }
}
