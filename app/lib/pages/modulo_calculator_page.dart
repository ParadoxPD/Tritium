import 'package:app/state/modulo_calculator_state.dart';
import 'package:app/theme/theme_provider.dart';
import 'package:app/widgets/app_page.dart';
import 'package:app/widgets/common.dart';
import 'package:app/widgets/themed_card.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class ModuloCalculatorPage extends StatefulWidget {
  const ModuloCalculatorPage({super.key});

  @override
  State<ModuloCalculatorPage> createState() => _ModuloCalculatorPageState();
}

class _ModuloCalculatorPageState extends State<ModuloCalculatorPage> {
  late final _modulus = TextEditingController(
    text: '${context.read<ModuloCalculatorState>().modulus}',
  );

  @override
  void dispose() {
    _modulus.dispose();
    super.dispose();
  }

  Future<void> _ask(
    String title,
    List<(String label, String initial)> fields,
    void Function(List<BigInt> values) onConfirm,
  ) async {
    final values = await showDialog<List<BigInt>>(
      context: context,
      builder: (_) => _IntegerDialog(title: title, fields: fields),
    );
    if (values != null) onConfirm(values);
  }

  Future<void> _askMatrix(ModuloCalculatorState state) async {
    final text = await showDialog<String>(
      context: context,
      builder: (_) => const _MatrixDialog(),
    );
    if (text != null) state.calculateMatrixInverseModulo(text);
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().currentTheme;
    final state = context.watch<ModuloCalculatorState>();

    return AppPage(
      title: 'Modular Arithmetic',
      child: TwoPane(
        first: [
          ThemedCard(
            child: TextField(
              controller: _modulus,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Modulus',
                prefixText: 'mod ',
              ),
              onChanged: state.updateModulusFromInput,
              onSubmitted: state.setModulusFromInput,
              onTapOutside: (_) {
                if (!FocusScope.of(context).hasFocus) return;
                FocusScope.of(context).unfocus();
                if (_modulus.text != '${state.modulus}') {
                  state.setModulusFromInput(_modulus.text);
                }
              },
            ),
          ),
          ThemedCard(
            color: theme.displayBackground,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  state.expression,
                  style: TextStyle(fontSize: 16, color: theme.muted),
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  reverse: true,
                  child: Text(
                    state.display,
                    key: const ValueKey('modulo display'),
                    style: TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'monospace',
                      color: theme.displayText,
                    ),
                  ),
                ),
              ],
            ),
          ),
          _keypad(state),
        ],
        second: [
          if (state.error != null) ResultCard.error(state.error!),
          if (state.result != null) ResultCard(state.result!),
          _advanced(state),
          SectionCard(
            title: 'About Modular Arithmetic',
            child: Text(
              'Numbers "wrap around" when they reach the modulus, like the '
              'hours on a clock. This is the basis of cryptography, checksums '
              'and much of number theory. Division multiplies by the modular '
              'inverse, which exists only when both numbers share no factor.',
              style: TextStyle(color: theme.muted, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _keypad(ModuloCalculatorState state) {
    final theme = context.read<ThemeProvider>().currentTheme;
    (String, VoidCallback, Color) digit(String d) =>
        (d, () => state.appendDigit(d), theme.foreground);
    (String, VoidCallback, Color) operator(ModuloOperation op) =>
        (op.symbol, () => state.performOperation(op), theme.primary);

    final rows = [
      [
        ('AC', state.clear, theme.error),
        ('⌫', state.backspace, theme.warning),
        operator(ModuloOperation.power),
        operator(ModuloOperation.divide),
      ],
      [
        for (final d in ['7', '8', '9']) digit(d),
        operator(ModuloOperation.multiply),
      ],
      [
        for (final d in ['4', '5', '6']) digit(d),
        operator(ModuloOperation.subtract),
      ],
      [
        for (final d in ['1', '2', '3']) digit(d),
        operator(ModuloOperation.add),
      ],
      [
        ('±', state.toggleSign, theme.secondary),
        digit('0'),
        ('mod', state.equals, theme.accent),
        ('=', state.equals, theme.success),
      ],
    ];
    return ThemedCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        spacing: 8,
        children: [
          for (final row in rows)
            Row(
              spacing: 8,
              children: [
                for (final (label, onTap, color) in row)
                  Expanded(
                    child: SizedBox(
                      height: 56,
                      child: Material(
                        color: theme.panel,
                        borderRadius: BorderRadius.circular(8),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: onTap,
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                label,
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: color,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _advanced(ModuloCalculatorState state) {
    final current = state.display;
    final actions = <(String, IconData, VoidCallback)>[
      (
        'a⁻¹ mod m',
        Icons.flip,
        () => _ask('Modular Inverse', [
          ('a', current),
        ], (v) => state.calculateModularInverseFor(v[0])),
      ),
      (
        'a^b mod m',
        Icons.exposure,
        () => _ask('Modular Power', [
          ('Base a', current),
          ('Exponent b', '2'),
        ], (v) => state.calculateModPowerFor(v[0], v[1])),
      ),
      (
        'GCD',
        Icons.calculate,
        () => _ask('Greatest Common Divisor', [
          ('a', current),
          ('b', ''),
        ], (v) => state.calculateGCDFor(v[0], v[1])),
      ),
      (
        'LCM',
        Icons.functions,
        () => _ask('Least Common Multiple', [
          ('a', current),
          ('b', ''),
        ], (v) => state.calculateLCMFor(v[0], v[1])),
      ),
      (
        'Ext GCD',
        Icons.scatter_plot,
        () => _ask('Extended GCD', [
          ('a', current),
          ('b', ''),
        ], (v) => state.calculateExtendedGCDFor(v[0], v[1])),
      ),
      (
        'Congruence',
        Icons.rule,
        () => _ask('Check Congruence', [
          ('a', current),
          ('b', ''),
        ], (v) => state.checkCongruenceFor(v[0], v[1])),
      ),
      (
        'φ(n)',
        Icons.tag,
        () => _ask('Euler Totient', [
          ('n', current),
        ], (v) => state.calculateEulerTotientFor(v[0])),
      ),
      ('Matrix Inv', Icons.grid_on, () => _askMatrix(state)),
    ];
    return SectionCard(
      title: 'Advanced Operations',
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (label, icon, onPressed) in actions)
            ActionChip(
              avatar: Icon(icon),
              label: Text(label),
              onPressed: onPressed,
            ),
        ],
      ),
    );
  }
}

/// Asks for whole numbers, and only closes once all of them are valid.
class _IntegerDialog extends StatefulWidget {
  final String title;
  final List<(String label, String initial)> fields;

  const _IntegerDialog({required this.title, required this.fields});

  @override
  State<_IntegerDialog> createState() => _IntegerDialogState();
}

class _IntegerDialogState extends State<_IntegerDialog> {
  final _form = GlobalKey<FormState>();
  late final _controllers = [
    for (final (_, initial) in widget.fields)
      TextEditingController(text: initial),
  ];

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(context, [
      for (final c in _controllers) BigInt.parse(c.text.trim()),
    ]);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    scrollable: true,
    content: Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [
          for (var i = 0; i < _controllers.length; i++)
            TextFormField(
              controller: _controllers[i],
              autofocus: i == 0,
              keyboardType: const TextInputType.numberWithOptions(signed: true),
              decoration: InputDecoration(labelText: widget.fields[i].$1),
              validator: (text) => BigInt.tryParse(text!.trim()) == null
                  ? 'Enter a whole number'
                  : null,
              onFieldSubmitted: (_) => _submit(),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(onPressed: _submit, child: const Text('Run')),
    ],
  );
}

class _MatrixDialog extends StatefulWidget {
  const _MatrixDialog();

  @override
  State<_MatrixDialog> createState() => _MatrixDialogState();
}

class _MatrixDialogState extends State<_MatrixDialog> {
  final _controller = TextEditingController(text: '[[1,2],[3,5]]');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Matrix Inverse mod m'),
    scrollable: true,
    content: TextField(
      controller: _controller,
      autofocus: true,
      decoration: const InputDecoration(
        labelText: 'Matrix',
        helperText: 'Rows in brackets, e.g. [[1,2],[3,5]]',
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, _controller.text.trim()),
        child: const Text('Run'),
      ),
    ],
  );
}
