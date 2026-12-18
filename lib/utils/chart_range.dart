/// Y-axis range for a chart that ignores extreme peaks.
class ChartRange {
  final double min;
  final double max;

  /// True when at least one value lies outside the range and is clipped.
  final bool clipped;

  const ChartRange(this.min, this.max, this.clipped);
}

double _quantile(List<double> sorted, double q) {
  final pos = (sorted.length - 1) * q;
  final lo = pos.floor();
  final hi = pos.ceil();
  return sorted[lo] + (sorted[hi] - sorted[lo]) * (pos - lo);
}

/// Computes a readable Y range: the full min/max unless a value lies far
/// outside the bulk of the data (beyond 3 IQR from the quartiles), in which
/// case the range is limited to those fences and the peak is clipped.
ChartRange robustRange(Iterable<double> values) {
  final sorted = values.where((v) => v.isFinite).toList()..sort();
  if (sorted.isEmpty) return const ChartRange(0, 1, false);
  var lo = sorted.first;
  var hi = sorted.last;
  var clipped = false;
  if (sorted.length >= 8) {
    final q1 = _quantile(sorted, 0.25);
    final q3 = _quantile(sorted, 0.75);
    final iqr = q3 - q1;
    if (iqr > 0) {
      final upper = q3 + 3 * iqr;
      final lower = q1 - 3 * iqr;
      if (hi > upper) {
        hi = upper;
        clipped = true;
      }
      if (lo < lower) {
        lo = lower;
        clipped = true;
      }
    }
  }
  var pad = (hi - lo) * 0.1;
  if (pad == 0) pad = hi == 0 ? 1 : hi.abs() * 0.1;
  // Keep zero as the floor for non-negative data.
  final min = lo >= 0 && lo - pad < 0 ? 0.0 : lo - pad;
  return ChartRange(min, hi + pad, clipped);
}
