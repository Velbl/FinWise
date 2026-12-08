import '../../models/spending_entry.dart';
import '../sheet_schema.dart';
import '../sheets_client.dart';
import 'sheet_values.dart';

/// The log has no room for another entry.
class SpendingLogFullException implements Exception {
  @override
  String toString() => 'The Spending Log is full.';
}

/// Positions of the next [count] free rows of a log with [capacity] rows;
/// null when they don't fit. A row is free when all its cells are blank.
List<int>? freeLogRows(List<List<dynamic>> rows, int capacity, int count) {
  final free = <int>[];
  for (var i = 0; i < capacity && free.length < count; i++) {
    if (i >= rows.length || rows[i].take(4).every(isBlank)) free.add(i);
  }
  return free.length == count ? free : null;
}

/// Position of [entry]: its remembered row if that still holds it, otherwise
/// another identical row (rows move when a month is closed); -1 if gone.
int findLogEntry(List<List<dynamic>> rows, SpendingEntry entry) {
  bool matches(List<dynamic> row) =>
      asDate(cellAt(row, 0)) == entry.date &&
      asText(cellAt(row, 1)) == entry.category &&
      asText(cellAt(row, 2)) == entry.description &&
      ((asDouble(cellAt(row, 3)) ?? 0) - entry.amount).abs() < 0.005;
  final offset = entry.rowOffset;
  if (offset >= 0 && offset < rows.length && matches(rows[offset])) {
    return offset;
  }
  return rows.indexWhere(matches);
}

/// Adapter between the legacy "life expenses" UI (name -> amount pairs,
/// updated in place) and the v2026.3 Spending Log (dated, append-only
/// entries: Date | Category | Description | Amount).
///
/// Mapping rules:
///  - a UI "expense" is a Category aggregated over the current month;
///  - new entries ([addEntry]) append a real dated row (Category +
///    optional Description) — the Phase 4 add dialog uses this directly;
///  - editing an amount appends an adjustment entry for the delta — existing
///    log rows are never modified;
///  - deleting clears the entry's cells and never removes sheet rows, which
///    would also delete the totals that share those rows;
///  - closing a month removes its entries (see `MonthCloseService`).
class SpendingService {
  static final SpendingService _instance = SpendingService._internal();
  factory SpendingService() => _instance;
  SpendingService._internal();

  final SheetsClient _client = SheetsClient();

  // Columns: A Date, B Category, C Description, D Amount.
  static const int _colDate = 0;
  static const int _colCategory = 1;
  static const int _colDescription = 2;
  static const int _colAmount = 3;

  /// Raw data rows including interior holes.
  Future<List<List<dynamic>>?> _entries() async {
    final rows = await _client.read(
      SheetSchema.rangeSpendingLogTable,
      unformatted: true,
    );
    if (rows == null || rows.isEmpty) return null;
    return rows.skip(1).toList(growable: false);
  }

  bool _inCurrentMonth(DateTime? date) {
    if (date == null) return false;
    final now = DateTime.now();
    return date.year == now.year && date.month == now.month;
  }

  /// Current month aggregated by category: {name: total}.
  Future<Map<String, double>?> _currentMonthByCategory(
      [Map<String, DateTime>? latestDates]) async {
    final entries = await _entries();
    if (entries == null) return null;

    final totals = <String, double>{};
    for (final row in entries) {
      final date = asDate(cellAt(row, _colDate));
      if (!_inCurrentMonth(date)) continue;
      final category = asText(cellAt(row, _colCategory));
      if (category.isEmpty) continue;
      totals[category] =
          (totals[category] ?? 0) + (asDouble(cellAt(row, _colAmount)) ?? 0);
      if (latestDates != null) {
        final prev = latestDates[category];
        if (prev == null || date!.isAfter(prev)) latestDates[category] = date!;
      }
    }
    return totals;
  }

  Future<double?> fetchActualLifeExpenses() async {
    final value = await _client.read(
      SheetSchema.rangeSpendingLogMonthTotal,
      unformatted: true,
    );
    if (value == null) return null;
    if (value.isEmpty || value.first.isEmpty) return 0.0;
    return asDouble(value.first.first) ?? 0.0;
  }

