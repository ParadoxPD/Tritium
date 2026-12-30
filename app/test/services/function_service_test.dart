import 'package:app/core/engine.dart';
import 'package:app/core/engine_result.dart';
import 'package:app/core/eval_context.dart';
import 'package:app/core/eval_types.dart';
import 'package:app/models/custom_function.dart';
import 'package:app/repositories/function_repository.dart';
import 'package:app/services/function_service.dart';
import 'package:app/services/logging_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  LoggerService().configure(debug: false, errors: false);
  late EvaluationEngine engine;
  late FunctionService service;

  final area = CustomFunction(
    name: 'area',
    parameters: ['w', 'h'],
    formula: 'w * h',
  );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    engine = EvaluationEngine();
    service = FunctionService(FunctionRepository(), engine);
  });

  String evaluate(String input) =>
      switch (engine.evaluate(input, const EvalContext())) {
        EngineSuccess(:final value) => value.toDisplayString(),
        EngineError() => 'error',
      };

  test('makes functions available in every expression', () async {
    expect(evaluate('area(2, 3)'), 'error');
    await service.setFunctions([area]);
    expect(evaluate('area(2, 3) + 1'), '7');
    expect(service.isDefined('area'), isTrue);
    expect(service.getFunction('area')?.formula, 'w * h');
    expect(service.getFunction('other'), isNull);
    await service.deleteFunction(0);
    expect(evaluate('area(2, 3)'), 'error');
  });

  test('restores saved functions and notifies listeners', () async {
    await service.setFunctions([area]);
    final other = EvaluationEngine();
    final restarted = FunctionService(FunctionRepository(), other);
    var notified = 0;
    restarted.addListener(() => notified++);
    await restarted.restore();
    expect(restarted.currentFunctions.single.name, 'area');
    expect(notified, 1);
  });

  test('checks names', () {
    for (final name in ['', '2x', 'a b', 'a-b', 'sin', 'e']) {
      expect(service.nameError(name), isNotNull, reason: name);
    }
    for (final name in ['f', 'myFunc_2', '_x']) {
      expect(service.nameError(name), isNull, reason: name);
    }
  });

  test('rejects wrong formulas but not awkward sample values', () {
    expect(service.getValidationError('x + 1', ['x']), isNull);
    expect(service.getValidationError('1/(x-1)', ['x']), isNull);
    expect(service.getValidationError('x +', ['x']), isNotNull);
    expect(service.getValidationError('x + unknown', ['x']), isNotNull);
  });

  test('evaluates with an angle unit, without touching Ans', () async {
    await service.setFunctions([
      CustomFunction(name: 'wave', parameters: ['t'], formula: 'sin(t)'),
      CustomFunction(name: 'inv', parameters: ['t'], formula: '1/t'),
    ]);
    engine.evaluate('42', const EvalContext());
    final result = service.evaluateFunction('wave', [
      const NumberValue(90),
    ], angleMode: AngleMode.degrees);
    expect((result as EngineSuccess).value.toDouble(), closeTo(1, 1e-12));
    expect(engine.getVariable('Ans')?.toDisplayString(), '42');
    expect(
      service.evaluateFunction('inv', [const NumberValue(0)]),
      isA<EngineError>(),
    );
    expect(service.evaluateFunction('wave', []), isA<EngineError>());
  });

  test('reports endless recursion instead of crashing', () async {
    await service.setFunctions([
      CustomFunction(name: 'loop', parameters: ['x'], formula: 'loop(x)'),
    ]);
    expect(evaluate('loop(1)'), 'error');
  });

  test('ignores unreadable saved data', () async {
    for (final key in ['custom_functions', 'functions', 'user_functions']) {
      SharedPreferences.setMockInitialValues({key: 'not json'});
      await service.restore();
      expect(service.currentFunctions, isEmpty);
    }
  });
}
