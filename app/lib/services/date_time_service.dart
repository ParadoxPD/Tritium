import 'package:app/services/validation.dart';

/// Distance between two dates. All parts are negative when the second date is
/// earlier than the first.
class DateDifferenceResult {
  final int totalDays;
  final int totalWeeks;

  /// Calendar breakdown: `years` years, `months` months and `days` days.
  final int years;
  final int months;
  final int days;
  final int businessDays;

  const DateDifferenceResult({
    required this.totalDays,
    required this.totalWeeks,
    required this.years,
    required this.months,
    required this.days,
    required this.businessDays,
  });
}

/// Calendar and working-time calculations.
///
/// Days are counted on calendar dates, never as multiples of 24 hours: a local
/// day lasts 23 or 25 hours when daylight saving starts or ends.
class DateTimeService {
  static const _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  // --- Differences ----------------------------------------------------------

  DateDifferenceResult dateDifference(
    DateTime from,
    DateTime to, {
    Set<DateTime> holidays = const {},
  }) {
    final isBackward = _dateOnly(to).isBefore(_dateOnly(from));
    final (start, end) = isBackward ? (to, from) : (from, to);
    final sign = isBackward ? -1 : 1;

    final totalDays = daysBetween(start, end);
    var months = (end.year - start.year) * 12 + end.month - start.month;
    if (daysBetween(addToDate(start, months: months), end) < 0) months--;
    final days = daysBetween(addToDate(start, months: months), end);

    return DateDifferenceResult(
      totalDays: sign * totalDays,
      totalWeeks: sign * (totalDays ~/ 7),
      years: sign * (months ~/ 12),
      months: sign * (months % 12),
      days: sign * days,
      businessDays: sign * businessDaysBetween(start, end, holidays: holidays),
    );
  }

  /// Calendar days from [from] to [to], ignoring the time of day.
  int daysBetween(DateTime from, DateTime to) => DateTime.utc(
    to.year,
    to.month,
    to.day,
  ).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

  /// Moves [date] by calendar units, keeping the time of day.
  ///
  /// A day that does not exist becomes the last of its month: Jan 31 plus one
  /// month is Feb 28 or 29.
  DateTime addToDate(
    DateTime date, {
    int years = 0,
    int months = 0,
    int days = 0,
  }) {
    final monthIndex = date.year * 12 + date.month - 1 + years * 12 + months;
    final year = (monthIndex / 12).floor();
    final month = monthIndex % 12 + 1;
    final lastDay = DateTime.utc(year, month + 1, 0).day;
    final day = date.day > lastDay ? lastDay : date.day;
    final create = date.isUtc ? DateTime.utc : DateTime.new;
    return create(
      year,
      month,
      day + days,
      date.hour,
      date.minute,
      date.second,
      date.millisecond,
      date.microsecond,
    );
  }

  // --- Business days --------------------------------------------------------

  /// Moves [date] by [businessDays], skipping weekends and [holidays].
  DateTime addBusinessDays(
    DateTime date,
    int businessDays, {
    Set<DateTime> holidays = const {},
  }) {
    inRange(businessDays, -100000, 100000, 'Business days');
    final closed = holidays.map(_dateOnly).toSet();
    final step = businessDays.sign;
    var current = _dateOnly(date);
    var remaining = businessDays.abs();
    while (remaining > 0) {
      current = addToDate(current, days: step);
      if (_isBusinessDay(current, closed)) remaining--;
    }
    return current;
  }

  /// Business days from [from] up to, but not including, [to].
  int businessDaysBetween(
    DateTime from,
    DateTime to, {
    Set<DateTime> holidays = const {},
  }) {
    final (start, end) = (_dateOnly(from), _dateOnly(to));
    if (end.isBefore(start)) {
      return -businessDaysBetween(end, start, holidays: holidays);
    }
    final days = daysBetween(start, end);
    var count = days ~/ 7 * 5; // Every full week has five weekdays.
    for (var i = 0; i < days % 7; i++) {
      if (_isBusinessDay(addToDate(start, days: i), const {})) count++;
    }
    for (final holiday in holidays.map(_dateOnly).toSet()) {
      final isInside = !holiday.isBefore(start) && holiday.isBefore(end);
      if (isInside && _isBusinessDay(holiday, const {})) count--;
    }
    return count;
  }

  DateTime deadlineFromWorkingDays(
    DateTime start,
    int workingDays, {
    Set<DateTime> holidays = const {},
  }) => addBusinessDays(start, workingDays, holidays: holidays);

  // --- Calendar facts -------------------------------------------------------

  String dayOfWeek(DateTime date) => _weekdays[date.weekday - 1];

