import 'package:app/models/app_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_driver.dart';

void main() {
  testWidgets('quick access opens from the rail, searches and opens a tool', (
    tester,
  ) async {
    final app = await AppDriver.start(
      tester,
      saved: {
        'quick_access_favorites': ['health.bmi'],
        'quick_access_recent': ['finance.tip'],
      },
    );
    await app.tapTooltip('Quick Access');
    app.sees('Quick Access');
    app.sees('Favorites');
    app.sees('BMI');
    app.sees('Recent');
    app.sees('Tip & Split');

    await tester.enterText(
      find.byKey(const ValueKey('quick access search')),
      'circle',
    );
    await tester.pumpAndSettle();
    app.sees('Circle');
    await app.tapText('Circle');
    app.sees('Radius');
    await app.back();

    // Opening a page from the sheet switches to it.
    await app.tapTooltip('Quick Access');
    await tester.enterText(
      find.byKey(const ValueKey('quick access search')),
      'matrix',
    );
    await tester.pumpAndSettle();
    await app.tap(find.widgetWithText(ActionChip, 'Matrix'));
    app.sees('Matrix A');
  });

  testWidgets('swiping up on the bottom bar opens quick access from any page', (
    tester,
  ) async {
    final app = await AppDriver.start(tester, size: phone);
    await app.open(CalculatorPageId.modulo);
    await tester.fling(
      find.byType(BottomNavigationBar),
      const Offset(0, -120),
      800,
    );
    await tester.pumpAndSettle();
    app.sees('Quick Access');

    await tester.enterText(
      find.byKey(const ValueKey('quick access search')),
      'zzznomatch',
    );
    await tester.pumpAndSettle();
    app.sees('No calculators found');
  });
}
