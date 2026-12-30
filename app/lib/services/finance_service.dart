import 'dart:math' as math;

import 'package:app/core/engine/library/finance_module.dart' show loanPayment;
import 'package:app/core/math/real_math.dart';
import 'package:app/services/validation.dart';

/// Exchange rates, each as units of that currency per unit of the base.
class CurrencyRateSnapshot {
  final String baseCurrency;
  final DateTime updatedAt;
  final Map<String, double> rates;

  const CurrencyRateSnapshot({
    required this.baseCurrency,
    required this.updatedAt,
    required this.rates,
  });
}

/// One row of an amortization schedule.
class LoanPayment {
  final int month;
  final double principal;
  final double interest;
  final double remainingBalance;

  const LoanPayment({
    required this.month,
    required this.principal,
    required this.interest,
    required this.remainingBalance,
  });
}

/// Shopping, loan, savings, investment and pay calculations.
///
/// Rates and percentages are given as percentages: 5 means 5%.
class FinanceService {
  // --- Prices ---------------------------------------------------------------

  double convertCurrency({
    required double amount,
    required String from,
    required String to,
    required CurrencyRateSnapshot snapshot,
  }) {
    final (source, target) = (snapshot.rates[from], snapshot.rates[to]);
    if (source == null || target == null) {
      throw ArgumentError('Missing exchange rate for $from or $to');
    }
    return amount / positive(source, 'Exchange rate') * target;
  }

  double addSalesTax(double price, double taxPercent) =>
      price * _increase(taxPercent, 'Tax');

  double removeSalesTax(double totalPrice, double taxPercent) =>
      totalPrice / _increase(taxPercent, 'Tax');

  /// Applies each tax on top of the previous ones.
  double applyMultipleTaxes(double price, List<double> taxPercents) =>
      taxPercents.fold(price, addSalesTax);

  double applyDiscount(double price, double discountPercent) =>
      price * (1 - inRange(discountPercent, 0, 100, 'Discount') / 100);

  /// Applies each discount to the already reduced price.
  double applyMultipleDiscounts(double price, List<double> discounts) =>
      discounts.fold(price, applyDiscount);

  double savingsAmount(double originalPrice, double finalPrice) =>
      originalPrice - finalPrice;

  ({double tipAmount, double totalAmount, double perPerson}) tipCalculator({
    required double bill,
    required double tipPercent,
    int split = 1,
  }) {
    final tip =
        nonNegative(bill, 'Bill') * nonNegative(tipPercent, 'Tip') / 100;
    final total = bill + tip;
    return (
      tipAmount: tip,
      totalAmount: total,
      perPerson: total / positive(split, 'Number of people'),
    );
  }

  double unitPrice(double price, double units) =>
      nonNegative(price, 'Price') / positive(units, 'Units');

  /// Index of the item with the lowest price per unit.
  int bestValueIndex(List<double> prices, List<double> units) {
    sameLength(notEmpty(prices), units);
    var best = 0;
    for (var i = 1; i < prices.length; i++) {
      if (unitPrice(prices[i], units[i]) <
          unitPrice(prices[best], units[best])) {
        best = i;
      }
    }
    return best;
  }

  // --- Loans ----------------------------------------------------------------

  double monthlyLoanPayment({
    required double principal,
    required double annualRatePercent,
    required int termMonths,
  }) => loanPayment(
    nonNegative(principal, 'Principal'),
    _monthlyRate(annualRatePercent),
    positive(termMonths, 'Term').toDouble(),
  );

  ({double totalPaid, double totalInterest}) loanTotals({
    required double principal,
    required double annualRatePercent,
    required int termMonths,
  }) {
    final payment = monthlyLoanPayment(
      principal: principal,
      annualRatePercent: annualRatePercent,
      termMonths: termMonths,
    );
    final totalPaid = payment * termMonths;
    return (totalPaid: totalPaid, totalInterest: totalPaid - principal);
  }

