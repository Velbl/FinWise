/// Y-axis range for a chart.
class ChartRange {
  final double min;
  final double max;

  const ChartRange(this.min, this.max);
}

/// Computes the Y range covering every value, so peaks are never clipped,
/// with 10% padding. Zero stays the floor for non-negative data.
ChartRange fullRange(Iterable<double> values) {
  final finite = values.where((v) => v.isFinite).toList();
  if (finite.isEmpty) return const ChartRange(0, 1);
  var lo = finite.first;
  var hi = finite.first;
  for (final v in finite) {
    if (v < lo) lo = v;
    if (v > hi) hi = v;
  }
  var pad = (hi - lo) * 0.1;
  if (pad == 0) pad = hi == 0 ? 1 : hi.abs() * 0.1;
  final min = lo >= 0 && lo - pad < 0 ? 0.0 : lo - pad;
  return ChartRange(min, hi + pad);
}

/// Centered moving average with the given odd [window]. The window shrinks
/// symmetrically at both ends, so the first and last points stay anchored to
/// the data and the result has the same length as [values].
List<double> movingAverage(List<double> values, {int window = 3}) {
  if (window < 2 || values.length < 3) return List.of(values);
  final half = window ~/ 2;
  final out = <double>[];
  for (var i = 0; i < values.length; i++) {
    final r = [half, i, values.length - 1 - i].reduce((a, b) => a < b ? a : b);
    var sum = 0.0;
    for (var j = i - r; j <= i + r; j++) {
      sum += values[j];
    }
    out.add(sum / (2 * r + 1));
  }
  return out;
}

/// Window size for [length] points: wider for longer histories, 3 to 5.
int trendWindow(int length) => length >= 24 ? 5 : 3;

/// Maps [value] from [range] onto 0..1, so metrics of very different
/// magnitude can share one chart, each on its own scale.
double normalizeToRange(double value, ChartRange range) {
  final span = range.max - range.min;
  if (span <= 0 || !value.isFinite) return 0;
  return (value - range.min) / span;
}
