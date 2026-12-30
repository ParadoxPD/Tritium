import 'package:app/core/eval_context.dart';
import 'package:app/models/app_settings.dart';
import 'package:app/models/custom_function.dart';
import 'package:app/services/function_service.dart';
import 'package:app/widgets/common.dart';
import 'package:app/widgets/function_graph.dart';
import 'package:flutter/gestures.dart';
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

    /// Where the plot area starts inside the graph, after the y labels.
    const labelWidth = 46.0;

    Rect plot(WidgetTester tester) {
      final box = tester.getRect(find.byType(FunctionGraph));
      return Rect.fromLTRB(
        box.left + labelWidth,
        box.top,
        box.right,
        box.bottom - 24,
      );
    }

    testWidgets('a finger drags the tracer and does not scroll the page', (
      tester,
    ) async {
      final app = await open(
        tester,
        CalculatorPageId.tools,
        'Graph Plotter',
        size: phone,
      );
      await app.enter('f(x)', 'x^2');
      await app.enter('g(x)', 'ln(x)');
      await tester.ensureVisible(find.byType(FunctionGraph));
      await tester.pumpAndSettle();
      final tracer = find.byKey(const ValueKey('graph tracer'));
      expect(tracer, findsNothing);
      final area = plot(tester);
      final finger = await tester.startGesture(
        area.center + Offset(area.width / 4, 0),
      );
      await tester.pump();
      app.sees('x = 5');
      app.sees('f(x) = 25');
      app.sees('g(x) = 1.60944');
      await finger.moveTo(area.center + Offset(-area.width / 4, 60));
      await tester.pump();
      app.sees('x = -5');
      app.sees('g(x) = undefined');
      expect(plot(tester), area, reason: 'the page must not scroll');
      expect(app.text('graph range'), 'x from -10 to 10');
      await finger.up();
      await tester.pump();
      expect(tracer, findsOneWidget);
    });

    testWidgets('the tracer snaps to roots', (tester) async {
      final app = await open(tester, CalculatorPageId.tools, 'Graph Plotter');
      await app.enter('f(x)', 'x^2-2');
      final area = plot(tester);
      final root = area.center.dx + 1.41421356 / 20 * area.width;
      await tester.tapAt(Offset(root + 4, area.center.dy));
      await tester.pump();
      app.sees('x = 1.41421');
    });

    testWidgets('two fingers zoom and move', (tester) async {
      final app = await open(tester, CalculatorPageId.tools, 'Graph Plotter');
      final center = plot(tester).center;
      final a = await tester.startGesture(center - const Offset(40, 0));
      final b = await tester.startGesture(center + const Offset(40, 0));
      for (var i = 1; i <= 4; i++) {
        await a.moveTo(center - Offset(40.0 + 10 * i, 0));
        await b.moveTo(center + Offset(40.0 + 10 * i, 0));
        await tester.pump();
      }
      final zoomed = app.text('graph range');
      expect(zoomed, isNot('x from -10 to 10'));
      final right = double.parse(zoomed.split(' ').last);
      expect(right, inInclusiveRange(4, 8));
      final traced = find.textContaining('x = ').evaluate().length;
      await b.up();
      await a.moveTo(center - const Offset(150, 0));
      await tester.pump();
      expect(find.textContaining('x = ').evaluate().length, traced);
      expect(app.text('graph range'), zoomed);
      await a.up();
    });

    testWidgets('a mouse traces, zooms with its wheel and drags the view', (
      tester,
    ) async {
      final app = await open(tester, CalculatorPageId.tools, 'Graph Plotter');
      await app.enter('f(x)', 'x');
      final area = plot(tester);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(area.center + Offset(area.width / 4, 0));
      await tester.pump();
      app.sees('f(x) = 5');
      await tester.sendEventToBinding(
        PointerScrollEvent(
          position: area.center,
          scrollDelta: const Offset(0, -200),
        ),
      );
      await tester.pump();
      expect(app.text('graph range'), isNot('x from -10 to 10'));
      await app.tapTooltip('Reset view');
      await mouse.moveTo(area.center);
      await mouse.down(area.center);
      await mouse.moveTo(area.center + Offset(area.width / 4, 0));
      await tester.pump();
      expect(app.text('graph range'), 'x from -15 to 5');
      await mouse.up();
    });

    testWidgets('fits the height and survives extreme functions', (
      tester,
    ) async {
      final app = await open(tester, CalculatorPageId.tools, 'Graph Plotter');
      for (final f in ['x^2+500', 'tan(x)', '10^(x^2)', '7', '1/0', 'x!']) {
        await app.enter('f(x)', f);
        await app.tapTooltip('Fit height');
        for (var i = 0; i < 5; i++) {
          await app.tapTooltip('Zoom out');
        }
        await app.tapTooltip('Fit height');
        for (var i = 0; i < 30; i++) {
          await app.tapTooltip('Zoom in');
        }
        await app.tapTooltip('Reset view');
        expect(tester.takeException(), isNull, reason: f);
      }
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
      // In degrees, sin(x) starts on -360..360 so the full wave is visible.
      expect(app.text('graph range'), 'x from -360 to 360');
      expect(
        find.descendant(
          of: find.byType(ResultCard),
          matching: find.textContaining('-180, 0, 180'),
        ),
        findsOneWidget,
      );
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
