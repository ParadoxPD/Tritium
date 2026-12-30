class DateDifferenceResult {
  final int totalDays;
  final int totalWeeks;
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

class DateTimeService {
  DateDifferenceResult dateDifference(
    DateTime from,
    DateTime to, {
    Set<DateTime> holidays = const {},
  }) {
    final start = _dateOnly(from);
    final end = _dateOnly(to);
    final negative = end.isBefore(start);
    final a = negative ? end : start;
    final b = negative ? start : end;

    final totalDays = b.difference(a).inDays;
    final breakdown = _yearMonthDayDiff(a, b);
    final businessDays = businessDaysBetween(a, b, holidays: holidays);

    return DateDifferenceResult(
      totalDays: negative ? -totalDays : totalDays,
      totalWeeks: negative ? -(totalDays ~/ 7) : (totalDays ~/ 7),
      years: negative ? -breakdown.$1 : breakdown.$1,
      months: negative ? -breakdown.$2 : breakdown.$2,
      days: negative ? -breakdown.$3 : breakdown.$3,
      businessDays: negative ? -businessDays : businessDays,
    );
  }

  DateTime addToDate(
    DateTime date, {
    int years = 0,
    int months = 0,
    int days = 0,
  }) {
    final shiftedYearMonth = _addYearsMonths(date, years: years, months: months);
    return shiftedYearMonth.add(Duration(days: days));
  }

  DateTime addBusinessDays(
    DateTime date,
    int businessDays, {
    Set<DateTime> holidays = const {},
  }) {
    var current = _dateOnly(date);
    var remaining = businessDays;
    final direction = businessDays >= 0 ? 1 : -1;

    while (remaining != 0) {
      current = current.add(Duration(days: direction));
      if (_isBusinessDay(current, holidays)) {
        remaining -= direction;
      }
    }
    return current;
  }

  int businessDaysBetween(
    DateTime from,
    DateTime to, {
    Set<DateTime> holidays = const {},
  }) {
    final start = _dateOnly(from);
    final end = _dateOnly(to);
    if (end.isBefore(start)) {
      return -businessDaysBetween(end, start, holidays: holidays);
    }

    int count = 0;
    var current = start;
    while (current.isBefore(end)) {
      if (_isBusinessDay(current, holidays)) {
        count++;
      }
      current = current.add(const Duration(days: 1));
    }
    return count;
  }

  String dayOfWeek(DateTime date) {
    const names = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return names[date.weekday - 1];
  }

  int isoWeekNumber(DateTime date) {
    final thursday = date.add(Duration(days: 4 - (date.weekday == 7 ? 0 : date.weekday)));
    final firstThursday = DateTime(thursday.year, 1, 4);
    return 1 + ((thursday.difference(firstThursday).inDays) ~/ 7);
  }

  DateTime convertTimezoneByOffset(DateTime utcTime, Duration offset) {
    return utcTime.toUtc().add(offset);
  }

  Duration timeDuration(DateTime start, DateTime end) => end.difference(start);

  double durationInDecimalHours(Duration duration) {
    return duration.inMinutes / 60.0;
  }

  DateTime addTime(
    DateTime datetime, {
    int hours = 0,
    int minutes = 0,
    int seconds = 0,
  }) {
    return datetime.add(
      Duration(hours: hours, minutes: minutes, seconds: seconds),
    );
  }

  DateTime subtractTime(
    DateTime datetime, {
    int hours = 0,
    int minutes = 0,
    int seconds = 0,
  }) {
    return datetime.subtract(
      Duration(hours: hours, minutes: minutes, seconds: seconds),
    );
  }

  double timesheetHours(List<(DateTime inTime, DateTime outTime)> entries) {
    double totalHours = 0;
    for (final entry in entries) {
      totalHours += durationInDecimalHours(entry.$2.difference(entry.$1));
    }
    return totalHours;
  }

  double weeklyOvertime(double weeklyHours, {double threshold = 40}) {
    return weeklyHours > threshold ? weeklyHours - threshold : 0;
  }

  double punchCardHours(
    DateTime clockIn,
    DateTime clockOut, {
    Duration unpaidBreak = Duration.zero,
  }) {
    final duration = clockOut.difference(clockIn) - unpaidBreak;
    return durationInDecimalHours(duration);
  }

  DateTime deadlineFromWorkingDays(
    DateTime start,
    int workingDays, {
    Set<DateTime> holidays = const {},
  }) {
    return addBusinessDays(start, workingDays, holidays: holidays);
  }

  List<DateTime> milestonePlan(
    DateTime start,
    DateTime end,
    int milestones,
  ) {
    if (milestones <= 0) {
      throw ArgumentError('milestones must be positive');
    }
    final totalDays = end.difference(start).inDays;
    return List.generate(milestones, (index) {
      final ratio = (index + 1) / milestones;
      return start.add(Duration(days: (totalDays * ratio).round()));
    });
  }

  List<DateTime> usFederalHolidays(int year) {
    return [
      DateTime(year, 1, 1),
      _nthWeekdayOfMonth(year, 1, DateTime.monday, 3),
      _nthWeekdayOfMonth(year, 2, DateTime.monday, 3),
      _lastWeekdayOfMonth(year, 5, DateTime.monday),
      DateTime(year, 7, 4),
      _nthWeekdayOfMonth(year, 9, DateTime.monday, 1),
      _nthWeekdayOfMonth(year, 10, DateTime.monday, 2),
      DateTime(year, 11, 11),
      _nthWeekdayOfMonth(year, 11, DateTime.thursday, 4),
      DateTime(year, 12, 25),
    ].map(_observedHoliday).toList()..sort();
  }

  DateTime nextHoliday(DateTime from, List<DateTime> holidays) {
    final now = _dateOnly(from);
    for (final holiday in holidays..sort()) {
      final date = _dateOnly(holiday);
      if (!date.isBefore(now)) {
        return date;
      }
    }
    throw StateError('No upcoming holidays available in list');
  }

  DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  bool _isBusinessDay(DateTime date, Set<DateTime> holidays) {
    if (date.weekday == DateTime.saturday || date.weekday == DateTime.sunday) {
      return false;
    }
    return !holidays.contains(_dateOnly(date));
  }

  (int, int, int) _yearMonthDayDiff(DateTime from, DateTime to) {
    int years = to.year - from.year;
    int months = to.month - from.month;
    int days = to.day - from.day;

    if (days < 0) {
      final previousMonth = DateTime(to.year, to.month, 0).day;
      days += previousMonth;
      months -= 1;
    }
    if (months < 0) {
      months += 12;
      years -= 1;
    }
    return (years, months, days);
  }

  DateTime _addYearsMonths(DateTime date, {int years = 0, int months = 0}) {
    final totalMonths = date.month - 1 + months + years * 12;
    final year = date.year + totalMonths ~/ 12;
    final month = (totalMonths % 12) + 1;
    final day = date.day;
    final maxDay = DateTime(year, month + 1, 0).day;
    return DateTime(year, month, day > maxDay ? maxDay : day);
  }

  DateTime _nthWeekdayOfMonth(int year, int month, int weekday, int nth) {
    final first = DateTime(year, month, 1);
    final delta = (weekday - first.weekday + 7) % 7;
    return first.add(Duration(days: delta + (nth - 1) * 7));
  }

  DateTime _lastWeekdayOfMonth(int year, int month, int weekday) {
    final last = DateTime(year, month + 1, 0);
    final delta = (last.weekday - weekday + 7) % 7;
    return last.subtract(Duration(days: delta));
  }

  DateTime _observedHoliday(DateTime holiday) {
    if (holiday.weekday == DateTime.saturday) {
      return holiday.subtract(const Duration(days: 1));
    }
    if (holiday.weekday == DateTime.sunday) {
      return holiday.add(const Duration(days: 1));
    }
    return holiday;
  }
}
