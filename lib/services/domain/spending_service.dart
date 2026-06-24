import '../../models/spending_entry.dart';
import '../sheet_schema.dart';
import '../sheets_client.dart';
import 'sheet_values.dart';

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
///  - deleting ([deleteLifeExpenseRow]) structurally removes the category's
///    current-month rows, so the result is deterministic;
///  - the legacy month-end "clear" is a no-op: the sheet's `This Month`
///    SUMIFS total rolls over by date automatically.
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

  /// Raw data rows including interior holes (the API drops trailing blanks
  /// but keeps gaps), so `length` is also the next free row offset.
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

  /// Total spending logged in the previous calendar month (the sheet's
  /// `This Month` total only covers the current month), used for the Home
  /// dashboard's month-over-month comparison.
  Future<double?> fetchLastMonthLifeExpenses() async {
    final entries = await _entries();
    if (entries == null) return null;

    final now = DateTime.now();
    final lastMonth = DateTime(now.year, now.month - 1, 1);
    var total = 0.0;
    for (final row in entries) {
      final date = asDate(cellAt(row, _colDate));
      if (date == null) continue;
      if (date.year == lastMonth.year && date.month == lastMonth.month) {
        total += asDouble(cellAt(row, _colAmount)) ?? 0;
      }
    }
    return total;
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
    result.sort((a, b) {
      final ad = a.date, bd = b.date;
      if (ad == null || bd == null) return 0;
      return bd.compareTo(ad); // newest first
    });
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

  /// Categories offered for new entries (the sheet's Settings list, which
  /// also drives the Spending Log's dropdown validation).
  Future<List<String>> fetchCategories() async {
    final rows = await _client.read(SheetSchema.rangeSettingsExpenseCategories);
    if (rows == null) return const [];
    return [
      for (final row in rows)
        if (row.isNotEmpty && asText(row[0]).isNotEmpty) asText(row[0]),
    ];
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

  /// Structurally delete this month's rows of [name]'s category — the rows
  /// are really gone (no negating entries), so the result is deterministic
  /// regardless of how the aggregate was built.
  Future<bool> deleteLifeExpenseRow(String name) async {
    final loc = await _client.namedRange(SheetSchema.rangeSpendingLogTable);
    final entries = await _entries();
    if (loc == null || entries == null) return false;

    final matches = <int>[];
    for (var i = 0; i < entries.length; i++) {
      final row = entries[i];
      if (asText(cellAt(row, _colCategory)) != name) continue;
      if (!_inCurrentMonth(asDate(cellAt(row, _colDate)))) continue;
      matches.add(i);
    }
    if (matches.isEmpty) return true;

    // Bottom-up so earlier deletions don't shift pending indices.
    for (final index in matches.reversed) {
      final ok =
          await _client.deleteRows(loc.sheetId, loc.startRow + 1 + index, 1);
      if (!ok) return false;
    }
    return true;
  }

  /// Delete a single Spending Log row by its [rowOffset] (the zero-based
  /// position within the data rows, as carried on [SpendingEntry]). Uses the
  /// same coordinate math as [deleteLifeExpenseRow].
  Future<bool> deleteEntryAt(int rowOffset) async {
    final loc = await _client.namedRange(SheetSchema.rangeSpendingLogTable);
    if (loc == null) return false;
    return _client.deleteRows(loc.sheetId, loc.startRow + 1 + rowOffset, 1);
  }

  /// Month-end reset is implicit in v3 (the log keeps real dates and the
  /// month total filters by date), so there is nothing to clear.
  Future<bool> clearLifeExpensesTable() async => true;

  Future<bool> _append(List<List<Object?>> rows) async {
    final loc = await _client.namedRange(SheetSchema.rangeSpendingLogTable);
    final entries = await _entries();
    if (loc == null || entries == null) return false;

    final firstFree = loc.startRow + 2 + entries.length; // 1-based
    return _client.write(
      loc.a1(
        row1: firstFree,
        row2: firstFree + rows.length - 1,
        col1: _colDate,
        col2: _colAmount,
      ),
      rows,
    );
  }
}
