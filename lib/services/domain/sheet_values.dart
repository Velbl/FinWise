/// Conversion helpers shared by the v2026.3 domain services.
///
/// All v3 reads go through [SheetsClient.read] with `unformatted: true`,
/// so numbers arrive as [num] and dates as Google Sheets serial numbers
/// (days since 1899-12-30). These helpers normalise both, plus the
/// formatted-string fallbacks that show up when a cell was typed as text.
library sheet_values;

/// Google Sheets / Excel date epoch.
final DateTime sheetsEpoch = DateTime(1899, 12, 30);

double? asDouble(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  final text = value
      .toString()
      .replaceAll(RegExp(r'[€$£%\s]'), '')
      .replaceAll(',', '')
      .trim();
  if (text.isEmpty) return null;
  return double.tryParse(text);
}

int? asInt(dynamic value) {
  final parsed = asDouble(value);
  return parsed?.round();
}

String asText(dynamic value) => value?.toString().trim() ?? '';

bool isBlank(dynamic value) => asText(value).isEmpty;

/// Whole row counts as empty when its first cell is blank (the convention
/// every v3 table follows: the key column drives the guarded formulas).
bool rowIsEmpty(List<dynamic> row) => row.isEmpty || isBlank(row[0]);

/// Position of the first row without a key, i.e. the next free data row.
/// Pre-filled formula columns can make a table look longer than it is.
int firstFreeIndex(List<List<dynamic>> rows) {
  final index = rows.indexWhere(rowIsEmpty);
  return index == -1 ? rows.length : index;
}

/// Serial number or ISO/locale string -> DateTime.
DateTime? asDate(dynamic value) {
  if (value == null) return null;
  if (value is num) {
    final days = value.floor();
    final millis = ((value - days) * Duration.millisecondsPerDay).round();
    // Calendar arithmetic: adding a Duration would drift across DST changes.
    return DateTime(1899, 12, 30 + days, 0, 0, 0, millis);
  }
  final text = value.toString().trim();
  if (text.isEmpty) return null;
  final iso = DateTime.tryParse(text);
  if (iso != null) return iso;
  // dd/MM/yyyy or dd.MM.yyyy (the formats the templates display).
  final match = RegExp(r'^(\d{1,2})[./](\d{1,2})[./](\d{4})$').firstMatch(text);
  if (match != null) {
    return DateTime(
      int.parse(match.group(3)!),
      int.parse(match.group(2)!),
      int.parse(match.group(1)!),
    );
  }
  return null;
}

/// Date literal for USER_ENTERED writes; parses unambiguously in Sheets.
String dateOut(DateTime date) {
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '${date.year}-$m-$d';
}

/// Zero-based column index -> A1 letter(s).
String colLetter(int index) {
  var i = index;
  var name = '';
  while (i >= 0) {
    name = String.fromCharCode(65 + (i % 26)) + name;
    i = i ~/ 26 - 1;
  }
  return name;
}

/// Cell from a row that may be ragged (shorter than the table width).
dynamic cellAt(List<dynamic> row, int index) =>
    index < row.length ? row[index] : null;

const List<String> _monthAbbr = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// Human label for a Period cell.
///
/// Periods are text in the schema, but USER_ENTERED writes turn date-like
/// strings ("Dec 1, 2025") into date serials, which unformatted reads then
/// return as bare numbers. Convert those back to the canonical
/// "MMM d, yyyy" label that the app's period parsers and the statistics
/// year-grouping expect; non-serial values pass through as text.
String periodLabel(dynamic value) {
  if (value is num && value > 20000 && value < 80000) {
    final date = asDate(value)!;
    return '${_monthAbbr[date.month - 1]} ${date.day}, ${date.year}';
  }
  return asText(value);
}

const Map<String, int> _monthNumbers = {
  'jan': 1, 'feb': 2, 'mar': 3, 'apr': 4, 'may': 5, 'maj': 5, 'jun': 6, //
  'jul': 7, 'aug': 8, 'avg': 8, 'sep': 9, 'oct': 10, 'okt': 10, //
  'nov': 11, 'dec': 12,
};

/// First day of the month a Period cell stands for, or null if unreadable.
/// Accepts date serials and the text styles older sheets contain
/// ("Dec 2025", "Dec 1, 2025", "2025-12", plus anything [asDate] reads).
DateTime? parsePeriod(dynamic value) {
  if (value is num) {
    if (value < 20000 || value > 80000) return null;
    final date = asDate(value)!;
    return DateTime(date.year, date.month);
  }
  final text = asText(value);
  final named = RegExp(r'^([A-Za-z]{3})[a-z]*\.?\s+(?:\d{1,2},?\s+)?(\d{4})$')
      .firstMatch(text);
  if (named != null) {
    final month = _monthNumbers[named.group(1)!.toLowerCase()];
    return month == null ? null : DateTime(int.parse(named.group(2)!), month);
  }
  final yearMonth = RegExp(r'^(\d{4})-(\d{1,2})$').firstMatch(text);
  if (yearMonth != null) {
    final month = int.parse(yearMonth.group(2)!);
    if (month < 1 || month > 12) return null;
    return DateTime(int.parse(yearMonth.group(1)!), month);
  }
  final date = asDate(text);
  return date == null ? null : DateTime(date.year, date.month);
}

bool sameMonth(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month;

DateTime nextMonth(DateTime month) => DateTime(month.year, month.month + 1);

/// Sheets serial number of a calendar date (time of day dropped).
int dateSerial(DateTime date) => DateTime.utc(date.year, date.month, date.day)
    .difference(DateTime.utc(1899, 12, 30))
    .inDays;
