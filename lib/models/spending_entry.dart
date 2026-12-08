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
  /// (i.e. excluding the header), used to find the entry again.
  final int rowOffset;

  const SpendingEntry({
    required this.date,
    required this.category,
    required this.description,
    required this.amount,
    required this.rowOffset,
  });
}

/// Newest-first order: by date, then by position in the log. The sheet stores
/// dates without a time, so entries of one day keep their log order (a later
/// row was added later) instead of an arbitrary one.
int compareNewestFirst(SpendingEntry a, SpendingEntry b) {
  final ad = a.date, bd = b.date;
  if (ad != null && bd != null) {
    final byDate = bd.compareTo(ad);
    if (byDate != 0) return byDate;
  } else if (ad != null) {
    return -1;
  } else if (bd != null) {
    return 1;
  }
  return b.rowOffset.compareTo(a.rowOffset);
}

/// Oldest-first: the exact reverse of [compareNewestFirst].
int compareOldestFirst(SpendingEntry a, SpendingEntry b) =>
    compareNewestFirst(b, a);
