import '../../models/compounding_data.dart';
import '../sheet_schema.dart';
import '../sheets_client.dart';
import 'projection_backfill.dart';
import 'sheet_values.dart';

/// v2026.3 Projection sheet access (named range `Projection_Table`) — the
/// merge of the legacy 'Compounding Plan' and 'Compounding Performance'
/// sheets, one row per year with Plan and Actual groups side by side.
///
/// Columns: A Year, B Age, C Note | Plan: D Monthly Contribution, E Annual
/// (f), F Expected Return %, G Inflation %, H Total Invested (f), I
/// Projected Value (f), J Projected Interest (f) | Actual: K Annual
/// Contribution, L Return %, M Total Invested, N Portfolio Value, O
/// Interest (f), P ROI % (f).
///
/// The legacy models carry fields the merged sheet intentionally dropped
/// (salary, separate real/nominal interest); those map to 0 and the
/// Phase 4 UI rework retires them.
class ProjectionService {
  static final ProjectionService _instance = ProjectionService._internal();
  factory ProjectionService() => _instance;
  ProjectionService._internal();

  final SheetsClient _client = SheetsClient();

  static const int _colYear = 0;
  static const int _colAge = 1;
  static const int _colNote = 2;
  static const int _colPlanMonthly = 3;
  static const int _colPlanAnnual = 4;
  static const int _colPlanReturn = 5;
  static const int _colPlanInflation = 6;
  static const int _colPlanInvested = 7;
  static const int _colPlanValue = 8;
  static const int _colPlanInterest = 9;
  static const int _colActualAnnual = 10;
  static const int _colActualReturn = 11;
  static const int _colActualInvested = 12;
  static const int _colActualValue = 13;
  static const int _colActualInterest = 14;
  static const int _colActualRoi = 15;

  Future<List<List<dynamic>>?> _dataRows({bool formulas = false}) async {
    final rows = await _client.read(
      SheetSchema.rangeProjectionTable,
      unformatted: true,
      formulas: formulas,
    );
    if (rows == null || rows.isEmpty) return null;
    return rows.skip(1).toList(growable: false);
  }

  Future<List<CompoundingPlanYear>?> fetchCompoundingPlan() async {
    final rows = await _dataRows();
    if (rows == null) return null;

    final plan = <CompoundingPlanYear>[];
    for (final row in rows) {
      if (rowIsEmpty(row)) break;
      final expectedReturn = asDouble(cellAt(row, _colPlanReturn)) ?? 0.0;
      final inflation = asDouble(cellAt(row, _colPlanInflation)) ?? 0.0;
      plan.add(CompoundingPlanYear(
        calendarYear: asInt(row[_colYear]) ?? 0,
        jobDescription: asText(cellAt(row, _colNote)),
        age: asInt(cellAt(row, _colAge)) ?? 0,
        forecastedAnnualGrossSalary: 0.0,
        monthlyInvestment: asDouble(cellAt(row, _colPlanMonthly)) ?? 0.0,
        annualInvestment: asDouble(cellAt(row, _colPlanAnnual)) ?? 0.0,
        inflationRate: inflation,
        annualInterestRate: expectedReturn,
        annualROI: expectedReturn - inflation,
        invested: asDouble(cellAt(row, _colPlanInvested)) ?? 0.0,
        principalAmount: asDouble(cellAt(row, _colPlanValue)) ?? 0.0,
        forecastedInterest: asDouble(cellAt(row, _colPlanInterest)) ?? 0.0,
      ));
    }
    return plan;
  }

