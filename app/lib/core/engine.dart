import 'package:app/core/engine/binder/binder.dart';
import 'package:app/core/engine/binder/bound_ast.dart';
import 'package:app/core/engine/evaluator/evaluator.dart';
import 'package:app/core/engine/evaluator/runtime_errors.dart';
import 'package:app/core/engine/parser/parser.dart';
import 'package:app/core/engine/parser/tokenizer.dart';
import 'package:app/core/engine/trace.dart';
import 'package:app/core/engine_result.dart';
import 'package:app/core/eval_context.dart';
import 'package:app/core/eval_types.dart';
import 'package:app/services/logging_service.dart';

/// A function defined by the user, e.g. `f(x) = x^2 + 1`.
class UserFunction {
  final List<String> parameters;
  final String formula;

  const UserFunction(this.parameters, this.formula);
}

/// The public API of the calculation engine; the UI uses only this class.
///
/// Each evaluation runs `Tokenizer -> Parser -> Binder -> Evaluator`. The
/// engine keeps the state that outlives one evaluation: memory variables,
/// `Ans` and user-defined functions. [evaluate] never throws.
class EvaluationEngine {
  /// Deepest allowed nesting of user functions; stops `f(x) = f(x)`.
  static const _maxCallDepth = 50;

  final Binder _binder = Binder();
  late final Evaluator _evaluator = Evaluator(callUserFunction: _callUser);
  final Map<String, UserFunction> _userFunctions = {};
  final LoggerService _logger = LoggerService();
  int _callDepth = 0;

  /// Set to record a [lastTrace] for every evaluation, at some cost in speed.
  bool traceEnabled = false;

  /// How the last traced evaluation was read and computed.
  EvaluationTrace? get lastTrace => _trace;
  EvaluationTrace? _trace;

  /// Evaluates [input], as typed by the user.
  ///
  /// Blank input evaluates to 0. Pass [updateAns] as false for evaluations the
  /// user did not ask for, such as reading memory or filling a table.
  EngineResult evaluate(
    String input,
    EvalContext context, {
    bool updateAns = true,
  }) {
    _trace = traceEnabled ? EvaluationTrace() : null;
    _evaluator.onStep = _trace?.addStep;
    if (input.trim().isEmpty) {
      return EngineSuccess(const NumberValue(0), context);
    }
    try {
      final value = _run(input, context);
      if (updateAns) _evaluator.setVariable('Ans', value);
      return EngineSuccess(value, context);
    } on EngineError catch (e) {
      _logger.debug('Engine error: $e');
      return e;
    } on RuntimeError catch (e) {
      _logger.debug('Runtime error: $e');
      return e.toEngineError();
    } on StackOverflowError {
      return const EngineError(
        ErrorType.recursionLimit,
        'Expression is nested too deeply',
      );
    } catch (e, st) {
      _logger.error('Unexpected engine failure', e, st);
      return const EngineError(
        ErrorType.unknown,
        'Unexpected evaluation failure',
        hint: 'Please check the expression and try again.',
      );
    } finally {
      _callDepth = 0;
    }
  }

  Value _run(String input, EvalContext context) {
    final locals = context.variables;
    bool isFunction(String name) =>
        _binder.isFunction(name) || _userFunctions.containsKey(name);
    // Parameters hide functions, and functions hide memory variables.
    bool isVariable(String name) =>
        locals.containsKey(name) ||
        (!isFunction(name) &&
            (_binder.isVariable(name) || Tokenizer.isMemoryName(name)));

    final tokens = Tokenizer(
      input,
      isVariable: isVariable,
      isFunction: isFunction,
    ).tokenize();
    final bound = _binder.bind(
      Parser(tokens, isVariable: isVariable).parse(),
      locals: locals,
      userFunctions: _userFunctions.keys,
    );
    if (_callDepth == 0) _trace?.setTree(bound);
    final value = _evaluator.evaluate(bound, context);
    if (bound is BoundLetStatement) {
      _binder.defineVariable(bound.name, value.type());
    }
    return value;
  }

  Value _callUser(String name, List<Value> args, EvalContext context) {
    final function = _userFunctions[name];
    if (function == null) {
      throw RuntimeError(
        message: 'Unknown function: $name',
        type: ErrorType.undefinedFunction,
      );
    }
    if (args.length != function.parameters.length) {
      throw RuntimeError(
        message:
            '$name expects ${function.parameters.length} arguments, '
            'got ${args.length}',
        type: ErrorType.wrongArgumentCount,
      );
    }
    if (++_callDepth > _maxCallDepth) {
      throw RuntimeError(
        message: '$name calls itself too many times',
        type: ErrorType.recursionLimit,
      );
    }
    final locals = Map.fromIterables(function.parameters, args);
    final value = _run(function.formula, context.copyWith(variables: locals));
    _callDepth--;
    return value;
  }

  // --- Variables ------------------------------------------------------------

  /// Stores [value] under [name], e.g. in memory `A`.
  void setVariable(String name, Value value) {
    _binder.defineVariable(name, value.type());
    _evaluator.setVariable(name, value);
  }

  Value? getVariable(String name) => _evaluator.getVariable(name);

  /// Removes user variables and resets `Ans`; constants are kept.
  void clearVariables() {
    _binder.clearVariables();
    _evaluator.clearUserVariables();
  }

  // --- Functions ------------------------------------------------------------

  /// Whether [name] is a built-in function or constant and cannot be redefined.
  bool isReservedName(String name) => _binder.isReserved(name);

  /// Replaces all user-defined functions. Reserved names are ignored.
  void setUserFunctions(Map<String, UserFunction> functions) {
    _userFunctions
      ..clear()
      ..addAll(functions)
      ..removeWhere((name, _) => isReservedName(name));
  }
}
