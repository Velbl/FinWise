/// Public holidays in Serbia (state holidays and Orthodox Easter).
bool isSerbianHoliday(DateTime date) {
  final day = DateTime(date.year, date.month, date.day);
  if (day.month == 1 && day.day == 7) return true;

  final easter = orthodoxEaster(day.year);
  for (final offset in const [-2, -1, 0, 1]) {
    if (day == DateTime(easter.year, easter.month, easter.day + offset)) {
      return true;
    }
  }

  // State holidays; one that falls on a Sunday moves to the next free day.
  const holidays = [
    [
      [1, 1],
      [1, 2]
    ],
    [
      [2, 15],
      [2, 16]
    ],
    [
      [5, 1],
      [5, 2]
    ],
    [
      [11, 11]
    ],
  ];
  for (final group in holidays) {
    final days = [for (final d in group) DateTime(day.year, d[0], d[1])];
    if (days.contains(day)) return true;
    if (days.any((d) => d.weekday == DateTime.sunday)) {
      final last = days.last;
      if (day == DateTime(last.year, last.month, last.day + 1)) return true;
    }
  }
  return false;
}

/// Gregorian date of Orthodox Easter Sunday (valid 1900-2099).
DateTime orthodoxEaster(int year) {
  final a = year % 4;
  final b = year % 7;
  final c = year % 19;
  final d = (19 * c + 15) % 30;
  final e = (2 * a + 4 * b - d + 34) % 7;
  final month = (d + e + 114) ~/ 31;
  final day = (d + e + 114) % 31 + 1;
  return DateTime(year, month, day + 13); // Julian to Gregorian
}

bool isWorkingDay(DateTime date) =>
    date.weekday != DateTime.saturday &&
    date.weekday != DateTime.sunday &&
    !isSerbianHoliday(date);

/// 30 days after [base], moved past weekends and holidays.
DateTime filingDeadline(DateTime base) {
  var date = DateTime(base.year, base.month, base.day + 30);
  while (!isWorkingDay(date)) {
    date = DateTime(date.year, date.month, date.day + 1);
  }
  return date;
}

/// VrstaPrijave of a return: 1 = filed in time, 3 = after the deadline
/// (art. 182b ZPPPA).
String filingType(DateTime today, DateTime deadline) =>
    DateTime(today.year, today.month, today.day).isAfter(deadline) ? '3' : '1';
