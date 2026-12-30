import 'package:app/core/engine.dart';
import 'package:app/models/app_settings.dart';
import 'package:app/services/app_settings_service.dart';
import 'package:app/services/calculator_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/calculator_state.dart';
import '../theme/theme_provider.dart';
import 'base_n_calculator_page.dart';
import 'conversion_page.dart';
import 'custom_functions_page.dart';
import 'matrix_calculator_page.dart';
import 'modulo_calculator_page.dart';
import 'scientific_calculator_page.dart';
import 'settings_page.dart';

class CalculatorHome extends StatefulWidget {
  const CalculatorHome({super.key});

  @override
  State<CalculatorHome> createState() => _CalculatorHomeState();
}

class _CalculatorHomeState extends State<CalculatorHome> {
  int _selectedIndex = 0;
  CalculatorService? _calculatorService;

  CalculatorService _getCalculatorService(BuildContext context) {
    if (_calculatorService == null) {
      final engine = context.read<EvaluationEngine>();
      _calculatorService = CalculatorService(engine);
    }
    return _calculatorService!;
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().currentTheme;
    final settingsService = context.watch<AppSettingsService>();
    final visiblePages = settingsService.visiblePages();
    final calculatorService = _getCalculatorService(context);

    if (_selectedIndex >= visiblePages.length) {
      _selectedIndex = 0;
    }

    return MultiProvider(
      providers: [
        Provider<CalculatorService>.value(value: calculatorService),
        ChangeNotifierProvider(
          create: (_) => CalculatorState(
            context.read<EvaluationEngine>(),
            settingsService: context.read<AppSettingsService>(),
          ),
        ),
      ],
      child: Scaffold(
        body: SafeArea(
          child: IndexedStack(
            index: _selectedIndex,
            children: visiblePages.map(_pageForId).toList(),
          ),
        ),
        backgroundColor: theme.background,
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: theme.surface,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 8,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
            child: BottomNavigationBar(
              currentIndex: _selectedIndex,
              onTap: (i) => setState(() => _selectedIndex = i),
              backgroundColor: Colors.transparent,
              selectedItemColor: theme.primary,
              unselectedItemColor: theme.muted,
              selectedLabelStyle: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
              unselectedLabelStyle: const TextStyle(fontSize: 12),
              type: BottomNavigationBarType.fixed,
              elevation: 0,
              items: [
                for (int i = 0; i < visiblePages.length; i++)
                  _buildNavItem(
                    icon: _iconForPage(visiblePages[i]),
                    label: _labelForPage(visiblePages[i]),
                    isSelected: _selectedIndex == i,
                    theme: theme,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _pageForId(CalculatorPageId page) {
    return switch (page) {
      CalculatorPageId.scientific => const ScientificCalculatorPage(),
      CalculatorPageId.modulo => const ModuloCalculatorPage(),
      CalculatorPageId.matrix => const MatrixCalculatorPage(),
      CalculatorPageId.baseN => const BaseNCalculatorPage(),
      CalculatorPageId.conversion => const ConversionPage(),
      CalculatorPageId.functions => const CustomFunctionsPage(),
      CalculatorPageId.settings => const SettingsPage(),
    };
  }

  IconData _iconForPage(CalculatorPageId page) {
    return switch (page) {
      CalculatorPageId.scientific => Icons.calculate,
      CalculatorPageId.modulo => Icons.percent,
      CalculatorPageId.matrix => Icons.grid_on,
      CalculatorPageId.baseN => Icons.tag,
      CalculatorPageId.conversion => Icons.swap_horiz,
      CalculatorPageId.functions => Icons.functions,
      CalculatorPageId.settings => Icons.settings,
    };
  }

  String _labelForPage(CalculatorPageId page) {
    return switch (page) {
      CalculatorPageId.scientific => 'Calculator',
      CalculatorPageId.modulo => 'Modulo',
      CalculatorPageId.matrix => 'Matrix',
      CalculatorPageId.baseN => 'Base N',
      CalculatorPageId.conversion => 'Convert',
      CalculatorPageId.functions => 'Functions',
      CalculatorPageId.settings => 'Settings',
    };
  }

  BottomNavigationBarItem _buildNavItem({
    required IconData icon,
    required String label,
    required bool isSelected,
    required dynamic theme,
  }) {
    return BottomNavigationBarItem(
      icon: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isSelected
              ? theme.primary.withOpacity(0.15)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          icon,
          size: 24,
          color: isSelected ? theme.primary : theme.muted,
        ),
      ),
      label: label,
    );
  }
}