  Future<List<CompoundingPerformanceYear>?>
      fetchCompoundingPerformance() async {
    final rows = await _dataRows();
    if (rows == null) return null;

    final performance = <CompoundingPerformanceYear>[];
    var previousTotalInterest = 0.0;
    for (final row in rows) {
      if (rowIsEmpty(row)) break;
      // A year counts as "actual" once a portfolio value is recorded.
      if (isBlank(cellAt(row, _colActualValue))) continue;

      final returnPct = asDouble(cellAt(row, _colActualReturn)) ?? 0.0;
      final totalInterest = asDouble(cellAt(row, _colActualInterest)) ?? 0.0;
      final annualInterest = totalInterest - previousTotalInterest;
      previousTotalInterest = totalInterest;

      performance.add(CompoundingPerformanceYear(
        calendarYear: asInt(row[_colYear]) ?? 0,
        yearLabel: asText(row[_colYear]),
        jobDescription: asText(cellAt(row, _colNote)),
        age: asInt(cellAt(row, _colAge)) ?? 0,
        annualGrossSalary: 0.0,
        annualInvestment: asDouble(cellAt(row, _colActualAnnual)) ?? 0.0,
        annualInflationRate: asDouble(cellAt(row, _colPlanInflation)) ?? 0.0,
        annualInterestRate: returnPct,
        annualROI: returnPct,
        annualInterestNominal: annualInterest,
        annualInterestReal: annualInterest,
        totalInvested: asDouble(cellAt(row, _colActualInvested)) ?? 0.0,
        totalPrincipalAmount: asDouble(cellAt(row, _colActualValue)) ?? 0.0,
        totalInterestNominal: totalInterest,
        totalInterestReal: totalInterest,
        totalROI: asDouble(cellAt(row, _colActualRoi)) ?? 0.0,
      ));
    }
    return performance;
  }

  Future<bool> updateCompoundingPlan(
      List<CompoundingPlanYear> planYears) async {
    final loc = await _client.namedRange(SheetSchema.rangeProjectionTable);
    final rows = await _dataRows();
    if (loc == null || rows == null) return false;

    final writes = <String, List<List<Object?>>>{};
    var nextFree = rows.length;
    for (final year in planYears) {
      var index = _rowIndexOfYear(rows, year.calendarYear);
      if (index == -1) {
        index = nextFree++;
      }
      final row = loc.firstDataRow1 + index;
      writes[loc.a1(
          row1: row, row2: row, col1: _colYear, col2: _colPlanMonthly)] = [
        [
          year.calendarYear,
          year.age,
          year.jobDescription,
          year.monthlyInvestment,
        ],
      ];
      writes[loc.a1(
          row1: row,
          row2: row,
          col1: _colPlanReturn,
          col2: _colPlanInflation)] = [
        [year.annualInterestRate, year.inflationRate],
      ];
    }
    return _client.writeBatch(writes);
  }

  Future<bool> addCompoundingPerformanceYear(
      CompoundingPerformanceYear year) async {
    final loc = await _client.namedRange(SheetSchema.rangeProjectionTable);
    final rows = await _dataRows();
    if (loc == null || rows == null) return false;

    var index = _rowIndexOfYear(rows, year.calendarYear);
    final isNewRow = index == -1;
    if (isNewRow) index = rows.length;
    final row = loc.firstDataRow1 + index;

    return _client.writeBatch({
      if (isNewRow)
        loc.a1(row1: row, row2: row, col1: _colYear, col2: _colNote): [
          [year.calendarYear, year.age, year.jobDescription],
        ],
      loc.a1(
          row1: row,
          row2: row,
          col1: _colActualAnnual,
          col2: _colActualValue): [
        [
          year.annualInvestment,
          year.annualInterestRate,
          year.totalInvested,
          year.totalPrincipalAmount,
        ],
      ],
    });
  }

  Future<bool> deleteCompoundingPerformanceYear(int year) async {
    final loc = await _client.namedRange(SheetSchema.rangeProjectionTable);
    final rows = await _dataRows();
    if (loc == null || rows == null) return false;

    final index = _rowIndexOfYear(rows, year);
    if (index == -1) return true;
    final row = loc.firstDataRow1 + index;

    // Clear only the Actual input group; the Plan side of the year stays.
    return _client.write(
      loc.a1(
          row1: row, row2: row, col1: _colActualAnnual, col2: _colActualValue),
      [
        ['', '', '', ''],
      ],
    );
  }

  /// The "Projection from actuals" checkbox; null when the sheet has none.
  Future<bool?> fetchRebase() async {
    final rows = await _client.read(
      SheetSchema.rangeSettingsProjectionRebase,
      unformatted: true,
    );
    if (rows == null || rows.isEmpty) return null;
    final cell = cellAt(rows.first, 0);
    return cell == true || asText(cell).toUpperCase() == 'TRUE';
  }