  /// Individual current-month log entries (newest first), preserving each
  /// transaction's date, category, description and amount. Used by the
  /// Spending page to list the actual expenses below the category breakdown.
  Future<List<SpendingEntry>?> fetchSpendingEntries() async {
    final entries = await _entries();
    if (entries == null) return null;

    final result = <SpendingEntry>[];
    for (var i = 0; i < entries.length; i++) {
      final row = entries[i];
      final date = asDate(cellAt(row, _colDate));
      if (!_inCurrentMonth(date)) continue;
      final category = asText(cellAt(row, _colCategory));
      if (category.isEmpty) continue;
      result.add(SpendingEntry(
        date: date,
        category: category,
        description: asText(cellAt(row, _colDescription)),
        amount: asDouble(cellAt(row, _colAmount)) ?? 0,
        rowOffset: i,
      ));
    }
    result.sort(compareNewestFirst);
    return result;
  }

  Future<List<Map<String, dynamic>>?> fetchLifeExpensesTable() async {
    final latestDates = <String, DateTime>{};
    final totals = await _currentMonthByCategory(latestDates);
    if (totals == null) return null;

    return [
      for (final entry in totals.entries)
        if (entry.value.abs() > 0.005)
          {
            'name': entry.key,
            'amount': entry.value,
            'lastUpdated': latestDates[entry.key]?.toIso8601String(),
          },
    ];
  }

  Future<String?> fetchLifeExpensesTimestamp() async {
    final latestDates = <String, DateTime>{};
    final totals = await _currentMonthByCategory(latestDates);
    if (totals == null || latestDates.isEmpty) return null;
    final latest = latestDates.values.reduce((a, b) => a.isAfter(b) ? a : b);
    return dateOut(latest);
  }

  Future<bool> updateLifeExpensesTableBatch(
    Map<String, double> expenses, {
    Map<String, DateTime?>? timestamps,
  }) async {
    final current = await _currentMonthByCategory();
    if (current == null) return false;

    final adjustments = <List<Object?>>[];
    for (final entry in expenses.entries) {
      final delta = entry.value - (current[entry.key] ?? 0);
      if (delta.abs() <= 0.005) continue;
      final date = timestamps?[entry.key] ?? DateTime.now();
      adjustments.add([
        dateOut(date),
        entry.key,
        'App update',
        delta,
      ]);
    }
    if (adjustments.isEmpty) return true;
    return _append(adjustments);
  }

  /// Append one real log entry (Date | Category | Description | Amount).
  Future<bool> addEntry({
    required String category,
    required double amount,
    String description = '',
    DateTime? date,
  }) =>
      _append([
        [dateOut(date ?? DateTime.now()), category, description, amount],
      ]);

  /// Clear one entry, after checking that its row still holds it.
  Future<bool> deleteEntry(SpendingEntry entry) async {
    final loc = await _client.namedRange(SheetSchema.rangeSpendingLogTable);
    final entries = await _entries();
    if (loc == null || entries == null) return false;
    final index = findLogEntry(entries, entry);
    if (index == -1) return false;
    return _clearRows(loc, [index]);
  }

  /// Move one entry to [category]: only its Category cell is rewritten,
  /// after checking that its row still holds the entry.
  Future<bool> changeEntryCategory(SpendingEntry entry, String category) async {
    final loc = await _client.namedRange(SheetSchema.rangeSpendingLogTable);
    final entries = await _entries();
    if (loc == null || entries == null || category.trim().isEmpty) {
      return false;
    }
    final index = findLogEntry(entries, entry);
    if (index == -1) return false;
    final cell = loc.a1(
      row1: loc.firstDataRow1 + index,
      row2: loc.firstDataRow1 + index,
      col1: _colCategory,
      col2: _colCategory,
    );
    return _client.writeBatch({
      cell: [
        [category],
      ],
    });
  }

  Future<bool> _clearRows(NamedRangeLocation loc, List<int> indexes) =>
      _client.writeBatch({
        for (final index in indexes)
          _rowRange(loc, index): const [
            ['', '', '', ''],
          ],
      });

  String _rowRange(NamedRangeLocation loc, int index) => loc.a1(
        row1: loc.firstDataRow1 + index,
        row2: loc.firstDataRow1 + index,
        col1: _colDate,
        col2: _colAmount,
      );

  Future<bool> _append(List<List<Object?>> rows) async {
    final loc = await _client.namedRange(SheetSchema.rangeSpendingLogTable);
    final entries = await _entries();
    if (loc == null || entries == null) return false;

    final free = freeLogRows(entries, loc.dataRowCount, rows.length);
    if (free == null) throw SpendingLogFullException();
    return _client.writeBatch({
      for (var i = 0; i < rows.length; i++) _rowRange(loc, free[i]): [rows[i]],
    });
  }
}
