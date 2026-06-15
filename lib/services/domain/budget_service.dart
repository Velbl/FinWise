import '../sheet_schema.dart';
import '../sheets_client.dart';
import 'sheet_values.dart';

/// v2026.3 Budget sheet access (named range `Budget_Table`).
///
/// Layout inversion versus v2026.2: percentages are the inputs (C, E, G) and
/// the amounts are sheet formulas — so updates write percents and never the
/// amount columns.
class BudgetService {
  static final BudgetService _instance = BudgetService._internal();
  factory BudgetService() => _instance;
  BudgetService._internal();

  final SheetsClient _client = SheetsClient();

  static const int _colPeriod = 0;
  static const int _colIncome = 1;
  static const int _colSavingsPct = 2;
  static const int _colSavings = 3;
  static const int _colInvestPct = 4;
  static const int _colInvest = 5;
  static const int _colFixedPct = 6;
  static const int _colFixed = 7;
  static const int _colVariablePct = 8;
  static const int _colVariable = 9;

  Future<List<List<dynamic>>?> _dataRows() async {
    final rows = await _client.read(
      SheetSchema.rangeBudgetTable,
      unformatted: true,
    );
    if (rows == null || rows.isEmpty) return null;
    final data = <List<dynamic>>[];
    for (final row in rows.skip(1)) {
      if (rowIsEmpty(row)) break;
      data.add(row);
    }
    return data;
  }

  /// Current month = last non-empty row. Keys match the legacy contract
  /// consumed by the budget config page ('expenses' = fixed, 'life' =
  /// variable, same as v2026.2 naming).
  Future<Map<String, dynamic>?> fetchCurrentMonthPlan() async {
    final loc = await _client.namedRange(SheetSchema.rangeBudgetTable);
    final data = await _dataRows();
    if (loc == null || data == null || data.isEmpty) return null;

    final row = data.last;
    double? v(int col) => asDouble(cellAt(row, col));

    return {
      'period': periodLabel(cellAt(row, _colPeriod)),
      'incomesPercent': null,
      'incomes': v(_colIncome),
      'savingsPercent': v(_colSavingsPct),
      'savings': v(_colSavings),
      'investmentsPercent': v(_colInvestPct),
      'investments': v(_colInvest),
      'expensesPercent': v(_colFixedPct),
      'expenses': v(_colFixed),
      'lifePercent': v(_colVariablePct),
      'life': v(_colVariable),
      'rowIndex': loc.startRow + data.length, // zero-based sheet row
      'spreadsheetId': await _client.activeSpreadsheetId(),
      'sheetName': loc.sheetTitle,
      'columnMap': const <String, int>{},
    };
  }

  /// The previous month's plan (second-to-last row) for the Home dashboard's
  /// month-over-month deltas. Null when there's only one month of data.
  Future<Map<String, dynamic>?> fetchPreviousMonthPlan() async {
    final data = await _dataRows();
    if (data == null || data.length < 2) return null;
    final row = data[data.length - 2];
    double? v(int col) => asDouble(cellAt(row, col));
    return {
      'savingsPercent': v(_colSavingsPct),
      'investmentsPercent': v(_colInvestPct),
      'life': v(_colVariable),
    };
  }

  /// Write the percent inputs for the current month. The amount arguments
  /// are accepted for interface compatibility but ignored — amounts are
  /// formulas in the v3 sheet.
  Future<bool> updateCurrentMonthPlan({
    required double savingsPercent,
    required double savings,
    required double investmentsPercent,
    required double investments,
    Map<String, dynamic>? planStructure,
  }) async {
    final loc = await _client.namedRange(SheetSchema.rangeBudgetTable);
    final data = await _dataRows();
    if (loc == null || data == null) return false;

    if (data.isEmpty) {
      // First budget row ever: seed period + income from Net Worth.
      return _createFirstRow(loc, savingsPercent, investmentsPercent);
    }

    final row = loc.startRow + 1 + data.length; // 1-based current month
    return _client.writeBatch({
      loc.a1(row1: row, row2: row, col1: _colSavingsPct, col2: _colSavingsPct):
          [
        [savingsPercent],
      ],
      loc.a1(row1: row, row2: row, col1: _colInvestPct, col2: _colInvestPct): [
        [investmentsPercent],
      ],
    });
  }

  Future<bool> _createFirstRow(
    NamedRangeLocation loc,
    double savingsPercent,
    double investmentsPercent,
  ) async {
    String period = '';
    double income = 0;
    final netWorth = await _client.read(
      SheetSchema.rangeNetWorthTable,
      unformatted: true,
    );
    if (netWorth != null) {
      for (final row in netWorth.skip(1)) {
        if (rowIsEmpty(row)) break;
        period = asText(row[0]);
        income = asDouble(cellAt(row, 1)) ?? 0;
      }
    }
    if (period.isEmpty) {
      final now = DateTime.now();
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
      ];
      period = '${months[now.month - 1]} ${now.year}';
    }

    final row = loc.firstDataRow1;
    return _client.writeBatch({
      loc.a1(row1: row, row2: row, col1: _colPeriod, col2: _colSavingsPct): [
        [period, income, savingsPercent],
      ],
      loc.a1(row1: row, row2: row, col1: _colInvestPct, col2: _colInvestPct): [
        [investmentsPercent],
      ],
    });
  }

  /// Mirror an income change into the current budget row so the percent
  /// formulas compute against the up-to-date income.
  Future<bool> syncIncome(double income) async {
    final loc = await _client.namedRange(SheetSchema.rangeBudgetTable);
    final data = await _dataRows();
    if (loc == null || data == null || data.isEmpty) {
      return true; // no budget row yet — nothing to sync
    }
    final row = loc.startRow + 1 + data.length;
    return _client.write(
      loc.a1(row1: row, row2: row, col1: _colIncome, col2: _colIncome),
      [
        [income],
      ],
    );
  }

  Future<double?> fetchLatestPlanSavings() async {
    final data = await _dataRows();
    if (data == null || data.isEmpty) return null;
    return asDouble(cellAt(data.last, _colSavings)) ?? 0.0;
  }

  Future<double?> fetchLatestPlanLife() async {
    final data = await _dataRows();
    if (data == null || data.isEmpty) return null;
    return asDouble(cellAt(data.last, _colVariable)) ?? 0.0;
  }
}
