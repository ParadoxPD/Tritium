import 'package:app/core/engine/library/core_math_module.dart';
import 'package:app/core/engine/library/finance_module.dart';
import 'package:app/core/engine/library/geometry_module.dart';
import 'package:app/core/engine/library/library_module.dart';
import 'package:app/core/engine/library/matrix_module.dart';
import 'package:app/core/engine/library/modulo_module.dart';
import 'package:app/core/engine/library/vector_module.dart';
import 'package:app/core/eval_types.dart';

/// Every built-in function and constant, collected from the modules.
abstract final class StandardLibrary {
  static final List<LibraryModule> _modules = [
    CoreMathModule(),
    MatrixMathModule(),
    VectorModule(),
    ModuloMathModule(),
    GeometryModule(),
    FinanceModule(),
  ];

  static final Map<String, NativeFunction> allFunctions = {
    for (final module in _modules) ...module.functions,
  };

  static final Map<String, Value> allConstants = {
    for (final module in _modules) ...module.constants,
  };
}
