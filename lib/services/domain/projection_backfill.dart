import '../sheet_schema.dart';
import 'live_month.dart';
import 'sheet_values.dart';

/// A Projection row as far as the backfill needs it. Actual cells are null
/// when blank.
class ProjectionActualRow {
  final int year;
  final double? annual;
  final double? returnPct;
  final double? invested;
  final double? value;

  const ProjectionActualRow({
    required this.year,
    this.annual,
    this.returnPct,
    this.invested,
    this.value,
  });
}

/// A closed Net Worth month: only the year, month and Portfolio matter.
class ClosedMonthPortfolio {
  final DateTime month;
  final double portfolio;
  const ClosedMonthPortfolio(this.month, this.portfolio);
}

/// Values to write into the blank Actual cells of one year. A null field is
/// left alone (the cell is already filled).
class ActualYearFill {
  final int year;
  final double? annual;
  final double? returnPct;
  final double? invested;
  final double? value;

  const ActualYearFill({
    required this.year,
    this.annual,
    this.returnPct,
    this.invested,
    this.value,
  });
}

/// One Contributions ledger entry: the date and the signed amount.
class LedgerAmount {
  final DateTime date;
  final double amount;
  const LedgerAmount(this.date, this.amount);
}

double _round2(double v) => (v * 100).roundToDouble() / 100;

/// The Actual values of every plan year that has ended and has none yet.
///
/// A year qualifies when it is before [currentYear], its Actual Portfolio
/// Value is blank, and Net Worth holds a closed December row for it.
/// - Annual contribution: net Contributions ledger amount dated in the year.
/// - Portfolio value: that December's Portfolio.
/// - Total invested: net ledger amount up to the end of the year.
/// - Return %: (value − previous value − contribution) / previous value, in
///   whole percent; the previous value is the prior year's Actual (existing
///   or just computed), else the prior December's Portfolio, else 0.
///
/// Non-blank cells are never replaced; years with nothing recorded (no
/// portfolio, no contributions) are skipped.
List<ActualYearFill> computeActualBackfill({
  required List<ProjectionActualRow> rows,
  required List<ClosedMonthPortfolio> closedMonths,
  required List<LedgerAmount> ledger,
  required int currentYear,
}) {
  final decembers = <int, double>{
    for (final m in closedMonths)
      if (m.month.month == 12) m.month.year: m.portfolio,
  };

  double annualOf(int y) => _round2(
      ledger.where((t) => t.date.year == y).fold(0.0, (s, t) => s + t.amount));
  double investedUpTo(int y) => _round2(
      ledger.where((t) => t.date.year <= y).fold(0.0, (s, t) => s + t.amount));

  final sorted = [...rows]..sort((a, b) => a.year.compareTo(b.year));
  final knownValue = <int, double>{
    for (final r in sorted)
      if (r.value != null) r.year: r.value!,
  };

  final fills = <ActualYearFill>[];
  for (final row in sorted) {
    if (row.year >= currentYear || row.value != null) continue;
    final december = decembers[row.year];
    if (december == null) continue;

    final annual = annualOf(row.year);
    final invested = investedUpTo(row.year);
    final value = _round2(december);
    if (value == 0 && annual == 0 && invested == 0) continue;

    final previous = knownValue[row.year - 1] ?? decembers[row.year - 1] ?? 0.0;
    final returnPct = previous > 0
        ? _round2((value - previous - annual) / previous * 100)
        : 0.0;

    knownValue[row.year] = value;
    fills.add(ActualYearFill(
      year: row.year,
      annual: row.annual == null ? annual : null,
      returnPct: row.returnPct == null ? returnPct : null,
      invested: row.invested == null ? invested : null,
      value: value,
    ));
  }
  return fills;
}

/// Reads the optional Actual cell of a Projection row.
double? actualCell(dynamic cell) => isBlank(cell) ? null : asDouble(cell);

/// True for a cell that holds a formula (read with `formulas: true`).
bool isFormulaCell(dynamic cell) => cell is String && cell.startsWith('=');

/// Like [actualCell], but a formula counts as blank: the live row of the
/// current year is replaced by plain values when the year ends.
double? actualInputCell(dynamic cell) =>
    isFormulaCell(cell) ? null : actualCell(cell);

/// Formulas of the live Actual cells (K–N) of the year being lived.
///
/// [row] is the 1-based sheet row, [previousValue] a reference or number for
/// the value the year started from ('0' when unknown).
class LiveActualFormulas {
  final String annual;
  final String returnPct;
  final String invested;
  final String value;
  const LiveActualFormulas({
    required this.annual,
    required this.returnPct,
    required this.invested,
    required this.value,
  });

  factory LiveActualFormulas.forYear({
    required int year,
    required int row,
    required String previousValue,
  }) {
    final c = "'${SheetSchema.contributions}'";
    final start = 'DATE($year,1,1)';
    final end = 'DATE(${year + 1},1,1)';
    return LiveActualFormulas(
      annual: '=SUMIFS($c!\$C\$2:\$C,$c!\$A\$2:\$A,">="&$start,'
          '$c!\$A\$2:\$A,"<"&$end)',
      invested: '=SUMIFS($c!\$C\$2:\$C,$c!\$A\$2:\$A,"<"&$end)',
      value: '=${LiveMonth.portfolioTotal}',
      returnPct: '=IFERROR((N$row-$previousValue-K$row)/$previousValue*100,0)',
    );
  }
}
