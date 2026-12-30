import 'package:app/core/engine.dart';
import 'package:app/core/math/linear_algebra.dart' as la;
import 'package:app/models/app_settings.dart';
import 'package:app/services/app_settings_service.dart';
import 'package:app/services/random_generator_service.dart';
import 'package:app/state/calculator_state.dart';
import 'package:app/tools/tool_catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widget/app_driver.dart';

void main() {
  test('LU decomposition pivots around zero pivots so PA = LU', () {
    final a = [
      [0.0, 1.0],
      [1.0, 0.0],
    ];
    final lu = la.luDecomposition(a);
    expect(lu, isNotNull);
    final pa = la.multiply(lu!.p, a);
    final prod = la.multiply(lu.l, lu.u);
    for (var r = 0; r < 2; r++) {
      for (var c = 0; c < 2; c++) {
        expect(pa[r][c], closeTo(prod[r][c], 1e-12));
      }
    }
    expect(
      la.luDecomposition([
        [1.0, 2.0],
        [2.0, 4.0],
      ]),
      isNull,
    );
  });

  test('password tool generates multiple and pronounceable passwords', () {
    final service = RandomGeneratorService();
    final pronounceable = service.generatePronounceablePassword(
      length: 12,
      digits: true,
    );
    expect(pronounceable.length, 12);
    expect(RegExp(r'^[A-Z][a-z]+[0-9]{2}$').hasMatch(pronounceable), isTrue);

    final tool = allTools.firstWhere((t) => t.id.endsWith('password'));
    final multi = tool.run(['10', 'Yes', 'Yes', 'Yes', 'No', 'No', '3', 'Yes']);
    final lines = (multi['Passwords'] as String).split('\n');
    expect(lines.length, 3);
    expect(lines.every((p) => p.length == 10), isTrue);
  });

  test('BMI tool includes Deurenberg body fat and pediatric note', () {
    final tool = allTools.firstWhere((t) => t.id.endsWith('bmi'));
    final adult = tool.run(['Metric (kg, cm)', '70', '175', 'Male', '30']);
    expect(adult['Est. body fat (Deurenberg)'], isA<String>());
    expect(adult['Category'], 'Normal');

    final youth = tool.run(['Metric (kg, cm)', '50', '160', 'Female', '14']);
    expect(youth['Category'], contains('pediatric'));
  });

  test('boolean tool outputs Karnaugh map and simplified SOP', () {
    final tool = allTools.firstWhere((t) => t.id.endsWith('boolean_expr'));
    final simplified = tool.run(['(A & B) | (A & !B)']);
    expect(simplified['Simplified SOP'], 'A');
    expect(
      simplified['Karnaugh Map (A\\BC)'],
      contains('A=1:   1   1   1   1'),
    );
  });

  test(
    'favorite history entries persist across CalculatorState reloads',
    () async {
      SharedPreferences.setMockInitialValues({});
      final engine = EvaluationEngine();
      final settings = AppSettingsService();
      final first = CalculatorState(engine, settings);
      await Future<void>.delayed(Duration.zero);
      first.insertAtCursor('2+2');
      first.evaluate();
      final entry = first.history.first;
      first.toggleHistoryFavorite(entry);
      expect(first.isHistoryFavorite(entry), isTrue);
      await Future<void>.delayed(Duration.zero);

      final second = CalculatorState(engine, settings);
      await Future<void>.delayed(Duration.zero);
      expect(second.isHistoryFavorite(entry), isTrue);
      await second.removeHistoryEntry(entry);
      expect(second.history, isEmpty);
      expect(second.isHistoryFavorite(entry), isFalse);
    },
  );

  testWidgets('graph plotter adds and removes extra functions', (tester) async {
    final app = await AppDriver.start(tester);
    await app.open(CalculatorPageId.tools);
    await app.tapTooltip('Graph Plotter');
    await app.tapText('Add function');
    expect(find.text('h(x)'), findsOneWidget);
    await app.enter('h(x)', 'x/2');
    await app.tapTooltip('Remove h(x)');
    expect(find.text('h(x)'), findsNothing);
  });

  testWidgets('stopwatch page adds and removes extra countdown timers', (
    tester,
  ) async {
    final app = await AppDriver.start(tester);
    await app.open(CalculatorPageId.tools);
    await app.tapTooltip('Stopwatch & Timer');
    await app.tapText('Add timer');
    expect(find.byKey(const ValueKey('timer display 2')), findsOneWidget);
    await app.tapText('Remove');
    expect(find.byKey(const ValueKey('timer display 2')), findsNothing);
  });

  testWidgets('welcome tour shows automatically on first launch', (
    tester,
  ) async {
    final app = await AppDriver.start(
      tester,
      saved: const {'has_seen_onboarding_v1': false},
    );
    await tester.pumpAndSettle();
    app.sees('1/3  Scientific & Casio Modes');
    await app.tapText('Next');
    await app.tapText('Next');
    await app.tapText('Done');
    expect(find.byType(AlertDialog), findsNothing);
  });
}
