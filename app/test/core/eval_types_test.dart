import 'package:app/core/engine/binder/symbol_table.dart';
import 'package:app/core/eval_types.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // (value, type, as a number, as text)
  final cases = <(Value, ValueType, double?, String)>[
    (const NumberValue(2.5), ValueType.number, 2.5, '2.5'),
    (const NumberValueSci(1.5, 400), ValueType.number, null, '1.5e+400'),
    (const FractionValue(1, 4), ValueType.fraction, 0.25, '1/4'),
    (const FractionValue(3, 1), ValueType.fraction, 3, '3'),
    (const BooleanValue(true), ValueType.boolean, null, 'true'),
    (const BooleanValue(false), ValueType.boolean, null, 'false'),
    (const StringValue('7'), ValueType.string, 7, '7'),
    (const StringValue('x'), ValueType.string, null, 'x'),
    (const VectorValue([1, 2]), ValueType.vector, null, '(1, 2)'),
    (
      const ListValue([NumberValue(1), NumberValue(2)]),
      ValueType.list,
      null,
      '[1, 2]',
    ),
    (const RecordValue({'a': NumberValue(1)}), ValueType.record, null, 'a: 1'),
    (
      MatrixValue([
        [5],
      ]),
      ValueType.matrix,
      5,
      '[5]',
    ),
    (
      MatrixValue([
        [1, 2],
      ]),
      ValueType.matrix,
      null,
      '[1, 2]',
    ),
  ];
  for (final (value, type, number, text) in cases) {
    test('${value.runtimeType} $text', () {
      expect(value.type(), type);
      expect(value.toDouble(), number);
      expect(value.toDisplayString(), text);
    });
  }
}
