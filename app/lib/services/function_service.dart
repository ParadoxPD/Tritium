import 'package:app/core/engine.dart';
import 'package:app/core/engine_result.dart';
import 'package:app/core/eval_context.dart';
import 'package:app/core/eval_types.dart';
import 'package:app/models/custom_function.dart';
import 'package:app/repositories/function_repository.dart';
import 'package:flutter/foundation.dart';

/// The user's functions: stored, validated and made available to the engine,
/// so `f(2)` works in any expression.
class FunctionService extends ChangeNotifier {
  static final _identifier = RegExp(r'^[a-zA-Z_][a-zA-Z0-9_]*$');

  final FunctionRepository _repo;
  final EvaluationEngine _engine;
  List<CustomFunction> _functions = [];

  FunctionService(this._repo, this._engine);

  List<CustomFunction> get currentFunctions => List.unmodifiable(_functions);

  Future<void> restore() async => _apply(await _repo.load());

  Future<void> setFunctions(List<CustomFunction> list) {
    _apply(list);
    return _repo.save(_functions);
  }

  void _apply(List<CustomFunction> list) {
    _functions = [...list];
    _engine.setUserFunctions({
      for (final f in _functions) f.name: UserFunction(f.parameters, f.formula),
    });
    notifyListeners();
  }

  Future<void> deleteFunction(int index) =>
      setFunctions([..._functions]..removeAt(index));

  bool isDefined(String name) => _functions.any((f) => f.name == name);

  CustomFunction? getFunction(String name) =>
      _functions.where((f) => f.name == name).firstOrNull;

  /// Why [name] cannot be used for a function or parameter; null if it can.
  String? nameError(String name) {
    if (!_identifier.hasMatch(name)) {
      return 'Use letters, numbers and underscores, starting with a letter';
    }
    if (_engine.isReservedName(name)) return '"$name" is built in';
    return null;
  }

  /// Why [formula] cannot be saved; null if it can.
  ///
  /// Only mistakes in the formula itself count. `1/(x-1)` is valid even though
  /// it has no value for the x used to try it out.
  String? getValidationError(String formula, List<String> parameters) {
    final result = _engine.evaluate(
      formula,
      EvalContext(
        variables: {for (final p in parameters) p: const NumberValue(1)},
      ),
      updateAns: false,
    );
    return switch (result) {
      EngineError(:final type, :final message) when !type.dependsOnValues =>
        message,
      _ => null,
    };
  }

  /// Calls the function [name] with [args].
  EngineResult evaluateFunction(
    String name,
    List<Value> args, {
    AngleMode angleMode = AngleMode.radians,
  }) {
    final names = [for (var i = 0; i < args.length; i++) 'arg_$i'];
    return _engine.evaluate(
      '$name(${names.join(', ')})',
      EvalContext(
        variables: Map.fromIterables(names, args),
        angleMode: angleMode,
      ),
      updateAns: false,
    );
  }
}
