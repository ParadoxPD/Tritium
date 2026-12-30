import 'dart:math' as math;

import 'package:app/core/eval_context.dart';
import 'package:app/pages/conversion_page.dart';
import 'package:app/pages/equation_page.dart';
import 'package:app/pages/statistics_page.dart';
import 'package:app/pages/table_page.dart';
import 'package:app/pages/vector_page.dart';
import 'package:app/services/app_settings_service.dart';
import 'package:app/pages/settings_page.dart';
import 'package:app/state/calculator_keys.dart';
import 'package:app/state/calculator_state.dart';
import 'package:app/theme/theme_provider.dart';
import 'package:app/widgets/scientific_calculator_page/calculator_display.dart';
import 'package:app/widgets/scientific_calculator_page/calculator_keypad.dart';
import 'package:app/widgets/scientific_calculator_page/calculus_dialog.dart';
import 'package:app/widgets/theme_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

/// Physical constants in SI units (CODATA 2018), offered by SHIFT CONST.
const physicalConstants = [
  ('Speed of light', 'c', '299792458'),
  ('Gravitational constant', 'G', '6.6743×10^-11'),
  ('Standard gravity', 'g', '9.80665'),
  ('Planck constant', 'h', '6.62607015×10^-34'),
  ('Elementary charge', 'e', '1.602176634×10^-19'),
  ('Boltzmann constant', 'k', '1.380649×10^-23'),
  ('Avogadro constant', 'Nₐ', '6.02214076×10^23'),
  ('Gas constant', 'R', '8.314462618'),
  ('Electron mass', 'mₑ', '9.1093837015×10^-31'),
  ('Proton mass', 'mₚ', '1.67262192369×10^-27'),
  ('Vacuum permittivity', 'ε₀', '8.8541878128×10^-12'),
];

/// The main calculator: a display and a keypad, arranged for the screen.
class ScientificCalculatorPage extends StatefulWidget {
  const ScientificCalculatorPage({super.key});

  @override
  State<ScientificCalculatorPage> createState() =>
      _ScientificCalculatorPageState();
}

class _ScientificCalculatorPageState extends State<ScientificCalculatorPage> {
  /// Space kept for the display above the keypad.
  static const _minDisplayHeight = 180.0;

  final FocusNode _inputFocus = FocusNode();

  CalculatorState get _state => context.read<CalculatorState>();

