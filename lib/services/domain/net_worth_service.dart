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

  /// Same key->column mapping the legacy service exposed, so the monthly
  /// update flow keeps working unchanged.
  static const Map<String, int> columnMap = {
    'period': 0,
    'incomes': 1,
    'savings': 2,
    'portfolio': 3,
    'assets': 4,
    'expenses': 5, // Fixed Expenses
    'life': 6, // Variable Expenses
    'networth': 7,
  };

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

  Future<Map<String, dynamic>?> fetchCurrentMonthNetworth() async {
    final loc = await _client.namedRange(SheetSchema.rangeNetWorthTable);
    final data = await _dataRows();
    if (loc == null || data == null || data.isEmpty) return null;

    final current = NetworthData.fromRow(data.last);
    return {
      'period': current.period,
      'incomes': current.incomes,
      'savings': current.savings,
      'portfolio': current.portfolio,
      'assets': current.assets,
      'expenses': current.expenses,
      'life': current.life,
      'networth': current.networth,
      // Zero-based sheet row, matching the legacy contract.
      'rowIndex': loc.startRow + data.length,
      'headerRowIndex': loc.startRow,
      'spreadsheetId': await _client.activeSpreadsheetId(),
      'sheetName': loc.sheetTitle,
      'sheetId': loc.sheetId,
      'columnMap': columnMap,
    };
  }

  Future<Map<String, Map<String, double>>?> calculateNetworthDifferences({
    required double savings,
    required double assets,
    required double portfolio,
    required double lifeExpenses,
    required double fixedExpenses,
  }) async {
    final data = await _dataRows();
    if (data == null || data.isEmpty) return null;

    final row = data.last;
    Map<String, double> diff(String key, double newValue) {
      final original = asDouble(cellAt(row, columnMap[key]!)) ?? 0.0;
      return {
        'original': original,
        'difference': newValue - original,
        'new': newValue,
      };
    }

    return {
      'savings': diff('savings', savings),
      'assets': diff('assets', assets),
      'portfolio': diff('portfolio', portfolio),
      'life': diff('life', lifeExpenses),
      'expenses': diff('expenses', fixedExpenses),
    };
  }

  /// Append the next month's row. Columns B-F reference the previous row so
  /// the new month starts from the carried-forward balances (frozen later by
  /// [clearNetworthReferences], mirroring the legacy flow); variable
  /// expenses (G) restart at 0. H holds the pre-seeded net-worth formula.
  Future<bool> addNewMonthColumn(String newMonthPeriod) async {
    final loc = await _client.namedRange(SheetSchema.rangeNetWorthTable);
    final data = await _dataRows();
    if (loc == null || data == null || data.isEmpty) return false;

    final prevRow = loc.startRow + 1 + data.length; // 1-based
    final newRow = prevRow + 1;
    return _client.write(
      loc.a1(row1: newRow, row2: newRow, col1: 0, col2: 6),
      [
        [
          newMonthPeriod,
          '=B$prevRow',
          '=C$prevRow',
          '=D$prevRow',
          '=E$prevRow',
          '=F$prevRow',
          0,
        ],
      ],
    );
  }

  /// Freeze the previous month's row after [addNewMonthColumn]: edited
  /// columns become `=original+difference` (the adjustment stays visible in
  /// the sheet), untouched columns become plain values.
  Future<bool> clearNetworthReferences(
      Map<String, Map<String, double>>? differences) async {
    final loc = await _client.namedRange(SheetSchema.rangeNetWorthTable);
    final data = await _dataRows();
    if (loc == null || data == null) return false;
    if (data.length < 2) return true; // nothing to freeze yet

    final prevData = data[data.length - 2];
    final prevRow = loc.startRow + data.length; // 1-based, second-to-last

    Object frozen(String key) {
      final original = asDouble(cellAt(prevData, columnMap[key]!)) ?? 0.0;
      final diff = differences?[key];
      if (diff != null && (diff['difference'] ?? 0).abs() > 0.005) {
        return '=${diff['original']}+${diff['difference']}';
      }
      return original;
    }

    return _client.write(
      loc.a1(row1: prevRow, row2: prevRow, col1: 1, col2: 6),
      [
        [
          asDouble(cellAt(prevData, columnMap['incomes']!)) ?? 0.0,
          frozen('savings'),
          frozen('portfolio'),
          frozen('assets'),
          frozen('expenses'),
          frozen('life'),
        ],
      ],
    );
  }

  Future<double?> fetchLatestIncome() async {
    final data = await _dataRows();
    if (data == null || data.isEmpty) return null;
    return asDouble(cellAt(data.last, columnMap['incomes']!)) ?? 0.0;
  }

  Future<bool> updateLatestIncome(double newValue) async {
    final loc = await _client.namedRange(SheetSchema.rangeNetWorthTable);
    final data = await _dataRows();
    if (loc == null || data == null || data.isEmpty) return false;

    final row = loc.startRow + 1 + data.length; // 1-based current month
    return _client.write(
      loc.a1(row1: row, row2: row, col1: 1, col2: 1),
      [
        [newValue],
      ],
    );
  }
}
