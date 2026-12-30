import 'package:app/services/health_fitness_service.dart';
import 'package:app/tools/tool.dart';

final _service = HealthFitnessService();

Tool _tool(
  String id,
  String name,
  List<ToolField> fields,
  Map<String, Object?> Function(ToolInput) compute,
) => Tool('health.$id', name, ToolCategory.health, fields, compute);

const _weight = ToolField.number('Weight (kg)', '70');
const _height = ToolField.number('Height (cm)', '175');
const _age = ToolField.whole('Age', '30');
final _sex = ToolField.choice('Sex', ['Male', 'Female']);

BiologicalSex _sexOf(ToolInput i, int field) =>
    BiologicalSex.values[i.choice(field)];

/// Body measurements, energy, training and pregnancy.
final healthTools = [
  _tool(
    'bmi',
    'BMI',
    [
      ToolField.choice('Units', ['Metric (kg, cm)', 'Imperial (lb, in)']),
      const ToolField.number('Weight', '70'),
      const ToolField.number('Height', '175'),
    ],
    (i) {
      final (weight, height) = (i.number(1), i.number(2));
      final isImperial = i.flag(0);
      final bmi = isImperial
          ? _service.bmiImperial(weightLb: weight, heightIn: height)
          : _service.bmiMetric(weightKg: weight, heightCm: height);
      final (low, high) = _service.idealWeightRange(
        heightCm: isImperial ? height * 2.54 : height,
      );
      if (!high.isFinite) throw ArgumentError('Height is too large');
      final perKg = isImperial ? 1 / 0.45359237 : 1.0;
      final unit = isImperial ? 'lb' : 'kg';
      return {
        'BMI': bmi,
        'Category': _service.bmiCategory(bmi),
        'Healthy weight':
            '${(low * perKg).toStringAsFixed(1)} – '
            '${(high * perKg).toStringAsFixed(1)} $unit',
      };
    },
  ),
  _tool(
    'body_fat',
    'Body Fat (US Navy)',
    [
      _sex,
      _height,
      const ToolField.number('Neck (cm)', '38'),
      const ToolField.number('Waist (cm)', '85'),
      const ToolField.number('Hip (cm), for women', '95'),
      _weight,
    ],
    (i) {
      final percent = _service.bodyFatNavy(
        sex: _sexOf(i, 0),
        heightCm: i.number(1),
        neckCm: i.number(2),
        waistCm: i.number(3),
        hipCm: i.number(4),
      );
      return {
        'Body fat': Percent(percent),
        'Lean mass (kg)': _service.leanBodyMass(i.number(5), percent),
      };
    },
  ),
  _tool(
    'waist_ratios',
    'Waist Ratios',
    const [
      ToolField.number('Waist (cm)', '80'),
      ToolField.number('Hip (cm)', '95'),
      _height,
    ],
    (i) => {
      'Waist to hip': _service.waistToHipRatio(i.number(0), i.number(1)),
      'Waist to height': _service.waistToHeightRatio(i.number(0), i.number(2)),
    },
  ),
  _tool(
    'calories',
    'Daily Calories',
    [
      _sex,
      _weight,
      _height,
      _age,
      ToolField.choice('Activity', [
        'Sedentary',
        'Lightly active',
        'Moderately active',
        'Very active',
        'Extra active',
      ]),
      const ToolField.number('Weight change (kg)', '-5'),
      const ToolField.number('Calorie change per day', '-500'),
    ],
    (i) {
      final bmr = _service.bmrMifflinStJeor(
        sex: _sexOf(i, 0),
        weightKg: i.number(1),
        heightCm: i.number(2),
        age: i.whole(3),
      );
      final tdee = _service.tdee(
        bmr: bmr,
        activity: ActivityLevel.values[i.choice(4)],
      );
      final (change, delta) = (i.number(5), i.number(6));
      if (change * delta < 0) {
        throw ArgumentError(
          'Weight change and calorie change must have the same sign',
        );
      }
      final goalCalories = _service.dailyCalorieGoal(
        tdee: tdee,
        dailyDelta: delta,
      );
      final macros = _service.macrosByRatio(
        calories: goalCalories,
        proteinPercent: 30,
        carbsPercent: 40,
        fatPercent: 30,
      );
      final healthyRate = delta >= -1000 && delta <= 500;
      return {
        'At rest (kcal)': bmr,
        'To keep your weight (kcal)': tdee,
        'For your goal (kcal)': goalCalories,
        'Within typical healthy rate': healthyRate,
        'Balanced macros (P/C/F g)':
            '${macros.proteinG.round()} / ${macros.carbsG.round()} / ${macros.fatG.round()}',
        if (delta != 0)
          'Weeks to your goal': _service.weeksToWeightGoal(
            weightChangeKg: change,
            dailyCalorieDelta: delta,
          ),
      };
    },
  ),
  _tool(
    'macros',
    'Macronutrients',
    [
      ToolField.choice('Diet preset', [
        'Custom',
        'Balanced (30/40/30)',
        'Keto (25/5/70)',
        'Low-carb (35/25/40)',
        'High-protein (40/35/25)',
      ]),
      const ToolField.number('Calories', '2000'),
      const ToolField.number('Protein (%)', '30'),
      const ToolField.number('Carbs (%)', '40'),
      const ToolField.number('Fat (%)', '30'),
    ],
    (i) {
      final (p, c, f) = switch (i.choice(0)) {
        1 => (30.0, 40.0, 30.0),
        2 => (25.0, 5.0, 70.0),
        3 => (35.0, 25.0, 40.0),
        4 => (40.0, 35.0, 25.0),
        _ => (i.number(2), i.number(3), i.number(4)),
      };
      final r = _service.macrosByRatio(
        calories: i.number(1),
        proteinPercent: p,
        carbsPercent: c,
        fatPercent: f,
      );
      return {
        'Protein (g)': r.proteinG,
        'Carbs (g)': r.carbsG,
        'Fat (g)': r.fatG,
      };
    },
  ),
  _tool(
    'burn',
    'Calories Burned',
    const [
      ToolField.number('Intensity (MET)', '8'),
      _weight,
      ToolField.number('Minutes', '30'),
    ],
    (i) => {
      'Calories (kcal)': _service.caloricBurnFromMet(
        met: i.number(0),
        weightKg: i.number(1),
        durationMinutes: i.number(2),
      ),
    },
  ),
  _tool(
    'water',
    'Water Intake',
    [
      _weight,
      const ToolField.number('Exercise (minutes)', '30'),
      ToolField.choice('Hot climate', ToolField.yesNo),
    ],
    (i) => {
      'Water per day (L)': _service.waterIntakeLiters(
        weightKg: i.number(0),
        activityMinutes: i.number(1),
        hotClimate: i.flag(2),
      ),
    },
  ),
  _tool(
    'one_rep_max',
    'One-rep Max',
    const [
      ToolField.number('Weight', '100'),
      ToolField.whole('Reps', '5', min: 1, max: 36),
    ],
    (i) {
      final epley = _service.oneRepMaxEpley(
        weight: i.number(0),
        reps: i.whole(1),
      );
      return {
        'Epley': epley,
        'Brzycki': _service.oneRepMaxBrzycki(
          weight: i.number(0),
          reps: i.whole(1),
        ),
        for (final MapEntry(:key, :value)
            in _service.trainingPercentages(epley).entries)
          '$key% of Epley': value,
      };
    },
  ),
  _tool(
    'pace',
    'Running Pace',
    const [
      ToolField.number('Distance (km)', '10'),
      ToolField.number('Time (minutes)', '50'),
      ToolField.number('Race distance (km)', '21.0975'),
    ],
    (i) {
      if (i.number(1).abs() > 1e6) throw ArgumentError('Time is too long');
      final pace = _service.runningPace(
        distanceKm: i.number(0),
        duration: Duration(
          microseconds: (i.number(1) * Duration.microsecondsPerMinute).round(),
        ),
      );
      return {
        'Pace per km': _clock(pace.pacePerKm),
        'Pace per mile': _clock(pace.pacePerMile),
        'Race time at this pace': _clock(
          _service
                  .finishTime(
                    distanceKm: i.number(2),
                    paceMinPerKm: pace.pacePerKm,
                  )
                  .inSeconds /
              60,
        ),
      };
    },
  ),
  _tool(
    'heart_rate',
    'Heart Rate Zones',
    [
      _age,
      const ToolField.whole('Resting heart rate', '60'),
      ToolField.choice('Method', ['Karvonen', 'Percentage of maximum']),
    ],
    (i) {
      final zones = _service.heartRateZones(
        age: i.whole(0),
        restingHeartRate: i.whole(1),
        karvonen: !i.flag(2),
      );
      return {
        'Maximum (bpm)': _service.maxHeartRate(i.whole(0)),
        for (final MapEntry(:key, :value) in zones.entries)
          'Zone $key (bpm)': '${value.$1} – ${value.$2}',
      };
    },
  ),
  _tool(
    'pregnancy',
    'Pregnancy',
    const [
      ToolField.date('First day of last period'),
      ToolField.date('Date to check'),
    ],
    (i) {
      final due = _service.pregnancyDueDateFromLmp(i.date(0));
      final week = _service.pregnancyWeek(i.date(0), i.date(1));
      return {
        'Due date': due,
        'Estimated conception': _service.pregnancyConceptionDateFromDueDate(
          due,
        ),
        'Week': week,
        'Trimester': _service.pregnancyTrimester(week),
      };
    },
  ),
];

/// Minutes as `m:ss`, or `h:mm:ss` from one hour on.
String _clock(double minutes) {
  if (minutes.abs() > 1e9) throw ArgumentError('The time is too long');
  final seconds = (minutes * 60).round();
  String two(int n) => '$n'.padLeft(2, '0');
  final (h, m, s) = (seconds ~/ 3600, seconds ~/ 60 % 60, seconds % 60);
  return h > 0 ? '$h:${two(m)}:${two(s)}' : '$m:${two(s)}';
}
