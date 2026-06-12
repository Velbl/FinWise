import '../sheet_schema.dart';
import '../sheets_client.dart';
import 'sheet_values.dart';

/// Adapter between the legacy "life expenses" UI (name -> amount pairs,
/// updated in place) and the v2026.3 Spending Log (dated, append-only
/// entries: Date | Category | Description | Amount).
///
/// Mapping rules:
///  - a UI "expense" is a Category aggregated over the current month;
///  - editing an amount appends an adjustment entry for the delta — existing
///    log rows are never modified;
///  - deleting appends a negating entry, and zero-sum categories are hidden;
///  - the legacy month-end "clear" is a no-op: the sheet's `This Month`
///    SUMIFS total rolls over by date automatically.
///
/// Phase 4 replaces this page with a real spending-log UI and the adapter
/// goes away.
class SpendingService {
  static final SpendingService _instance = SpendingService._internal();
  factory SpendingService() => _instance;
  SpendingService._internal();

  final SheetsClient _client = SheetsClient();

  // Columns: A Date, B Category, C Description, D Amount.
  static const int _colDate = 0;
  static const int _colCategory = 1;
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

  Future<bool> deleteLifeExpenseRow(String name) async {
    final current = await _currentMonthByCategory();
    if (current == null) return false;
    final total = current[name] ?? 0;
    if (total.abs() <= 0.005) return true;
    return _append([
      [dateOut(DateTime.now()), name, 'Removed via app', -total],
    ]);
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