  /// ISO 8601 week number. Early January can belong to week 52 or 53 of the
  /// year before, and late December to week 1 of the next.
  int isoWeekNumber(DateTime date) {
    // A week belongs to the year that contains its Thursday.
    final thursday = addToDate(date, days: 4 - date.weekday);
    return daysBetween(DateTime(thursday.year), thursday) ~/ 7 + 1;
  }

  DateTime convertTimezoneByOffset(DateTime utcTime, Duration offset) =>
      utcTime.toUtc().add(offset);

  // --- Time and work --------------------------------------------------------

  Duration timeDuration(DateTime start, DateTime end) => end.difference(start);

  double durationInDecimalHours(Duration duration) =>
      duration.inMicroseconds / Duration.microsecondsPerHour;

  DateTime addTime(
    DateTime datetime, {
    int hours = 0,
    int minutes = 0,
    int seconds = 0,
  }) =>
      datetime.add(Duration(hours: hours, minutes: minutes, seconds: seconds));

  DateTime subtractTime(
    DateTime datetime, {
    int hours = 0,
    int minutes = 0,
    int seconds = 0,
  }) => addTime(datetime, hours: -hours, minutes: -minutes, seconds: -seconds);

  double timesheetHours(List<(DateTime inTime, DateTime outTime)> entries) =>
      entries.fold(0, (sum, e) => sum + punchCardHours(e.$1, e.$2));

  double weeklyOvertime(double weeklyHours, {double threshold = 40}) =>
      weeklyHours > threshold ? weeklyHours - threshold : 0;

  double punchCardHours(
    DateTime clockIn,
    DateTime clockOut, {
    Duration unpaidBreak = Duration.zero,
  }) {
    final worked = clockOut.difference(clockIn) - unpaidBreak;
    if (worked.isNegative) {
      throw ArgumentError('Clock-out must be after clock-in and the break');
    }
    return durationInDecimalHours(worked);
  }

  /// Splits the time from [start] to [end] into equal parts and returns the
  /// date each part ends.
  List<DateTime> milestonePlan(DateTime start, DateTime end, int milestones) {
    positive(milestones, 'Milestones');
    final totalDays = daysBetween(start, end);
    return [
      for (var i = 1; i <= milestones; i++)
        addToDate(start, days: (totalDays * i / milestones).round()),
    ];
  }

  // --- Holidays -------------------------------------------------------------

  /// US federal holidays of [year] on the day they are observed: Friday for a
  /// Saturday holiday, Monday for a Sunday one.
  List<DateTime> usFederalHolidays(int year) {
    return [
      DateTime(year), // New Year's Day
      _nthWeekday(year, 1, DateTime.monday, 3), // Martin Luther King Jr. Day
      _nthWeekday(year, 2, DateTime.monday, 3), // Presidents' Day
      _lastWeekday(year, 5, DateTime.monday), // Memorial Day
      if (year >= 2021) DateTime(year, 6, 19), // Juneteenth
      DateTime(year, 7, 4), // Independence Day
      _nthWeekday(year, 9, DateTime.monday, 1), // Labor Day
      _nthWeekday(year, 10, DateTime.monday, 2), // Columbus Day
      DateTime(year, 11, 11), // Veterans Day
      _nthWeekday(year, 11, DateTime.thursday, 4), // Thanksgiving
      DateTime(year, 12, 25), // Christmas Day
    ].map(_observed).toList()..sort();
  }

  /// First of [holidays] on or after [from]; throws [StateError] if none.
  DateTime nextHoliday(DateTime from, List<DateTime> holidays) {
    final today = _dateOnly(from);
    final upcoming = [
      for (final holiday in holidays.map(_dateOnly))
        if (!holiday.isBefore(today)) holiday,
    ]..sort();
    if (upcoming.isEmpty) throw StateError('No upcoming holidays in the list');
    return upcoming.first;
  }

  // --- Helpers --------------------------------------------------------------

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static bool _isBusinessDay(DateTime date, Set<DateTime> closed) =>
      date.weekday < DateTime.saturday && !closed.contains(date);

  static DateTime _nthWeekday(int year, int month, int weekday, int nth) {
    final offset = (weekday - DateTime(year, month).weekday) % 7;
    return DateTime(year, month, 1 + offset + (nth - 1) * 7);
  }

  static DateTime _lastWeekday(int year, int month, int weekday) {
    final last = DateTime(year, month + 1, 0);
    return DateTime(year, month, last.day - (last.weekday - weekday) % 7);
  }

  static DateTime _observed(DateTime d) => switch (d.weekday) {
    DateTime.saturday => DateTime(d.year, d.month, d.day - 1),
    DateTime.sunday => DateTime(d.year, d.month, d.day + 1),
    _ => d,
  };
}
