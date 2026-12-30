import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Controls the calculator that floats over other apps.
///
/// Both sides use the same channel name: the app to open the window, and the
/// window to control itself. The Android side is `MainActivity.kt` and
/// `FloatingCalculatorService.kt`.
abstract final class FloatingWindow {
  static const channel = MethodChannel('com.tritium.app/floating');

  /// Height of the title bar, by which Android lets the user drag the window.
  /// Must equal `BAR_HEIGHT` in `FloatingCalculatorService.kt`.
  static const barHeight = 40.0;

  /// Only Android lets an app draw over other apps.
  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  // --- Called by the app ----------------------------------------------------

  /// Opens the window and leaves the app. Returns false without permission.
  static Future<bool> open() async =>
      await channel.invokeMethod<bool>('open') ?? false;

  /// Opens the system settings, and the window once the user has agreed.
  static Future<void> requestPermission() =>
      channel.invokeMethod('requestPermission');

  /// Makes an open window read the theme and settings again.
  static Future<void> refresh() async {
    if (isSupported) await channel.invokeMethod<void>('refresh');
  }

  // --- Called by the window -------------------------------------------------

  static Future<void> close() => channel.invokeMethod('close');

  static Future<void> openApp() => channel.invokeMethod('openApp');

  static Future<void> setCollapsed(bool collapsed) =>
      channel.invokeMethod('setCollapsed', collapsed);

  /// Flutter's own clipboard and haptics need an activity, which the window
  /// does not have.
  static Future<void> copy(String text) => channel.invokeMethod('copy', text);

  static Future<void> feedback({required bool vibrate, required bool click}) =>
      channel.invokeMethod('feedback', {'vibrate': vibrate, 'click': click});
}
