import 'package:app/models/app_settings.dart';
import 'package:app/pages/base_n_calculator_page.dart';
import 'package:app/pages/conversion_page.dart';
import 'package:app/pages/custom_functions_page.dart';
import 'package:app/pages/matrix_calculator_page.dart';
import 'package:app/pages/modulo_calculator_page.dart';
import 'package:app/pages/scientific_calculator_page.dart';
import 'package:app/pages/settings_page.dart';
import 'package:app/pages/tools_page.dart';
import 'package:flutter/material.dart';

/// Name, icon and content of every main page.
extension PageInfo on CalculatorPageId {
  String get label => switch (this) {
    CalculatorPageId.scientific => 'Calculator',
    CalculatorPageId.modulo => 'Modulo',
    CalculatorPageId.matrix => 'Matrix',
    CalculatorPageId.baseN => 'Base N',
    CalculatorPageId.conversion => 'Convert',
    CalculatorPageId.functions => 'Functions',
    CalculatorPageId.tools => 'Tools',
    CalculatorPageId.settings => 'Settings',
  };

  IconData get icon => switch (this) {
    CalculatorPageId.scientific => Icons.calculate,
    CalculatorPageId.modulo => Icons.percent,
    CalculatorPageId.matrix => Icons.grid_on,
    CalculatorPageId.baseN => Icons.tag,
    CalculatorPageId.conversion => Icons.swap_horiz,
    CalculatorPageId.functions => Icons.functions,
    CalculatorPageId.tools => Icons.handyman,
    CalculatorPageId.settings => Icons.settings,
  };

  Widget get page => switch (this) {
    CalculatorPageId.scientific => const ScientificCalculatorPage(),
    CalculatorPageId.modulo => const ModuloCalculatorPage(),
    CalculatorPageId.matrix => const MatrixCalculatorPage(),
    CalculatorPageId.baseN => const BaseNCalculatorPage(),
    CalculatorPageId.conversion => const ConversionPage(),
    CalculatorPageId.functions => const CustomFunctionsPage(),
    CalculatorPageId.tools => const ToolsPage(),
    CalculatorPageId.settings => const SettingsPage(),
  };
}
