import 'package:app/core/eval_context.dart';
import 'package:app/models/app_settings.dart';
import 'package:app/models/custom_function.dart';
import 'package:app/services/function_service.dart';
import 'package:app/widgets/function_graph.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'app_driver.dart';

/// Pages opened from the title bar of a main page.
void main() {
  Future<AppDriver> open(
    WidgetTester tester,
    CalculatorPageId page,
    String tooltip, {
    Size size = tabletLandscape,
    AppSettings settings = const AppSettings(),
    Map<String, Object> saved = const {},
  }) async {
    final app = await AppDriver.start(
      tester,
      size: size,
      settings: settings,
      saved: saved,
    );
    await app.open(page);
    await app.tapTooltip(tooltip);
    return app;
  }

  for (final (page, tooltip) in [
    (CalculatorPageId.tools, 'Graph Plotter'),
    (CalculatorPageId.tools, 'Stopwatch & Timer'),
    (CalculatorPageId.settings, 'Help & Guide'),
  ]) {
    testWidgets('$tooltip fits small screens and large text, and closes', (
      tester,
    ) async {
      final app = await open(
        tester,
        page,
        tooltip,
        size: const Size(320, 568),
        settings: const AppSettings(
          display: DisplayPreferences(fontScale: 1.5),
        ),
      );
      app.sees(tooltip);
      await app.back();
      expect(find.byTooltip(tooltip), findsOneWidget);
    });
  }

  group('graph plotter', () {
    testWidgets('finds roots and intersections, and moves the view', (
      tester,
    ) async {
      final app = await open(tester, CalculatorPageId.tools, 'Graph Plotter');
      expect(find.byType(FunctionGraph), findsOneWidget);
      await app.enter('f(x)', 'x^2-4');
      app.sees('-2, 2');
      await app.enter('g(x)', 'x-2');
      app.sees('f(x) = g(x) at x =');
      app.sees('-1, 2');
      await app.tapTooltip('Zoom in');
      expect(app.text('graph range'), 'x from -5 to 5');
      await app.tapTooltip('Move right');
      expect(app.text('graph range'), 'x from -2.5 to 7.5');
      await app.tapTooltip('Move left');
      await app.tapTooltip('Zoom out');
      await app.tapTooltip('Zoom out');
      expect(app.text('graph range'), 'x from -20 to 20');
      await app.tapTooltip('Reset view');
      expect(app.text('graph range'), 'x from -10 to 10');
      await app.enter('f(x)', 'sin(5x)');
      app.sees('…');
    });

    testWidgets('explains mistakes and accepts gaps', (tester) async {
      final app = await open(tester, CalculatorPageId.tools, 'Graph Plotter');
      await app.enter('f(x)', '2+*');
      final field = tester.widget<TextField>(app.field('f(x)'));
      expect(field.decoration!.errorText, isNotEmpty);
      app.doesNotSee('at x =');
      await app.enter('f(x)', '1/x');
      app.doesNotSee('at x =');
      await app.enter('g(x)', 'ln(x)');
      app.sees('f(x) = g(x) at x =');
      await app.enter('f(x)', '');
      await app.enter('g(x)', '');
      app.doesNotSee('at x =');
    });

    testWidgets('follows the angle unit and knows custom functions', (
      tester,
    ) async {
      final app = await AppDriver.start(
        tester,
        settings: const AppSettings(
          calculator: CalculatorPreferences(
            defaultAngleMode: AngleMode.degrees,
          ),
        ),
      );
      final element = tester.element(find.byType(Scaffold).first);
      await element.read<FunctionService>().setFunctions([
        CustomFunction(name: 'sq', parameters: ['t'], formula: 't^2-9'),
      ]);
      await app.open(CalculatorPageId.tools);
      await app.tapTooltip('Graph Plotter');
      // In degrees, sin(x) has only one root between -10 and 10.
      expect(find.text('0'), findsOneWidget);
      await app.enter('f(x)', 'sq(x)');
      app.sees('-3, 3');
    });
  });

  testWidgets('stopwatch and countdown timer', (tester) async {
    final sounds = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemSound.play') sounds.add(call.arguments);
        return null;
      },
    );
    final app = await open(tester, CalculatorPageId.tools, 'Stopwatch & Timer');
    // Stopwatches measure real time, which pump() does not advance.
    Future<void> wait(int milliseconds) async {
      await tester.runAsync(
        () => Future<void>.delayed(Duration(milliseconds: milliseconds)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }

    Future<void> press(String text) async {
      await tester.tap(find.text(text));
      await tester.pump();
    }

    await press('Start');
    await wait(120);
    expect(app.text('stopwatch display'), isNot('00:00.0'));
    await press('Lap');
    app.sees('Lap 1');
    await press('Pause');
    await press('Reset');
    app.doesNotSee('Lap 1');
    expect(app.text('stopwatch display'), '00:00.0');

    await app.enter('Minutes', 'x');
    await app.enter('Seconds', '1');
    expect(app.text('timer display'), '00:01.0');
    await press('Start timer');
    await wait(1100);
    expect(app.text('timer display'), '00:00.0');
    app.sees('Time is up');
    expect(sounds.where((s) => s == 'SystemSoundType.alert'), hasLength(1));
    await press('Reset timer');
    app.doesNotSee('Time is up');
    expect(app.text('timer display'), '00:01.0');
  });
}
