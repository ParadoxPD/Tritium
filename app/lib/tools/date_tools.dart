import 'package:app/services/date_time_service.dart';
import 'package:app/tools/tool.dart';

final _service = DateTimeService();

Tool _tool(
  String id,
  String name,
  List<ToolField> fields,
  Map<String, Object?> Function(ToolInput) compute,
) => Tool('date.$id', name, ToolCategory.date, fields, compute);

final _skipHolidays = ToolField.choice(
  'Skip US federal holidays',
  ToolField.yesNo,
);

/// Federal holidays of every year from [from] to [to].
Set<DateTime> _holidays(DateTime from, DateTime to) => {
  // New Year's Day can be observed in the year before.
  for (var year = from.year; year <= to.year + 1; year++)
    ..._service.usFederalHolidays(year),
};

/// A time of day on a fixed date without daylight saving.
DateTime _at(Duration time) => DateTime.utc(2000).add(time);

/// [time] on the day of [start], or on the next day if it is earlier: a shift
/// from 22:00 to 06:00 lasts 8 hours.
DateTime _endAfter(DateTime start, Duration time) {
  final end = _at(time);
  return end.isBefore(start) ? _service.addTime(end, hours: 24) : end;
}

/// Differences to UTC without summer time.
const _cityOffsets = {
  'Los Angeles (UTC-8)': Duration(hours: -8),
  'New York (UTC-5)': Duration(hours: -5),
  'London (UTC+0)': Duration.zero,
  'Paris (UTC+1)': Duration(hours: 1),
  'Dubai (UTC+4)': Duration(hours: 4),
  'Mumbai (UTC+5:30)': Duration(hours: 5, minutes: 30),
  'Tokyo (UTC+9)': Duration(hours: 9),
  'Sydney (UTC+10)': Duration(hours: 10),
};

