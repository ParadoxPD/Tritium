import 'dart:math' as math;

import 'package:app/core/math/linear_algebra.dart' show Matrix;
import 'package:app/core/number_format.dart';
import 'package:app/widgets/common.dart';
import 'package:flutter/material.dart';

/// An editable grid of numbers. Large matrices scroll sideways, so the cells
/// stay wide enough to use.
class MatrixInput extends StatelessWidget {
  static const _minCellWidth = 60.0;

  final String name;
  final Matrix matrix;

  /// Called with NaN for text that is not a number.
  final void Function(int row, int column, double value) onChanged;

  const MatrixInput({
    super.key,
    required this.name,
    required this.matrix,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final columns = matrix.first.length;
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: math.max(constraints.maxWidth, columns * _minCellWidth),
          child: Column(
            children: [
              for (var i = 0; i < matrix.length; i++)
                Row(
                  children: [
                    for (var j = 0; j < columns; j++)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(3),
                          child: _cell(i, j),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cell(int i, int j) {
    final value = matrix[i][j];
    return TextFormField(
      // Without a controller the field itself holds what was typed; the key
      // keeps it in place when the matrix is resized.
      key: ValueKey('$name$i,$j'),
      initialValue: value == 0 || value.isNaN ? '' : formatNumber(value),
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
      onChanged: (text) => onChanged(
        i,
        j,
        text.trim().isEmpty ? 0 : parseNumber(text) ?? double.nan,
      ),
    );
  }
}
