import '../../models/loan.dart';
import 'live_month.dart';
import 'sheet_values.dart';

/// Why a month can't be closed.
enum MonthCloseBlock {
  /// The sheet (or a range in it) could not be read.
  unreadable,

  /// Net Worth has no month to close.
  noMonth,

  /// A Period cell isn't a month; see [MonthClosePlan.detail].
  invalidPeriod,

  /// A cell to be frozen holds an error (e.g. #N/A from a price lookup) or
  /// text; freezing it as 0 would lose the value. See [MonthClosePlan.detail].
  invalidValue,

  /// The open month hasn't ended yet.
  inProgress,

  /// Net Worth or Budget has no free row left.
  tableFull,

  /// The data changed after the preview; it must be reviewed again.
  changed,

  /// Google Sheets rejected the update; nothing was changed.
  writeFailed,
}

/// New principal and interest paid of one loan after a month close. [row] is
/// the zero-based data row in the Loans table.
class LoanAccrual {
  final int row;
  final double principalPaid;
  final double interestPaid;
  const LoanAccrual(this.row, this.principalPaid, this.interestPaid);
}

/// Accruals for the loans that have an installment and a rate (see
/// [loanMonthAccrual]). Overpayments and corrections stay manual edits.
List<LoanAccrual> buildLoanAccruals(List<Loan> loans) {
  final result = <LoanAccrual>[];
  for (var i = 0; i < loans.length; i++) {
    final accrual = loanMonthAccrual(loans[i]);
    if (accrual == null) continue;
    result.add(LoanAccrual(
      i,
      loans[i].totalPaymentsMade + accrual.principal,
      (loans[i].interestPaid ?? 0) + accrual.interest,
    ));
  }
  return result;
}

/// Everything closing the open month writes, computed without any API call.
/// Row indices are zero-based within the table's data rows.
class MonthClosePlan {
  final MonthCloseBlock? blocked;
  final String detail;

  /// Month being closed, and the Net Worth row it lives in.
  final DateTime month;
  final int index;

  // Frozen values of the closed month.
  final double income;
  final double savings;

  /// Savings as computed, before a manual correction.
  final double computedSavings;
  final double portfolio;
  final double assets;
  final double fixed;
  final double variable;
  final double loans;

  /// Income of the next month: the recurring sources plus its one-offs.
  final double nextIncome;

  /// Incomes after the cleanup: rows of [Date, Source, Amount] as read, from
  /// the first data row down. The closing month's one-offs are gone.
  final List<List<Object>> keptIncomes;

  /// Rows the Incomes table occupied before the cleanup (all get rewritten).
  final int incomeRows;
  final int deletedIncomes;

  /// Budget row to add, or null when the next month already has one.
  final int? budgetIndex;

  /// Savings % and investments % of the new Budget row. Fixed % is a
  /// formula: fixed expenses aren't planned.
  final List<double> budgetPercents;

  /// Spending Log after the cleanup: rows of [Date, Category, Description,
  /// Amount] as read, from the first data row down.
  final List<List<Object>> keptEntries;

  /// Rows the log occupied before the cleanup (all get rewritten).
  final int logRows;
  final int deletedEntries;

  /// Loans whose principal and interest paid grow with this close.
  final List<LoanAccrual> loanAccruals;

  /// Kept entries that need the user's attention.
  final int undatedEntries;
  final int olderEntries;

  const MonthClosePlan({
    required this.month,
    required this.index,
    required this.income,
    required this.savings,
    required this.computedSavings,
    required this.portfolio,
    required this.assets,
    required this.fixed,
    required this.variable,
    required this.loans,
    required this.nextIncome,
    required this.budgetIndex,
    required this.budgetPercents,
    required this.keptEntries,
    required this.logRows,
    required this.deletedEntries,
    required this.undatedEntries,
    required this.olderEntries,
    this.keptIncomes = const [],
    this.incomeRows = 0,
    this.deletedIncomes = 0,
    this.loanAccruals = const [],
  })  : blocked = null,
        detail = '';

