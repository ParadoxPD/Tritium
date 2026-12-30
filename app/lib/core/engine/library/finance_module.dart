import 'dart:math' as math;

import 'package:app/core/engine/evaluator/runtime_errors.dart';
import 'package:app/core/engine/library/library_module.dart';
import 'package:app/core/engine_result.dart';
import 'package:app/core/eval_types.dart';
import 'package:app/core/math/real_math.dart';

/// Percentages, loans and growth. Rates are percentages: 5 means 5%.
class FinanceModule extends LibraryModule {
  @override
  Map<String, NativeFunction> get functions => {
    'pct_of': _of(['Percent', 'Value'], (v) => v[0] / 100 * v[1]),
    'pct_change': _of([
      'Old value',
      'New value',
    ], (v) => (v[1] - v[0]) / _nonZero(v[0], 'Old value') * 100),
    'tax_add': _of(['Price', 'Tax rate'], (v) => v[0] * (1 + v[1] / 100)),
    'discount': _of(['Price', 'Discount'], (v) => v[0] * (1 - v[1] / 100)),
    'tip': _of(['Bill', 'Tip rate'], (v) => v[0] * v[1] / 100),
    'pmt': _of(['Principal', 'Annual rate', 'Months'], (v) {
      final [principal, annualRate, months] = v;
      if (months <= 0 || months % 1 != 0) {
        domainError('Months must be a positive whole number');
      }
      return loanPayment(principal, _rate(annualRate / 1200), months);
    }),
    'fv': _of([
      'Present value',
      'Annual rate',
      'Years',
    ], (v) => v[0] * math.pow(1 + _rate(v[1] / 100), v[2])),
    // The last argument is the number of compounding periods per year.
    'compound': _of(['Principal', 'Annual rate', 'Years', 'Periods'], (v) {
      final [principal, annualRate, years, periods] = v;
      if (periods <= 0) domainError('Periods per year must be positive');
      final rate = _rate(annualRate / 100 / periods);
      return principal * math.exp(periods * years * log1p(rate));
    }),
    'roi': _of([
      'Gain',
      'Cost',
    ], (v) => (v[0] - v[1]) / _nonZero(v[1], 'Cost') * 100),
    'margin': _of([
      'Revenue',
      'Cost',
    ], (v) => (v[0] - v[1]) / _nonZero(v[0], 'Revenue') * 100),
  };

  static NativeFunction _of(
    List<String> names,
    double Function(List<double>) formula,
  ) => NativeFunction(
    names.length,
    (args, _) => NumberValue(
      formula([
        for (var i = 0; i < names.length; i++) numberArg(args[i], names[i]),
      ]),
    ),
  );

  static double _nonZero(double value, String name) {
    if (value != 0) return value;
    throw RuntimeError(
      message: '$name must not be zero',
      type: ErrorType.divisionByZero,
    );
  }

  /// A loss of 100% or more per period has no meaningful growth factor.
  static double _rate(double perPeriod) {
    if (perPeriod <= -1) domainError('Rate must be above -100% per period');
    return perPeriod;
  }
}

/// Level payment that repays [principal] over [periods] at [rate] per period.
///
/// `expm1` and `log1p` keep it accurate when the rate is nearly zero.
double loanPayment(double principal, double rate, double periods) {
  if (rate == 0) return principal / periods;
  return principal * rate / -expm1(-periods * log1p(rate));
}
