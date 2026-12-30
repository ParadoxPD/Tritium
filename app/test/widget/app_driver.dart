import 'package:app/main.dart';
import 'package:app/models/app_settings.dart';
import 'package:app/pages/page_info.dart';
import 'package:app/core/logging_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const phone = Size(390, 844);
const tabletLandscape = Size(1180, 820);

/// Drives the real app the way a user does. Layout overflows fail the test by
/// themselves, because Flutter reports them as errors.
class AppDriver {
  final WidgetTester tester;

  const AppDriver(this.tester);

  static Future<AppDriver> start(
    WidgetTester tester, {
    Size size = tabletLandscape,
    AppSettings settings = const AppSettings(),
    Map<String, Object> saved = const {},
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({
      'app_settings_v1': settings.toJson(),
      'has_seen_onboarding_v1': true,
      ...saved,
    });
    final app = await createApp();
    await tester.pumpWidget(app);
    LoggerService().configure(debug: false, errors: false);
    await tester.pumpAndSettle();
    return AppDriver(tester);
  }

  /// Opens a main page through the rail, the bottom bar or its "More" sheet.
  Future<void> open(CalculatorPageId page) async {
    final inNavigation = find.descendant(
      of: find.byWidgetPredicate(
        (w) => w is NavigationRail || w is BottomNavigationBar,
      ),
      matching: find.text(page.label),
    );
    if (inNavigation.evaluate().isEmpty) {
      await tap(find.text('More'));
      await tap(find.widgetWithText(ListTile, page.label));
    } else {
      await tap(inNavigation);
    }
  }

  Future<void> tap(Finder finder) async {
    await tester.ensureVisible(finder.first);
    await tester.pumpAndSettle();
    await tester.tap(finder.first);
    await tester.pumpAndSettle();
  }

  Future<void> tapText(String text) => tap(find.text(text));

  Future<void> tapTooltip(String text) => tap(find.byTooltip(text));

  /// Presses calculator keys, separated by spaces.
  Future<void> keys(String labels) async {
    for (final label in labels.split(' ')) {
      await tap(find.byKey(ValueKey('key $label')));
    }
  }

  Finder field(String label) => find.byWidgetPredicate(
    (w) => w is TextField && w.decoration?.labelText == label,
  );

  Future<void> enter(String label, String text) async {
    await tester.ensureVisible(field(label).first);
    await tester.enterText(field(label).first, text);
    await tester.pumpAndSettle();
  }

  /// Picks [option] in the dropdown [finder] points to.
  Future<void> choose(Finder finder, String option) async {
    await tap(finder);
    await tester.tap(find.text(option).last);
    await tester.pumpAndSettle();
  }

  Future<void> back() async {
    await tester.pageBack();
    await tester.pumpAndSettle();
  }

  /// Text of the widget with the given [ValueKey].
  String text(String key) =>
      switch (tester.widget(find.byKey(ValueKey(key)).first)) {
        Text(:final data) => data!,
        SelectableText(:final data) => data!,
        TextField(:final controller) => controller!.text,
        final other => throw StateError('$key is a $other'),
      };

  void sees(String text) => expect(find.textContaining(text), findsWidgets);

  void doesNotSee(String text) =>
      expect(find.textContaining(text), findsNothing);
}
