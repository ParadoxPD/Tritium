import 'package:app/core/engine/library/library_module.dart';
import 'package:app/core/eval_types.dart';
import 'package:app/core/math/linear_algebra.dart' as la;

/// Matrix functions; the algorithms are in `core/math/linear_algebra.dart`.
class MatrixMathModule extends LibraryModule {
  @override
  Map<String, NativeFunction> get functions => {
    'inv': _onMatrix(square: true, (m) {
      final result = la.inverse(m.data);
      if (result == null) {
        domainError('Matrix is singular and cannot be inverted');
      }
      return MatrixValue(result);
    }),
    'rank': _onMatrix((m) => NumberValue(la.rank(m.data).toDouble())),
    'trace': _onMatrix(square: true, (m) {
      var sum = 0.0;
      for (var i = 0; i < m.rows; i++) {
        sum += m.data[i][i];
      }
      return NumberValue(sum);
    }),
    'det': _onMatrix(square: true, (m) => NumberValue(la.determinant(m.data))),
    'transpose': _onMatrix((m) => MatrixValue(la.transpose(m.data))),
    'eigenvalues': _onMatrix(square: true, (m) {
      final values = la.eigenvalues(m.data);
      if (values == null) domainError('Eigenvalues did not converge');
      return ListValue([
        for (final (re, im) in values)
          im == 0 ? NumberValue(re) : ComplexValue(re, im),
      ]);
    }),
  };

  static NativeFunction _onMatrix(
    Value Function(MatrixValue) f, {
    bool square = false,
  }) => NativeFunction(1, (args, _) => f(matrixArg(args[0], square: square)));
}
