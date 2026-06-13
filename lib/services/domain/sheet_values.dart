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

/// Serial number or ISO/locale string -> DateTime.
DateTime? asDate(dynamic value) {
  if (value == null) return null;
  if (value is num) {
    final days = value.floor();
    final millis = ((value - days) * Duration.millisecondsPerDay).round();
    return sheetsEpoch.add(Duration(days: days, milliseconds: millis));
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
