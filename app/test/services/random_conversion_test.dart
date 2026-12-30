import 'dart:convert';
import 'dart:math';

import 'package:app/core/unit_data.dart';
import 'package:app/models/unit_models.dart';
import 'package:app/services/conversion_service.dart';
import 'package:app/services/finance_service.dart';
import 'package:app/services/quick_access_service.dart';
import 'package:app/services/random_generator_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('RandomGeneratorService', () {
    final s = RandomGeneratorService(
      random: Random(1),
      secureRandom: Random(2),
    );

    test('integers', () {
      final values = s.randomIntegers(-2, 2, 500);
      expect(values.toSet(), {-2, -1, 0, 1, 2});
      expect(s.randomInt(5, 5), 5);
      expect(() => s.randomInt(2, 1), throwsArgumentError);
      expect(() => s.randomIntegers(1, 2, -1), throwsArgumentError);
      final wide = s.randomIntegers(0, 9007199254740991, 50);
      expect(wide.reduce(max), greaterThan(4294967296));
      expect(
        () => s.randomInt(-9007199254740991, 9007199254740991),
        throwsArgumentError,
      );
    });

    test('unique integers use up the range', () {
      final all = s.randomIntegers(1, 1000, 1000, noDuplicates: true);
      expect(all.toSet().length, 1000);
      expect((all.reduce(min), all.reduce(max)), (1, 1000));
      expect(
        () => s.randomIntegers(1, 3, 4, noDuplicates: true),
        throwsArgumentError,
      );
    });

    test('decimals stay in range', () {
      for (var i = 0; i < 200; i++) {
        expect(
          s.randomDecimal(0.05, 0.15, precision: 1),
          inInclusiveRange(0.05, 0.15),
        );
      }
      expect(() => s.randomDecimal(0, 1, precision: 16), throwsArgumentError);
    });

    test('dice', () {
      final roll = s.rollDiceNotation('3D6 + 2');
      expect(roll.notation, '3d6+2');
      expect(roll.rolls.length, 3);
      expect(roll.sum, roll.rolls.reduce((a, b) => a + b) + 2);
      expect(s.rollDice(1, 6).notation, '1d6');
      expect(s.rollDice(1, 6, modifier: -1).notation, '1d6-1');
      for (final bad in ['', 'd6', '0d6', '3d0', '99999999999999999999d6']) {
        expect(() => s.rollDiceNotation(bad), throwsArgumentError);
      }
    });

    test('lottery and coins', () {
      final picks = s.lotteryQuickPick(
        mainCount: 5,
        mainMax: 69,
        bonusCount: 1,
        bonusMax: 26,
      );
      expect(picks.length, 6);
      expect(picks.take(5).toSet().length, 5);
      expect(s.lotteryQuickPick(mainCount: 6, mainMax: 6), [1, 2, 3, 4, 5, 6]);
      expect(s.coinFlips(50).toSet(), {'Heads', 'Tails'});
      final stats = s.coinFlipStats(10);
      expect(stats.total, 10);
      expect(() => s.coinFlips(-1), throwsArgumentError);
    });

    test('passwords contain every enabled kind', () {
      for (var i = 0; i < 100; i++) {
        final p = s.generatePassword(
          const PasswordOptions(length: 4, excludeAmbiguous: true),
        );
        for (final kind in ['[A-Z]', '[a-z]', '[0-9]', '[^A-Za-z0-9]']) {
          expect(p, matches(kind));
        }
        expect(p, isNot(matches('[0O1lI]')));
      }
      expect(
        () => s.generatePassword(const PasswordOptions(length: 3)),
        throwsArgumentError,
      );
      expect(
        () => s.generatePassword(
          const PasswordOptions(
            uppercase: false,
            lowercase: false,
            digits: false,
            symbols: false,
          ),
        ),
        throwsArgumentError,
      );
      expect(s.passwordStrength('Aa1!'), PasswordStrength.weak);
      expect(s.passwordStrength('aaaaaaaa'), PasswordStrength.weak);
      expect(s.passwordStrength('Aa1!aaaa'), PasswordStrength.medium);
      expect(s.passwordStrength('Aa1!aaaaaaaa'), PasswordStrength.strong);
    });

    test('strings', () {
      expect(s.randomAlphanumeric(20), matches(r'^[A-Za-z0-9]{20}$'));
      expect(s.randomHex(8), matches(r'^[0-9a-f]{16}$'));
      expect(base64Decode(s.randomBase64(10)).length, 10);
      expect(s.randomStringFromAlphabet('ab', 10), matches(r'^[ab]{10}$'));
      expect(() => s.randomStringFromAlphabet('', 1), throwsArgumentError);
      expect((s.shuffleWords(' a  b c ').split(' ')..sort()).join(), 'abc');
      final letters = s.shuffleLetters('a😀b');
      expect(letters.runes.toSet(), 'a😀b'.runes.toSet());
      expect(['x', 'y'], contains(s.randomLinePicker(['x', 'y'])));
      expect(() => s.randomLinePicker([]), throwsArgumentError);
      expect(s.loremIpsum(words: 7).split(' ').length, 7);
      expect(
        s.generateUuidV4(),
        matches(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
        ),
      );
    });

    test('colors', () {
      final hex = matches(r'^#[0-9a-f]{6}$');
      expect(s.randomHexColor(), hex);
      expect(s.randomColorPalette(3), everyElement(hex));
      final (from, to) = s.randomGradient();
      expect([from, to], everyElement(hex));
      final (r, g, b) = s.randomRgb();
      expect([r, g, b], everyElement(inInclusiveRange(0, 255)));
    });
  });

  group('Unit conversion', () {
    double convert(String category, double value, String from, String to) {
      final units = UnitData.categories
          .firstWhere((c) => c.name == category)
          .units;
      UnitDefinition unit(String symbol) =>
          units.firstWhere((u) => u.symbol == symbol);
      return unit(to).convertFromBase(unit(from).convertToBase(value));
    }

    test('every unit converts to every other and back', () {
      for (final category in UnitData.categories) {
        expect(category.units.length, greaterThan(1), reason: category.name);
        for (final from in category.units) {
          for (final to in category.units) {
            final there = to.convertFromBase(from.convertToBase(42.5));
            final back = from.convertFromBase(to.convertToBase(there));
            expect(
              back,
              closeTo(42.5, 1e-9),
              reason: '${category.name}: ${from.symbol} -> ${to.symbol}',
            );
          }
        }
      }
    });

    test('category names are unique', () {
      final names = UnitData.categories.map((c) => c.name).toList();
      expect(names.toSet().length, names.length);
    });

    test('known values', () {
      for (final (category, value, from, to, expected) in [
        ('Length', 1.0, 'mi', 'ft', 5280.0),
        ('Area', 1.0, 'mi²', 'ac', 640.0),
        ('Volume', 1.0, 'gal US', 'in³', 231.0),
        ('Angle', 180.0, '°', 'gon', 200.0),
        ('Mass', 1.0, 'lb', 'g', 453.59237),
        ('Temperature', -40.0, '°C', '°F', -40.0),
        ('Pressure', 1.0, 'atm', 'psi', 14.695948775514),
        ('Speed', 60.0, 'mph', 'km/h', 96.56064),
        ('Power', 1.0, 'hp', 'W', 745.69987158227),
        ('Energy', 1.0, 'kWh', 'kcal', 860.42065009),
        ('Rotational Speed', 60.0, 'RPM', 'rad/s', 2 * pi),
        ('Fuel Efficiency', 5.0, 'L/100', 'km/L', 20.0),
        ('Sound Level', 1.0, 'Np', 'dB', 8.685889638),
        ('Shoe Size', 10.0, 'US M', 'UK', 9.0),
        ('Data Size', 1.0, 'GB', 'MB', 1024.0),
      ]) {
        expect(
          convert(category, value, from, to),
          closeTo(expected, 1e-7),
          reason: '$value $from in $to',
        );
      }
    });
  });

  group('ConversionService', () {
    late ConversionService s;
    CategoryDefinition category(String name) =>
        UnitData.categories.firstWhere((c) => c.name == name);

    setUp(() => s = ConversionService());
    tearDown(() => s.dispose());

    test('converts, reports bad input and clears', () {
      expect(s.output, '');
      s.convert('1,500');
      expect(s.output, '1.5');
      s.convert('abc');
      expect(s.output, 'Invalid number');
      s.convert('-');
      expect(s.output, 'Invalid number');
      s.convert('');
      expect(s.output, '');
    });

    test('swap keeps the text field in step', () {
      s.convert('1000');
      final from = s.fromUnit;
      s.swap();
      expect(s.toUnit, from);
      expect(s.input, '1');
      expect(s.output, '1000');
      s.swap();
      expect(s.input, '1000');
    });

    test('a new category resets units and input', () {
      s.convert('5');
      s.setCategory(category('Temperature'));
      expect((s.input, s.output), ('', ''));
      // Into the preferred unit, which is Celsius by default.
      expect((s.fromUnit.symbol, s.toUnit.symbol), ('°F', '°C'));
      s.convert('-459.67');
      expect(s.output, '-273.15');
      s.convert('-460');
      expect(s.output, 'Not possible');
    });

    test('division by zero is not a number', () {
      s.setCategory(category('Fuel Efficiency'));
      final inverse = s.currentCategory.units.last;
      s.updateUnits(from: inverse, to: s.currentCategory.units.first);
      s.convert('0');
      expect(s.output, 'Not possible');
      s.swap();
      expect(s.input, '0', reason: 'without a result the input stays');
    });
  });

  group('QuickAccessService', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('persists favorites, pins and recents', () async {
      final s = QuickAccessService();
      await s.markUsed('a');
      await s.markUsed('b');
      await s.markUsed('a');
      await s.markUsed('c', maxRecent: 2);
      await s.toggleFavorite('b');
      await s.toggleFavorite('a');
      await s.toggleFavorite('b');
      await s.togglePinned('z');

      final restored = QuickAccessService();
      await restored.load();
      expect(restored.recent, ['c', 'a']);
      expect(restored.favorites, ['a']);
      expect(restored.isFavorite('b'), isFalse);
      expect(restored.pinned, ['z']);
    });

    test('search', () {
      final s = QuickAccessService();
      expect(s.search(['Loan', 'Tip'], ' LO '), ['Loan']);
      expect(s.search(['Loan', 'Tip'], ''), ['Loan', 'Tip']);
    });
  });

  test('home-screen widget cores', () {
    final mini = MiniCalculatorCore();
    expect(['+', '-', '*', '×', '/', '÷'].map((op) => mini.compute(6, 3, op)), [
      9,
      3,
      18,
      18,
      2,
      2,
    ]);
    expect(() => mini.compute(1, 0, '/'), throwsArgumentError);
    expect(() => mini.compute(1, 1, '?'), throwsArgumentError);
    mini
      ..memoryAdd(5)
      ..memorySubtract(2);
    expect(mini.memory, 3);
    mini.memoryClear();
    expect(mini.memory, 0);

    final units = WidgetConversionCore();
    expect(units.convertLength(1, 'mi', 'km'), closeTo(1.609344, 1e-12));
    expect(units.convertWeight(1, 'lb', 'oz'), closeTo(16, 1e-9));
    expect(units.convertTemperature(100, 'C', 'F'), 212);
    expect(units.convertTemperature(32, 'f', 'k'), 273.15);
    expect(units.convertTemperature(0, 'K', 'C'), -273.15);
    expect(() => units.convertLength(1, 'm', 'x'), throwsArgumentError);
    expect(() => units.convertWeight(1, 'x', 'kg'), throwsArgumentError);
    expect(() => units.convertTemperature(1, 'x', 'C'), throwsArgumentError);
    expect(() => units.convertTemperature(1, 'C', 'x'), throwsArgumentError);

    final currency = WidgetCurrencyCore(FinanceService());
    final snapshot = CurrencyRateSnapshot(
      baseCurrency: 'USD',
      updatedAt: DateTime(2026),
      rates: const {'USD': 1, 'EUR': 0.5},
    );
    expect(currency.convert(10, 'USD', 'EUR', snapshot), 5);
  });
}
