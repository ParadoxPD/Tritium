import 'package:app/models/app_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_driver.dart';

void main() {
  testWidgets('stopwatch records laps and countdown timer runs', (
    tester,
  ) async {
    final app = await AppDriver.start(tester);
    await app.open(CalculatorPageId.tools);
    await app.tapTooltip('Stopwatch & Timer');
    app.sees('Stopwatch');
    app.sees('Countdown Timer');

    await app.tapText('Start');
    await tester.pump(const Duration(milliseconds: 250));
    await app.tapText('Lap');
    app.sees('Lap 1');
    await app.tapText('Reset');
    expect(find.text('Lap 1'), findsNothing);

    await tester.enterText(find.widgetWithText(TextField, 'Minutes'), '0');
    await tester.enterText(find.widgetWithText(TextField, 'Seconds'), '1');
    await tester.pumpAndSettle();
    await app.tapText('Start timer');
    await tester.pump(const Duration(milliseconds: 1200));
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('timer display'))).data,
      '00:00.0',
    );
  });
}
