import 'dart:math' as math;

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

class FinanceService {
  double convertCurrency({
    required double amount,
    required String from,
    required String to,
    required CurrencyRateSnapshot snapshot,
  }) {
    final fromRate = snapshot.rates[from];
    final toRate = snapshot.rates[to];
    if (fromRate == null || toRate == null) {
      throw ArgumentError('Missing exchange rate for $from or $to');
    }
    final inBase = amount / fromRate;
    return inBase * toRate;
  }

  double addSalesTax(double price, double taxPercent) {
    return price * (1 + taxPercent / 100);
  }

  double removeSalesTax(double totalPrice, double taxPercent) {
    return totalPrice / (1 + taxPercent / 100);
  }

  double applyMultipleTaxes(double price, List<double> taxPercents) {
    var result = price;
    for (final tax in taxPercents) {
      result *= (1 + tax / 100);
    }
    return result;
  }

  double applyDiscount(double price, double discountPercent) {
    return price * (1 - discountPercent / 100);
  }

  double applyMultipleDiscounts(double price, List<double> discounts) {
    var result = price;
    for (final discount in discounts) {
      result *= (1 - discount / 100);
    }
    return result;
  }

  double savingsAmount(double originalPrice, double finalPrice) {
    return originalPrice - finalPrice;
  }

  ({double tipAmount, double totalAmount, double perPerson}) tipCalculator({
    required double bill,
    required double tipPercent,
    int split = 1,
  }) {
    final tip = bill * tipPercent / 100;
    final total = bill + tip;
    return (tipAmount: tip, totalAmount: total, perPerson: total / split);
  }

  double unitPrice(double price, double units) => price / units;

  int bestValueIndex(List<double> prices, List<double> units) {
    if (prices.length != units.length || prices.isEmpty) {
      throw ArgumentError('prices/units must have same non-zero length');
    }
    double best = double.infinity;
    int index = -1;
    for (int i = 0; i < prices.length; i++) {
      final value = unitPrice(prices[i], units[i]);
      if (value < best) {
        best = value;
        index = i;
      }
    }
    return index;
  }

  double monthlyLoanPayment({
    required double principal,
    required double annualRatePercent,
    required int termMonths,
  }) {
    final r = annualRatePercent / 100 / 12;
    if (r == 0) return principal / termMonths;
    final factor = math.pow(1 + r, termMonths);
    return principal * (r * factor) / (factor - 1);
  }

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

