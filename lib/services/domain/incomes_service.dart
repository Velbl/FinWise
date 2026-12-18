import '../../models/income_entry.dart';
import '../sheet_schema.dart';
import '../sheets_client.dart';
import 'sheet_values.dart';

/// The Incomes table has no room for another entry.
class IncomesFullException implements Exception {
  @override
  String toString() => 'The Incomes table is full.';
}

/// Position of [entry]: its remembered row if that still holds it, otherwise
/// another identical row (rows move when a month is closed); -1 if gone.
int findIncomeEntry(List<List<dynamic>> rows, IncomeEntry entry) {
  bool matches(List<dynamic> row) =>
      asDate(cellAt(row, 0)) == entry.date &&
      asText(cellAt(row, 1)) == entry.source &&
      ((asDouble(cellAt(row, 2)) ?? 0) - entry.amount).abs() < 0.005;
  final offset = entry.rowOffset;
  if (offset >= 0 && offset < rows.length && matches(rows[offset])) {
    return offset;
  }
  return rows.indexWhere(matches);
}

/// First free row of a table with [capacity] rows: all of Date, Source and
/// Amount blank (the Type formula doesn't count); null when full.
int? freeIncomeRow(List<List<dynamic>> rows, int capacity) {
  for (var i = 0; i < capacity; i++) {
    if (i >= rows.length || rows[i].take(3).every(isBlank)) return i;
  }
  return null;
}

/// Reads and writes the Incomes table (`Incomes_Table`). The open month's
/// income in Net Worth is a formula over it, so a write here changes it.
class IncomesService {
  static final IncomesService _instance = IncomesService._internal();
  factory IncomesService() => _instance;
  IncomesService._internal();

  final SheetsClient _client = SheetsClient();

  Future<List<List<dynamic>>?> _rows() async {
    final rows = await _client.read(
      SheetSchema.rangeIncomesTable,
      unformatted: true,
    );
    if (rows == null || rows.isEmpty) return null;
    return rows.skip(1).toList(growable: false);
  }

  /// Every entry: recurring sources first, then one-offs, newest first. A row
  /// with a date that can't be read is left out; the sheet ignores it too.
  Future<List<IncomeEntry>?> fetchEntries() async {
    final rows = await _rows();
    if (rows == null) return null;
    final result = <IncomeEntry>[];
    for (var i = 0; i < rows.length; i++) {
      final cells = rows[i];
      if (cells.take(3).every(isBlank)) continue;
      final dateCell = cellAt(cells, 0);
      final date = asDate(dateCell);
      if (!isBlank(dateCell) && date == null) continue;
      result.add(IncomeEntry(
        date: date,
        source: asText(cellAt(cells, 1)),
        amount: asDouble(cellAt(cells, 2)) ?? 0,
        rowOffset: i,
      ));
    }
    result.sort((a, b) {
      if (a.isRecurring != b.isRecurring) return a.isRecurring ? -1 : 1;
      if (!a.isRecurring) {
        final byDate = b.date!.compareTo(a.date!);
        if (byDate != 0) return byDate;
      }
      return a.rowOffset.compareTo(b.rowOffset);
    });
    return result;
  }

  /// Append an entry; a null [date] makes it a recurring source. Throws
  /// [IncomesFullException] when the table is full.
  Future<bool> add({
    required String source,
    required double amount,
    DateTime? date,
  }) async {
    final loc = await _client.namedRange(SheetSchema.rangeIncomesTable);
    final rows = await _rows();
    if (loc == null || rows == null) return false;
    final index = freeIncomeRow(rows, loc.dataRowCount);
    if (index == null) throw IncomesFullException();
    return _client.writeBatch({
      _rowRange(loc, index): [_cells(source, amount, date)],
    });
  }

  /// Replace [entry] with new values, after checking that its row still
  /// holds it.
  Future<bool> update(
    IncomeEntry entry, {
    required String source,
    required double amount,
    DateTime? date,
  }) async {
    final loc = await _client.namedRange(SheetSchema.rangeIncomesTable);
    final rows = await _rows();
    if (loc == null || rows == null) return false;
    final index = findIncomeEntry(rows, entry);
    if (index == -1) return false;
    return _client.writeBatch({
      _rowRange(loc, index): [_cells(source, amount, date)],
    });
  }

  /// Clear [entry]'s cells (never the sheet row), after checking that its row
  /// still holds it.
  Future<bool> delete(IncomeEntry entry) async {
    final loc = await _client.namedRange(SheetSchema.rangeIncomesTable);
    final rows = await _rows();
    if (loc == null || rows == null) return false;
    final index = findIncomeEntry(rows, entry);
    if (index == -1) return false;
    return _client.writeBatch({
      _rowRange(loc, index): const [
        ['', '', ''],
      ],
    });
  }

  List<Object> _cells(String source, double amount, DateTime? date) =>
      [date == null ? '' : dateOut(date), source, amount];

  String _rowRange(NamedRangeLocation loc, int index) => loc.a1(
        row1: loc.firstDataRow1 + index,
        row2: loc.firstDataRow1 + index,
        col1: 0,
        col2: 2,
      );
}