  /// Month-by-month repayment. [extraPayment] is added to every payment and
  /// shortens the loan. The balance ends at exactly 0.
  List<LoanPayment> amortizationSchedule({
    required double principal,
    required double annualRatePercent,
    required int termMonths,
    double extraPayment = 0,
  }) {
    inRange(termMonths, 1, 1200, 'Term');
    final rate = _monthlyRate(annualRatePercent);
    final payment =
        monthlyLoanPayment(
          principal: principal,
          annualRatePercent: annualRatePercent,
          termMonths: termMonths,
        ) +
        nonNegative(extraPayment, 'Extra payment');

    final schedule = <LoanPayment>[];
    var balance = principal;
    for (var month = 1; month <= termMonths && balance > 0; month++) {
      final interest = balance * rate;
      var repaid = payment - interest;
      // The last payment clears the balance, including rounding leftovers.
      if (repaid > balance - 0.005 || month == termMonths) repaid = balance;
      balance -= repaid;
      schedule.add(
        LoanPayment(
          month: month,
          principal: repaid,
          interest: interest,
          remainingBalance: balance,
        ),
      );
    }
    return schedule;
  }

  double mortgageMonthlyPayment({
    required double principal,
    required double annualRatePercent,
    required int termMonths,
    double annualPropertyTax = 0,
    double annualInsurance = 0,
    double monthlyPmi = 0,
  }) =>
      monthlyLoanPayment(
        principal: principal,
        annualRatePercent: annualRatePercent,
        termMonths: termMonths,
      ) +
      nonNegative(annualPropertyTax, 'Property tax') / 12 +
      nonNegative(annualInsurance, 'Insurance') / 12 +
      nonNegative(monthlyPmi, 'PMI');

  // --- Interest and growth --------------------------------------------------

  /// Interest earned, without the principal.
  double simpleInterest({
    required double principal,
    required double annualRatePercent,
    required double years,
  }) => principal * annualRatePercent / 100 * nonNegative(years, 'Years');

  /// Final balance, including the principal.
  double compoundInterest({
    required double principal,
    required double annualRatePercent,
    required double years,
    int compoundsPerYear = 12,
  }) {
    final periods = positive(compoundsPerYear, 'Compounds per year');
    return principal *
        _growth(annualRatePercent / periods, periods * years.toDouble());
  }

  double continuousCompounding({
    required double principal,
    required double annualRatePercent,
    required double years,
  }) => principal * math.exp(annualRatePercent / 100 * years);

  /// Effective annual yield of a nominal rate.
  double apy(double nominalRatePercent, int compoundsPerYear) {
    final periods = positive(compoundsPerYear, 'Compounds per year');
    return expm1(periods * _logGrowth(nominalRatePercent / periods)) * 100;
  }

  double ruleOf72Years(double annualRatePercent) =>
      72 / positive(annualRatePercent, 'Rate');

  double doublingTime(double annualRatePercent) =>
      math.ln2 / log1p(positive(annualRatePercent, 'Rate') / 100);

  double futureValue({
    required double present,
    required double annualRatePercent,
    required double years,
  }) => present * _growth(annualRatePercent, years);

  /// Balance after [months] with a deposit at the end of each month.
  double futureValueWithMonthlyDeposit({
    required double initial,
    required double monthlyDeposit,
    required double annualRatePercent,
    required int months,
  }) {
    final n = nonNegative(months, 'Months').toDouble();
    return initial * _growth(annualRatePercent / 12, n) +
        monthlyDeposit * _depositFactor(annualRatePercent, n);
  }

  /// Monthly deposit that reaches [goal]; negative when [initial] alone
  /// already grows beyond it.
  double requiredMonthlyDeposit({
    required double goal,
    required double initial,
    required double annualRatePercent,
    required int months,
  }) {
    final n = positive(months, 'Months').toDouble();
    return (goal - initial * _growth(annualRatePercent / 12, n)) /
        _depositFactor(annualRatePercent, n);
  }

  // --- Investments ----------------------------------------------------------

  double roi({required double gain, required double cost}) =>
      (gain - cost) / nonZero(cost, 'Cost') * 100;

  double annualizedReturn({
    required double initial,
    required double finalValue,
    required double years,
  }) {
    final ratio =
        nonNegative(finalValue, 'Final value') /
        positive(initial, 'Initial value');
    return (math.pow(ratio, 1 / positive(years, 'Years')) - 1) * 100;
  }

  ({double profitLoss, double returnPercent}) stockProfitLoss({
    required double buyPrice,
    required double sellPrice,
    required int shares,
    double buyCommission = 0,
    double sellCommission = 0,
  }) {
    positive(shares, 'Shares');
    final cost =
        nonNegative(buyPrice, 'Buy price') * shares +
        nonNegative(buyCommission, 'Buy commission');
    final proceeds =
        nonNegative(sellPrice, 'Sell price') * shares -
        nonNegative(sellCommission, 'Sell commission');
    final profit = proceeds - cost;
    return (
      profitLoss: profit,
      returnPercent: profit / positive(cost, 'Total cost') * 100,
    );
  }

