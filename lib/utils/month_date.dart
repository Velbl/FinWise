/// Helpers for turning a "number of months from now" into a target date and
/// labelling it. Used by the Loans and Goals flows where users think in months
/// rather than a calendar date; the sheet's "Months Left" formulas recompute
/// from the resulting date.

const List<String> _monthNames = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
];

/// A target date [months] from today, clamping the day so month-end dates
/// don't roll into the following month (e.g. Jan 31 + 1 month → Feb 28).
DateTime dateFromMonths(int months) {
  final now = DateTime.now();
  final targetMonthStart = DateTime(now.year, now.month + months, 1);
  final lastDay =
      DateTime(targetMonthStart.year, targetMonthStart.month + 1, 0).day;
  return DateTime(
      targetMonthStart.year, targetMonthStart.month, now.day.clamp(1, lastDay));
}

/// A compact "Mon YYYY" label, e.g. "Mar 2027".
String monthYearLabel(DateTime date) =>
    '${_monthNames[date.month - 1]} ${date.year}';
