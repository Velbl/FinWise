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
    final loc = await _client.namedRange(SheetSchema.rangeNetWorthTable);
    final data = await _dataRows();
    if (loc == null || data == null || data.isEmpty) return false;

    final row = loc.startRow + 1 + data.length; // 1-based current month
    return _client.write(
      loc.a1(row1: row, row2: row, col1: _colIncome, col2: _colIncome),
      [
        [newValue],
      ],
    );
  }
}
