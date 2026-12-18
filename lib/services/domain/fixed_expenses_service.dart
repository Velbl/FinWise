import '../sheet_schema.dart';
import '../sheets_client.dart';
import 'sheet_values.dart';

/// v2026.3 Fixed Expenses sheet access (named range `FixedExpenses_Table`,
/// columns: Category | Monthly Amount).
///
/// Two rows are cross-sheet formulas seeded by the template ("Loan payments
/// (auto)", "Goal contributions (auto)"); they replace the legacy app-side
/// loan/goal sync writes. Updates rewrite the user rows around them and
/// re-emit their formula text untouched.
class FixedExpensesService {
  static final FixedExpensesService _instance =
      FixedExpensesService._internal();
  factory FixedExpensesService() => _instance;
  FixedExpensesService._internal();

  static const String loanPaymentsRow = 'Loan payments (auto)';

  final SheetsClient _client = SheetsClient();

  Future<Map<String, double>?> fetchFixedExpensesFromFinances() async {
    final rows = await _client.read(
      SheetSchema.rangeFixedExpensesTable,
      unformatted: true,
    );
    if (rows == null || rows.isEmpty) return null;

    final expenses = <String, double>{};
    for (final row in rows.skip(1)) {
      if (rowIsEmpty(row)) continue;
      expenses[asText(row[0])] = asDouble(cellAt(row, 1)) ?? 0.0;
    }
    return expenses;
  }

  /// Optional per-row notes (column C), keyed by category. Empty notes are
  /// omitted. Returns null only when the table can't be read.
  Future<Map<String, String>?> fetchFixedExpenseDescriptions() async {
    final rows = await _client.read(
      SheetSchema.rangeFixedExpensesTable,
      unformatted: true,
    );
    if (rows == null || rows.isEmpty) return null;

    final notes = <String, String>{};
    for (final row in rows.skip(1)) {
      if (rowIsEmpty(row)) continue;
      final desc = asText(cellAt(row, 2));
      if (desc.isNotEmpty) notes[asText(row[0])] = desc;
    }
    return notes;
  }

  Future<bool> updateFixedExpensesInFinances(
    Map<String, double> expenses, {
    Map<String, String>? descriptions,
  }) async {
    final loc = await _client.namedRange(SheetSchema.rangeFixedExpensesTable);
    if (loc == null) return false;

    // Formula render: auto rows are the ones whose amount starts with '='.
    final rows = await _client.read(
      SheetSchema.rangeFixedExpensesTable,
      formulas: true,
    );
    if (rows == null || rows.isEmpty) return false;

    final autoRows = <List<Object?>>[];
    for (final row in rows.skip(1)) {
      if (rowIsEmpty(row)) continue;
      final amount = asText(cellAt(row, 1));
      if (amount.startsWith('=')) {
        // Preserve the auto row's existing note (column C), if any.
        autoRows.add([asText(row[0]), amount, asText(cellAt(row, 2))]);
      }
    }
    var autoNames = autoRows.map((row) => asText(row[0])).toSet();

    // Repair: a sheet that lost the loan row (or never had it) would leave
    // loan installments out of the fixed total. Restore the formula.
    if (!autoNames.contains(loanPaymentsRow)) {
      final loansLoc = await _client.namedRange(SheetSchema.rangeLoansTable);
      if (loansLoc != null) {
        final first = loansLoc.firstDataRow1;
        final last = first + loansLoc.dataRowCount - 1;
        autoRows.insert(0, [
          loanPaymentsRow,
          "=SUM('${SheetSchema.loans}'!H$first:H$last)",
          '',
        ]);
        autoNames = {...autoNames, loanPaymentsRow};
      }
    }

    final data = <List<Object?>>[
      for (final entry in expenses.entries)
        if (!autoNames.contains(entry.key))
          [entry.key, entry.value, descriptions?[entry.key] ?? ''],
      ...autoRows,
    ];
    if (data.length > loc.dataRowCount) return false; // table full
    while (data.length < loc.dataRowCount) {
      data.add(['', '', '']);
    }

    return _client.write(
      loc.a1(
        row1: loc.firstDataRow1,
        row2: loc.firstDataRow1 + data.length - 1,
        col1: 0,
        col2: 2,
      ),
      data,
    );
  }
}
