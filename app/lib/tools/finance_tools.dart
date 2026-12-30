import 'dart:math' as math;

import 'package:app/services/finance_service.dart';
import 'package:app/tools/tool.dart';

final _service = FinanceService();

Tool _tool(
  String id,
  String name,
  List<ToolField> fields,
  Map<String, Object?> Function(ToolInput) compute,
) => Tool('finance.$id', name, ToolCategory.finance, fields, compute);

/// Shopping, loans, savings, investments and pay.
final financeTools = [
  _tool(
    'tip',
    'Tip & Split',
    [
      const ToolField.number('Bill', '80'),
      const ToolField.number('Tip (%)', '15'),
      const ToolField.whole('People', '2', max: 1000000),
      ToolField.choice('Rounding', ['None', 'Round up', 'Round down']),
    ],
    (i) {
      final r = _service.tipCalculator(
        bill: i.number(0),
        tipPercent: i.number(1),
        split: i.whole(2),
      );
      final total = switch (i.choice(3)) {
        1 => r.totalAmount.ceilToDouble(),
        // Never below the bill itself.
        2 => math.max(i.number(0), r.totalAmount.floorToDouble()),
        _ => r.totalAmount,
      };
      return {
        'Tip': Money(total - i.number(0)),
        'Total': Money(total),
        'Per person': Money(total / i.whole(2)),
      };
    },
  ),
  _tool(
    'discount',
    'Discount',
    const [
      ToolField.number('Price', '100'),
      ToolField.numbers('Discounts (%), applied in turn', '20, 10'),
    ],
    (i) {
      final price = i.number(0);
      final reduced = _service.applyMultipleDiscounts(price, i.numbers(1));
      return {
        'Final price': Money(reduced),
        'You save': Money(_service.savingsAmount(price, reduced)),
      };
    },
  ),
  _tool(
    'sales_tax',
    'Sales Tax',
    [
      const ToolField.number('Price', '100'),
      const ToolField.numbers('Taxes (%), applied in turn', '8.25'),
      ToolField.choice('Tax is', ['Added', 'Already included']),
    ],
    (i) {
      final (price, taxes) = (i.number(0), i.numbers(1));
      final result = i.flag(2)
          ? taxes.fold(price, _service.removeSalesTax)
          : _service.applyMultipleTaxes(price, taxes);
      return {
        i.flag(2) ? 'Price before tax' : 'Price with tax': Money(result),
        'Tax': Money((result - price).abs()),
      };
    },
  ),
  _tool(
    'best_value',
    'Best Value',
    const [
      ToolField.numbers('Prices', '4.50, 7.20'),
      ToolField.numbers('Amounts', '500, 900'),
    ],
    (i) {
      final (prices, units) = (i.numbers(0), i.numbers(1));
      final best = _service.bestValueIndex(prices, units);
      return {
        'Best value': 'Item ${best + 1}',
        for (var k = 0; k < prices.length; k++)
          'Unit price of item ${k + 1}': _service.unitPrice(
            prices[k],
            units[k],
          ),
      };
    },
  ),
  _tool(
    'currency',
    'Currency Conversion',
    const [
      ToolField.number('Amount', '100'),
      ToolField.number('Exchange rate', '1.08'),
    ],
    (i) {
      // Offline on purpose: the user enters the rate their bank offers.
      final rates = CurrencyRateSnapshot(
        baseCurrency: 'from',
        updatedAt: DateTime.now(),
        rates: {'from': 1, 'to': i.number(1)},
      );
      double convert(String from, String to) => _service.convertCurrency(
        amount: i.number(0),
        from: from,
        to: to,
        snapshot: rates,
      );
      return {
        'Converted': convert('from', 'to'),
        'The other way round': convert('to', 'from'),
      };
    },
  ),
  _tool(
    'loan',
    'Loan',
    const [
      ToolField.number('Amount', '20000'),
      ToolField.number('Annual rate (%)', '6'),
      ToolField.whole('Term (months)', '60', min: 1, max: 1200),
      ToolField.number('Extra monthly payment', '0'),
    ],
    (i) {
      final (principal, rate, months) = (i.number(0), i.number(1), i.whole(2));
      final totals = _service.loanTotals(
        principal: principal,
        annualRatePercent: rate,
        termMonths: months,
      );
      final schedule = _service.amortizationSchedule(
        principal: principal,
        annualRatePercent: rate,
        termMonths: months,
        extraPayment: i.number(3),
      );
      final interest = schedule.fold(0.0, (sum, p) => sum + p.interest);
      return {
        'Monthly payment': Money(
          _service.monthlyLoanPayment(
            principal: principal,
            annualRatePercent: rate,
            termMonths: months,
          ),
        ),
        'Total paid': Money(totals.totalPaid),
        'Total interest': Money(totals.totalInterest),
        if (i.number(3) > 0) ...{
          'Months with extra payment': schedule.length,
          'Interest saved': Money(totals.totalInterest - interest),
        },
        'Balance after each year': [
          for (final p in schedule)
            if (p.month % 12 == 0 || p == schedule.last)
              Money(p.remainingBalance),
        ],
      };
    },
  ),
  _tool(
    'mortgage',
    'Mortgage',
    const [
      ToolField.number('Loan amount', '300000'),
      ToolField.number('Annual rate (%)', '6.5'),
      ToolField.whole('Term (years)', '30', min: 1, max: 100),
      ToolField.number('Property tax per year', '3600'),
      ToolField.number('Insurance per year', '1200'),
      ToolField.number('PMI per month', '0'),
    ],
    (i) => {
      'Monthly payment': Money(
        _service.mortgageMonthlyPayment(
          principal: i.number(0),
          annualRatePercent: i.number(1),
          termMonths: i.whole(2) * 12,
          annualPropertyTax: i.number(3),
          annualInsurance: i.number(4),
          monthlyPmi: i.number(5),
        ),
      ),
      'Loan part': Money(
        _service.monthlyLoanPayment(
          principal: i.number(0),
          annualRatePercent: i.number(1),
          termMonths: i.whole(2) * 12,
        ),
      ),
    },
  ),
  _tool(
    'interest',
    'Interest',
    const [
      ToolField.number('Principal', '1000'),
      ToolField.number('Annual rate (%)', '5'),
      ToolField.number('Years', '10'),
      ToolField.whole('Compounds per year', '12', max: 1000000),
    ],
    (i) {
      final (principal, rate, years) = (i.number(0), i.number(1), i.number(2));
      return {
        'Simple interest': Money(
          _service.simpleInterest(
            principal: principal,
            annualRatePercent: rate,
            years: years,
          ),
        ),
        'Balance, compounded': Money(
          _service.compoundInterest(
            principal: principal,
            annualRatePercent: rate,
            years: years,
            compoundsPerYear: i.whole(3),
          ),
        ),
        'Balance, compounded yearly': Money(
          _service.futureValue(
            present: principal,
            annualRatePercent: rate,
            years: years,
          ),
        ),
        'Balance, compounded continuously': Money(
          _service.continuousCompounding(
            principal: principal,
            annualRatePercent: rate,
            years: years,
          ),
        ),
        'Effective annual rate': Percent(_service.apy(rate, i.whole(3))),
      };
    },
  ),
  _tool(
    'doubling',
    'Doubling Time',
    const [ToolField.number('Annual rate (%)', '7')],
    (i) => {
      'Years to double': _service.doublingTime(i.number(0)),
      'Rule of 72': _service.ruleOf72Years(i.number(0)),
    },
  ),
  _tool(
    'savings',
    'Savings Plan',
    const [
      ToolField.number('Initial balance', '1000'),
      ToolField.number('Monthly deposit', '200'),
      ToolField.number('Annual rate (%)', '4'),
      ToolField.whole('Months', '120', max: 12000),
      ToolField.number('Goal', '50000'),
    ],
    (i) => {
      'Final balance': Money(
        _service.futureValueWithMonthlyDeposit(
          initial: i.number(0),
          monthlyDeposit: i.number(1),
          annualRatePercent: i.number(2),
          months: i.whole(3),
        ),
      ),
      'Monthly deposit to reach the goal': Money(
        _service.requiredMonthlyDeposit(
          goal: i.number(4),
          initial: i.number(0),
          annualRatePercent: i.number(2),
          months: i.whole(3),
        ),
      ),
    },
  ),
  _tool(
    'return',
    'Return on Investment',
    const [
      ToolField.number('Invested', '1000'),
      ToolField.number('Final value', '1500'),
      ToolField.number('Years', '3'),
    ],
    (i) => {
      'Gain or loss': Money(i.number(1) - i.number(0)),
      'Total return': Percent(
        _service.roi(gain: i.number(1), cost: i.number(0)),
      ),
      'Annualized return': Percent(
        _service.annualizedReturn(
          initial: i.number(0),
          finalValue: i.number(1),
          years: i.number(2),
        ),
      ),
    },
  ),
  _tool(
    'stock_profit',
    'Stock Profit',
    const [
      ToolField.number('Buy price', '50'),
      ToolField.number('Sell price', '65'),
      ToolField.whole('Shares', '100'),
      ToolField.number('Buy commission', '0'),
      ToolField.number('Sell commission', '0'),
    ],
    (i) {
      final r = _service.stockProfitLoss(
        buyPrice: i.number(0),
        sellPrice: i.number(1),
        shares: i.whole(2),
        buyCommission: i.number(3),
        sellCommission: i.number(4),
      );
      return {
        'Profit': Money(r.profitLoss),
        'Return': Percent(r.returnPercent),
      };
    },
  ),
  _tool(
    'stock_average',
    'Average Share Cost',
    const [
      ToolField.numbers('Prices', '50, 40'),
      ToolField.wholes('Shares', '10, 30'),
    ],
    (i) => {
      'Average cost': Money(
        _service.stockAverageCost(i.numbers(0), i.wholes(1)),
      ),
    },
  ),
  _tool(
    'position_size',
    'Position Size',
    const [
      ToolField.number('Account size', '10000'),
      ToolField.number('Risk (%)', '1'),
      ToolField.number('Entry price', '50'),
      ToolField.number('Stop loss price', '48'),
    ],
    (i) => {
      'Shares to buy': _service.positionSizing(
        accountSize: i.number(0),
        riskPercent: i.number(1),
        entryPrice: i.number(2),
        stopLossPrice: i.number(3),
      ),
    },
  ),
  _tool(
    'retirement',
    'Retirement',
    const [
      ToolField.number('Annual expenses', '40000'),
      ToolField.number('Withdrawal rate (%)', '4'),
      ToolField.number('Current savings', '50000'),
      ToolField.number('Monthly contribution', '1000'),
      ToolField.number('Annual return (%)', '6'),
      ToolField.whole('Years', '25', max: 200),
    ],
    (i) {
      final needed = _service.retirementRequiredSavings(
        annualExpenses: i.number(0),
        withdrawalRatePercent: i.number(1),
      );
      final saved = _service.retirementCorpusGrowth(
        currentSavings: i.number(2),
        monthlyContribution: i.number(3),
        annualRatePercent: i.number(4),
        years: i.whole(5),
      );
      return {
        'Savings needed': Money(needed),
        'Projected savings': Money(saved),
        'Enough': saved >= needed,
      };
    },
  ),
  _tool(
    'break_even',
    'Break-even Point',
    const [
      ToolField.number('Fixed costs', '10000'),
      ToolField.number('Price per unit', '50'),
      ToolField.number('Variable cost per unit', '30'),
    ],
    (i) {
      final (fixed, price, variable) = (i.number(0), i.number(1), i.number(2));
      return {
        'Units': _service.breakEvenUnits(
          fixedCosts: fixed,
          pricePerUnit: price,
          variableCostPerUnit: variable,
        ),
        'Revenue': Money(
          _service.breakEvenRevenue(
            fixedCosts: fixed,
            contributionMarginPercent: _service.profitMargin(price, variable),
          ),
        ),
      };
    },
  ),
  _tool(
    'margin',
    'Margin & Markup',
    const [
      ToolField.number('Cost', '60'),
      ToolField.number('Selling price', '100'),
    ],
    (i) => {
      'Profit': Money(i.number(1) - i.number(0)),
      'Margin': Percent(_service.profitMargin(i.number(1), i.number(0))),
      'Markup': Percent(_service.markupPercent(i.number(0), i.number(1))),
    },
  ),
  _tool(
    'paycheck',
    'Paycheck',
    const [
      ToolField.number('Hourly rate', '25'),
      ToolField.number('Regular hours', '40'),
      ToolField.number('Overtime hours', '5'),
      ToolField.number('Overtime multiplier', '1.5'),
      ToolField.number('Tax (%)', '20'),
    ],
    (i) {
      final r = _service.paycheck(
        hourlyRate: i.number(0),
        hours: i.number(1),
        overtimeHours: i.number(2),
        overtimeMultiplier: i.number(3),
        taxPercent: i.number(4),
      );
      return {'Gross': Money(r.gross), 'Net': Money(r.net)};
    },
  ),
  _tool(
    'salary',
    'Hourly & Annual Pay',
    [
      const ToolField.number('Pay', '25'),
      ToolField.choice('Pay is per', ['Hour', 'Year']),
      const ToolField.number('Hours per week', '40'),
    ],
    (i) => i.flag(1)
        ? {
            'Per hour': Money(
              _service.annualToHourly(i.number(0), hoursPerWeek: i.number(2)),
            ),
          }
        : {
            'Per year': Money(
              _service.hourlyToAnnual(i.number(0), hoursPerWeek: i.number(2)),
            ),
          },
  ),
];
