import '../../models/portfolio_data.dart';
import '../sheet_schema.dart';
import '../sheets_client.dart';
import 'sheet_values.dart';

/// v2026.3 Portfolio sheet access (named ranges `Portfolio_Table`,
/// `Portfolio_Totals`).
///
/// Columns: A Name, B Ticker, C Units, D Live Price (GOOGLEFINANCE), E
/// Balance, F Invested, G/H profit formulas. The app's model only carries
/// name + balance, so writes touch exactly those cells; Ticker/Units/
/// Invested stay sheet-owned. Rows with a ticker keep their live Balance
/// formula — the app never overwrites E for those.
class PortfolioService {
  static final PortfolioService _instance = PortfolioService._internal();
  factory PortfolioService() => _instance;
  PortfolioService._internal();

  final SheetsClient _client = SheetsClient();

  static const int _colName = 0;
  static const int _colTicker = 1;
  static const int _colBalance = 4;

  Future<List<List<dynamic>>?> _dataRows() async {
    final rows = await _client.read(
      SheetSchema.rangePortfolioTable,
      unformatted: true,
    );
    if (rows == null || rows.isEmpty) return null;
    return rows.skip(1).toList(growable: false);
  }

  Future<PortfolioData?> fetchPortfolioInvestments() async {
    final rows = await _dataRows();
    if (rows == null) return null;

    final investments = <PortfolioInvestment>[
      for (final row in rows)
        if (!rowIsEmpty(row))
          PortfolioInvestment(
            name: asText(row[_colName]),
            balance: asDouble(cellAt(row, _colBalance)) ?? 0.0,
          ),
    ];

    // Totals block: header row + [Total Balance, Total Invested, Total
    // Profit] value row.
    var summary = PortfolioSummary(
      totalInvested: 0.0,
      totalBalance: 0.0,
      profitPercent: 0.0,
    );
    final totals = await _client.read(
      SheetSchema.rangePortfolioTotals,
      unformatted: true,
    );
    if (totals != null && totals.length > 1) {
      final values = totals[1];
      final balance = asDouble(cellAt(values, 0)) ?? 0.0;
      final invested = asDouble(cellAt(values, 1)) ?? 0.0;
      final profit = asDouble(cellAt(values, 2)) ?? (balance - invested);
      summary = PortfolioSummary(
        totalInvested: invested,
        totalBalance: balance,
        profitPercent: invested > 0 ? profit / invested * 100 : 0.0,
      );
    }

    return PortfolioData(investments: investments, summary: summary);
  }

  /// Period -> amount invested that month, from the Budget sheet's
  /// "Investments" amount column (col 5). The Portfolio trend cumulates this
  /// into an "invested over time" line to compare against the portfolio
  /// balance (Net Worth Portfolio column); the gap is unrealized gain.
  ///
  /// This restores the v2026.2 semantics (legacy read the Plan's monthly
  /// investment). The Performance "Investments Actual" column is a balance
  /// delta, so cumulating *it* would just retrace the balance line — wrong.
  Future<Map<String, double>?> fetchInvestmentHistory() async {
    final rows = await _client.read(
      SheetSchema.rangeBudgetTable,
      unformatted: true,
    );
    if (rows == null || rows.isEmpty) return null;

    const investmentsAmount = 5; // Budget col F
    final history = <String, double>{};
    for (final row in rows.skip(1)) {
      if (rowIsEmpty(row)) break;
      history[periodLabel(row[0])] =
          asDouble(cellAt(row, investmentsAmount)) ?? 0.0;
    }
    return history;
  }

  Future<bool> addInvestment(PortfolioInvestment investment) async {
    final loc = await _client.namedRange(SheetSchema.rangePortfolioTable);
    final rows = await _dataRows();
    if (loc == null || rows == null) return false;

    final row = loc.firstDataRow1 + rows.length;
    return _client.writeBatch({
      loc.a1(row1: row, row2: row, col1: _colName, col2: _colName): [
        [investment.name],
      ],
      loc.a1(row1: row, row2: row, col1: _colBalance, col2: _colBalance): [
        [investment.balance],
      ],
    });
  }

  Future<bool> updateInvestment(
      String oldName, PortfolioInvestment updatedInvestment) async {
    final loc = await _client.namedRange(SheetSchema.rangePortfolioTable);
    final rows = await _dataRows();
    if (loc == null || rows == null) return false;

    final index = _rowIndexOf(rows, oldName);
    if (index == -1) return false;
    final row = loc.firstDataRow1 + index;

    final hasTicker = !isBlank(cellAt(rows[index], _colTicker));
    return _client.writeBatch({
      loc.a1(row1: row, row2: row, col1: _colName, col2: _colName): [
        [updatedInvestment.name],
      ],
      // Ticker rows price themselves via GOOGLEFINANCE — leave E alone.
      if (!hasTicker)
        loc.a1(row1: row, row2: row, col1: _colBalance, col2: _colBalance): [
          [updatedInvestment.balance],
        ],
    });
  }

  Future<bool> deleteInvestment(PortfolioInvestment investment) async {
    final loc = await _client.namedRange(SheetSchema.rangePortfolioTable);
    final rows = await _dataRows();
    if (loc == null || rows == null) return false;

    final index = _rowIndexOf(rows, investment.name);
    if (index == -1) return false;

    // Structural delete keeps the sheet-owned columns (ticker, units,
    // invested) of the remaining rows intact; formulas shift automatically.
    return _client.deleteRows(loc.sheetId, loc.startRow + 1 + index, 1);
  }

  int _rowIndexOf(List<List<dynamic>> rows, String name) {
    for (var i = 0; i < rows.length; i++) {
      if (asText(cellAt(rows[i], _colName)) == name) return i;
    }
    return -1;
  }
}
