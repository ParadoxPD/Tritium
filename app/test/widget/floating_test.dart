import 'dart:io';

import 'package:app/main.dart';
import 'package:app/models/app_settings.dart';
import 'package:app/services/floating_window.dart';
import 'package:app/state/calculator_keys.dart';
import 'package:app/theme/theme_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_driver.dart';

void main() {
  /// Every call to Android, in order.
  late List<MethodCall> calls;
  var allowed = true;

  setUp(() {
    calls = [];
    allowed = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(FloatingWindow.channel, (call) async {
          calls.add(call);
          return call.method == 'open' ? allowed : null;
        });
  });

  List<String> names() => [for (final call in calls) call.method];

  Future<AppDriver> startWindow(
    WidgetTester tester, {
    Size size = const Size(264, 392),
    AppSettings settings = const AppSettings(),
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({
      'app_settings_v1': settings.toJson(),
      'selected_theme': 'nord',
      'ui_mode': 'scientific',
    });
    await tester.pumpWidget(await createApp(isFloating: true));
    await tester.pumpAndSettle();
    return AppDriver(tester);
  }

  group('window', () {
    testWidgets('calculates with every key', (tester) async {
      final app = await startWindow(tester);
      for (final key in floatingKeys) {
        await app.keys('AC ${key.label}');
        expect(tester.takeException(), isNull, reason: key.label);
      }
      await app.keys('AC 1 2 × ( 3 + 4 =');
      expect(app.text('expression'), '12×(3+4');
      expect(app.text('result'), '84');
      await app.keys('AC Ans ÷ 2 =');
      expect(app.text('result'), '42');
      await app.keys('AC 4 ! DEL ! =');
      expect(app.text('result'), '24');
      await tester.longPress(find.byKey(const ValueKey('key DEL')));
      await tester.pumpAndSettle();
      expect(app.text('expression'), '');
    });

    testWidgets('shows errors and offers no copy of them', (tester) async {
      final app = await startWindow(tester);
      await app.keys('1 ÷ 0 =');
      expect(app.text('result'), startsWith('Error'));
      expect(find.byKey(const ValueKey('Copy result')), findsNothing);
    });

    testWidgets('leaves the saved data of the app alone', (tester) async {
      final app = await startWindow(tester);
      final prefs = await SharedPreferences.getInstance();
      final before = {for (final k in prefs.getKeys()) k: prefs.get(k)};
      await app.keys('1 + 1 =');
      expect({for (final k in prefs.getKeys()) k: prefs.get(k)}, before);
    });

    testWidgets('title bar controls the window', (tester) async {
      final app = await startWindow(tester);
      await app.keys('6 × 7 =');
      for (final button in [
        'Copy result',
        'Collapse',
        'Open Tritium',
        'Close',
      ]) {
        await app.tap(find.byKey(ValueKey(button)));
      }
      expect(names(), ['copy', 'setCollapsed', 'openApp', 'close']);
      expect(calls[0].arguments, '42');
      expect(calls[1].arguments, isTrue);

      // Android makes the window as high as the bar.
      tester.view.physicalSize = const Size(264, FloatingWindow.barHeight);
      await tester.pumpAndSettle();
      expect(app.text('title'), '42');
      await app.tap(find.byKey(const ValueKey('Expand')));
      expect(calls.last.arguments, isFalse);
    });

    testWidgets('uses the theme of the app and follows changes', (
      tester,
    ) async {
      await startWindow(tester);
      ThemeProvider theme() =>
          tester.element(find.byType(Scrollable).first).read<ThemeProvider>();
      expect(theme().themeType, ThemeType.nord);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('selected_theme', 'dracula');
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        FloatingWindow.channel.name,
        const StandardMethodCodec().encodeMethodCall(
          const MethodCall('refresh'),
        ),
        (_) {},
      );
      await tester.pumpAndSettle();
      expect(theme().themeType, ThemeType.dracula);
    });

    testWidgets('gives feedback when the settings ask for it', (tester) async {
      final app = await startWindow(
        tester,
        settings: const AppSettings(
          input: InputPreferences(vibrationOnPress: true),
        ),
      );
      await app.keys('1');
      expect(names(), ['feedback']);
      expect(calls.single.arguments, {'vibrate': true, 'click': false});
    });

    for (final size in const [Size(264, 392), Size(264, 300), Size(200, 336)]) {
      testWidgets('fits $size with large text', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final app = await startWindow(tester, size: size);
        await app.keys('1 2 3 4 5 6 7 8 9 × 9 8 7 6 5 4 3 2 1 =');
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('app', () {
    testWidgets('opens the window', (tester) async {
      final app = await AppDriver.start(tester, size: phone);
      await app.tapTooltip('Floating calculator');
      expect(names(), ['open']);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('explains the permission before asking for it', (tester) async {
      allowed = false;
      final app = await AppDriver.start(tester, size: phone);
      await app.tapTooltip('Floating calculator');
      app.sees('Display over other apps');
      await app.tapText('Cancel');
      expect(names(), ['open']);
      await app.tapTooltip('Floating calculator');
      await app.tapText('Open settings');
      expect(names(), ['open', 'open', 'requestPermission']);
    });

    testWidgets('passes on new settings when the user leaves', (tester) async {
      await AppDriver.start(tester);
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pump();
      expect(names(), ['refresh']);
      for (final state in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
    });

    testWidgets('has no button where windows cannot float', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      await AppDriver.start(tester, size: phone);
      final button = find.byTooltip('Floating calculator');
      final count = button.evaluate().length;
      debugDefaultTargetPlatformOverride = null;
      expect(count, 0);
    });
  });

  test('Dart and Kotlin agree on names and sizes', () {
    const folder = 'android/app/src/main/kotlin/com/tritium/app';
    final service = File(
      '$folder/FloatingCalculatorService.kt',
    ).readAsStringSync();
    expect(service, contains('"${FloatingWindow.channel.name}"'));
    expect(service, contains('"floatingMain"'));
    expect(
      service,
      contains('BAR_HEIGHT = ${FloatingWindow.barHeight.toInt()}\n'),
    );
  });
}
