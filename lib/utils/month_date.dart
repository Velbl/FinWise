/// Helpers for turning a "number of months from now" into a target date and
/// labelling it. Used by the Loans and Goals flows where users think in months
/// rather than a calendar date; the sheet's "Months Left" formulas recompute
/// from the resulting date.
library;

import 'package:intl/intl.dart';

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

/// A compact "Mon YYYY" label, e.g. "Mar 2027". Pass the app [locale]
/// (`Localizations.localeOf(context).toString()`) to get localized month names.
String monthYearLabel(DateTime date, [String? locale]) =>
    DateFormat.yMMM(dateLocale(locale)).format(date);

/// The locale to format dates with. Serbian uses the Latin script in the app
/// (intl's plain `sr` is Cyrillic), so `sr` maps to `sr_Latn`.
String? dateLocale(String? locale) =>
    (locale == 'sr' || locale == 'sr_RS') ? 'sr_Latn' : locale;