/// Calendar and working time.
final dateTools = [
  _tool(
    'difference',
    'Days between Dates',
    [const ToolField.date('From'), const ToolField.date('To'), _skipHolidays],
    (i) {
      final (from, to) = (i.date(0), i.date(1));
      final (first, last) = from.isBefore(to) ? (from, to) : (to, from);
      final r = _service.dateDifference(
        from,
        to,
        holidays: i.flag(2) ? _holidays(first, last) : const {},
      );
      var nextAnniv = DateTime(to.year, from.month, from.day);
      if (nextAnniv.isBefore(to)) {
        nextAnniv = DateTime(to.year + 1, from.month, from.day);
      }
      return {
        'Days': r.totalDays,
        'Full weeks': r.totalWeeks,
        'Calendar': '${r.years} years, ${r.months} months, ${r.days} days',
        'Business days': r.businessDays,
        'Next anniversary': nextAnniv,
        'Days to anniversary': _service.daysBetween(to, nextAnniv),
      };
    },
  ),
  _tool(
    'add',
    'Add to a Date',
    const [
      ToolField.date('Date'),
      ToolField.whole('Years', '0', min: -1000, max: 1000),
      ToolField.whole('Months', '1', min: -12000, max: 12000),
      ToolField.whole('Days', '0', min: -365000, max: 365000),
    ],
    (i) {
      final date = _service.addToDate(
        i.date(0),
        years: i.whole(1),
        months: i.whole(2),
        days: i.whole(3),
      );
      return {'Date': date, 'Weekday': _service.dayOfWeek(date)};
    },
  ),
  _tool(
    'business_days',
    'Working-day Deadline',
    [
      const ToolField.date('Start'),
      const ToolField.whole('Working days', '10', min: -5000, max: 5000),
      _skipHolidays,
    ],
    (i) {
      final (start, days) = (i.date(0), i.whole(1));
      // Two calendar days per working day are more than enough.
      final reach = _service.addToDate(start, days: days * 2);
      final (first, last) = days < 0 ? (reach, start) : (start, reach);
      final date = _service.deadlineFromWorkingDays(
        start,
        days,
        holidays: i.flag(2) ? _holidays(first, last) : const {},
      );
      return {'Deadline': date, 'Weekday': _service.dayOfWeek(date)};
    },
  ),
  _tool('facts', 'Weekday & Week Number', const [ToolField.date('Date')], (i) {
    final date = i.date(0);
    return {
      'Weekday': _service.dayOfWeek(date),
      'ISO week': _service.isoWeekNumber(date),
      'Day of the year': _service.daysBetween(DateTime(date.year), date) + 1,
    };
  }),
  _tool(
    'holidays',
    'Holidays (US, Easter & Custom)',
    const [
      ToolField.date('From'),
      ToolField.text('Custom dates (YYYY-MM-DD, comma-separated)', ''),
    ],
    (i) {
      final from = i.date(0);
      final custom = <DateTime>[];
      for (final raw in i.text(1).split(',')) {
        final trimmed = raw.trim();
        if (trimmed.isEmpty) continue;
        final parsed = DateTime.tryParse(trimmed);
        if (parsed == null) {
          throw ArgumentError('Use YYYY-MM-DD for custom dates');
        }
        custom.add(DateTime(parsed.year, parsed.month, parsed.day));
      }
      final easter = _easterSunday(from.year);
      final all = [
        ..._service.usFederalHolidays(from.year),
        ..._service.usFederalHolidays(from.year + 1),
        easter,
        _easterSunday(from.year + 1),
        ...custom,
      ];
      return {
        'Next holiday': _service.nextHoliday(from, all),
        'Easter Sunday (${from.year})': easter,
        'US federal (${from.year})': _service.usFederalHolidays(from.year),
      };
    },
  ),
  _tool(
    'milestones',
    'Milestones',
    const [
      ToolField.date('Start'),
      ToolField.date('End'),
      ToolField.whole('Milestones', '4', min: 1, max: 1000),
    ],
    (i) => {'Dates': _service.milestonePlan(i.date(0), i.date(1), i.whole(2))},
  ),
  _tool(
    'work_time',
    'Working Hours',
    [
      const ToolField.time('Clock in', '09:00'),
      const ToolField.time('Clock out', '17:30'),
      const ToolField.whole('Break (minutes)', '30', min: 0, max: 1440),
      const ToolField.number('Days per week', '5'),
      const ToolField.number('Base hourly rate', '25'),
      const ToolField.number('Shift differential (%)', '0'),
    ],
    (i) {
      final start = _at(i.time(0));
      final end = _endAfter(start, i.time(1));
      final hours = _service.punchCardHours(
        start,
        end,
        unpaidBreak: Duration(minutes: i.whole(2)),
      );
      final weekly = hours * i.number(3);
      final overtime = _service.weeklyOvertime(weekly);
      final rate = i.number(4) * (1 + i.number(5) / 100);
      final regularHours = weekly - overtime;
      return {
        'Hours per day': hours,
        'Hours per week': weekly,
        'Overtime above 40 h': overtime,
        'Effective hourly rate': Money(rate),
        'Estimated weekly pay': Money(
          regularHours * rate + overtime * rate * 1.5,
        ),
      };
    },
  ),
  _tool(
    'add_time',
    'Add to a Time',
    const [
      ToolField.time('Time', '09:30'),
      ToolField.whole('Hours', '2', min: -100000, max: 100000),
      ToolField.whole('Minutes', '45', min: -1000000, max: 1000000),
    ],
    (i) => _timeOfDay(
      _service.addTime(_at(i.time(0)), hours: i.whole(1), minutes: i.whole(2)),
    ),
  ),
  _tool(
    'time_zone',
    'Time Zones',
    const [
      ToolField.time('Time', '12:00'),
      ToolField.number('From UTC offset (hours)', '0'),
      ToolField.number('To UTC offset (hours)', '5.5'),
    ],
    (i) {
      Duration offset(int field) {
        final hours = i.number(field);
        if (hours.abs() > 14) {
          throw ArgumentError('UTC offsets lie between -14 and 14');
        }
        return Duration(minutes: (hours * 60).round());
      }

      final utc = _at(i.time(0)).subtract(offset(1));
      return _timeOfDay(_service.convertTimezoneByOffset(utc, offset(2)));
    },
  ),
  _tool(
    'duration',
    'Time Duration',
    const [
      ToolField.time('Start time', '09:15'),
      ToolField.time('End time', '17:45'),
    ],
    (i) {
      final start = _at(i.time(0));
      final duration = _service.timeDuration(
        start,
        _endAfter(start, i.time(1)),
      );
      return {
        'Hours and minutes':
            '${duration.inHours}:${_twoDigits(duration.inMinutes % 60)}',
        'Decimal hours': _service.durationInDecimalHours(duration),
        'Minutes': duration.inMinutes,
        'Seconds': duration.inSeconds,
      };
    },
  ),
  _tool(
    'timesheet',
    'Timesheet',
    const [
      ToolField.numbers('Daily hours (comma-separated)', '8, 8.5, 7.5, 8, 9'),
      ToolField.number('Overtime threshold (hours)', '40'),
    ],
    (i) {
      final days = i.numbers(0);
      final total = days.fold(0.0, (a, b) => a + b);
      final threshold = i.number(1);
      final overtime = total > threshold ? total - threshold : 0.0;
      return {
        'Total hours': total,
        'Regular hours': total - overtime,
        'Overtime hours': overtime,
        'Average per day': total / days.length,
      };
    },
  ),
  _tool(
    'world_clock',
    'World Clock & Meeting Planner',
    const [ToolField.time('UTC time', '12:00'), ToolField.date('Date')],
    (i) {
      final date = i.date(1);
      final utc = DateTime.utc(date.year, date.month, date.day).add(i.time(0));
      final result = <String, Object?>{};
      final inHours = <String>[];
      for (final MapEntry(key: city, value: baseOffset)
          in _cityOffsets.entries) {
        final dst = _dstOffset(city, date);
        final local = _service.convertTimezoneByOffset(utc, baseOffset + dst);
        final dayDiff = _service.daysBetween(
          DateTime.utc(date.year, date.month, date.day),
          DateTime.utc(local.year, local.month, local.day),
        );
        final suffix = switch (dayDiff) {
          0 => '',
          1 => ' (Next day)',
          -1 => ' (Previous day)',
          final d => ' (${d > 0 ? '+' : ''}$d days)',
        };
        final dstTag = dst > Duration.zero ? ' DST' : '';
        result[city] = '${_clockTime(local)}$suffix$dstTag';
        if (local.hour >= 9 && local.hour < 17) {
          inHours.add(city.split(' (').first);
        }
      }
      result['In business hours (09:00–17:00)'] = inHours.isEmpty
          ? 'None'
          : inHours.join(', ');
      return result;
    },
  ),
];

