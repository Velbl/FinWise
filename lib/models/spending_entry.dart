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

/// Newest first. The log stores dates without a time, so entries of the same
/// day are ordered by their row: a later row counts as newer.
int compareNewestFirst(SpendingEntry a, SpendingEntry b) {
  final ad = a.date, bd = b.date;
  if (ad != null && bd != null) {
    final byDate = bd.compareTo(ad);
    if (byDate != 0) return byDate;
  } else if (ad == null && bd != null) {
    return 1;
  } else if (ad != null && bd == null) {
    return -1;
  }
  return b.rowOffset.compareTo(a.rowOffset);
}

/// Oldest first, with the same tie-break as [compareNewestFirst] reversed.
int compareOldestFirst(SpendingEntry a, SpendingEntry b) {
  final ad = a.date, bd = b.date;
  if (ad != null && bd != null) {
    final byDate = ad.compareTo(bd);
    if (byDate != 0) return byDate;
  } else if (ad == null && bd != null) {
    return 1;
  } else if (ad != null && bd == null) {
    return -1;
  }
  return a.rowOffset.compareTo(b.rowOffset);
}
