import 'package:app/core/engine.dart';
import 'package:app/repositories/function_repository.dart';
import 'package:app/services/conversion_service.dart';
import 'package:app/services/date_time_service.dart';
import 'package:app/services/function_service.dart';
import 'package:app/services/health_fitness_service.dart';
import 'package:app/services/app_settings_service.dart';
import 'package:app/state/calculator_state.dart';
import 'package:app/state/matrix_calculator_state.dart';
import 'package:app/state/modulo_calculator_state.dart';
import 'package:app/theme/theme_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'services/algebra_service.dart';
import 'services/finance_service.dart';
import 'services/geometry_service.dart';
import 'services/quick_access_service.dart';
import 'services/random_generator_service.dart';
import 'pages/calculator_home.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Create core engine
  final engine = EvaluationEngine();

  // Create repositories
  final functionRepo = FunctionRepository();

  // Create services
  final functionService = FunctionService(functionRepo, engine);
  final conversionService = ConversionService();
  final geometryService = GeometryService();
  final algebraService = AlgebraService();
  final randomGeneratorService = RandomGeneratorService();
  final financeService = FinanceService();
  final healthFitnessService = HealthFitnessService();
  final dateTimeService = DateTimeService();
  final quickAccessService = QuickAccessService();
  final appSettingsService = AppSettingsService();

  // Restore saved data
  await functionService.restore();
  await appSettingsService.load();
  await quickAccessService.load();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => CalculatorState(engine)),
        ChangeNotifierProvider(create: (_) => MatrixCalculatorState(engine)),
        ChangeNotifierProvider(create: (_) => ModuloCalculatorState(engine)),
        Provider<EvaluationEngine>.value(value: engine),
        Provider<FunctionService>.value(value: functionService),
        Provider<GeometryService>.value(value: geometryService),
        Provider<AlgebraService>.value(value: algebraService),
        Provider<RandomGeneratorService>.value(value: randomGeneratorService),
        Provider<FinanceService>.value(value: financeService),
        Provider<HealthFitnessService>.value(value: healthFitnessService),
        Provider<DateTimeService>.value(value: dateTimeService),
        ChangeNotifierProvider<QuickAccessService>.value(
          value: quickAccessService,
        ),
        ChangeNotifierProvider<AppSettingsService>.value(
          value: appSettingsService,
        ),
        ChangeNotifierProvider<ConversionService>.value(
          value: conversionService,
        ),
      ],
      child: const CalculatorApp(),
    ),
  );
}

class CalculatorApp extends StatelessWidget {
  const CalculatorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, provider, _) {
        return AnimatedTheme(
          data: provider.theme,
          duration: const Duration(milliseconds: 500),
          curve: Curves.fastOutSlowIn,
          child: MaterialApp(
            title: "Tritium",
            theme: provider.theme,
            darkTheme: provider.theme,
            themeMode: provider.currentThemeGroup,
            home: const CalculatorHome(),
          ),
        );
      },
    );
  }
}
