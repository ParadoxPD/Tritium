import 'package:app/core/engine.dart';
import 'package:app/pages/calculator_home.dart';
import 'package:app/pages/floating_app.dart';
import 'package:app/repositories/function_repository.dart';
import 'package:app/services/app_settings_service.dart';
import 'package:app/services/conversion_service.dart';
import 'package:app/services/function_service.dart';
import 'package:app/core/logging_service.dart';
import 'package:app/services/quick_access_service.dart';
import 'package:app/state/calculator_state.dart';
import 'package:app/state/matrix_calculator_state.dart';
import 'package:app/state/modulo_calculator_state.dart';
import 'package:app/theme/theme_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(await createApp());
}

/// Starts the floating calculator. Android runs this in a second Flutter
/// engine; see `FloatingCalculatorService.kt`.
@pragma('vm:entry-point')
Future<void> floatingMain() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(await createApp(isFloating: true));
}

/// Builds the app: creates every service, restores the saved data, and
/// provides both to the widget tree. Tests start the app the same way.
Future<Widget> createApp({bool isFloating = false}) async {
  final engine = EvaluationEngine();
  final settings = AppSettingsService();
  final functions = FunctionService(FunctionRepository(), engine);
  final quickAccess = QuickAccessService();

  await Future.wait([
    settings.load(),
    settings.restoreMemory(engine),
    functions.restore(),
    quickAccess.load(),
  ]);

  return MultiProvider(
    providers: [
      Provider.value(value: engine),
      ChangeNotifierProvider(create: (_) => settings),
      ChangeNotifierProvider(create: (_) => functions),
      ChangeNotifierProvider(create: (_) => quickAccess),
      ChangeNotifierProxyProvider<AppSettingsService, ThemeProvider>(
        create: (_) => ThemeProvider(),
        update: (_, settings, theme) => theme!
          ..setAccessibility(
            highContrast: settings.settings.accessibility.highContrast,
            colorBlind: settings.settings.accessibility.colorBlindMode,
          ),
      ),
      ChangeNotifierProvider(
        create: (_) =>
            CalculatorState(engine, settings, isFloating: isFloating),
      ),
      ChangeNotifierProvider(create: (_) => MatrixCalculatorState(engine)),
      ChangeNotifierProvider(create: (_) => ModuloCalculatorState(engine)),
      ChangeNotifierProxyProvider<AppSettingsService, ConversionService>(
        create: (_) => ConversionService(settings.settings.units),
        update: (_, settings, conversion) =>
            conversion!..setPreferences(settings.settings.units),
      ),
    ],
    child: isFloating ? const FloatingApp() : const CalculatorApp(),
  );
}

class CalculatorApp extends StatelessWidget {
  const CalculatorApp({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>();
    final settings = context.watch<AppSettingsService>().settings;
    LoggerService().configure(
      debug: settings.developer.debugMode,
      errors: settings.developer.errorLogging,
    );

    return MaterialApp(
      title: 'Tritium',
      debugShowCheckedModeBanner: false,
      theme: theme.theme,
      themeAnimationDuration: settings.animation(500),
      themeAnimationCurve: Curves.fastOutSlowIn,
      builder: (context, child) {
        // Multiply with the size chosen in the system settings.
        final system = MediaQuery.textScalerOf(context).scale(1);
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(
              (system * settings.textScale).clamp(0.7, 2.5),
            ),
          ),
          child: child!,
        );
      },
      home: const CalculatorHome(),
    );
  }
}
