/// One row of the Incomes table (Date | Source | Amount): a recurring source
/// (no date, counted every month) or a one-off (dated, counted in its month).
class IncomeEntry {
  /// Null for a recurring source.
  final DateTime? date;
  final String source;
  final double amount;

  /// Zero-based position within the table's data rows, used to find the
  /// entry again.
  final int rowOffset;

  const IncomeEntry({
    required this.date,
    required this.source,
    required this.amount,
    required this.rowOffset,
  });

  bool get isRecurring => date == null;
}
