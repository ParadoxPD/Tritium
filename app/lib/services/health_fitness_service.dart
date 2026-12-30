import 'dart:math' as math;

import 'package:app/core/math/real_math.dart' show log10;
import 'package:app/services/validation.dart';

enum BiologicalSex { male, female }

enum ActivityLevel {
  sedentary(1.2),
  lightlyActive(1.375),
  moderatelyActive(1.55),
  veryActive(1.725),
  extraActive(1.9);

  /// Total daily energy use as a multiple of the basal metabolic rate.
  final double multiplier;

  const ActivityLevel(this.multiplier);
}

/// Body measurements, energy, training and pregnancy estimates.
///
/// These are population formulas for general information, not medical advice.
class HealthFitnessService {
  static const _kmPerMile = 1.609344;
  static const _caloriesPerKg = 7700.0;

  // --- Body measurements ----------------------------------------------------

  double bmiMetric({required double weightKg, required double heightCm}) {
    final metres = positive(heightCm, 'Height') / 100;
    return positive(weightKg, 'Weight') / (metres * metres);
  }

  double bmiImperial({required double weightLb, required double heightIn}) =>
      bmiMetric(weightKg: weightLb * 0.45359237, heightCm: heightIn * 2.54);

  String bmiCategory(double bmi) {
    if (bmi < 18.5) return 'Underweight';
    if (bmi < 25) return 'Normal';
    if (bmi < 30) return 'Overweight';
    return 'Obese';
  }

  /// Weights in kg with a BMI between 18.5 and 24.9.
  (double, double) idealWeightRange({required double heightCm}) {
    final metres = positive(heightCm, 'Height') / 100;
    return (18.5 * metres * metres, 24.9 * metres * metres);
  }

  /// Body fat percentage by the US Navy method; women also need [hipCm].
  double bodyFatNavy({
    required BiologicalSex sex,
    required double heightCm,
    required double neckCm,
    required double waistCm,
    double? hipCm,
  }) {
    positive(heightCm, 'Height');
    positive(neckCm, 'Neck');
    positive(waistCm, 'Waist');
    final double density;
    if (sex == BiologicalSex.male) {
      final girth = positive(waistCm - neckCm, 'Waist minus neck');
      density = 1.0324 - 0.19077 * log10(girth) + 0.15456 * log10(heightCm);
    } else {
      final hip = positive(hipCm ?? 0, 'Hip');
      final girth = positive(waistCm + hip - neckCm, 'Waist + hip - neck');
      density = 1.29579 - 0.35004 * log10(girth) + 0.22100 * log10(heightCm);
    }
    final percent = 495 / density - 450;
    if (percent < 0 || percent > 100) {
      throw ArgumentError('These measurements are not realistic');
    }
    return percent;
  }

  double leanBodyMass(double weightKg, double bodyFatPercent) =>
      positive(weightKg, 'Weight') *
      (1 - inRange(bodyFatPercent, 0, 100, 'Body fat') / 100);

  double waistToHipRatio(double waistCm, double hipCm) =>
      positive(waistCm, 'Waist') / positive(hipCm, 'Hip');

  double waistToHeightRatio(double waistCm, double heightCm) =>
      positive(waistCm, 'Waist') / positive(heightCm, 'Height');

  // --- Energy ---------------------------------------------------------------

  /// Basal metabolic rate in kcal/day (Mifflin-St Jeor).
  double bmrMifflinStJeor({
    required BiologicalSex sex,
    required double weightKg,
    required double heightCm,
    required int age,
  }) {
    final base =
        10 * positive(weightKg, 'Weight') +
        6.25 * positive(heightCm, 'Height') -
        5 * inRange(age, 1, 120, 'Age');
    return positive(
      sex == BiologicalSex.male ? base + 5 : base - 161,
      'The resulting BMR',
    );
  }

  /// Total daily energy expenditure in kcal.
  double tdee({required double bmr, required ActivityLevel activity}) =>
      positive(bmr, 'BMR') * activity.multiplier;

  /// Grams of each macronutrient; the percentages must add up to 100.
  ({double proteinG, double carbsG, double fatG}) macrosByRatio({
    required double calories,
    required double proteinPercent,
    required double carbsPercent,
    required double fatPercent,
  }) {
    nonNegative(calories, 'Calories');
    final total =
        nonNegative(proteinPercent, 'Protein') +
        nonNegative(carbsPercent, 'Carbs') +
        nonNegative(fatPercent, 'Fat');
    if ((total - 100).abs() > 0.01) {
      throw ArgumentError('Percentages must add up to 100');
    }
    return (
      proteinG: calories * proteinPercent / 100 / 4,
      carbsG: calories * carbsPercent / 100 / 4,
      fatG: calories * fatPercent / 100 / 9,
    );
  }