  Future<bool> setRebase(bool on) => _client.write(
        SheetSchema.rangeSettingsProjectionRebase,
        [
          [on],
        ],
      );

  /// Fills the blank Actual cells of plan years that have ended (see
  /// [computeActualBackfill]). Writes only blank input cells; returns the
  /// number of years filled, or null when the sheet can't be read or written.
  Future<int?> backfillActuals({
    required List<ClosedMonthPortfolio> closedMonths,
    required List<LedgerAmount> ledger,
    required DateTime now,
    int? liveYear,
  }) async {
    final loc = await _client.namedRange(SheetSchema.rangeProjectionTable);
    final rows = await _dataRows(formulas: true);
    if (loc == null || rows == null) return null;

    final parsed = <ProjectionActualRow>[];
    final indexOfYear = <int, int>{};
    for (var i = 0; i < rows.length; i++) {
      if (rowIsEmpty(rows[i])) continue;
      final year = asInt(rows[i][_colYear]);
      if (year == null) continue;
      indexOfYear[year] = i;
      parsed.add(ProjectionActualRow(
        year: year,
        annual: actualInputCell(cellAt(rows[i], _colActualAnnual)),
        returnPct: actualInputCell(cellAt(rows[i], _colActualReturn)),
        invested: actualInputCell(cellAt(rows[i], _colActualInvested)),
        value: actualInputCell(cellAt(rows[i], _colActualValue)),
      ));
    }

    final fills = computeActualBackfill(
      rows: parsed,
      closedMonths: closedMonths,
      ledger: ledger,
      currentYear: liveYear ?? now.year,
    );

    final writes = <String, List<List<Object?>>>{};
    for (final fill in fills) {
      final row = loc.firstDataRow1 + indexOfYear[fill.year]!;
      void put(int col, double? v) {
        if (v == null) return;
        writes[loc.a1(row1: row, row2: row, col1: col, col2: col)] = [
          [v],
        ];
      }

      put(_colActualAnnual, fill.annual);
      put(_colActualReturn, fill.returnPct);
      put(_colActualInvested, fill.invested);
      put(_colActualValue, fill.value);
    }

    // The live row: blank Actual cells of the year in progress get formulas
    // (annual/invested from the ledger, value = live Portfolio). They are
    // replaced by values above once the year's December is closed.
    final liveIndex = indexOfYear[liveYear ?? now.year];
    if (liveIndex != null) {
      final row1 = loc.firstDataRow1 + liveIndex;
      final sheetRow = row1; // 1-based sheet row
      final previousIndex = indexOfYear[(liveYear ?? now.year) - 1];
      var previous = '0';
      if (previousIndex != null &&
          !isBlank(cellAt(rows[previousIndex], _colActualValue))) {
        previous = 'N${loc.firstDataRow1 + previousIndex}';
      } else {
        for (final m in closedMonths) {
          if (m.month.year == (liveYear ?? now.year) - 1 &&
              m.month.month == 12 &&
              m.portfolio > 0) {
            previous = m.portfolio.toString();
          }
        }
      }
      final f = LiveActualFormulas.forYear(
        year: liveYear ?? now.year,
        row: sheetRow,
        previousValue: previous,
      );
      void live(int col, String formula) {
        if (!isBlank(cellAt(rows[liveIndex], col))) return;
        writes[loc.a1(row1: row1, row2: row1, col1: col, col2: col)] = [
          [formula],
        ];
      }

      live(_colActualAnnual, f.annual);
      live(_colActualReturn, f.returnPct);
      live(_colActualInvested, f.invested);
      live(_colActualValue, f.value);
    }

    if (writes.isEmpty) return 0;
    return await _client.writeBatch(writes) ? fills.length : null;
  }

  int _rowIndexOfYear(List<List<dynamic>> rows, int year) {
    for (var i = 0; i < rows.length; i++) {
      if (rowIsEmpty(rows[i])) continue;
      if (asInt(rows[i][_colYear]) == year) return i;
    }
    return -1;
  }
}