/// Western Easter Sunday for [year] (Meeus/Jones/Butcher algorithm).
DateTime _easterSunday(int year) {
  final a = year % 19;
  final b = year ~/ 100;
  final c = year % 100;
  final d = b ~/ 4;
  final e = b % 4;
  final f = (b + 8) ~/ 25;
  final g = (b - f + 1) ~/ 3;
  final h = (19 * a + b - d - g + 15) % 30;
  final i = c ~/ 4;
  final k = c % 4;
  final l = (32 + 2 * e + 2 * i - h - k) % 7;
  final m = (a + 11 * h + 22 * l) ~/ 451;
  final month = (h + l - 7 * m + 114) ~/ 31;
  final day = ((h + l - 7 * m + 114) % 31) + 1;
  return DateTime(year, month, day);
}

DateTime _nthWeekday(int year, int month, int weekday, int n) {
  final first = DateTime.utc(year, month, 1);
  final delta = (weekday - first.weekday + 7) % 7;
  return first.add(Duration(days: delta + (n - 1) * 7));
}

DateTime _lastWeekday(int year, int month, int weekday) {
  final last = DateTime.utc(year, month + 1, 0);
  final delta = (last.weekday - weekday + 7) % 7;
  return last.subtract(Duration(days: delta));
}

/// Approximate daylight saving offset (+1 h) for cities that observe it.
Duration _dstOffset(String city, DateTime date) {
  final d = DateTime.utc(date.year, date.month, date.day);
  if (city.startsWith('Los Angeles') || city.startsWith('New York')) {
    final start = _nthWeekday(date.year, 3, DateTime.sunday, 2);
    final end = _nthWeekday(date.year, 11, DateTime.sunday, 1);
    return !d.isBefore(start) && d.isBefore(end)
        ? const Duration(hours: 1)
        : Duration.zero;
  }
  if (city.startsWith('London') || city.startsWith('Paris')) {
    final start = _lastWeekday(date.year, 3, DateTime.sunday);
    final end = _lastWeekday(date.year, 10, DateTime.sunday);
    return !d.isBefore(start) && d.isBefore(end)
        ? const Duration(hours: 1)
        : Duration.zero;
  }
  if (city.startsWith('Sydney')) {
    final start = _nthWeekday(date.year, 10, DateTime.sunday, 1);
    final end = _nthWeekday(date.year, 4, DateTime.sunday, 1);
    return !d.isBefore(start) || d.isBefore(end)
        ? const Duration(hours: 1)
        : Duration.zero;
  }
  return Duration.zero;
}

/// The time of [moment], and how many days it is away from [_at]'s date.
Map<String, Object?> _timeOfDay(DateTime moment) => {
  'Time': _clockTime(moment),
  'Day': _dayOffset(moment),
};

const _sameDay = 'Same day';

String _dayOffset(DateTime moment) =>
    switch (_service.daysBetween(_at(Duration.zero), moment)) {
      0 => _sameDay,
      1 => 'Next day',
      -1 => 'Previous day',
      final days => '${days > 0 ? '+' : ''}$days days',
    };

String _clockTime(DateTime moment) =>
    '${_twoDigits(moment.hour)}:${_twoDigits(moment.minute)}';

String _twoDigits(int n) => '$n'.padLeft(2, '0');
