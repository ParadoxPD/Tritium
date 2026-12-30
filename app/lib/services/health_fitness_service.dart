import 'dart:math' as math;

enum BiologicalSex { male, female }

enum ActivityLevel {
  sedentary,
  lightlyActive,
  moderatelyActive,
  veryActive,
  extraActive,
}

class HealthFitnessService {
  static const Map<ActivityLevel, double> _activityMultipliers = {
    ActivityLevel.sedentary: 1.2,
    ActivityLevel.lightlyActive: 1.375,
    ActivityLevel.moderatelyActive: 1.55,
    ActivityLevel.veryActive: 1.725,
    ActivityLevel.extraActive: 1.9,
  };

  double bmiMetric({required double weightKg, required double heightCm}) {
    final m = heightCm / 100;
    return weightKg / (m * m);
  }

  double bmiImperial({required double weightLb, required double heightIn}) {
    return (703 * weightLb) / (heightIn * heightIn);
  }

  String bmiCategory(double bmi) {
    if (bmi < 18.5) return 'Underweight';
    if (bmi < 25) return 'Normal';
    if (bmi < 30) return 'Overweight';
    return 'Obese';
  }

  (double, double) idealWeightRange({required double heightCm}) {
    final m = heightCm / 100;
    return (18.5 * m * m, 24.9 * m * m);
  }

  double bodyFatNavy({
    required BiologicalSex sex,
    required double heightCm,
    required double neckCm,
    required double waistCm,
    double? hipCm,
  }) {
    if (sex == BiologicalSex.male) {
      return 495 /
              (1.0324 -
                  0.19077 * math.log(waistCm - neckCm) / math.ln10 +
                  0.15456 * math.log(heightCm) / math.ln10) -
          450;
    }
    final hip = hipCm ?? waistCm;
    return 495 /
            (1.29579 -
                0.35004 * math.log(waistCm + hip - neckCm) / math.ln10 +
                0.22100 * math.log(heightCm) / math.ln10) -
        450;
  }

  double leanBodyMass(double weightKg, double bodyFatPercent) {
    return weightKg * (1 - bodyFatPercent / 100);
  }

  double bmrMifflinStJeor({
    required BiologicalSex sex,
    required double weightKg,
    required double heightCm,
    required int age,
  }) {
    final base = 10 * weightKg + 6.25 * heightCm - 5 * age;
    return sex == BiologicalSex.male ? base + 5 : base - 161;
  }

  double tdee({required double bmr, required ActivityLevel activity}) {
    return bmr * _activityMultipliers[activity]!;
  }

  ({double proteinG, double carbsG, double fatG}) macrosByRatio({
    required double calories,
    required double proteinPercent,
    required double carbsPercent,
    required double fatPercent,
  }) {
    final proteinCalories = calories * proteinPercent / 100;
    final carbsCalories = calories * carbsPercent / 100;
    final fatCalories = calories * fatPercent / 100;
    return (
      proteinG: proteinCalories / 4,
      carbsG: carbsCalories / 4,
      fatG: fatCalories / 9,
    );
  }

  double waistToHipRatio(double waistCm, double hipCm) => waistCm / hipCm;

  double waistToHeightRatio(double waistCm, double heightCm) {
    return waistCm / heightCm;
  }

  double caloricBurnFromMet({
    required double met,
    required double weightKg,
    required double durationMinutes,
  }) {
    return 0.0175 * met * weightKg * durationMinutes;
  }

  double dailyCalorieGoal({
    required double tdee,
    required double dailyDelta,
  }) {
    return tdee + dailyDelta;
  }

  double weeksToWeightGoal({
    required double weightChangeKg,
    required double dailyCalorieDelta,
  }) {
    const caloriesPerKg = 7700.0;
    final totalCalories = weightChangeKg.abs() * caloriesPerKg;
    return totalCalories / dailyCalorieDelta.abs() / 7;
  }

  double waterIntakeLiters({
    required double weightKg,
    double activityMinutes = 0,
    bool hotClimate = false,
  }) {
    var liters = weightKg * 0.033;
    liters += (activityMinutes / 30) * 0.35;
    if (hotClimate) liters += 0.5;
    return liters;
  }

  double oneRepMaxEpley({required double weight, required int reps}) {
    return weight * (1 + reps / 30);
  }

  double oneRepMaxBrzycki({required double weight, required int reps}) {
    if (reps >= 37) {
      throw ArgumentError('Brzycki formula invalid for reps >= 37');
    }
    return weight * 36 / (37 - reps);
  }

  Map<int, double> trainingPercentages(double oneRepMax) {
    final map = <int, double>{};
    for (int pct = 50; pct <= 95; pct += 5) {
      map[pct] = oneRepMax * pct / 100;
    }
    return map;
  }

  ({double pacePerKm, double pacePerMile}) runningPace({
    required double distanceKm,
    required Duration duration,
  }) {
    final totalMinutes = duration.inSeconds / 60.0;
    final paceKm = totalMinutes / distanceKm;
    final paceMile = totalMinutes / (distanceKm / 1.60934);
    return (pacePerKm: paceKm, pacePerMile: paceMile);
  }

  Duration finishTime({required double distanceKm, required double paceMinPerKm}) {
    final totalMinutes = distanceKm * paceMinPerKm;
    return Duration(seconds: (totalMinutes * 60).round());
  }

  int maxHeartRate(int age) => 220 - age;

  Map<int, (int, int)> heartRateZones({
    required int age,
    int restingHeartRate = 60,
    bool karvonen = true,
  }) {
    final maxHr = maxHeartRate(age);
    final zones = <int, (int, int)>{};
    final ranges = [
      (50, 60),
      (60, 70),
      (70, 80),
      (80, 90),
      (90, 100),
    ];

    for (int i = 0; i < ranges.length; i++) {
      final low = ranges[i].$1;
      final high = ranges[i].$2;
      if (karvonen) {
        final reserve = maxHr - restingHeartRate;
        final zoneLow = (restingHeartRate + reserve * low / 100).round();
        final zoneHigh = (restingHeartRate + reserve * high / 100).round();
        zones[i + 1] = (zoneLow, zoneHigh);
      } else {
        zones[i + 1] = (
          (maxHr * low / 100).round(),
          (maxHr * high / 100).round(),
        );
      }
    }

    return zones;
  }

  DateTime pregnancyDueDateFromLmp(DateTime lmp) => lmp.add(const Duration(days: 280));

  DateTime pregnancyConceptionDateFromDueDate(DateTime dueDate) {
    return dueDate.subtract(const Duration(days: 266));
  }

  int pregnancyWeek(DateTime lmp, DateTime today) {
    final days = today.difference(lmp).inDays;
    return (days / 7).floor() + 1;
  }

  int pregnancyTrimester(int week) {
    if (week <= 13) return 1;
    if (week <= 27) return 2;
    return 3;
  }
}
