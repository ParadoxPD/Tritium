import 'dart:math' as math;

import 'package:app/services/finance_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final s = FinanceService();
  Matcher near(num value, [double delta = 0.005]) => closeTo(value, delta);

  test('currency', () {
    final snapshot = CurrencyRateSnapshot(
      baseCurrency: 'USD',
      updatedAt: DateTime(2026),
      rates: const {'USD': 1, 'EUR': 0.8, 'BAD': 0},
    );
    double convert(String from, String to) =>
        s.convertCurrency(amount: 100, from: from, to: to, snapshot: snapshot);
    expect(convert('USD', 'EUR'), near(80));
    expect(convert('EUR', 'USD'), near(125));
    expect(() => convert('USD', 'XXX'), throwsArgumentError);
    expect(() => convert('BAD', 'USD'), throwsArgumentError);
  });

  test('tax and discounts', () {
    expect(s.addSalesTax(100, 8), near(108));
    expect(s.removeSalesTax(108, 8), near(100));
    expect(s.applyMultipleTaxes(100, [10, 10]), near(121));
    expect(s.applyMultipleTaxes(100, []), 100);
    expect(s.applyDiscount(80, 25), 60);
    expect(s.applyDiscount(80, 100), 0);
    expect(s.applyMultipleDiscounts(100, [50, 50]), 25);
    expect(s.savingsAmount(100, 75), 25);
    expect(() => s.applyDiscount(80, 101), throwsArgumentError);
    expect(() => s.removeSalesTax(80, -100), throwsArgumentError);
  });

  test('tips and value', () {
    final tip = s.tipCalculator(bill: 80, tipPercent: 25, split: 4);
    expect((tip.tipAmount, tip.totalAmount, tip.perPerson), (20, 100, 25));
    expect(
      () => s.tipCalculator(bill: 1, tipPercent: 1, split: 0),
      throwsArgumentError,
    );
    expect(s.unitPrice(10, 4), 2.5);
    expect(s.bestValueIndex([10, 9, 12], [2, 2, 3]), 2);
    expect(() => s.bestValueIndex([], []), throwsArgumentError);
    expect(() => s.unitPrice(1, 0), throwsArgumentError);
  });

  test('loans', () {
    double pay(double rate) => s.monthlyLoanPayment(
      principal: 100000,
      annualRatePercent: rate,
      termMonths: 360,
    );
    expect(pay(6), near(599.55));
    expect(pay(0), near(277.78));
    expect(pay(1e-9), near(277.78), reason: 'tiny rates must stay accurate');
    final totals = s.loanTotals(
      principal: 100000,
      annualRatePercent: 6,
      termMonths: 360,
    );
    expect(totals.totalPaid, near(215838.19, 0.01));
    expect(totals.totalInterest, near(115838.19, 0.01));
    expect(
      s.mortgageMonthlyPayment(
        principal: 100000,
        annualRatePercent: 6,
        termMonths: 360,
        annualPropertyTax: 1200,
        annualInsurance: 600,
        monthlyPmi: 50,
      ),
      near(799.55),
    );
    expect(
      () => s.monthlyLoanPayment(
        principal: 1,
        annualRatePercent: 1,
        termMonths: 0,
      ),
      throwsArgumentError,
    );
  });

  test('amortization always ends at zero', () {
    for (final (rate, extra) in [(0.0, 0.0), (6.0, 0.0), (6.0, 500.0)]) {
      final rows = s.amortizationSchedule(
        principal: 10000,
        annualRatePercent: rate,
        termMonths: 24,
        extraPayment: extra,
      );
      expect(rows.last.remainingBalance, 0);
      expect(rows.length, extra == 0 ? 24 : lessThan(24));
      expect(rows.fold(0.0, (sum, r) => sum + r.principal), near(10000));
      expect(rows.first.month, 1);
      expect(rows.first.interest, near(10000 * rate / 1200));
    }
  });

  test('interest and growth', () {
    expect(
      s.simpleInterest(principal: 1000, annualRatePercent: 5, years: 2),
      near(100),
    );
    expect(
      s.compoundInterest(principal: 1000, annualRatePercent: 12, years: 1),
      near(1126.83),
    );
    expect(
      s.continuousCompounding(
        principal: 1000,
        annualRatePercent: 100,
        years: 1,
      ),
      near(1000 * math.e),
    );
    expect(s.apy(12, 12), near(12.6825, 1e-4));
    expect(s.apy(0, 12), 0);
    expect(s.ruleOf72Years(8), 9);
    expect(s.doublingTime(100), closeTo(1, 1e-12));
    expect(
      s.futureValue(present: 1000, annualRatePercent: 10, years: 2),
      near(1210),
    );
    expect(() => s.doublingTime(0), throwsArgumentError);
    expect(() => s.apy(5, 0), throwsArgumentError);
    expect(
      () => s.futureValue(present: 1, annualRatePercent: -100, years: 1),
      throwsArgumentError,
    );
  });

  test('monthly deposits round-trip', () {
    for (final rate in [0.0, 6.0]) {
      final goal = s.futureValueWithMonthlyDeposit(
        initial: 1000,
        monthlyDeposit: 100,
        annualRatePercent: rate,
        months: 12,
      );
      expect(goal, near(rate == 0 ? 2200 : 2295.23, 0.02));
      final deposit = s.requiredMonthlyDeposit(
        goal: goal,
        initial: 1000,
        annualRatePercent: rate,
        months: 12,
      );
      expect(deposit, near(100));
    }
    expect(
      s.retirementCorpusGrowth(
        currentSavings: 0,
        monthlyContribution: 100,
        annualRatePercent: 0,
        years: 10,
      ),
      12000,
    );
    expect(
      s.retirementRequiredSavings(
        annualExpenses: 40000,
        withdrawalRatePercent: 4,
      ),
      near(1000000),
    );
  });

  test('investments', () {
    expect(s.roi(gain: 150, cost: 100), 50);
    expect(
      s.annualizedReturn(initial: 100, finalValue: 121, years: 2),
      near(10),
    );
    expect(s.annualizedReturn(initial: 100, finalValue: 0, years: 2), -100);
    final stock = s.stockProfitLoss(
      buyPrice: 10,
      sellPrice: 15,
      shares: 10,
      buyCommission: 5,
      sellCommission: 5,
    );
    expect(stock.profitLoss, 40);
    expect(stock.returnPercent, near(38.095));
    expect(s.stockAverageCost([10, 20], [1, 3]), 17.5);
    expect(() => s.stockAverageCost([10], [0]), throwsArgumentError);
    int size(double stop) => s.positionSizing(
      accountSize: 10000,
      riskPercent: 1,
      entryPrice: 50,
      stopLossPrice: stop,
    );
    expect(size(47), 33);
    expect(size(53), 33, reason: 'short positions stop above the entry');
    expect(() => size(50), throwsArgumentError);
  });

  test('business and pay', () {
    expect(
      s.breakEvenUnits(
        fixedCosts: 1000,
        pricePerUnit: 15,
        variableCostPerUnit: 5,
      ),
      100,
    );
    expect(
      () => s.breakEvenUnits(
        fixedCosts: 1000,
        pricePerUnit: 5,
        variableCostPerUnit: 5,
      ),
      throwsArgumentError,
    );
    expect(
      s.breakEvenRevenue(fixedCosts: 1000, contributionMarginPercent: 50),
      2000,
    );
    expect(s.profitMargin(200, 150), 25);
    expect(s.markupPercent(100, 150), 50);
    final pay = s.paycheck(
      hourlyRate: 20,
      hours: 40,
      overtimeHours: 2,
      taxPercent: 10,
    );
    expect(pay.gross, 860);
    expect(pay.net, near(774));
    expect(s.hourlyToAnnual(20), 41600);
    expect(s.annualToHourly(41600), 20);
    expect(() => s.annualToHourly(1, hoursPerWeek: 0), throwsArgumentError);
  });
}