  double caloricBurnFromMet({
    required double met,
    required double weightKg,
    required double durationMinutes,
  }) =>
      0.0175 *
      nonNegative(met, 'MET') *
      positive(weightKg, 'Weight') *
      nonNegative(durationMinutes, 'Duration');

  double dailyCalorieGoal({required double tdee, required double dailyDelta}) =>
      tdee + dailyDelta;

  double weeksToWeightGoal({
    required double weightChangeKg,
    required double dailyCalorieDelta,
  }) =>
      weightChangeKg.abs() *
      _caloriesPerKg /
      nonZero(dailyCalorieDelta, 'Daily calorie change').abs() /
      7;

  double waterIntakeLiters({
    required double weightKg,
    double activityMinutes = 0,
    bool hotClimate = false,
  }) =>
      positive(weightKg, 'Weight') * 0.033 +
      nonNegative(activityMinutes, 'Activity') / 30 * 0.35 +
      (hotClimate ? 0.5 : 0);

  // --- Training -------------------------------------------------------------

  double oneRepMaxEpley({required double weight, required int reps}) {
    positive(weight, 'Weight');
    // The formula would inflate a single, which is the maximum by definition.
    return positive(reps, 'Reps') == 1 ? weight : weight * (1 + reps / 30);
  }

  double oneRepMaxBrzycki({required double weight, required int reps}) =>
      positive(weight, 'Weight') * 36 / (37 - inRange(reps, 1, 36, 'Reps'));

  /// Weights at 50% to 95% of [oneRepMax], in steps of 5%.
  Map<int, double> trainingPercentages(double oneRepMax) => {
    for (var percent = 50; percent <= 95; percent += 5)
      percent: nonNegative(oneRepMax, 'One-rep max') * percent / 100,
  };

  /// Minutes per kilometre and per mile.
  ({double pacePerKm, double pacePerMile}) runningPace({
    required double distanceKm,
    required Duration duration,
  }) {
    final minutes = duration.inMicroseconds / Duration.microsecondsPerMinute;
    final perKm = positive(minutes, 'Time') / positive(distanceKm, 'Distance');
    return (pacePerKm: perKm, pacePerMile: perKm * _kmPerMile);
  }

  Duration finishTime({
    required double distanceKm,
    required double paceMinPerKm,
  }) {
    final minutes =
        positive(distanceKm, 'Distance') * positive(paceMinPerKm, 'Pace');
    inRange(minutes, 0, 1e9, 'Finish time in minutes');
    return Duration(seconds: (minutes * 60).round());
  }

  int maxHeartRate(int age) => 220 - inRange(age, 1, 120, 'Age');

  /// Heart rate bounds for zones 1 to 5, from 50% up to 100%.
  ///
  /// Karvonen zones are percentages of the reserve above the resting rate.
  Map<int, (int, int)> heartRateZones({
    required int age,
    int restingHeartRate = 60,
    bool karvonen = true,
  }) {
    final maximum = maxHeartRate(age);
    final base = karvonen
        ? inRange(restingHeartRate, 20, maximum - 1, 'Resting heart rate')
        : 0;
    int rate(int percent) => (base + (maximum - base) * percent / 100).round();
    return {
      for (var zone = 1; zone <= 5; zone++)
        zone: (rate(40 + zone * 10), rate(50 + zone * 10)),
    };
  }

  // --- Pregnancy ------------------------------------------------------------

  /// Due date by Naegele's rule: 280 days after the last period ([lmp]).
  DateTime pregnancyDueDateFromLmp(DateTime lmp) =>
      DateTime(lmp.year, lmp.month, lmp.day + 280);

  DateTime pregnancyConceptionDateFromDueDate(DateTime dueDate) =>
      DateTime(dueDate.year, dueDate.month, dueDate.day - 266);

  /// Current week, counting the week of the last period as week 1.
  int pregnancyWeek(DateTime lmp, DateTime today) {
    final days = DateTime.utc(
      today.year,
      today.month,
      today.day,
    ).difference(DateTime.utc(lmp.year, lmp.month, lmp.day)).inDays;
    return nonNegative(days, 'Days since the last period') ~/ 7 + 1;
  }

  int pregnancyTrimester(int week) {
    positive(week, 'Week');
    return math.min(3, week <= 13 ? 1 : (week <= 27 ? 2 : 3));
  }
}