  List<LoanPayment> amortizationSchedule({
    required double principal,
    required double annualRatePercent,
    required int termMonths,
    double extraPayment = 0,
  }) {
    final monthlyRate = annualRatePercent / 100 / 12;
    final basePayment = monthlyLoanPayment(
      principal: principal,
      annualRatePercent: annualRatePercent,
      termMonths: termMonths,
    );

    var balance = principal;
    final schedule = <LoanPayment>[];

    for (int month = 1; month <= termMonths && balance > 0.01; month++) {
      final interest = balance * monthlyRate;
      var principalComponent = (basePayment + extraPayment) - interest;
      if (principalComponent > balance) {
        principalComponent = balance;
      }
      balance -= principalComponent;
      schedule.add(
        LoanPayment(
          month: month,
          principal: principalComponent,
          interest: interest,
          remainingBalance: balance < 0 ? 0 : balance,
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
  }) {
    final base = monthlyLoanPayment(
      principal: principal,
      annualRatePercent: annualRatePercent,
      termMonths: termMonths,
    );
    return base + (annualPropertyTax / 12) + (annualInsurance / 12) + monthlyPmi;
  }

  double simpleInterest({
    required double principal,
    required double annualRatePercent,
    required double years,
  }) {
    return principal * annualRatePercent / 100 * years;
  }

  double compoundInterest({
    required double principal,
    required double annualRatePercent,
    required double years,
    int compoundsPerYear = 12,
  }) {
    final rate = annualRatePercent / 100;
    return principal * math.pow(1 + rate / compoundsPerYear, compoundsPerYear * years);
  }

  double continuousCompounding({
    required double principal,
    required double annualRatePercent,
    required double years,
  }) {
    final rate = annualRatePercent / 100;
    return principal * math.exp(rate * years);
  }

  double apy(double nominalRatePercent, int compoundsPerYear) {
    final r = nominalRatePercent / 100;
    return (math.pow(1 + r / compoundsPerYear, compoundsPerYear) - 1) * 100;
  }

  double ruleOf72Years(double annualRatePercent) => 72 / annualRatePercent;

  double doublingTime(double annualRatePercent) {
    final r = annualRatePercent / 100;
    return math.log(2) / math.log(1 + r);
  }

  double futureValue({
    required double present,
    required double annualRatePercent,
    required double years,
  }) {
    final r = annualRatePercent / 100;
    return present * math.pow(1 + r, years);
  }

  double futureValueWithMonthlyDeposit({
    required double initial,
    required double monthlyDeposit,
    required double annualRatePercent,
    required int months,
  }) {
    final r = annualRatePercent / 100 / 12;
    if (r == 0) {
      return initial + monthlyDeposit * months;
    }
    final growth = math.pow(1 + r, months);
    return initial * growth + monthlyDeposit * ((growth - 1) / r);
  }

  double requiredMonthlyDeposit({
    required double goal,
    required double initial,
    required double annualRatePercent,
    required int months,
  }) {
    final r = annualRatePercent / 100 / 12;
    if (r == 0) {
      return (goal - initial) / months;
    }
    final growth = math.pow(1 + r, months);
    return (goal - initial * growth) * r / (growth - 1);
  }

  double roi({required double gain, required double cost}) => (gain - cost) / cost * 100;

  double annualizedReturn({
    required double initial,
    required double finalValue,
    required double years,
  }) {
    return (math.pow(finalValue / initial, 1 / years) - 1) * 100;
  }

  double breakEvenUnits({
    required double fixedCosts,
    required double pricePerUnit,
    required double variableCostPerUnit,
  }) {
    return fixedCosts / (pricePerUnit - variableCostPerUnit);
  }

  ({double profitLoss, double returnPercent}) stockProfitLoss({
    required double buyPrice,
    required double sellPrice,
    required int shares,
    double buyCommission = 0,
    double sellCommission = 0,
  }) {
    final cost = buyPrice * shares + buyCommission;
    final proceeds = sellPrice * shares - sellCommission;
    final pnl = proceeds - cost;
    return (profitLoss: pnl, returnPercent: pnl / cost * 100);
  }

  double stockAverageCost(List<double> prices, List<int> shares) {
    if (prices.length != shares.length || prices.isEmpty) {
      throw ArgumentError('prices/shares must have same non-zero length');
    }
    double totalCost = 0;
    int totalShares = 0;
    for (int i = 0; i < prices.length; i++) {
      totalCost += prices[i] * shares[i];
      totalShares += shares[i];
    }
    return totalCost / totalShares;
  }

  int positionSizing({
    required double accountSize,
    required double riskPercent,
    required double entryPrice,
    required double stopLossPrice,
  }) {
    final riskAmount = accountSize * riskPercent / 100;
    final riskPerShare = (entryPrice - stopLossPrice).abs();
    if (riskPerShare == 0) {
      throw ArgumentError('entry and stop loss cannot be equal');
    }
    return (riskAmount / riskPerShare).floor();
  }

  double retirementRequiredSavings({
    required double annualExpenses,
    required double withdrawalRatePercent,
  }) {
    return annualExpenses / (withdrawalRatePercent / 100);
  }

  double retirementCorpusGrowth({
    required double currentSavings,
    required double monthlyContribution,
    required double annualRatePercent,
    required int years,
  }) {
    return futureValueWithMonthlyDeposit(
      initial: currentSavings,
      monthlyDeposit: monthlyContribution,
      annualRatePercent: annualRatePercent,
      months: years * 12,
    );
  }

  double profitMargin(double revenue, double cost) {
    return (revenue - cost) / revenue * 100;
  }

  double markupPercent(double cost, double sellingPrice) {
    return (sellingPrice - cost) / cost * 100;
  }

  double breakEvenRevenue({
    required double fixedCosts,
    required double contributionMarginPercent,
  }) {
    return fixedCosts / (contributionMarginPercent / 100);
  }

  ({double gross, double net}) paycheck({
    required double hourlyRate,
    required double hours,
    double overtimeHours = 0,
    double overtimeMultiplier = 1.5,
    double taxPercent = 0,
  }) {
    final gross = (hourlyRate * hours) + (hourlyRate * overtimeMultiplier * overtimeHours);
    final net = gross * (1 - taxPercent / 100);
    return (gross: gross, net: net);
  }

  double hourlyToAnnual(double hourlyRate, {double hoursPerWeek = 40}) {
    return hourlyRate * hoursPerWeek * 52;
  }

  double annualToHourly(double annualSalary, {double hoursPerWeek = 40}) {
    return annualSalary / (hoursPerWeek * 52);
  }
}