  MonthClosePlan.blocked(this.blocked, {this.detail = '', DateTime? month})
      : month = month ?? DateTime(1970),
        index = 0,
        income = 0,
        savings = 0,
        computedSavings = 0,
        portfolio = 0,
        assets = 0,
        fixed = 0,
        variable = 0,
        loans = 0,
        nextIncome = 0,
        keptIncomes = const [],
        incomeRows = 0,
        deletedIncomes = 0,
        budgetIndex = null,
        budgetPercents = const [],
        keptEntries = const [],
        logRows = 0,
        deletedEntries = 0,
        undatedEntries = 0,
        olderEntries = 0,
        loanAccruals = const [];

  DateTime get next => nextMonth(month);

  // Loans are shown beside net worth, not subtracted from it.
  double get netWorth => savings + portfolio + assets;

  /// This plan with the user's corrected [savings]; everything else is kept,
  /// so the final comparison against a fresh plan still matches.
  MonthClosePlan withSavings(double savings) => MonthClosePlan(
        month: month,
        index: index,
        income: income,
        savings: savings,
        computedSavings: computedSavings,
        portfolio: portfolio,
        assets: assets,
        fixed: fixed,
        variable: variable,
        loans: loans,
        nextIncome: nextIncome,
        budgetIndex: budgetIndex,
        budgetPercents: budgetPercents,
        keptEntries: keptEntries,
        logRows: logRows,
        deletedEntries: deletedEntries,
        undatedEntries: undatedEntries,
        olderEntries: olderEntries,
        keptIncomes: keptIncomes,
        incomeRows: incomeRows,
        deletedIncomes: deletedIncomes,
        loanAccruals: loanAccruals,
      );

  /// Whether [other] would write the same thing the user reviewed.
  bool sameOutcome(MonthClosePlan other) {
    // Live prices move between preview and confirmation; everything that
    // decides what gets deleted or summed must match.
    bool near(double a, double b) => (a - b).abs() < 0.005;
    return blocked == other.blocked &&
        month == other.month &&
        index == other.index &&
        near(income, other.income) &&
        near(savings, other.savings) &&
        near(fixed, other.fixed) &&
        near(variable, other.variable) &&
        deletedEntries == other.deletedEntries &&
        deletedIncomes == other.deletedIncomes &&
        near(nextIncome, other.nextIncome) &&
        keptEntries.length == other.keptEntries.length &&
        loanAccruals.length == other.loanAccruals.length;
  }
}

class IncomesCleanup {
  final List<List<Object>> kept;
  final int rows;
  final int deleted;
  final double nextIncome;
  const IncomesCleanup(this.kept, this.rows, this.deleted, this.nextIncome);
}

/// Recurring sources (no date) and one-offs of the Incomes table, cleaned up
/// for closing [month]: that month's one-offs are removed; everything else,
/// including entries of other months, stays.
IncomesCleanup planIncomes(List<List<dynamic>> incomes, DateTime month) {
  final next = nextMonth(month);
  var deleted = 0;
  var lastUsed = 0;
  var nextIncome = 0.0;
  final kept = <List<Object>>[];
  for (var i = 0; i < incomes.length; i++) {
    final cells = [for (var c = 0; c < 3; c++) cellAt(incomes[i], c)];
    if (cells.every(isBlank)) continue;
    lastUsed = i + 1;
    final amount = asDouble(cells[2]) ?? 0;
    if (isBlank(cells[0])) {
      nextIncome += amount; // recurring
    } else {
      final date = asDate(cells[0]);
      if (date != null && sameMonth(date, month)) {
        deleted++;
        continue;
      }
      if (date != null && sameMonth(date, next)) nextIncome += amount;
    }
    kept.add([for (final cell in cells) (cell as Object?) ?? '']);
  }
  return IncomesCleanup(kept, lastUsed, deleted, nextIncome);
}

