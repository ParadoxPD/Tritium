import 'package:app/models/app_settings.dart';
import 'package:app/pages/equation_page.dart';
import 'package:app/pages/statistics_page.dart';
import 'package:app/pages/table_page.dart';
import 'package:app/pages/tool_page.dart';
import 'package:app/pages/vector_page.dart';
import 'package:app/tools/tool_catalog.dart';
import 'package:app/widgets/scientific_calculator_page/calculator_display.dart';
import 'package:app/widgets/scientific_calculator_page/calculator_keypad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_driver.dart';

const _sizes = {
  'small phone': Size(320, 568),
  'phone': phone,
  'phone, landscape': Size(844, 390),
  'small tablet': Size(600, 960),
  'small tablet, landscape': Size(960, 600),
  'tablet': Size(820, 1180),
  'tablet, landscape': tabletLandscape,
  'large tablet': Size(1024, 1366),
  'large tablet, landscape': Size(1366, 1024),
  'split screen': Size(507, 1024),
};

const _largeText = AppSettings(
  display: DisplayPreferences(fontScale: 1.4, buttonScale: 1.3),
  accessibility: AccessibilityPreferences(largeText: true),
);

void main() {
  for (final MapEntry(key: name, value: size) in _sizes.entries) {
    group(name, () {
      for (final (label, settings) in [
        ('normal text', const AppSettings()),
        ('large text', _largeText),
      ]) {
        testWidgets('every page fits, $label', (tester) async {
          final app = await AppDriver.start(
            tester,
            size: size,
            settings: settings,
          );
          for (final page in CalculatorPageId.values) {
            await app.open(page);
            expect(tester.takeException(), isNull, reason: page.name);
          }
        });

        testWidgets('every mode page fits, $label', (tester) async {
          await AppDriver.start(tester, size: size, settings: settings);
          final navigator = tester.state<NavigatorState>(
            find.byType(Navigator).first,
          );
          for (final page in [
            const EquationPage(),
            const StatisticsPage(),
            const TablePage(),
            const VectorPage(),
            ToolPage(tool: allTools.firstWhere((t) => t.id == 'finance.loan')),
          ]) {
            navigator.push(MaterialPageRoute<void>(builder: (_) => page));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: '$page');
            navigator.pop();
            await tester.pumpAndSettle();
          }
        });
      }

      testWidgets('the scientific keypad is usable', (tester) async {
        final app = await AppDriver.start(tester, size: size);
        await app.keys('Sci');
        await app.keys('7 + 8 =');
        expect(app.text('result'), '15');
        final key = tester.getSize(find.byKey(const ValueKey('key 7')));
        expect(key.width, greaterThanOrEqualTo(36));
        expect(key.height, greaterThanOrEqualTo(30));
        expect(key.width, lessThan(160)); // Not stretched on tablets.
      });
    });
  }

  testWidgets('navigation moves to the side on tablets', (tester) async {
    await AppDriver.start(tester, size: phone);
    expect(find.byType(BottomNavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    tester.view.physicalSize = tabletLandscape;
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(BottomNavigationBar), findsNothing);
  });

  testWidgets('rotating keeps the input and rearranges the page', (
    tester,
  ) async {
    final app = await AppDriver.start(tester, size: const Size(820, 1180));
    await app.keys('1 2 +');
    Rect display() => tester.getRect(find.byType(CalculatorDisplay));
    Rect keypad() => tester.getRect(find.byType(CalculatorKeypad));
    expect(keypad().top, greaterThanOrEqualTo(display().bottom));

    tester.view.physicalSize = const Size(1180, 820);
    await tester.pumpAndSettle();
    expect(keypad().left, greaterThanOrEqualTo(display().right));
    await app.keys('3 =');
    expect(app.text('result'), '15');
  });

  testWidgets('forms use two columns only where they fit', (tester) async {
    final app = await AppDriver.start(tester);
    await app.open(CalculatorPageId.matrix);
    double left(String text) => tester.getTopLeft(find.text(text)).dx;
    expect(left('Operations'), greaterThan(left('Matrix A') + 200));
    tester.view.physicalSize = phone;
    await tester.pumpAndSettle();
    await app.tap(find.text('Operations'));
    expect(left('Operations'), left('Matrix A'));
  });

  testWidgets('system font size and app font size multiply', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final app = await AppDriver.start(tester, size: phone);
    final context = tester.element(find.byType(CalculatorKeypad));
    expect(MediaQuery.textScalerOf(context).scale(10), closeTo(13, 0.01));
    for (final page in CalculatorPageId.values) {
      await app.open(page);
    }
  });
}
