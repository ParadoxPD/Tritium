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
      ToolField.choice('Service quality', [
        'Custom',
        'Poor (10%)',
        'Standard (15%)',
        'Good (18%)',
        'Great (20%)',
      ]),
    ],
    (i) {
      final tipPercent = switch (i.choice(4)) {
        1 => 10.0,
        2 => 15.0,
        3 => 18.0,
        4 => 20.0,
        _ => i.number(1),
      };
      final r = _service.tipCalculator(
        bill: i.number(0),
        tipPercent: tipPercent,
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
    'discount_compare',
    'Compare Discounts',
    const [
      ToolField.number('Price A', '100'),
      ToolField.numbers('Discounts A (%)', '20, 10'),
      ToolField.number('Price B', '95'),
      ToolField.numbers('Discounts B (%)', '25'),
    ],
    (i) {
      final finalA = _service.applyMultipleDiscounts(i.number(0), i.numbers(1));
      final finalB = _service.applyMultipleDiscounts(i.number(2), i.numbers(3));
      final better = (finalA - finalB).abs() < 1e-9
          ? 'Same price'
          : (finalA < finalB ? 'Offer A' : 'Offer B');
      return {
        'Offer A final': Money(finalA),
        'Offer B final': Money(finalB),
        'Better deal': better,
        'Difference': Money((finalA - finalB).abs()),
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
      ToolField.choice('Preset rate', [
        'Custom',
        'US avg (7.25%)',
        'UK VAT (20%)',
        'EU VAT (19%)',
        'Canada GST (5%)',
        'India GST (18%)',
      ]),
    ],
    (i) {
      final price = i.number(0);
      final taxes = switch (i.choice(3)) {
        1 => const [7.25],
        2 => const [20.0],
        3 => const [19.0],
        4 => const [5.0],
        5 => const [18.0],
        _ => i.numbers(1),
      };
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
    'best_value_units',
    'Unit Price (Mixed Units & Bulk)',
    [
      const ToolField.number('Price A', '4.50'),
      const ToolField.number('Amount A', '500'),
      ToolField.choice('Unit A', ['g', 'kg', 'oz', 'lb', 'mL', 'L', 'fl oz']),
      const ToolField.number('Bulk discount A (%)', '0'),
      const ToolField.number('Price B', '9.00'),
      const ToolField.number('Amount B', '2.5'),
      ToolField.choice('Unit B', ['lb', 'g', 'kg', 'oz', 'mL', 'L', 'fl oz']),
      const ToolField.number('Bulk discount B (%)', '10'),
    ],
    (i) {
      const mass = {
        'g': 1.0,
        'kg': 1000.0,
        'oz': 28.349523125,
        'lb': 453.59237,
      };
      const vol = {'mL': 1.0, 'L': 1000.0, 'fl oz': 29.5735295625};
      final unitA = ['g', 'kg', 'oz', 'lb', 'mL', 'L', 'fl oz'][i.choice(2)];
      final unitB = ['lb', 'g', 'kg', 'oz', 'mL', 'L', 'fl oz'][i.choice(6)];
      final isMassA = mass.containsKey(unitA);
      if (isMassA != mass.containsKey(unitB)) {
        throw ArgumentError('Both items must use mass units or both volume');
      }
      final factors = isMassA ? mass : vol;
      final baseLabel = isMassA ? 'per 100 g' : 'per 100 mL';
      final effA = i.number(0) * (1 - i.number(3) / 100);
      final effB = i.number(4) * (1 - i.number(7) / 100);
      final perBaseA =
          _service.unitPrice(effA, i.number(1) * factors[unitA]!) * 100;
      final perBaseB =
          _service.unitPrice(effB, i.number(5) * factors[unitB]!) * 100;
      return {
        'Item A ($baseLabel)': Money(perBaseA),
        'Item B ($baseLabel)': Money(perBaseB),
        'Better value': perBaseA <= perBaseB ? 'Item A' : 'Item B',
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
    'loan_compare',
    'Compare Loans & APR',
    const [
      ToolField.number('Amount', '20000'),
      ToolField.number('Loan A rate (%)', '6'),
      ToolField.whole('Loan A term (months)', '60', min: 1, max: 1200),
      ToolField.number('Loan A fees', '500'),
      ToolField.number('Loan B rate (%)', '5.5'),
      ToolField.whole('Loan B term (months)', '48', min: 1, max: 1200),
      ToolField.number('Loan B fees', '1000'),
    ],
    (i) {
      final principal = i.number(0);
      double effectiveApr(double rate, int months, double fees) {
        final payment = _service.monthlyLoanPayment(
          principal: principal,
          annualRatePercent: rate,
          termMonths: months,
        );
        final net = principal - fees;
        if (net <= 0) throw ArgumentError('Fees must be less than the loan');
        var lo = 0.0;
        var hi = 200.0;
        for (var step = 0; step < 50; step++) {
          final mid = (lo + hi) / 2;
          final p = _service.monthlyLoanPayment(
            principal: net,
            annualRatePercent: mid,
            termMonths: months,
          );
          if (p < payment) {
            lo = mid;
          } else {
            hi = mid;
          }
        }
        return (lo + hi) / 2;
      }

      final totA = _service.loanTotals(
        principal: principal,
        annualRatePercent: i.number(1),
        termMonths: i.whole(2),
      );
      final totB = _service.loanTotals(
        principal: principal,
        annualRatePercent: i.number(4),
        termMonths: i.whole(5),
      );
      final costA = totA.totalPaid + i.number(3);
      final costB = totB.totalPaid + i.number(6);
      return {
        'Loan A total cost': Money(costA),
        'Loan A effective APR': Percent(
          effectiveApr(i.number(1), i.whole(2), i.number(3)),
        ),
        'Loan B total cost': Money(costB),
        'Loan B effective APR': Percent(
          effectiveApr(i.number(4), i.whole(5), i.number(6)),
        ),
        'Cheaper overall': costA <= costB ? 'Loan A' : 'Loan B',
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
    'mortgage_planner',
    'Mortgage: Refinance, Affordability & Rent vs Buy',
    const [
      ToolField.number('Current balance', '250000'),
      ToolField.number('Current rate (%)', '6.5'),
      ToolField.number('New rate (%)', '5.5'),
      ToolField.whole('Term (years)', '30', min: 1, max: 100),
      ToolField.number('Refinance closing costs', '4000'),
      ToolField.number('Monthly income', '8000'),
      ToolField.number('Comparable monthly rent', '2200'),
    ],
    (i) {
      final months = i.whole(3) * 12;
      final oldPay = _service.monthlyLoanPayment(
        principal: i.number(0),
        annualRatePercent: i.number(1),
        termMonths: months,
      );
      final newPay = _service.monthlyLoanPayment(
        principal: i.number(0),
        annualRatePercent: i.number(2),
        termMonths: months,
      );
      final monthlySavings = oldPay - newPay;
      final rawBreakEven = monthlySavings > 0
          ? i.number(4) / monthlySavings
          : double.nan;
      final breakEvenMonths = rawBreakEven.isFinite
          ? rawBreakEven.ceil()
          : null;
      // Standard 28% front-end housing ratio.
      final affordablePayment = i.number(5) * 0.28;
      final r = i.number(2) / 100 / 12;
      final maxLoan = r == 0
          ? affordablePayment * months
          : affordablePayment * (1 - math.pow(1 + r, -months)) / r;
      final diffRent = newPay - i.number(6);
      return {
        'Monthly refinance savings': Money(monthlySavings),
        'Refinance break-even (months)': breakEvenMonths ?? 'No savings',
        'Affordable payment (28% rule)': Money(affordablePayment),
        'Estimated max loan': Money(maxLoan),
        'Buy vs rent (per month)': diffRent <= 0
            ? 'Buying saves ${Money(-diffRent)}'
            : 'Renting saves ${Money(diffRent)}',
      };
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
      ToolField.number('Inflation (%)', '2.5'),
      ToolField.whole('Current age', '35', min: 0, max: 120),
    ],
    (i) {
      final years = i.whole(5);
      final needed = _service.retirementRequiredSavings(
        annualExpenses: i.number(0),
        withdrawalRatePercent: i.number(1),
      );
      final saved = _service.retirementCorpusGrowth(
        currentSavings: i.number(2),
        monthlyContribution: i.number(3),
        annualRatePercent: i.number(4),
        years: years,
      );
      final realSaved = saved / math.pow(1 + i.number(6) / 100, years);
      return {
        'Retirement age': i.whole(7) + years,
        'Savings needed': Money(needed),
        'Projected savings': Money(saved),
        'In today\'s money': Money(realSaved),
        'Enough (inflation-adjusted)': realSaved >= needed,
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
      ToolField.number('Operating expenses', '0'),
    ],
    (i) {
      final cost = i.number(0);
      final price = i.number(1);
      final expenses = i.number(2);
      final netProfit = price - cost - expenses;
      return {
        'Profit': Money(price - cost),
        'Margin': Percent(_service.profitMargin(price, cost)),
        'Markup': Percent(_service.markupPercent(cost, price)),
        'Net profit': Money(netProfit),
        'Net margin': Percent(price == 0 ? 0 : (netProfit / price) * 100),
      };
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
