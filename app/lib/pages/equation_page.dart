import 'package:app/core/eval_types.dart';
import 'package:app/core/math/equations.dart';
import 'package:app/services/app_settings_service.dart';
import 'package:app/widgets/common.dart';
import 'package:app/widgets/themed_card.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

enum _Kind {
  quadratic('Quadratic'),
  cubic('Cubic'),
  twoUnknowns('2 unknowns'),
  threeUnknowns('3 unknowns');

  final String label;

  const _Kind(this.label);

  bool get isSystem => this == twoUnknowns || this == threeUnknowns;
}

/// Solves polynomial equations and systems of linear equations.
class EquationPage extends StatefulWidget {
  const EquationPage({super.key});

  @override
  State<EquationPage> createState() => _EquationPageState();
}

class _EquationPageState extends State<EquationPage> {
  static const _subscripts = ['₁', '₂', '₃'];
  static const _unknowns = ['x', 'y', 'z'];

  /// Enough for the largest system; smaller equations use the top left.
  final _cells = List.generate(
    3,
    (_) => List.generate(4, (_) => TextEditingController()),
  );
  _Kind _kind = _Kind.quadratic;
  String? _result;
  String? _error;

  @override
  void dispose() {
    for (final cell in _cells.expand((row) => row)) {
      cell.dispose();
    }
    super.dispose();
  }

  void _select(_Kind kind) => setState(() {
    _kind = kind;
    _result = _error = null;
    for (final cell in _cells.expand((row) => row)) {
      cell.clear();
    }
  });

  /// An empty cell counts as 0, like a missing term on paper.
  double _read(TextEditingController cell) {
    if (cell.text.trim().isEmpty) return 0;
    return parseNumber(cell.text) ?? (throw '"${cell.text}" is not a number');
  }

  void _solve() {
    FocusScope.of(context).unfocus();
    setState(() {
      _result = _error = null;
      try {
        _result = switch (_kind) {
          _Kind.quadratic => _polynomial(2),
          _Kind.cubic => _polynomial(3),
          _Kind.twoUnknowns => _system(2),
          _Kind.threeUnknowns => _system(3),
        };
      } on String catch (message) {
        _error = message;
      }
    });
  }

  String _polynomial(int degree) {
    final format = context.read<AppSettingsService>().settings.numberFormat;
    final solution = solvePolynomial([
      for (final cell in _cells.first.take(degree + 1)) _read(cell),
    ]);
    if (solution.isIdentity) return 'Every x is a solution';
    if (solution.degree == 0) return 'No solution';

    final roots = solution.roots;
    final isRepeated = roots.length < solution.degree;
    return [
      if (solution.degree < degree)
        'The leading coefficient is 0, so this has degree ${solution.degree}.',
      if (isRepeated) 'Includes a repeated solution.',
      for (var i = 0; i < roots.length; i++)
        'x${roots.length > 1 ? _subscripts[i] : ''} = '
            '${ComplexValue(roots[i].$1, roots[i].$2).toDisplayString(format)}',
    ].join('\n');
  }

  String _system(int size) {
    final format = context.read<AppSettingsService>().settings.numberFormat;
    final rows = [
      for (final row in _cells.take(size))
        [for (final cell in row.take(size + 1)) _read(cell)],
    ];
    final solution = solveSystem(
      [for (final row in rows) row.sublist(0, size)],
      [for (final row in rows) row[size]],
    );
    return switch (solution.kind) {
      SystemKind.none => 'No solution',
      SystemKind.infinite => 'Infinitely many solutions',
      SystemKind.unique => [
        for (var i = 0; i < size; i++)
          '${_unknowns[i]} = '
              '${NumberValue(solution.values![i]).toDisplayString(format)}',
      ].join('\n'),
    };
  }

  @override
  Widget build(BuildContext context) => ModePage(
    title: 'Equation Solver',
    child: TwoPane(
      first: [
        ThemedCard(
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final kind in _Kind.values)
                ChoiceChip(
                  label: Text(kind.label),
                  selected: _kind == kind,
                  onSelected: (_) => _select(kind),
                ),
            ],
          ),
        ),
        if (_kind.isSystem) ..._systemInputs() else _polynomialInputs(),
        FilledButton(
          onPressed: _solve,
          child: const Padding(
            padding: EdgeInsets.all(12),
            child: Text('SOLVE'),
          ),
        ),
      ],
      second: [
        if (_error != null) ResultCard.error(_error!),
        if (_result != null) ResultCard(_result!, title: 'Solution'),
      ],
    ),
  );

  /// A row of terms that wraps on narrow screens.
  Widget _terms(List<(TextEditingController, String)> terms, String end) =>
      Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final (i, (controller, suffix)) in terms.indexed) ...[
            if (i > 0) const Text('+'),
            SizedBox(width: 72, child: _cell(controller)),
            if (suffix.isNotEmpty)
              Text(suffix, style: const TextStyle(fontSize: 18)),
          ],
          Text(end, style: const TextStyle(fontSize: 18)),
        ],
      );

  Widget _cell(TextEditingController controller) => TextField(
    controller: controller,
    textAlign: TextAlign.center,
    keyboardType: const TextInputType.numberWithOptions(
      decimal: true,
      signed: true,
    ),
    decoration: const InputDecoration(
      hintText: '0',
      isDense: true,
      contentPadding: EdgeInsets.symmetric(horizontal: 4, vertical: 12),
    ),
    onSubmitted: (_) => _solve(),
  );

  Widget _polynomialInputs() {
    final powers = _kind == _Kind.quadratic
        ? ['x²', 'x', '']
        : ['x³', 'x²', 'x', ''];
    return SectionCard(
      title: 'Coefficients',
      child: _terms([
        for (final (i, power) in powers.indexed) (_cells[0][i], power),
      ], '= 0'),
    );
  }

  List<Widget> _systemInputs() {
    final size = _kind == _Kind.twoUnknowns ? 2 : 3;
    return [
      for (var i = 0; i < size; i++)
        SectionCard(
          title: 'Equation ${i + 1}',
          child: Row(
            children: [
              Expanded(
                child: _terms([
                  for (var j = 0; j < size; j++) (_cells[i][j], _unknowns[j]),
                ], '='),
              ),
              SizedBox(width: 72, child: _cell(_cells[i][size])),
            ],
          ),
        ),
    ];
  }
}