  double stockAverageCost(List<double> prices, List<int> shares) {
    sameLength(notEmpty(prices), shares);
    var cost = 0.0;
    var count = 0;
    for (var i = 0; i < prices.length; i++) {
      cost += prices[i] * nonNegative(shares[i], 'Shares');
      count += shares[i];
    }
    return cost / positive(count, 'Total shares');
  }

  /// Shares to buy so that hitting the stop loss costs at most [riskPercent]
  /// of the account.
  int positionSizing({
    required double accountSize,
    required double riskPercent,
    required double entryPrice,
    required double stopLossPrice,
  }) {
    final risk =
        nonNegative(accountSize, 'Account size') *
        inRange(riskPercent, 0, 100, 'Risk') /
        100;
    final perShare = nonZero(
      entryPrice - stopLossPrice,
      'The gap between entry and stop loss',
    ).abs();
    return (risk / perShare).floor();
  }

  double retirementRequiredSavings({
    required double annualExpenses,
    required double withdrawalRatePercent,
  }) => annualExpenses / (positive(withdrawalRatePercent, 'Rate') / 100);

  double retirementCorpusGrowth({
    required double currentSavings,
    required double monthlyContribution,
    required double annualRatePercent,
    required int years,
  }) => futureValueWithMonthlyDeposit(
    initial: currentSavings,
    monthlyDeposit: monthlyContribution,
    annualRatePercent: annualRatePercent,
    months: years * 12,
  );

  // --- Business and pay -----------------------------------------------------

  double breakEvenUnits({
    required double fixedCosts,
    required double pricePerUnit,
    required double variableCostPerUnit,
  }) =>
      nonNegative(fixedCosts, 'Fixed costs') /
      positive(pricePerUnit - variableCostPerUnit, 'Price minus variable cost');

  double breakEvenRevenue({
    required double fixedCosts,
    required double contributionMarginPercent,
  }) =>
      nonNegative(fixedCosts, 'Fixed costs') /
      (positive(contributionMarginPercent, 'Margin') / 100);

  /// Profit as a percentage of revenue.
  double profitMargin(double revenue, double cost) =>
      (revenue - cost) / nonZero(revenue, 'Revenue') * 100;

  /// Profit as a percentage of cost.
  double markupPercent(double cost, double sellingPrice) =>
      (sellingPrice - cost) / nonZero(cost, 'Cost') * 100;

  ({double gross, double net}) paycheck({
    required double hourlyRate,
    required double hours,
    double overtimeHours = 0,
    double overtimeMultiplier = 1.5,
    double taxPercent = 0,
  }) {
    final paidHours =
        nonNegative(hours, 'Hours') +
        nonNegative(overtimeHours, 'Overtime') *
            nonNegative(overtimeMultiplier, 'Overtime multiplier');
    final gross = nonNegative(hourlyRate, 'Hourly rate') * paidHours;
    final tax = gross * inRange(taxPercent, 0, 100, 'Tax') / 100;
    return (gross: gross, net: gross - tax);
  }

  double hourlyToAnnual(double hourlyRate, {double hoursPerWeek = 40}) =>
      hourlyRate * hoursPerWeek * 52;

  double annualToHourly(double annualSalary, {double hoursPerWeek = 40}) =>
      annualSalary / (positive(hoursPerWeek, 'Hours per week') * 52);

  // --- Helpers --------------------------------------------------------------

  /// `1 + percent/100`, which must stay positive.
  static double _increase(double percent, String name) {
    if (percent <= -100) throw ArgumentError('$name must be above -100%');
    return 1 + percent / 100;
  }

  static double _monthlyRate(double annualPercent) {
    _increase(annualPercent / 12, 'Monthly rate');
    return annualPercent / 1200;
  }

  static double _logGrowth(double percentPerPeriod) {
    _increase(percentPerPeriod, 'Rate per period');
    return log1p(percentPerPeriod / 100);
  }

  /// Growth factor over [periods] at [percentPerPeriod].
  static double _growth(double percentPerPeriod, double periods) =>
      math.exp(periods * _logGrowth(percentPerPeriod));

  /// Final value of depositing 1 at the end of each of [months] months.
  static double _depositFactor(double annualPercent, double months) {
    final rate = _monthlyRate(annualPercent);
    if (rate == 0) return months;
    return expm1(months * log1p(rate)) / rate;
  }
}
