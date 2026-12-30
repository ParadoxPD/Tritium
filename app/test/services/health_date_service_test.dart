import 'package:app/services/date_time_service.dart';
import 'package:app/services/health_fitness_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('HealthFitnessService', () {
    final s = HealthFitnessService();

    test('body measurements', () {
      expect(s.bmiMetric(weightKg: 81, heightCm: 180), closeTo(25, 1e-9));
      expect(s.bmiImperial(weightLb: 154, heightIn: 69), closeTo(22.74, 0.01));
      expect([18.4, 18.5, 24.99, 25.0, 30.0].map(s.bmiCategory), [
        'Underweight',
        'Normal',
        'Normal',
        'Overweight',
        'Obese',
      ]);
      final (low, high) = s.idealWeightRange(heightCm: 200);
      expect(low, 74);
      expect(high, closeTo(99.6, 1e-9));
      expect(s.leanBodyMass(80, 25), 60);
      expect(s.waistToHipRatio(80, 100), 0.8);
      expect(s.waistToHeightRatio(90, 180), 0.5);
      expect(() => s.bmiMetric(weightKg: 70, heightCm: 0), throwsArgumentError);
      expect(() => s.leanBodyMass(80, 101), throwsArgumentError);
    });

    test('navy body fat', () {
      double male(double waist) => s.bodyFatNavy(
        sex: BiologicalSex.male,
        heightCm: 180,
        neckCm: 40,
        waistCm: waist,
      );
      double female(double? hip) => s.bodyFatNavy(
        sex: BiologicalSex.female,
        heightCm: 165,
        neckCm: 33,
        waistCm: 75,
        hipCm: hip,
      );
      expect(male(90), closeTo(18.4, 0.2));
      expect(female(98), closeTo(28.44, 0.01));
      expect(() => male(40), throwsArgumentError);
      expect(() => female(null), throwsArgumentError);
      expect(() => male(41), throwsArgumentError, reason: 'negative body fat');
    });

    test('energy', () {
      double bmr(BiologicalSex sex) =>
          s.bmrMifflinStJeor(sex: sex, weightKg: 70, heightCm: 175, age: 30);
      expect(bmr(BiologicalSex.male), 1648.75);
      expect(bmr(BiologicalSex.female), 1482.75);
      expect(s.tdee(bmr: 1000, activity: ActivityLevel.sedentary), 1200);
      final macros = s.macrosByRatio(
        calories: 2000,
        proteinPercent: 30,
        carbsPercent: 40,
        fatPercent: 30,
      );
      expect(macros.proteinG, 150);
      expect(macros.carbsG, 200);
      expect(macros.fatG, closeTo(66.67, 0.01));
      expect(
        () => s.macrosByRatio(
          calories: 2000,
          proteinPercent: 30,
          carbsPercent: 30,
          fatPercent: 30,
        ),
        throwsArgumentError,
      );
      expect(
        s.caloricBurnFromMet(met: 8, weightKg: 70, durationMinutes: 30),
        closeTo(294, 1e-9),
      );
      expect(s.dailyCalorieGoal(tdee: 2000, dailyDelta: -500), 1500);
      expect(
        s.weeksToWeightGoal(weightChangeKg: -5, dailyCalorieDelta: -500),
        closeTo(11, 1e-9),
      );
      expect(
        () => s.weeksToWeightGoal(weightChangeKg: 5, dailyCalorieDelta: 0),
        throwsArgumentError,
      );
      expect(s.waterIntakeLiters(weightKg: 100), closeTo(3.3, 1e-9));
      expect(
        s.waterIntakeLiters(
          weightKg: 100,
          activityMinutes: 60,
          hotClimate: true,
        ),
        closeTo(4.5, 1e-9),
      );
    });

    test('training', () {
      expect(s.oneRepMaxEpley(weight: 100, reps: 1), 100);
      expect(s.oneRepMaxEpley(weight: 90, reps: 10), closeTo(120, 1e-9));
      expect(s.oneRepMaxBrzycki(weight: 90, reps: 1), 90);
      expect(s.oneRepMaxBrzycki(weight: 90, reps: 10), 120);
      expect(
        () => s.oneRepMaxBrzycki(weight: 90, reps: 37),
        throwsArgumentError,
      );
      final percentages = s.trainingPercentages(100);
      expect(percentages.length, 10);
      expect(percentages[95], 95);
      final pace = s.runningPace(
        distanceKm: 10,
        duration: const Duration(minutes: 50),
      );
      expect(pace.pacePerKm, 5);
      expect(pace.pacePerMile, closeTo(8.04672, 1e-9));
      expect(
        s.finishTime(distanceKm: 10, paceMinPerKm: 5.5),
        const Duration(minutes: 55),
      );
      expect(
        () => s.runningPace(distanceKm: 0, duration: const Duration(hours: 1)),
        throwsArgumentError,
      );
      expect(s.maxHeartRate(40), 180);
      final reserve = s.heartRateZones(age: 40);
      expect(reserve[1], (120, 132));
      expect(reserve[5], (168, 180));
      expect(s.heartRateZones(age: 40, karvonen: false)[1], (90, 108));
      expect(() => s.maxHeartRate(0), throwsArgumentError);
      expect(
        () => s.heartRateZones(age: 40, restingHeartRate: 180),
        throwsArgumentError,
      );
    });

    test('pregnancy', () {
      final lmp = DateTime(2026, 1, 1);
      final due = s.pregnancyDueDateFromLmp(lmp);
      expect(due, DateTime(2026, 10, 8));
      expect(s.pregnancyConceptionDateFromDueDate(due), DateTime(2026, 1, 15));
      expect(s.pregnancyWeek(lmp, lmp), 1);
      expect(s.pregnancyWeek(lmp, DateTime(2026, 1, 8)), 2);
      expect(() => s.pregnancyWeek(lmp, DateTime(2025)), throwsArgumentError);
      expect([1, 13, 14, 27, 28, 41].map(s.pregnancyTrimester), [
        1,
        1,
        2,
        2,
        3,
        3,
      ]);
    });
  });

  group('DateTimeService', () {
    final s = DateTimeService();

    test('differences', () {
      final d = s.dateDifference(DateTime(2024, 1, 31), DateTime(2025, 3, 1));
      expect((d.years, d.months, d.days), (1, 1, 1));
      expect((d.totalDays, d.totalWeeks), (395, 56));
      final back = s.dateDifference(DateTime(2026, 1, 9), DateTime(2026));
      expect((back.totalDays, back.days, back.businessDays), (-8, -8, -6));
      final same = s.dateDifference(DateTime(2026), DateTime(2026));
      expect((same.totalDays, same.months, same.businessDays), (0, 0, 0));
      expect(
        s.daysBetween(DateTime(2026, 3, 1, 23), DateTime(2026, 4, 1, 1)),
        31,
      );
    });

    test('adding calendar units', () {
      expect(
        s.addToDate(DateTime(2024, 2, 29), years: 1),
        DateTime(2025, 2, 28),
      );
      expect(
        s.addToDate(DateTime(2026, 3, 31), months: -1),
        DateTime(2026, 2, 28),
      );
      expect(
        s.addToDate(DateTime(2026, 1, 15), months: -13, days: 20),
        DateTime(2025, 1, 4),
      );
      expect(
        s.addToDate(DateTime.utc(2026, 1, 1, 9, 30), days: 1),
        DateTime.utc(2026, 1, 2, 9, 30),
      );
    });

    test('business days', () {
      final friday = DateTime(2026, 1, 2);
      final holidays = {DateTime(2026, 1, 5)};
      expect(s.addBusinessDays(friday, 1), DateTime(2026, 1, 5));
      expect(s.addBusinessDays(friday, -5), DateTime(2025, 12, 26));
      expect(
        s.deadlineFromWorkingDays(friday, 1, holidays: holidays),
        DateTime(2026, 1, 6),
      );
      final end = DateTime(2026, 1, 12);
      expect(s.businessDaysBetween(friday, end), 6);
      expect(s.businessDaysBetween(friday, end, holidays: holidays), 5);
      expect(s.businessDaysBetween(end, friday), -6);
    });

    test('calendar facts', () {
      expect(s.dayOfWeek(DateTime(2026, 12, 30)), 'Wednesday');
      expect(s.isoWeekNumber(DateTime(2021, 1, 3)), 53);
      expect(s.isoWeekNumber(DateTime(2024, 12, 30)), 1);
      expect(s.isoWeekNumber(DateTime(2026, 1, 5)), 2);
      expect(
        s.convertTimezoneByOffset(
          DateTime.utc(2026),
          const Duration(hours: 5, minutes: 30),
        ),
        DateTime.utc(2026, 1, 1, 5, 30),
      );
    });

    test('time and work', () {
      final start = DateTime.utc(2026, 1, 1, 22);
      final end = DateTime.utc(2026, 1, 2, 6, 30);
      expect(s.timeDuration(start, end), const Duration(hours: 8, minutes: 30));
      expect(s.durationInDecimalHours(const Duration(minutes: 90)), 1.5);
      expect(s.addTime(start, hours: 8, minutes: 30), end);
      expect(s.subtractTime(end, hours: 8, minutes: 30), start);
      expect(s.timesheetHours([(start, end), (start, end)]), 17);
      expect(s.weeklyOvertime(45), 5);
      expect(s.weeklyOvertime(30), 0);
      expect(
        s.punchCardHours(start, end, unpaidBreak: const Duration(minutes: 30)),
        8,
      );
      expect(() => s.punchCardHours(end, start), throwsArgumentError);
      expect(s.milestonePlan(DateTime(2026), DateTime(2026, 1, 11), 2), [
        DateTime(2026, 1, 6),
        DateTime(2026, 1, 11),
      ]);
      expect(
        () => s.milestonePlan(DateTime(2026), DateTime(2027), 0),
        throwsArgumentError,
      );
    });

    test('US federal holidays', () {
      expect(s.usFederalHolidays(2026), [
        DateTime(2026, 1, 1),
        DateTime(2026, 1, 19),
        DateTime(2026, 2, 16),
        DateTime(2026, 5, 25),
        DateTime(2026, 6, 19),
        DateTime(2026, 7, 3), // The 4th is a Saturday.
        DateTime(2026, 9, 7),
        DateTime(2026, 10, 12),
        DateTime(2026, 11, 11),
        DateTime(2026, 11, 26),
        DateTime(2026, 12, 25),
      ]);
      expect(s.usFederalHolidays(2020).length, 10);
      final holidays = s.usFederalHolidays(2026);
      expect(
        s.nextHoliday(DateTime(2026, 1, 1, 15), holidays),
        DateTime(2026, 1, 1),
      );
      expect(() => s.nextHoliday(DateTime(2027), holidays), throwsStateError);
    });
  });
}