/// [netWorth], [budget], [log] and [incomes] are data rows read unformatted.
/// The overrides replace the sheet's value of the closing month.
MonthClosePlan buildMonthClosePlan({
  required List<List<dynamic>> netWorth,
  required List<List<dynamic>> budget,
  required List<List<dynamic>> log,
  required List<List<dynamic>> incomes,
  required int netWorthCapacity,
  required int budgetCapacity,
  required DateTime now,
  double? savings,
  double? portfolio,
  double? assets,
  List<Loan> loans = const [],
}) {
  final months = netWorth.take(firstFreeIndex(netWorth)).toList();
  if (months.isEmpty) return MonthClosePlan.blocked(MonthCloseBlock.noMonth);
  final row = months.last;
  final month = parsePeriod(row[0]);
  if (month == null) {
    return MonthClosePlan.blocked(
      MonthCloseBlock.invalidPeriod,
      detail: 'Net Worth ${months.length + 1}: "${asText(row[0])}"',
    );
  }
  final next = nextMonth(month);
  final incomePlan = planIncomes(incomes, month);
  if (now.isBefore(next)) {
    return MonthClosePlan.blocked(MonthCloseBlock.inProgress, month: month);
  }
  if (months.length >= netWorthCapacity) {
    return MonthClosePlan.blocked(MonthCloseBlock.tableFull,
        detail: 'Net Worth', month: month);
  }

  for (final col in const [1, 2, 3, 4, 5, 6, 8]) {
    final cell = cellAt(row, col);
    if (!isBlank(cell) && asDouble(cell) == null) {
      return MonthClosePlan.blocked(
        MonthCloseBlock.invalidValue,
        detail: 'Net Worth ${colLetter(col)}${months.length + 1}: '
            '"${asText(cell)}"',
        month: month,
      );
    }
  }

  final budgetRows = budget.take(firstFreeIndex(budget)).toList();
  var hasNextBudget = false;
  for (var i = 0; i < budgetRows.length; i++) {
    final period = parsePeriod(budgetRows[i][0]);
    if (period == null) {
      return MonthClosePlan.blocked(
        MonthCloseBlock.invalidPeriod,
        detail: 'Budget ${i + 2}: "${asText(budgetRows[i][0])}"',
        month: month,
      );
    }
    if (period == next) hasNextBudget = true;
  }
  if (!hasNextBudget && budgetRows.length >= budgetCapacity) {
    return MonthClosePlan.blocked(MonthCloseBlock.tableFull,
        detail: 'Budget', month: month);
  }

  double value(List<dynamic> cells, int col) =>
      asDouble(cellAt(cells, col)) ?? 0;

  var variable = 0.0;
  var deleted = 0;
  var undated = 0;
  var older = 0;
  var lastUsed = 0;
  final kept = <List<Object>>[];
  for (var i = 0; i < log.length; i++) {
    final cells = [for (var c = 0; c < 4; c++) cellAt(log[i], c)];
    if (cells.every(isBlank)) continue;
    lastUsed = i + 1;
    final date = asDate(cells[0]);
    if (date != null && sameMonth(date, month)) {
      variable += value(cells, 3);
      deleted++;
      continue;
    }
    if (date == null) {
      undated++;
    } else if (date.isBefore(month)) {
      older++;
    }
    kept.add([for (final cell in cells) (cell as Object?) ?? '']);
  }

  // The sheet's Savings already subtracts its own variable total, which skips
  // dates typed as text; use the total that is actually written.
  final computed = value(row, 2) + value(row, 6) - variable;

  return MonthClosePlan(
    month: month,
    index: months.length - 1,
    income: value(row, 1),
    savings: savings ?? computed,
    computedSavings: computed,
    portfolio: portfolio ?? value(row, 3),
    assets: assets ?? value(row, 4),
    fixed: value(row, 5),
    variable: variable,
    loans: value(row, 8),
    nextIncome: incomePlan.nextIncome,
    keptIncomes: incomePlan.kept,
    incomeRows: incomePlan.rows,
    deletedIncomes: incomePlan.deleted,
    budgetIndex: hasNextBudget ? null : budgetRows.length,
    budgetPercents: [
      for (final col in const [2, 4])
        budgetRows.isEmpty ? 0 : value(budgetRows.last, col),
    ],
    keptEntries: kept,
    logRows: lastUsed,
    deletedEntries: deleted,
    undatedEntries: undated,
    olderEntries: older,
    loanAccruals: buildLoanAccruals(loans),
  );
}

