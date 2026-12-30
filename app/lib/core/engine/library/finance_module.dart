import 'dart:math' as math;

import 'package:app/core/engine/evaluator/evaluator.dart';
import 'package:app/core/engine/evaluator/runtime_errors.dart';
import 'package:app/core/engine/library/library_module.dart';
import 'package:app/core/eval_types.dart';

class FinanceModule extends LibraryModule {
  @override
  Map<String, Value> get constants => {};

  @override
  Map<String, NativeFunction> get functions => {
    'pct_of': NativeFunction(2, (args, context) {
      final percent = _asNumber(args[0], 'percent', 'pct_of');
      final value = _asNumber(args[1], 'value', 'pct_of');
      return NumberValue((percent / 100) * value);
    }),
    'pct_change': NativeFunction(2, (args, context) {
      final oldValue = _asNumber(args[0], 'old', 'pct_change');
      final newValue = _asNumber(args[1], 'new', 'pct_change');
      if (oldValue == 0) {
        throw RuntimeError(
          message: 'old value cannot be zero',
          operation: 'pct_change',
        );
      }
      return NumberValue(((newValue - oldValue) / oldValue) * 100);
    }),
    'tax_add': NativeFunction(2, (args, context) {
      final price = _asNumber(args[0], 'price', 'tax_add');
      final taxPercent = _asNumber(args[1], 'tax_percent', 'tax_add');
      return NumberValue(price * (1 + taxPercent / 100));
    }),
    'discount': NativeFunction(2, (args, context) {
      final price = _asNumber(args[0], 'price', 'discount');
      final discountPercent = _asNumber(args[1], 'discount_percent', 'discount');
      return NumberValue(price * (1 - discountPercent / 100));
    }),
    'tip': NativeFunction(2, (args, context) {
      final bill = _asNumber(args[0], 'bill', 'tip');
      final tipPercent = _asNumber(args[1], 'tip_percent', 'tip');
      return NumberValue(bill * tipPercent / 100);
    }),
    'pmt': NativeFunction(3, (args, context) {
      final principal = _asNumber(args[0], 'principal', 'pmt');
      final annualRate = _asNumber(args[1], 'annual_rate_percent', 'pmt');
      final months = _asNumber(args[2], 'months', 'pmt');
      if (months <= 0 || months % 1 != 0) {
        throw RuntimeError(
          message: 'months must be a positive integer',
          operation: 'pmt',
        );
      }
      final r = annualRate / 100 / 12;
      if (r == 0) {
        return NumberValue(principal / months);
      }
      final factor = math.pow(1 + r, months);
      return NumberValue(principal * (r * factor) / (factor - 1));
    }),
    'fv': NativeFunction(3, (args, context) {
      final present = _asNumber(args[0], 'present', 'fv');
      final annualRate = _asNumber(args[1], 'annual_rate_percent', 'fv');
      final years = _asNumber(args[2], 'years', 'fv');
      return NumberValue(present * math.pow(1 + annualRate / 100, years));
    }),
    'compound': NativeFunction(4, (args, context) {
      final principal = _asNumber(args[0], 'principal', 'compound');
      final annualRate = _asNumber(args[1], 'annual_rate_percent', 'compound');
      final years = _asNumber(args[2], 'years', 'compound');
      final compoundsPerYear = _asNumber(args[3], 'n', 'compound');
      if (compoundsPerYear <= 0) {
        throw RuntimeError(message: 'n must be > 0', operation: 'compound');
      }
      final r = annualRate / 100;
      return NumberValue(
        principal * math.pow(1 + r / compoundsPerYear, compoundsPerYear * years),
      );
    }),
    'roi': NativeFunction(2, (args, context) {
      final gain = _asNumber(args[0], 'gain', 'roi');
      final cost = _asNumber(args[1], 'cost', 'roi');
      if (cost == 0) {
        throw RuntimeError(message: 'cost cannot be zero', operation: 'roi');
      }
      return NumberValue((gain - cost) / cost * 100);
    }),
    'margin': NativeFunction(2, (args, context) {
      final revenue = _asNumber(args[0], 'revenue', 'margin');
      final cost = _asNumber(args[1], 'cost', 'margin');
      if (revenue == 0) {
        throw RuntimeError(
          message: 'revenue cannot be zero',
          operation: 'margin',
        );
      }
      return NumberValue((revenue - cost) / revenue * 100);
    }),
  };

  double _asNumber(Value value, String argName, String operation) {
    if (value is! NumberValue) {
      throw RuntimeError(
        message: '$argName must be numeric',
        operation: operation,
      );
    }
    return value.value;
  }
}
