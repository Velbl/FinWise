/// One dated row from the v2026.3 Spending Log
/// (Date | Category | Description | Amount).
///
/// Unlike the category-aggregated view used by the Spending page header, this
/// preserves each individual logged transaction so the UI can list, filter by
/// category, and sort the actual expenses.
class SpendingEntry {
  final DateTime? date;
  final String category;
  final String description;
  final double amount;

  /// Zero-based position of this row within the Spending Log's data rows
  /// (i.e. excluding the header). Lets the app delete this exact row using
  /// the same coordinates as [SpendingService.deleteLifeExpenseRow].
  final int rowOffset;

  const SpendingEntry({
    required this.date,
    required this.category,
    required this.description,
    required this.amount,
    required this.rowOffset,
  });
}
