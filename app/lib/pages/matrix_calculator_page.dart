import 'package:app/core/eval_types.dart';
import 'package:app/core/math/linear_algebra.dart' show Matrix;
import 'package:app/services/app_settings_service.dart';
import 'package:app/state/matrix_calculator_state.dart';
import 'package:app/theme/theme_provider.dart';
import 'package:app/widgets/app_page.dart';
import 'package:app/widgets/common.dart';
import 'package:app/widgets/matrix_page/matrix_input.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Two matrices and a scalar, with the operations between them.
class MatrixCalculatorPage extends StatelessWidget {
  const MatrixCalculatorPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<MatrixCalculatorState>();

    return AppPage(
      title: 'Matrix Calculator',
      child: TwoPane(
        first: [
          _matrixCard('A', state.matrixA, state.updateA, state.resizeMatrixA),
          _matrixCard('B', state.matrixB, state.updateB, state.resizeMatrixB),
          SectionCard(
            title: 'Scalar',
            child: TextFormField(
              initialValue: '1',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
              decoration: const InputDecoration(labelText: 'Scalar'),
              onChanged: (text) =>
                  state.updateScalar(parseNumber(text) ?? double.nan),
            ),
          ),
        ],
        second: [
          SectionCard(
            title: 'Operations',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final op in MatrixOperation.values)
                  ChoiceChip(
                    label: Text(op.label),
                    selected: state.operation == op,
                    onSelected: (_) {
                      FocusScope.of(context).unfocus();
                      state.calculate(op);
                    },
                  ),
              ],
            ),
          ),
          if (state.error != null) ResultCard.error(state.error!),
          if (state.result != null)
            _result(context, state.operation!.label, state.result!),
        ],
      ),
    );
  }

  Widget _matrixCard(
    String name,
    Matrix matrix,
    void Function(int, int, double) onChanged,
    void Function(int, int) onResized,
  ) {
    final (rows, columns) = (matrix.length, matrix.first.length);
    Widget size(String label, int value, ValueChanged<int> onSelected) =>
        Semantics(
          label: '$label of matrix $name',
          child: DropdownButton<int>(
            key: ValueKey('$label $name'),
            value: value,
            items: [
              for (var i = 1; i <= MatrixCalculatorState.maxSize; i++)
                DropdownMenuItem(value: i, child: Text('$i')),
            ],
            onChanged: (n) => onSelected(n!),
          ),
        );

    return SectionCard(
      title: 'Matrix $name',
      trailing: Row(
        spacing: 6,
        children: [
          size('rows', rows, (n) => onResized(n, columns)),
          const Text('×'),
          size('columns', columns, (n) => onResized(rows, n)),
        ],
      ),
      child: MatrixInput(name: name, matrix: matrix, onChanged: onChanged),
    );
  }

  Widget _result(BuildContext context, String label, Value value) {
    final format = context.watch<AppSettingsService>().settings.numberFormat;
    if (value is! MatrixValue) {
      return ResultCard(value.toDisplayString(format), title: label);
    }
    final theme = context.watch<ThemeProvider>().currentTheme;
    return SectionCard(
      title: label,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Table(
          border: TableBorder.all(color: theme.subtle),
          defaultColumnWidth: const IntrinsicColumnWidth(),
          children: [
            for (final row in value.data)
              TableRow(
                children: [
                  for (final x in row)
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        NumberValue(x).toDisplayString(format),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontFamily: 'monospace'),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
