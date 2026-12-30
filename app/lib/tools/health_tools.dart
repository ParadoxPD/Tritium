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
      ToolField.choice('Sex', ['Male', 'Female']),
      const ToolField.whole('Age', '30', min: 2, max: 120),
    ],
    (i) {
      final (weight, height) = (i.number(1), i.number(2));
      final isImperial = i.flag(0);
      final isMale = !i.flag(3);
      final age = i.whole(4);
      final bmi = isImperial
          ? _service.bmiImperial(weightLb: weight, heightIn: height)
          : _service.bmiMetric(weightKg: weight, heightCm: height);
      final (low, high) = _service.idealWeightRange(
        heightCm: isImperial ? height * 2.54 : height,
      );
      if (!high.isFinite) throw ArgumentError('Height is too large');
      final perKg = isImperial ? 1 / 0.45359237 : 1.0;
      final unit = isImperial ? 'lb' : 'kg';
      final pos = bmi.isFinite
          ? ((bmi - 15) / 25 * 10).clamp(0.0, 10.0).round()
          : 10;
      final scale = '[${'─' * pos}●${'─' * (10 - pos)}]';
      final bodyFat = (1.20 * bmi + 0.23 * age - 10.8 * (isMale ? 1 : 0) - 5.4)
          .clamp(0.0, 100.0);
      return {
        'BMI': bmi,
        'Category': age < 18
            ? '${_service.bmiCategory(bmi)} (adult scale; use pediatric chart)'
            : _service.bmiCategory(bmi),
        'Scale (15–40)': scale,
        'Healthy weight':
            '${(low * perKg).toStringAsFixed(1)} – '
            '${(high * perKg).toStringAsFixed(1)} $unit',
        'Est. body fat (Deurenberg)': '${bodyFat.toStringAsFixed(1)}%',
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
      final sex = _sexOf(i, 0);
      final percent = _service.bodyFatNavy(
        sex: sex,
        heightCm: i.number(1),
        neckCm: i.number(2),
        waistCm: i.number(3),
        hipCm: i.number(4),
      );
      return {
        'Body fat': Percent(percent),
        'Category': _bodyFatCategory(sex, percent),
        'Lean mass (kg)': _service.leanBodyMass(i.number(5), percent),
      };
    },
  ),
  _tool(
    'body_fat_methods',
    'Body Fat (YMCA & 3-Site Skinfold)',
    [
      _sex,
      _weight,
      const ToolField.number('Waist (cm)', '85'),
      _age,
      const ToolField.number('Sum of 3 skinfolds (mm)', '45'),
    ],
    (i) {
      final sex = _sexOf(i, 0);
      final weightLb = i.number(1) / 0.45359237;
      final waistIn = i.number(2) / 2.54;
      final ymca = sex == BiologicalSex.male
          ? ((-98.42 + 4.15 * waistIn - 0.082 * weightLb) / weightLb) * 100
          : ((-76.76 + 4.15 * waistIn - 0.082 * weightLb) / weightLb) * 100;
      final s = i.number(4);
      final age = i.whole(3);
      // Jackson-Pollock 3-site body density -> Siri formula.
      final density = sex == BiologicalSex.male
          ? 1.10938 - 0.0008267 * s + 0.0000016 * s * s - 0.0002574 * age
          : 1.0994921 - 0.0009929 * s + 0.0000023 * s * s - 0.0001392 * age;
      final skinfold = (495 / density) - 450;
      return {
        'YMCA': Percent(ymca),
        'YMCA category': _bodyFatCategory(sex, ymca),
        'Skinfold (Jackson-Pollock)': Percent(skinfold),
        'Skinfold category': _bodyFatCategory(sex, skinfold),
      };
    },
  ),
  _tool(
    'waist_ratios',
    'Waist Ratios & Frame Size',
    [
      const ToolField.number('Waist (cm)', '80'),
      const ToolField.number('Hip (cm)', '95'),
      _height,
      const ToolField.number('Wrist (cm)', '17'),
      _sex,
    ],
    (i) {
      final height = i.number(2);
      final wrist = i.number(3);
      final r = wrist > 0 ? height / wrist : 0.0;
      final male = _sexOf(i, 4) == BiologicalSex.male;
      final frame = male
          ? (r > 10.4 ? 'Small' : (r >= 9.6 ? 'Medium' : 'Large'))
          : (r > 11.0 ? 'Small' : (r >= 10.1 ? 'Medium' : 'Large'));
      return {
        'Waist to hip': _service.waistToHipRatio(i.number(0), i.number(1)),
        'Waist to height': _service.waistToHeightRatio(i.number(0), height),
        'Frame size': frame,
        'Target waist (< 0.5×height, cm)': height * 0.5,
      };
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
        'Paleo (30/25/45)',
        'Mediterranean (20/50/30)',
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
        5 => (30.0, 25.0, 45.0),
        6 => (20.0, 50.0, 30.0),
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
    [
      const ToolField.number('Intensity (MET)', '8'),
      _weight,
      const ToolField.number('Minutes', '30'),
      ToolField.choice('Activity preset', [
        'Custom',
        'Walking (3.5 MET)',
        'Running (9.8 MET)',
        'Cycling (7.5 MET)',
        'Swimming (8.0 MET)',
        'HIIT (11.0 MET)',
        'Yoga (2.5 MET)',
        'Weight training (5.0 MET)',
      ]),
    ],
    (i) {
      final met = switch (i.choice(3)) {
        1 => 3.5,
        2 => 9.8,
        3 => 7.5,
        4 => 8.0,
        5 => 11.0,
        6 => 2.5,
        7 => 5.0,
        _ => i.number(0),
      };
      return {
        'MET used': met,
        'Calories (kcal)': _service.caloricBurnFromMet(
          met: met,
          weightKg: i.number(1),
          durationMinutes: i.number(2),
        ),
      };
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
      ToolField.number('Bar weight (kg)', '20'),
    ],
    (i) {
      final weight = i.number(0);
      final epley = _service.oneRepMaxEpley(weight: weight, reps: i.whole(1));
      return {
        'Epley': epley,
        'Brzycki': _service.oneRepMaxBrzycki(weight: weight, reps: i.whole(1)),
        'Plates per side (kg)': _platesPerSide(weight, i.number(2)),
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
      String split(double km) => _clock(
        _service
                .finishTime(distanceKm: km, paceMinPerKm: pace.pacePerKm)
                .inSeconds /
            60,
      );
      return {
        'Pace per km': _clock(pace.pacePerKm),
        'Pace per mile': _clock(pace.pacePerMile),
        'Race time at this pace': split(i.number(2)),
        '5 km split': split(5),
        '10 km split': split(10),
        'Half marathon': split(21.0975),
        'Marathon': split(42.195),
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
      const goals = {
        1: 'Recovery',
        2: 'Fat burn',
        3: 'Endurance',
        4: 'Tempo',
        5: 'VO2 max',
      };
      return {
        'Maximum (bpm)': _service.maxHeartRate(i.whole(0)),
        for (final MapEntry(:key, :value) in zones.entries)
          'Zone $key – ${goals[key] ?? ''} (bpm)': '${value.$1} – ${value.$2}',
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
        'Milestone': _pregnancyMilestone(week),
      };
    },
  ),
];

String _bodyFatCategory(BiologicalSex sex, double percent) {
  final limits = sex == BiologicalSex.male
      ? const [6, 14, 18, 25]
      : const [14, 21, 25, 32];
  if (percent < limits[0]) return 'Essential fat';
  if (percent < limits[1]) return 'Athletes';
  if (percent < limits[2]) return 'Fitness';
  if (percent < limits[3]) return 'Average';
  return 'Obese';
}

String _platesPerSide(double total, double bar) {
  var rem = (total - bar) / 2;
  if (rem <= 0) return 'Bar only';
  final used = <String>[];
  for (final plate in const [25.0, 20.0, 15.0, 10.0, 5.0, 2.5, 1.25]) {
    final count = (rem / plate + 1e-9).floor();
    if (count > 0) {
      used.add('$count×${plate == plate.truncate() ? plate.toInt() : plate}');
      rem -= count * plate;
    }
  }
  return used.isEmpty ? 'Bar only' : used.join(', ');
}

String _pregnancyMilestone(int week) {
  if (week <= 4) return 'Implantation and early embryo development';
  if (week <= 8) return 'Heartbeat begins; limbs and facial features form';
  if (week <= 12) return 'End of first trimester; organs formed';
  if (week <= 20) return 'Movement often felt; anatomy scan window';
  if (week <= 27) return 'End of second trimester; lungs and senses develop';
  if (week <= 36) return 'Rapid growth and positioning for birth';
  return 'Full term window (37–42 weeks)';
}

/// Minutes as `m:ss`, or `h:mm:ss` from one hour on.
String _clock(double minutes) {
  if (minutes.abs() > 1e9) throw ArgumentError('The time is too long');
  final seconds = (minutes * 60).round();
  String two(int n) => '$n'.padLeft(2, '0');
  final (h, m, s) = (seconds ~/ 3600, seconds ~/ 60 % 60, seconds % 60);
  return h > 0 ? '$h:${two(m)}:${two(s)}' : '$m:${two(s)}';
}
