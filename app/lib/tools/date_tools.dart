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
      return {
        'Days': r.totalDays,
        'Full weeks': r.totalWeeks,
        'Calendar': '${r.years} years, ${r.months} months, ${r.days} days',
        'Business days': r.businessDays,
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
  _tool('holidays', 'US Federal Holidays', const [ToolField.date('From')], (i) {
    final from = i.date(0);
    return {
      'Next holiday': _service.nextHoliday(from, [
        ..._service.usFederalHolidays(from.year),
        ..._service.usFederalHolidays(from.year + 1),
      ]),
      'Observed in ${from.year}': _service.usFederalHolidays(from.year),
    };
  }),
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
      return {
        'Hours per day': hours,
        'Hours per week': weekly,
        'Overtime above 40 h': _service.weeklyOvertime(weekly),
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
    'world_clock',
    // Fixed offsets: summer time would need a time zone database.
    'World Clock (standard time)',
    const [ToolField.time('UTC time', '12:00')],
    (i) {
      final utc = _at(i.time(0));
      return {
        for (final MapEntry(key: city, value: offset) in _cityOffsets.entries)
          city: _timeAndDay(_service.convertTimezoneByOffset(utc, offset)),
      };
    },
  ),
];

/// The time of [moment], and how many days it is away from [_at]'s date.
Map<String, Object?> _timeOfDay(DateTime moment) => {
  'Time': _clockTime(moment),
  'Day': _dayOffset(moment),
};

/// `17:30`, or `01:00 (Next day)` when the date differs from [_at]'s.
String _timeAndDay(DateTime moment) {
  final day = _dayOffset(moment);
  return day == _sameDay ? _clockTime(moment) : '${_clockTime(moment)} ($day)';
}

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
