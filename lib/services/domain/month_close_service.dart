import 'package:googleapis/sheets/v4.dart' as sheets;

import '../sheet_schema.dart';
import '../sheets_client.dart';
import 'loans_service.dart';
import 'month_close.dart';
import 'sheet_values.dart';

/// Reads the tables a month close needs and applies a [MonthClosePlan] in one
/// atomic request, so the month's total can't be lost while its entries are
/// deleted.
class MonthCloseService {
  static final MonthCloseService _instance = MonthCloseService._internal();
  factory MonthCloseService() => _instance;
  MonthCloseService._internal();

  final SheetsClient _client = SheetsClient();

  static const _ranges = [
    SheetSchema.rangeNetWorthTable,
    SheetSchema.rangeBudgetTable,
    SheetSchema.rangeSpendingLogTable,
    SheetSchema.rangeIncomesTable,
  ];

  Future<MonthClosePlan> plan({
    double? savings,
    double? portfolio,
    double? assets,
  }) async {
    final locations = <NamedRangeLocation>[];
    for (final name in _ranges) {
      final loc = await _client.namedRange(name);
      if (loc == null) {
        return MonthClosePlan.blocked(MonthCloseBlock.unreadable);
      }
      locations.add(loc);
    }
    final incomeLoc = locations[3];
    final results = await Future.wait([
      _client.read(SheetSchema.rangeNetWorthTable, unformatted: true),
      _client.read(SheetSchema.rangeBudgetTable, unformatted: true),
      // The whole columns: the live formulas count entries below the table.
      _client.read(
        "'${locations[2].sheetTitle}'!"
        '${colLetter(locations[2].startCol)}${locations[2].startRow + 1}:'
        '${colLetter(locations[2].startCol + 3)}',
        unformatted: true,
      ),
      // The whole columns, like the log: the live formulas count them.
      _client.read(
        "'${incomeLoc.sheetTitle}'!"
        '${colLetter(incomeLoc.startCol)}${incomeLoc.startRow + 1}:'
        '${colLetter(incomeLoc.startCol + 2)}',
        unformatted: true,
      ),
    ]);
    final loans = await LoansService().fetchLoans();
    if (loans == null)
      return MonthClosePlan.blocked(MonthCloseBlock.unreadable);
    if (results.any((rows) => rows == null || rows.isEmpty)) {
      return MonthClosePlan.blocked(MonthCloseBlock.unreadable);
    }
    return buildMonthClosePlan(
      netWorth: results[0]!.skip(1).toList(),
      budget: results[1]!.skip(1).toList(),
      log: results[2]!.skip(1).toList(),
      incomes: results[3]!.skip(1).toList(),
      netWorthCapacity: locations[0].dataRowCount,
      budgetCapacity: locations[1].dataRowCount,
      now: DateTime.now(),
      savings: savings,
      portfolio: portfolio,
      assets: assets,
      loans: loans,
    );
  }

  /// Returns null on success. [reviewed] is the plan the user confirmed.
  Future<MonthCloseBlock?> close(
    MonthClosePlan reviewed, {
    double? savings,
    double? portfolio,
    double? assets,
  }) async {
    final fresh = await plan(
      savings: savings,
      portfolio: portfolio,
      assets: assets,
    );
    if (fresh.blocked == MonthCloseBlock.unreadable) return fresh.blocked;
    if (!fresh.sameOutcome(reviewed)) return MonthCloseBlock.changed;

    final requests = <sheets.Request>[];
    final netWorth = await _client.namedRange(SheetSchema.rangeNetWorthTable);
    if (netWorth == null) return MonthCloseBlock.unreadable;
    final budget = await _client.namedRange(SheetSchema.rangeBudgetTable);
    if (budget == null) return MonthCloseBlock.unreadable;
    final writes = monthCloseWrites(
      fresh,
      netWorthRange: SheetSchema.rangeNetWorthTable,
      budgetRange: SheetSchema.rangeBudgetTable,
      logRange: SheetSchema.rangeSpendingLogTable,
      netWorthFirstRow1: netWorth.firstDataRow1,
      budgetFirstRow1: budget.firstDataRow1,
      loansRange: SheetSchema.rangeLoansTable,
      incomesRange: SheetSchema.rangeIncomesTable,
    );
    for (final block in writes) {
      final loc = await _client.namedRange(block.range);
      if (loc == null) return MonthCloseBlock.unreadable;
      requests.add(sheets.Request(
        updateCells: sheets.UpdateCellsRequest(
          start: sheets.GridCoordinate(
            sheetId: loc.sheetId,
            rowIndex: loc.startRow + 1 + block.row,
            columnIndex: loc.startCol + block.col,
          ),
          // Formats stay; only the contents change.
          fields: 'userEnteredValue',
          rows: [
            for (final row in block.values)
              sheets.RowData(values: [
                for (final v in row) _cell(v, literal: block.literal),
              ]),
          ],
        ),
      ));
    }
    return await _client.batchUpdate(requests)
        ? null
        : MonthCloseBlock.writeFailed;
  }

  sheets.CellData _cell(Object value, {required bool literal}) {
    if (value is num) {
      return sheets.CellData(
        userEnteredValue: sheets.ExtendedValue(numberValue: value.toDouble()),
      );
    }
    if (value is bool) {
      return sheets.CellData(
        userEnteredValue: sheets.ExtendedValue(boolValue: value),
      );
    }
    final text = value.toString();
    if (text.isEmpty) return sheets.CellData();
    return sheets.CellData(
      userEnteredValue: !literal && text.startsWith('=')
          ? sheets.ExtendedValue(formulaValue: text)
          : sheets.ExtendedValue(stringValue: text),
    );
  }
}
