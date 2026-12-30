import 'package:app/models/app_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_driver.dart';

void main() {
  const search = 'Search pages and tools';

  testWidgets('shows saved tools, searches, and opens tools and pages', (
    tester,
  ) async {
    final app = await AppDriver.start(
      tester,
      saved: {
        'quick_access_favorites': ['health.bmi', 'a.removed.tool'],
        'quick_access_recent': ['finance.tip'],
      },
    );
    await app.tapTooltip('Quick Access');
    for (final text in ['Favorites', 'BMI', 'Recent', 'Tip & Split']) {
      app.sees(text);
    }
    // Every common tool exists.
    expect(find.byType(ActionChip), findsNWidgets(4 + 2 + 6 + 8));

    await app.enter(search, 'circle');
    await app.tap(find.widgetWithText(ActionChip, 'Circle'));
    app.sees('Radius');
    await app.back();

    await app.tapTooltip('Quick Access');
    expect(find.widgetWithText(ActionChip, 'Circle'), findsNWidgets(2));
    await app.enter(search, 'matrix');
    await app.tap(find.widgetWithText(ActionChip, 'Matrix'));
    app.sees('Matrix A');
  });

  testWidgets('swiping up on the bottom bar opens it on any page', (
    tester,
  ) async {
    final app = await AppDriver.start(tester, size: phone);
    final bar = find.byType(BottomNavigationBar);
    await app.open(CalculatorPageId.modulo);
    await tester.fling(bar, const Offset(0, 40), 800);
    await tester.pumpAndSettle();
    app.doesNotSee('Quick Access');
    await tester.fling(bar, const Offset(0, -120), 800);
    await tester.pumpAndSettle();
    app.sees('Quick Access');
    await app.enter(search, 'zzz');
    app.sees('Nothing found');
  });

  testWidgets('leaves out hidden pages, which cannot be opened', (
    tester,
  ) async {
    final app = await AppDriver.start(
      tester,
      settings: AppSettings(
        pages: PageManagementPreferences.defaults().copyWith(
          hiddenPages: {CalculatorPageId.matrix},
        ),
      ),
    );
    await app.tapTooltip('Quick Access');
    expect(find.widgetWithText(ActionChip, 'Modulo'), findsOneWidget);
    expect(find.widgetWithText(ActionChip, 'Matrix'), findsNothing);
  });
}
