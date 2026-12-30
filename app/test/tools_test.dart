import 'package:app/tools/tool.dart';
import 'package:app/tools/tool_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

Tool _tool(String id) => allTools.firstWhere((t) => t.id == id);

List<String> _defaults(Tool tool) => [
  for (final f in tool.fields)
    f.kind == FieldKind.date ? '2024-02-29' : f.initial,
];

void main() {
  /// Runs a tool with its example values, changed at some positions.
  Map<String, String> run(String id, [Map<int, String> changes = const {}]) {
    final tool = _tool(id);
    final texts = _defaults(tool);
    changes.forEach((i, text) => texts[i] = text);
    return tool.run(texts);
  }

  test('ids are unique', () {
    expect({for (final t in allTools) t.id}, hasLength(allTools.length));
  });

  for (final tool in allTools) {
    test('${tool.id} works with its example', () {
      final results = tool.run(_defaults(tool));
      expect(results, isNotEmpty);
      for (final MapEntry(:key, :value) in results.entries) {
        expect(value, isNot('Undefined'), reason: key);
        expect(value, isNotEmpty, reason: key);
      }
    });

    test('${tool.id} survives any input', () {
      const extremes = {
        FieldKind.number: ['', 'x', '0', '-1', '1e308', '-1e308', '1e-320'],
        FieldKind.whole: ['', '1.5', '0', '-1', '1', '999999999999999'],
        FieldKind.numbers: ['', '0', '0,0', '-1,-1', '1e308,1e308', 'a,b'],
        FieldKind.wholes: ['', '0', '0,0', '-1,-1', '999999999999999,7'],
        FieldKind.text: ['', ' ', '🙂', '999999999d99999999'],
        FieldKind.date: ['', '0001-01-01', '9999-12-31', '2023-02-30'],
        FieldKind.time: ['', '00:00', '23:59', '24:00'],
      };
      for (var i = 0; i < tool.fields.length; i++) {
        final field = tool.fields[i];
        final values = field.kind == FieldKind.choice
            ? field.options
            : extremes[field.kind]!;
        for (final value in values) {
          final texts = _defaults(tool)..[i] = value;
          try {
            for (final text in tool.run(texts).values) {
              expect(text, isNot(contains('NaN')), reason: '$texts');
              expect(text, isNot(contains('Infinity')), reason: '$texts');
            }
          } on ArgumentError catch (e) {
            expect('${e.message}', isNotEmpty, reason: '$texts');
          }
        }
      }
    });
  }

  test('algebra', () {
    expect(run('algebra.percentage')['x% of y'], '50');
    expect(run('algebra.percentage')['x as a percentage of y'], '12.5%');
    expect(run('algebra.percentage_change')['Change'], '25%');
    expect(run('algebra.ratio')['Simplified'], '2 : 3');
    expect(run('algebra.fractions')['Result'], '5/6');
    expect(run('algebra.fractions', {2: '−'})['Result'], '1/6');
    expect(run('algebra.fractions', {2: '×'})['Result'], '1/6');
    expect(run('algebra.fractions', {2: '÷'})['Mixed number'], '1 1/2');
    expect(run('algebra.decimal_to_fraction')['Mixed number'], '2 3/4');
    expect(run('algebra.mixed_number')['Fraction'], '11/4');
    expect(run('algebra.averages')['Mode'], '4');
    expect(run('algebra.gcd_lcm')['LCM'], '36');
    expect(run('algebra.number_facts')['Prime factors'], '2^2 × 7');
    expect(run('algebra.number_facts', {0: '1'})['Prime factors'], 'None');
    expect(run('algebra.nth_prime')['Prime'], '541');
    expect(run('algebra.primes', {1: '10'})['Twin primes'], '(3, 5), (5, 7)');
    expect(run('algebra.counting')['Derangements'], '44');
    expect(run('algebra.repeated_permutations')['Arrangements'], '34650');
  });

  test('geometry', () {
    expect(run('geometry.triangle')['Area'], '6');
    expect(run('geometry.triangle')['Right triangle'], 'Yes');
    expect(run('geometry.rhombus')['Side'], '5');
    expect(run('geometry.points_3d')['Distance'], '7');
    expect(run('geometry.line', {2: '0'})['Slope'], 'Vertical line');
    expect(
      run('geometry.intersection', {3: '1', 4: '-1'})['Intersection'],
      contains('parallel'),
    );
    expect(
      () => run('geometry.intersection', {0: '0', 1: '0'}),
      throwsArgumentError,
    );
    expect(() => run('geometry.polygon', {0: '1,2'}), throwsArgumentError);
    expect(run('geometry.triangle')['Type'], 'scalene, right');
    expect(
      run('geometry.triangle', {0: '2', 1: '2', 2: '2'})['Type'],
      'equilateral, acute',
    );
    expect(
      run('geometry.triangle', {0: '2', 1: '2', 2: '3'})['Type'],
      'isosceles, obtuse',
    );
    expect(run('geometry.circle_general')['Center x'], '1');
    expect(run('geometry.circle_general')['Center y'], '-2');
    expect(run('geometry.circle_general')['Radius'], '3');
    expect(
      () => run('geometry.circle_general', {0: '0', 1: '0', 2: '1'}),
      throwsArgumentError,
    );
    expect(run('geometry.line_circle')['Intersections'], '2');
    expect(
      run('geometry.line_circle', {0: '1', 1: '0', 2: '-2'})['Intersections'],
      '1',
    );
    expect(
      run('geometry.line_circle', {0: '1', 1: '0', 2: '-3'})['Intersections'],
      '0',
    );
  });

  test('finance', () {
    expect(run('finance.tip')['Per person'], '46.00 USD');
    const rounding = {
      'None': '92.40',
      'Round up': '93.00',
      'Round down': '92.00',
    };
    rounding.forEach((option, total) {
      final tip = run('finance.tip', {0: '80.35', 3: option});
      expect(tip['Total'], '$total USD');
    });
    expect(
      run('finance.tip', {0: '80.35', 1: '0', 3: 'Round down'})['Tip'],
      '0.00 USD',
      reason: 'never pays less than the bill',
    );
    expect(run('finance.return')['Gain or loss'], '500.00 USD');
    expect(run('finance.discount')['Final price'], '72.00 USD');
    expect(run('finance.sales_tax')['Price with tax'], '108.25 USD');
    expect(
      run('finance.sales_tax', {
        0: '108.25',
        2: 'Already included',
      })['Price before tax'],
      '100.00 USD',
    );
    expect(run('finance.best_value')['Best value'], 'Item 2');
    expect(run('finance.loan')['Monthly payment'], '386.66 USD');
    expect(
      run('finance.loan', {3: '100'}),
      contains('Months with extra payment'),
    );
    expect(run('finance.break_even')['Units'], '500');
    expect(run('finance.margin')['Margin'], '40%');
    expect(run('finance.salary')['Per year'], '52,000.00 USD');
    expect(
      run('finance.salary', {0: '52000', 1: 'Year'})['Per hour'],
      '25.00 USD',
    );
  });

  test('health', () {
    expect(run('health.bmi')['Category'], 'Normal');
    final imperial = run('health.bmi', {
      0: 'Imperial (lb, in)',
      1: '154.3236',
      2: '68.8976',
    });
    expect(double.parse(imperial['BMI']!), closeTo(22.857, 0.001));
    expect(imperial['Healthy weight'], endsWith('lb'));
    expect(run('health.pace')['Pace per km'], '5:00');
    expect(run('health.pace')['Race time at this pace'], '1:45:29');
    expect(() => run('health.calories', {5: '5'}), throwsArgumentError);
    expect(run('health.macros', {0: 'Keto (25/5/70)'})['Carbs (g)'], '25');
    expect(run('health.calories')['Within typical healthy rate'], 'Yes');
    expect(
      run('health.calories', {6: '-1500'})['Within typical healthy rate'],
      'No',
    );
    expect(run('health.pregnancy')['Due date'], '2024-12-05');
  });

  test('dates and times', () {
    final leap = run('date.difference', {0: '2024-01-31', 1: '2024-03-01'});
    expect(leap['Days'], '30');
    expect(leap['Calendar'], '0 years, 1 months, 1 days');
    expect(run('date.add', {0: '2024-01-31'})['Date'], '2024-02-29');
    expect(
      run('date.business_days', {
        0: '2024-12-24',
        1: '1',
        2: 'Yes',
      })['Deadline'],
      '2024-12-26',
    );
    expect(run('date.facts', {0: '2021-01-01'})['ISO week'], '53');
    expect(run('date.work_time')['Hours per day'], '8');
    expect(
      run('date.work_time', {0: '22:00', 1: '06:00', 2: '0'})['Hours per day'],
      '8',
    );
    expect(run('date.time_zone')['Time'], '17:30');
    expect(run('date.time_zone', {0: '01:00', 2: '-5'})['Day'], 'Previous day');
    expect(run('date.add_time', {1: '50'})['Day'], '+2 days');
    expect(run('date.duration')['Hours and minutes'], '8:30');
    expect(
      run('date.duration', {0: '22:00', 1: '06:15'})['Decimal hours'],
      '8.25',
    );
    final clock = run('date.world_clock', {0: '20:00'});
    expect(clock['Mumbai (UTC+5:30)'], '01:30 (Next day)');
    expect(clock['New York (UTC-5)'], '15:00');
    expect(() => run('date.time_zone', {2: '15'}), throwsArgumentError);
    expect(() => run('date.facts', {0: '2023-02-29'}), throwsArgumentError);
  });

  test('random', () {
    final numbers = run('random.integers')['Numbers']!.split(', ');
    expect(numbers.toSet(), hasLength(5));
    expect(run('random.coins', {0: '1'})['Result'], matches('Heads|Tails'));
    expect(run('random.lottery')['Main']!.split(', '), hasLength(6));
    expect(run('random.lottery', {3: '0'}), isNot(contains('Bonus')));
    expect(
      run('random.lottery', {0: 'Powerball'})['Main']!.split(', '),
      hasLength(5),
    );
    expect(
      run('random.lottery', {0: 'Mega Millions'})['Main']!.split(', '),
      hasLength(5),
    );
    expect(run('random.password')['Password'], hasLength(16));
    expect(run('random.uuid')['UUID v4'], hasLength(36));
    expect(run('random.uuid', {0: '3'})['UUIDs']!.split('\n'), hasLength(3));
    expect(() => run('random.picker', {0: ' , '}), throwsArgumentError);
    expect(run('random.strings', {1: ''}), isNot(contains('Custom')));
  });

  test('science', () {
    final bits = run('advanced.bitwise', {0: '-1', 1: '15', 2: '31'});
    expect(bits['a AND b'], '15');
    expect(bits['a << shift'], '-2147483648');
    expect(bits['a in hexadecimal'], '0xFFFFFFFF');
    const outputs = {
      'AND': '0001',
      'OR': '0111',
      'XOR': '0110',
      'NAND': '1110',
      'NOR': '1000',
      'XNOR': '1001',
      'IMPLIES (A → B)': '1101',
    };
    outputs.forEach((gate, table) {
      expect(run('advanced.boolean', {0: gate}).values.join(), table);
    });
    final text = run('advanced.unicode');
    expect(text['Code points'], 'U+0041 U+00E9 U+1F642');
    expect(text['UTF-8'], '41 C3 A9 F0 9F 99 82');
    expect(run('advanced.photography')['Print size (in)'], '20.0 × 13.3');
    expect(run('advanced.photography', {5: '100'})['Sharp to (m)'], '∞');
    expect(run('advanced.music')['Note'], 'A4');
  });

  test('searches by name and category, and ignores unknown ids', () {
    expect(searchTools(' BMI ').single.id, 'health.bmi');
    expect(searchTools('science').map((t) => t.category).toSet(), {
      ToolCategory.science,
    });
    expect(searchTools('zzz'), isEmpty);
    expect(toolsWithIds(['x', 'health.bmi']).single.name, 'BMI');
  });

  test('describes values for display', () {
    String show(Object? v) => Tool.describe(v, const .new(), 'EUR');
    expect(show(null), 'None');
    expect(show(double.nan), 'Undefined');
    expect(show(const Money(1234567.891)), '1,234,567.89 EUR');
    expect(show(const Money(-0.001)), '0.00 EUR');
    expect(show(const Money(double.infinity)), 'Undefined');
    expect(show(const Percent(double.nan)), 'Undefined');
    expect(show(<int>[]), 'None');
    expect(show(false), 'No');
    expect(show(DateTime(33, 4, 3)), '0033-04-03');
  });
}
