import 'package:googleapis/sheets/v4.dart' as sheets;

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
  static const int _colUnits = 2;
  static const int _colLivePrice = 3;
  static const int _colBalance = 4;
  static const int _colInvested = 5;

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
            ticker: asText(cellAt(row, _colTicker)),
            units: asDouble(cellAt(row, _colUnits)) ?? 0.0,
            livePrice: asDouble(cellAt(row, _colLivePrice)),
            invested: asDouble(cellAt(row, _colInvested)) ?? 0.0,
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

  /// Add a new holding row. Ticker holdings write Name + Ticker and leave
  /// Balance to its formula (Units×Price, fed by the ledger); manual holdings
  /// write a literal Balance. Cost basis/units come from contributions, not
  /// from this call.
  Future<bool> addInvestment(PortfolioInvestment investment) async {
    final loc = await _client.namedRange(SheetSchema.rangePortfolioTable);
    final rows = await _dataRows();
    if (loc == null || rows == null) return false;

    final index = firstFreeIndex(rows);
    if (index >= loc.dataRowCount) return false; // table full
    final row = loc.firstDataRow1 + index;
    final writes = <String, List<List<Object?>>>{
      loc.a1(row1: row, row2: row, col1: _colName, col2: _colName): [
        [investment.name],
      ],
    };
    if (investment.hasTicker) {
      writes[loc.a1(row1: row, row2: row, col1: _colTicker, col2: _colTicker)] =
          [
        [investment.ticker!.trim()],
      ];
    } else {
      writes[loc.a1(
          row1: row, row2: row, col1: _colBalance, col2: _colBalance)] = [
        [investment.balance],
      ];
    }
    return _client.writeBatch(writes);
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

    // Shifts only the table's columns: the totals block beside it lives in
    // rows 1-2 and must survive. A fresh formula row is added first, inside
    // the table, so the named range and the totals keep their size.
    final row = loc.startRow + 1 + index;
    sheets.GridRange cells(int start, int end) => sheets.GridRange(
          sheetId: loc.sheetId,
          startRowIndex: start,
          endRowIndex: end,
          startColumnIndex: loc.startCol,
          endColumnIndex: loc.endCol,
        );
    final last = loc.endRow - 1;
    return _client.batchUpdate([
      if (firstFreeIndex(rows) < loc.dataRowCount) ...[
        sheets.Request(
          insertRange: sheets.InsertRangeRequest(
            range: cells(last, last + 1),
            shiftDimension: 'ROWS',
          ),
        ),
        sheets.Request(
          copyPaste: sheets.CopyPasteRequest(
            source: cells(last + 1, last + 2),
            destination: cells(last, last + 1),
            pasteType: 'PASTE_NORMAL',
          ),
        ),
      ],
      sheets.Request(
        deleteRange: sheets.DeleteRangeRequest(
          range: cells(row, row + 1),
          shiftDimension: 'ROWS',
        ),
      ),
    ]);
  }

  int _rowIndexOf(List<List<dynamic>> rows, String name) {
    for (var i = 0; i < rows.length; i++) {
      if (asText(cellAt(rows[i], _colName)) == name) return i;
    }
    return -1;
  }

  // -------------------------------------------------------------------
  // Contributions ledger (v2026.3) — append-only; Portfolio Units/Invested
  // derive from it via SUMIF, so adds are idempotent and auditable.
  // -------------------------------------------------------------------

  // Ledger columns: A Date, B Holding, C Amount, D Units, E Price, F Commission.
  static const int _cDate = 0;
  static const int _cAmount = 2;

  Future<List<List<dynamic>>?> _contributionRows() async {
    final rows = await _client.read(
      SheetSchema.rangeContributionsTable,
      unformatted: true,
    );
    if (rows == null) return null; // range missing (un-migrated sheet)
    return rows.length <= 1 ? <List<dynamic>>[] : rows.skip(1).toList();
  }

  /// Append one raw ledger entry: Date | Holding | Amount | Units | Price |
  /// Commission. Amount (total cash incl. commission) and units are signed
  /// (negative = a sale/withdrawal); price & commission are positive and
  /// stored for the tax blotter. The caller supplies exact figures.
  Future<bool> appendLedgerEntry({
    required String holding,
    required double amountEur,
    required double units,
    double price = 0,
    double commission = 0,
    DateTime? date,
  }) async {
    final loc = await _client.namedRange(SheetSchema.rangeContributionsTable);
    final rows = await _contributionRows();
    if (loc == null || rows == null) return false;
    final index = firstFreeIndex(rows);
    if (index >= loc.dataRowCount) return false; // ledger full
    final firstFree = loc.firstDataRow1 + index;
    return _client.write(
      loc.a1(row1: firstFree, row2: firstFree, col1: 0, col2: 5),
      [
        [
          dateOut(date ?? DateTime.now()),
          holding,
          amountEur,
          units,
          price,
          commission
        ],
      ],
    );
  }

  /// Total contributed across all holdings in the current calendar month —
  /// powers the Home/Portfolio "invested this month" indicator.
  Future<double> fetchContributionsThisMonth() async {
    final rows = await _contributionRows();
    if (rows == null) return 0.0;
    final now = DateTime.now();
    var total = 0.0;
    for (final row in rows) {
      final date = asDate(cellAt(row, _cDate));
      if (date == null) continue;
      if (date.year == now.year && date.month == now.month) {
        total += asDouble(cellAt(row, _cAmount)) ?? 0.0;
      }
    }
    return total;
  }

  /// Resolve a GOOGLEFINANCE ticker's live price by probing a scratch cell and
  /// polling until it resolves (GOOGLEFINANCE evaluates asynchronously).
  /// Returns the price, or null if the ticker is invalid/unresolvable — which
  /// doubles as ticker validation for the add-holding flow.
  Future<double?> resolveTickerPrice(String ticker) async {
    final t = ticker.trim().replaceAll('"', '');
    if (t.isEmpty) return null;
    const probe = "'${SheetSchema.contributions}'!N1";

    if (!await _client.write(probe, [
      ['=IFERROR(GOOGLEFINANCE("$t","price"),"#NA")'],
    ])) {
      return null;
    }

    double? price;
    for (var i = 0; i < 6; i++) {
      final res = await _client.read(probe, unformatted: true);
      final cell = (res != null && res.isNotEmpty && res.first.isNotEmpty)
          ? res.first.first
          : null;
      if (cell is num) {
        price = cell.toDouble();
        break;
      }
      final s = cell?.toString() ?? '';
      if (s == '#NA') break;
      final parsed = s.isNotEmpty ? double.tryParse(s) : null;
      if (parsed != null) {
        price = parsed;
        break;
      }
      await Future<void>.delayed(const Duration(milliseconds: 700));
    }

    await _client.write(probe, [
      [''],
    ]);
    return price;
  }
}
