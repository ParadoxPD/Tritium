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
      var end = _at(i.time(1));
      // A shift that ends "earlier" ends on the next day.
      if (end.isBefore(start)) end = _service.addTime(end, hours: 24);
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
      var end = _at(i.time(1));
      if (end.isBefore(start)) end = _service.addTime(end, hours: 24);
      final diff = end.difference(start);
      String two(int n) => '$n'.padLeft(2, '0');
      final h = diff.inHours;
      final m = diff.inMinutes % 60;
      final s = diff.inSeconds % 60;
      return {
        'Duration (H:M:S)': '${two(h)}:${two(m)}:${two(s)}',
        'Decimal hours': diff.inSeconds / 3600,
        'Total minutes': diff.inMinutes,
        'Total seconds': diff.inSeconds,
      };
    },
  ),
  _tool(
    'world_clock',
    'World Clock',
    const [ToolField.time('UTC time', '12:00')],
    (i) {
      final utc = _at(i.time(0));
      String show(double hours) {
        final t = _service.convertTimezoneByOffset(
          utc,
          Duration(minutes: (hours * 60).round()),
        );
        final info = _timeOfDay(t);
        final day = info['Day'] as String;
        return day == 'Same day' ? '${info['Time']}' : '${info['Time']} ($day)';
      }

      return {
        'UTC': show(0),
        'New York (UTC-5)': show(-5),
        'London (UTC+0)': show(0),
        'Paris (UTC+1)': show(1),
        'Mumbai (UTC+5:30)': show(5.5),
        'Tokyo (UTC+9)': show(9),
        'Sydney (UTC+10)': show(10),
      };
    },
  ),
];

/// The time of [moment], and how many days it is away from [_at]'s date.
Map<String, Object?> _timeOfDay(DateTime moment) {
  final days = _service.daysBetween(_at(Duration.zero), moment);
  String two(int n) => '$n'.padLeft(2, '0');
  return {
    'Time': '${two(moment.hour)}:${two(moment.minute)}',
    'Day': switch (days) {
      0 => 'Same day',
      1 => 'Next day',
      -1 => 'Previous day',
      _ => '${days > 0 ? '+' : ''}$days days',
    },
  };
}