/// One block of cells of the atomic update: numbers, text, or formulas
/// (text starting with '=', unless [literal]). Empty text clears the cell.
class CellBlock {
  final String range;
  final int row; // zero-based data row
  final int col; // zero-based table column
  final List<List<Object>> values;
  final bool literal;
  const CellBlock(this.range, this.row, this.col, this.values,
      {this.literal = false});
}

/// The plan as cell writes. Savings of the new month starts from the frozen
/// row above it, so the order inside the batch doesn't matter.
List<CellBlock> monthCloseWrites(
  MonthClosePlan plan, {
  required String netWorthRange,
  required String budgetRange,
  required String logRange,
  required int netWorthFirstRow1,
  int? budgetFirstRow1,
  String? loansRange,
  String? incomesRange,
}) {
  final newIndex = plan.index + 1;
  final newRow1 = netWorthFirstRow1 + newIndex;
  final month = dateSerial(plan.next);
  final budgetIndex = plan.budgetIndex;
  final budgetRow1 =
      budgetFirstRow1 == null ? null : budgetFirstRow1 + (budgetIndex ?? 0);
  String guarded(int row, String body) => '=IF(\$A$row="","",$body)';
  return [
    // Closed month: values only.
    CellBlock(netWorthRange, plan.index, 1, [
      [
        plan.income,
        plan.savings,
        plan.portfolio,
        plan.assets,
        plan.fixed,
        plan.variable,
      ],
    ]),
    CellBlock(netWorthRange, plan.index, 8, [
      [plan.loans],
    ]),
    // New open month: live formulas.
    CellBlock(netWorthRange, newIndex, 0, [
      [
        month,
        ...LiveMonth.inputs(newRow1),
      ],
    ]),
    CellBlock(netWorthRange, newIndex, 8, const [
      [LiveMonth.loans],
    ]),
    // The row's formula cells are rewritten too: a damaged one (#REF!, a
    // typed value) would otherwise carry on into every following month.
    CellBlock(netWorthRange, newIndex, 7, [
      [LiveMonth.netWorth(newRow1)],
    ]),
    if (budgetIndex != null) ...[
      CellBlock(budgetRange, budgetIndex, 0, [
        [month, plan.nextIncome, plan.budgetPercents[0]],
      ]),
      CellBlock(budgetRange, budgetIndex, 4, [
        [plan.budgetPercents[1]],
      ]),
      if (budgetRow1 != null) ...[
        CellBlock(budgetRange, budgetIndex, 3, [
          [guarded(budgetRow1, 'B$budgetRow1*C$budgetRow1/100')],
        ]),
        CellBlock(budgetRange, budgetIndex, 5, [
          [
            guarded(budgetRow1, 'B$budgetRow1*E$budgetRow1/100'),
            guarded(budgetRow1,
                'IF(B$budgetRow1>0,H$budgetRow1/B$budgetRow1*100,0)'),
            guarded(budgetRow1, LiveMonth.budgetFixed(budgetRow1)),
            guarded(budgetRow1, '100-C$budgetRow1-E$budgetRow1-G$budgetRow1'),
            guarded(budgetRow1, 'B$budgetRow1*I$budgetRow1/100'),
          ],
        ]),
      ],
    ],
    // Loans: principal and interest paid grow by this month's split.
    if (loansRange != null)
      for (final a in plan.loanAccruals) ...[
        CellBlock(loansRange, a.row, 5, [
          [a.principalPaid],
        ]),
        CellBlock(loansRange, a.row, 9, [
          [a.interestPaid],
        ]),
      ],
    // Incomes: the closing month's one-offs go, the recurring rows stay.
    if (incomesRange != null && plan.incomeRows > 0)
      CellBlock(
          incomesRange,
          0,
          0,
          [
            for (var i = 0; i < plan.incomeRows; i++)
              i < plan.keptIncomes.length
                  ? plan.keptIncomes[i]
                  : const ['', '', ''],
          ],
          literal: true),
    if (plan.logRows > 0)
      CellBlock(
          logRange,
          0,
          0,
          [
            for (var i = 0; i < plan.logRows; i++)
              i < plan.keptEntries.length
                  ? plan.keptEntries[i]
                  : const ['', '', '', ''],
          ],
          literal: true),
  ];
}
