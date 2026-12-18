import '../sheet_schema.dart';

/// Formulas of the open month: the last Net Worth row. Closed months hold
/// plain values. Cells outside the tables are addressed directly because the
/// template writes formulas before its named ranges exist.
class LiveMonth {
  LiveMonth._();

  /// Fixed Expenses row that moves money into goals; it is still the user's
  /// money, so it does not reduce Savings.
  static const String goalContributionsRow = 'Goal contributions (auto)';

  static const String fixedTotal = "'${SheetSchema.fixedExpenses}'!\$D\$2";
  static const String portfolioTotal = "'${SheetSchema.portfolio}'!\$J\$2";
  static const String openingSavings = "'${SheetSchema.settings}'!\$E\$4";
  static const String loansOutstanding =
      "SUM('${SheetSchema.loans}'!\$G\$2:\$G\$21)";

  /// Value of every asset minus the outstanding principal of the loans linked
  /// to them. Rows are the seeded ones (`TemplateService.assetRows`).
  static const String assetsNetted =
      "SUM('${SheetSchema.assets}'!\$C\$2:\$C\$41)"
      "-SUM('${SheetSchema.assets}'!\$G\$2:\$G\$41)";

  static const String _goalContributions =
      "SUMIF('${SheetSchema.fixedExpenses}'!\$A\$2:\$A,"
      '"$goalContributionsRow",'
      "'${SheetSchema.fixedExpenses}'!\$B\$2:\$B)";

  static String _monthSum(String sheet, String amountCol, int row) =>
      "SUMIFS('$sheet'!\$$amountCol\$2:\$$amountCol,"
      "'$sheet'!\$A\$2:\$A,\">=\"&\$A$row,"
      "'$sheet'!\$A\$2:\$A,\"<\"&EDATE(\$A$row,1))";

  /// Recurring sources (no date) plus the one-offs dated in the month.
  static String incomeInMonth(int row) =>
      "SUMIFS('${SheetSchema.incomes}'!\$C\$2:\$C,"
      "'${SheetSchema.incomes}'!\$A\$2:\$A,\"\")"
      '+${_monthSum(SheetSchema.incomes, 'C', row)}';

  static String spendingInMonth(int row) =>
      _monthSum(SheetSchema.spendingLog, 'D', row);

  /// Net money moved into investments (sales are negative).
  static String contributionsInMonth(int row) =>
      _monthSum(SheetSchema.contributions, 'C', row);

  /// [correction] keeps a manual bank-balance adjustment visible.
  static String savings(int row, {double correction = 0}) {
    final previous = row == 2 ? openingSavings : 'C${row - 1}';
    final base = '=$previous+B$row-(F$row-$_goalContributions)-G$row'
        '-${contributionsInMonth(row)}';
    if (correction.abs() < 0.005) return base;
    final amount = correction.abs().toStringAsFixed(2);
    return '$base${correction < 0 ? '-' : '+'}$amount';
  }

  static String income(int row) => '=${incomeInMonth(row)}';
  static const String portfolio = '=$portfolioTotal';
  static const String fixedExpenses = '=$fixedTotal';
  static String variableExpenses(int row) => '=${spendingInMonth(row)}';
  static const String assets = '=$assetsNetted';
  static const String loans = '=$loansOutstanding';

  /// Fixed expenses of a Budget row: the same month's Net Worth Fixed (live
  /// for the open month), or the Fixed Expenses total without such a month.
  static String budgetFixed(int row) =>
      "IFERROR(INDEX('${SheetSchema.netWorth}'!\$F:\$F,"
      "MATCH(\$A$row,'${SheetSchema.netWorth}'!\$A:\$A,0)),$fixedTotal)";

  /// Loans (I) stand beside net worth; they are not subtracted.
  static String netWorth(int row) => '=IF(\$A$row="","",C$row+D$row+E$row)';

  /// Columns B..G of an open row. Assets is the formula over the Assets
  /// table unless a [assets] value is given (sheets that don't have the
  /// table yet).
  static List<Object> inputs(
    int row, {
    double? assets,
    double savingsCorrection = 0,
  }) =>
      [
        income(row),
        savings(row, correction: savingsCorrection),
        portfolio,
        assets ?? LiveMonth.assets,
        fixedExpenses,
        variableExpenses(row),
      ];
}