  @override
  void dispose() {
    _inputFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CalculatorState>();
    final settings = context.watch<AppSettingsService>().settings;
    final keypad = CalculatorKeypad(
      onPressed: _press,
      onLongPress: settings.input.longPressActions ? _longPress : null,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final Size(:width, :height) = constraints.biggest;
        // In landscape a keypad below the display would be flat and cramped.
        if (width >= 560 && width > height * 1.1) {
          return Row(
            children: [
              Expanded(
                flex: 4,
                child: CalculatorDisplay(
                  focusNode: _inputFocus,
                  onModeMenu: _showModeMenu,
                  showHistory: height >= 520,
                ),
              ),
              Expanded(flex: 5, child: keypad),
            ],
          );
        }
        final keypadHeight = math.min(
          CalculatorKeypad.preferredHeight(
            state,
            width,
            scale: settings.display.buttonScale,
          ),
          math.max(height - _minDisplayHeight, height / 2),
        );
        return Column(
          children: [
            Expanded(
              child: CalculatorDisplay(
                focusNode: _inputFocus,
                onModeMenu: _showModeMenu,
              ),
            ),
            AnimatedContainer(
              duration: settings.animation(300),
              curve: Curves.easeInOut,
              height: keypadHeight,
              child: keypad,
            ),
          ],
        );
      },
    );
  }

  // --- Keys -----------------------------------------------------------------

  void _press(CalculatorKey key) {
    final input = context.read<AppSettingsService>().settings.input;
    if (input.vibrationOnPress) HapticFeedback.lightImpact();
    if (input.keyClickSound) SystemSound.play(SystemSoundType.click);
    _inputFocus.requestFocus(); // Keeps the cursor visible.

    const modifiers = {'SHIFT', 'ALPHA', 'HYP'};
    final label = modifiers.contains(key.label) ? key.label : _state.take(key);
    switch (label) {
      case 'MODE':
        _showModeMenu();
      case 'SETUP':
        _showSetupMenu();
      case 'RCL':
        _showRecallMenu();
      case 'CONST':
        _showConstants();
      case 'STAT':
        _open(const StatisticsPage());
      case 'EQN':
        _open(const EquationPage());
      case 'TABL':
        _open(const TablePage());
      case 'VECTOR':
        _open(const VectorPage());
      case 'CONV':
        _open(
          Scaffold(
            appBar: AppBar(),
            body: const SafeArea(child: ConversionPage()),
          ),
        );
      case '∫dx':
        _openCalculus(CalculusOperation.integral);
      case 'd/dx':
        _openCalculus(CalculusOperation.derivative);
      case 'Σ':
        _openCalculus(CalculusOperation.sum);
      default:
        _state.press(label);
    }
  }

  /// Holding DEL clears everything; holding = shows the result as a fraction.
  void _longPress(CalculatorKey key) {
    switch (key.label) {
      case 'DEL':
        _state.clear();
      case '=':
        _state
          ..evaluate()
          ..press('a/b');
      default:
        _press(key);
    }
  }

  void _open(Widget page) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));

  Future<void> _openCalculus(CalculusOperation operation) async {
    final result = await showDialog<String>(
      context: context,
      builder: (_) => CalculusDialog(operation: operation),
    );
    if (result != null && mounted) _state.insertAtCursor(result);
  }

  // --- Menus ----------------------------------------------------------------

  void _showSheet(String title, List<Widget> Function(BuildContext) children) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheet).height * 0.8,
          ),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              Text(title, style: Theme.of(sheet).textTheme.titleLarge),
              const SizedBox(height: 12),
              ...children(sheet),
            ],
          ),
        ),
      ),
    );
  }

  void _showRecallMenu() => _showSheet(
    'Recall Variable',
    (sheet) => [
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final name in storableVariables)
            ElevatedButton(
              onPressed: () {
                Navigator.pop(sheet);
                _state.insertAtCursor(name);
              },
              child: Text(switch (_state.getValue(name)) {
                '' => name,
                final value => '$name = $value',
              }),
            ),
        ],
      ),
    ],
  );

  void _showConstants() => _showSheet(
    'Physical Constants',
    (sheet) => [
      for (final (name, symbol, value) in physicalConstants)
        ListTile(
          title: Text('$name ($symbol)'),
          subtitle: Text(value),
          onTap: () {
            Navigator.pop(sheet);
            // Parentheses keep powers and divisions around it correct.
            _state.insertAtCursor(value.contains('×') ? '($value)' : value);
          },
        ),
    ],
  );

  void _showSetupMenu() {
    final service = context.read<AppSettingsService>();
    final calc = service.settings.calculator;
    final isRad = calc.defaultAngleMode == AngleMode.radians;
    final isSci = _state.uiMode == CalculatorUIMode.scientific;
    _showSheet(
      'Calculator Setup',
      (sheet) => [
        ListTile(
          leading: const Icon(Icons.rotate_right),
          title: const Text('Angle Unit'),
          subtitle: Text(isRad ? 'Radians (RAD)' : 'Degrees (DEG)'),
          trailing: Text(isRad ? 'Switch to DEG' : 'Switch to RAD'),
          onTap: () {
            Navigator.pop(sheet);
            service.update(
              service.settings.copyWith(
                calculator: calc.copyWith(
                  defaultAngleMode: isRad
                      ? AngleMode.degrees
                      : AngleMode.radians,
                ),
              ),
            );
          },
        ),
        ListTile(
          leading: const Icon(Icons.dialpad),
          title: const Text('Keypad Mode'),
          subtitle: Text(isSci ? 'Scientific' : 'Basic'),
          trailing: Text(isSci ? 'Switch to Basic' : 'Switch to Scientific'),
          onTap: () {
            Navigator.pop(sheet);
            _state.toggleUiMode();
          },
        ),
        ListTile(
          leading: const Icon(Icons.format_list_numbered),
          title: const Text('Thousands Separator'),
          subtitle: Text(calc.thousandSeparator ? 'On' : 'Off'),
          onTap: () {
            Navigator.pop(sheet);
            service.update(
              service.settings.copyWith(
                calculator: calc.copyWith(
                  thousandSeparator: !calc.thousandSeparator,
                ),
              ),
            );
          },
        ),
        ListTile(
          leading: const Icon(Icons.palette_outlined),
          title: const Text('Theme'),
          subtitle: Text(themeName(context.read<ThemeProvider>().themeType)),
          onTap: () {
            Navigator.pop(sheet);
            showThemeSettings(context);
          },
        ),
        ListTile(
          leading: const Icon(Icons.settings),
          title: const Text('All Settings'),
          subtitle: const Text('Precision, display, pages and memory'),
          onTap: () {
            Navigator.pop(sheet);
            _open(
              Scaffold(
                appBar: AppBar(title: const Text('Settings')),
                body: const SafeArea(child: SettingsPage()),
              ),
            );
          },
        ),
      ],
    );
  }

  void _showModeMenu() {
    final pages = [
      (
        Icons.calculate,
        'Equation Solver',
        'Polynomial & simultaneous equations',
        const EquationPage(),
      ),
      (
        Icons.bar_chart,
        'Statistics',
        '1 and 2 variables, with regression',
        const StatisticsPage(),
      ),
      (
        Icons.table_view,
        'Table',
        'Values of one or two functions',
        const TablePage(),
      ),
      (Icons.directions, 'Vector', '2D and 3D vectors', const VectorPage()),
    ];
    _showSheet(
      'Mode Settings',
      (sheet) => [
        for (final (icon, title, subtitle, page) in pages)
          ListTile(
            leading: Icon(icon),
            title: Text(title),
            subtitle: Text(subtitle),
            onTap: () {
              Navigator.pop(sheet);
              _open(page);
            },
          ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.straighten),
          title: const Text('Angle Unit'),
          trailing: ListenableBuilder(
            listenable: _state,
            builder: (_, _) => SegmentedButton<AngleMode>(
              segments: const [
                ButtonSegment(value: AngleMode.degrees, label: Text('DEG')),
                ButtonSegment(value: AngleMode.radians, label: Text('RAD')),
              ],
              selected: {_state.angleMode},
              onSelectionChanged: (s) => _state.setAngleMode(s.first),
            ),
          ),
        ),
      ],
    );
  }
}
