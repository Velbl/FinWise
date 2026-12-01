import '../../models/networth_data.dart';
import '../sheet_schema.dart';
import '../sheets_client.dart';
import 'sheet_values.dart';

/// v2026.3 Net Worth sheet access (one row per month, named range
/// `NetWorth_Table`). Replaces the legacy Finances!A:H table scanning.
class NetWorthService {
  static final NetWorthService _instance = NetWorthService._internal();
  factory NetWorthService() => _instance;
  NetWorthService._internal();

  final SheetsClient _client = SheetsClient();

  static const int _colIncome = 1;
  static const int _colVariable = 6;

  /// Data rows of the table (header stripped, trailing blanks dropped).
  /// Period cells come back as date serials when Sheets parsed the written
  /// label as a date — normalise them back to text via [periodLabel].
  Future<List<List<dynamic>>?> _dataRows() async {
    final rows = await _client.read(
      SheetSchema.rangeNetWorthTable,
      unformatted: true,
    );
    if (rows == null || rows.isEmpty) return null;
    final data = <List<dynamic>>[];
    for (final row in rows.skip(1)) {
      if (rowIsEmpty(row)) break;
      data.add([periodLabel(row[0]), ...row.skip(1)]);
    }
    return data;
  }

  Future<List<NetworthData>?> fetchNetworthData() async {
    final data = await _dataRows();
    if (data == null) return null;
    // v3 column order matches the legacy model exactly.
    return data.map(NetworthData.fromRow).toList();
  }

  /// Variable expenses recorded for [month]; null when the table has no such
  /// month or can't be read. Closed months live only here: their Spending Log
  /// entries are gone.
  Future<double?> variableExpensesOf(DateTime month) async {
    final data = await _dataRows();
    if (data == null) return null;
    for (final row in data) {
      final period = parsePeriod(row[0]);
      if (period != null && sameMonth(period, month)) {
        return asDouble(cellAt(row, _colVariable));
      }
    }
    return null;
  }

  Future<double?> fetchLatestIncome() async {
    final data = await _dataRows();
    if (data == null || data.isEmpty) return null;
    return asDouble(cellAt(data.last, _colIncome)) ?? 0.0;
  }

  Future<bool> updateLatestIncome(double newValue) async {
    final range = await _openIncomeCell();
    if (range == null) return false;
    return _client.write(range, [
      [newValue],
    ]);
  }

  /// The income every new month starts with; null when unreadable.
  Future<double?> fetchMonthlyIncome() async {
    final cell = await _client.namedRange(
      SheetSchema.rangeSettingsMonthlyIncome,
    );
    if (cell == null) return null;
    // Read together with its label so an empty cell isn't a failed read.
    final rows = await _client.read(
      cell.a1(
          row1: cell.startRow + 1, row2: cell.startRow + 1, col1: -1, col2: 0),
      unformatted: true,
    );
    if (rows == null || rows.isEmpty) return null;
    return asDouble(cellAt(rows.first, 1)) ?? 0;
  }

  /// Change the configured income and move the open month by the same
  /// difference, so a one-off bonus stays in. Returns the open month's income,
  /// or null on failure.
  Future<double?> setMonthlyIncome(double newValue) async {
    final previous = await fetchMonthlyIncome();
    final current = await fetchLatestIncome();
    final range = await _openIncomeCell();
    if (previous == null || current == null || range == null) return null;
    final open = current + newValue - previous;
    final ok = await _client.writeBatch({
      SheetSchema.rangeSettingsMonthlyIncome: [
        [newValue],
      ],
      range: [
        [open < 0 ? 0 : open],
      ],
    });
    if (!ok) return null;
    return open < 0 ? 0 : open;
  }

  Future<String?> _openIncomeCell() async {
    final loc = await _client.namedRange(SheetSchema.rangeNetWorthTable);
    final data = await _dataRows();
    if (loc == null || data == null || data.isEmpty) return null;
    final row = loc.startRow + 1 + data.length; // 1-based open month
    return loc.a1(row1: row, row2: row, col1: _colIncome, col2: _colIncome);
  }
}
