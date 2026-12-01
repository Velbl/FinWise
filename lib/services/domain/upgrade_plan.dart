import 'live_month.dart';
import 'sheet_values.dart';

/// What the in-place upgrade to template 2026.6 writes, computed from the
/// sheet's current values. [errors] means nothing may be changed.
class UpgradePlan {
  final List<String> errors;
  final List<String> notes;

  /// Month of every Net Worth row, in sheet order.
  final List<DateTime> netWorthPeriods;

  /// Month of every existing Budget row.
  final List<DateTime> budgetPeriods;

  /// Set when the open month has no Budget row yet:
  /// [savings %, investments %, fixed %].
  final List<double>? newBudgetPercents;

  final double income;
  final double assets;

  /// Savings shown before the upgrade; must still be shown afterwards.
  final double savings;
  final double openingSavings;
  final double savingsCorrection;

  /// Loans column of the closed months.
  final List<double> closedLoans;

  /// The user's fixed-expense names, without the "(auto)" rows.
  final List<String> fixedCategories;

  const UpgradePlan({
    this.errors = const [],
    this.notes = const [],
    this.netWorthPeriods = const [],
    this.budgetPeriods = const [],
    this.newBudgetPercents,
    this.income = 0,
    this.assets = 0,
    this.savings = 0,
    this.openingSavings = 0,
    this.savingsCorrection = 0,
    this.closedLoans = const [],
    this.fixedCategories = const [],
  });

  DateTime get openMonth => netWorthPeriods.last;

  /// 1-based sheet row of the open month.
  int get openRow => netWorthPeriods.length + 1;
}

double _sumInMonth(
    List<List<dynamic>> rows, DateTime month, int dateCol, int amountCol) {
  var total = 0.0;
  for (final row in rows) {
    final date = asDate(cellAt(row, dateCol));
    if (date == null || !sameMonth(date, month)) continue;
    total += asDouble(cellAt(row, amountCol)) ?? 0;
  }
  return total;
}

/// All arguments are data rows (header stripped) read unformatted.
UpgradePlan buildUpgradePlan({
  required List<List<dynamic>> netWorth,
  required List<List<dynamic>> budget,
  required List<List<dynamic>> fixedExpenses,
  required List<List<dynamic>> spendingLog,
  required List<List<dynamic>> contributions,
  required double loansOutstanding,
  required DateTime now,
}) {
  final errors = <String>[];
  final notes = <String>[];

  List<DateTime> periods(String sheet, List<List<dynamic>> rows) {
    final result = <DateTime>[];
    for (var i = 0; i < rows.length; i++) {
      final month = parsePeriod(cellAt(rows[i], 0));
      if (month == null) {
        errors.add('$sheet row ${i + 2}: can\'t read the period '
            '"${asText(cellAt(rows[i], 0))}".');
        return result;
      }
      if (result.isNotEmpty && !month.isAfter(result.last)) {
        errors.add('$sheet row ${i + 2}: the period '
            '"${periodLabel(cellAt(rows[i], 0))}" is not after the row above.');
        return result;
      }
      result.add(month);
    }
    return result;
  }

  List<List<dynamic>> block(List<List<dynamic>> rows) =>
      rows.takeWhile((row) => !rowIsEmpty(row)).toList();

  final nwRows = block(netWorth);
  final budgetRows = block(budget);
  final nwPeriods = periods('Net Worth', nwRows);
  final budgetPeriods = periods('Budget', budgetRows);
  if (errors.isNotEmpty) return UpgradePlan(errors: errors);

  if (nwPeriods.isEmpty) {
    nwPeriods.add(DateTime(now.year, now.month));
    nwRows.add(const []);
  }
  final open = nwPeriods.last;
  if (open.isAfter(DateTime(now.year, now.month))) {
    notes.add('The last Net Worth month is in the future; Monthly update '
        'stays locked until that month has passed.');
  }

  double value(List<dynamic> row, int col) => asDouble(cellAt(row, col)) ?? 0;
  final openData = nwRows.last;
  final income = value(openData, 1);
  final savings = value(openData, 2);

  var fixed = 0.0;
  var goals = 0.0;
  for (final row in fixedExpenses) {
    final amount = value(row, 1);
    fixed += amount;
    if (asText(cellAt(row, 0)) == LiveMonth.goalContributionsRow) {
      goals += amount;
    }
  }
  final flow = income -
      (fixed - goals) -
      _sumInMonth(spendingLog, open, 0, 3) -
      _sumInMonth(contributions, open, 0, 2);

  var opening = 0.0;
  var correction = 0.0;
  if (nwRows.length == 1) {
    opening = savings - flow;
  } else {
    correction = savings - (value(nwRows[nwRows.length - 2], 2) + flow);
    if (correction.abs() >= 0.005) {
      notes.add('Savings keeps its current value through a correction of '
          '${correction.toStringAsFixed(2)} in this month\'s formula.');
    }
  }

  List<double>? newBudget;
  if (budgetPeriods.isEmpty) {
    newBudget = const [0, 0, 0];
  } else if (budgetPeriods.last.isBefore(open)) {
    newBudget = [
      for (final col in const [2, 4, 6]) value(budgetRows.last, col),
    ];
  } else if (budgetPeriods.last.isAfter(open)) {
    notes.add('Budget already has months after the open Net Worth month.');
  }

  return UpgradePlan(
    notes: notes,
    netWorthPeriods: nwPeriods,
    budgetPeriods: budgetPeriods,
    newBudgetPercents: newBudget,
    income: income,
    assets: value(openData, 4),
    savings: savings,
    openingSavings: opening,
    savingsCorrection: correction,
    closedLoans: [
      for (final row in nwRows.take(nwRows.length - 1))
        asDouble(cellAt(row, 8)) ?? loansOutstanding,
    ],
    fixedCategories: [
      for (final row in fixedExpenses)
        if (!rowIsEmpty(row) && !asText(row[0]).endsWith('(auto)'))
          asText(row[0]),
    ],
  );
}
