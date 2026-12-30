import 'package:app/services/algebra_service.dart';
import 'package:app/services/date_time_service.dart';
import 'package:app/services/finance_service.dart';
import 'package:app/services/geometry_service.dart';
import 'package:app/services/health_fitness_service.dart';
import 'package:app/services/random_generator_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Core services edge coverage', () {
    test('GeometryService edge cases', () {
      final service = GeometryService();
      expect(() => service.annulusArea(2, 3), throwsArgumentError);
      expect(() => service.slope(1, 1, 1, 2), throwsArgumentError);
      expect(() => service.regularPolygonArea(2, 5), throwsArgumentError);
      expect(service.distance3D(0, 0, 0, 1, 2, 2), 3);
    });

    test('AlgebraService edge cases', () {
      final service = AlgebraService();
      expect(
        service.factorial(30).toString(),
        '265252859812191058636308480000000',
      );
      expect(service.combinations(52, 5).toString(), '2598960');
      expect(service.derangements(6), BigInt.from(265));
      expect(service.isArmstrong(9474), true);
      expect(() => service.combinations(5, 6), throwsArgumentError);
    });

    test('RandomGeneratorService constraints', () {
      final service = RandomGeneratorService();
      expect(
        () => service.randomIntegers(1, 3, 4, noDuplicates: true),
        throwsArgumentError,
      );
      final pwd = service.generatePassword(const PasswordOptions(length: 20));
      expect(pwd.length, 20);
      expect(service.passwordStrength('abc'), PasswordStrength.weak);
      expect(
        service.passwordStrength('Abcdef12!xyz9876'),
        PasswordStrength.strong,
      );
    });

    test('FinanceService consistency', () {
      final service = FinanceService();
      final noRate = service.monthlyLoanPayment(
        principal: 12000,
        annualRatePercent: 0,
        termMonths: 12,
      );
      expect(noRate, 1000);

      final compound = service.compoundInterest(
        principal: 1000,
        annualRatePercent: 10,
        years: 2,
        compoundsPerYear: 1,
      );
      expect(compound, closeTo(1210, 1e-10));

      final schedule = service.amortizationSchedule(
        principal: 10000,
        annualRatePercent: 7,
        termMonths: 24,
        extraPayment: 50,
      );
      expect(schedule.isNotEmpty, true);
      expect(schedule.last.remainingBalance, closeTo(0, 0.1));
    });

    test('HealthFitnessService formulas', () {
      final service = HealthFitnessService();
      final bmi = service.bmiImperial(weightLb: 154, heightIn: 68.9);
      expect(bmi, closeTo(22.8, 0.2));

      final bmr = service.bmrMifflinStJeor(
        sex: BiologicalSex.male,
        weightKg: 70,
        heightCm: 175,
        age: 30,
      );
      expect(bmr, closeTo(1648.75, 0.1));

      final tdee = service.tdee(
        bmr: bmr,
        activity: ActivityLevel.moderatelyActive,
      );
      expect(tdee, closeTo(2555.56, 1));

      expect(
        () => service.oneRepMaxBrzycki(weight: 100, reps: 37),
        throwsArgumentError,
      );
    });

    test('DateTimeService business/date helpers', () {
      final service = DateTimeService();
      final holidays = {DateTime(2026, 1, 1)};

      final business = service.businessDaysBetween(
        DateTime(2025, 12, 29),
        DateTime(2026, 1, 5),
        holidays: holidays,
      );
      expect(business, 4);

      final added = service.addToDate(DateTime(2024, 1, 31), months: 1);
      expect(added, DateTime(2024, 2, 29));

      final week = service.isoWeekNumber(DateTime(2026, 1, 1));
      expect(week, greaterThan(0));

      final holiday = service.nextHoliday(
        DateTime(2026, 1, 2),
        service.usFederalHolidays(2026),
      );
      expect(
        holiday.isAfter(DateTime(2026, 1, 2)) ||
            holiday == DateTime(2026, 1, 2),
        true,
      );
    });
  });
}
