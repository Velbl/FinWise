import 'package:fin_wise/utils/chart_range.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('range always contains every value, including huge peaks', () {
    final r = fullRange([10, 11, 12, 13, 14, 15, 16, 17, 10000]);
    expect(r.max, greaterThanOrEqualTo(10000));
    expect(r.min, 0);
  });

  test('handles empty, constant and negative data', () {
    expect(fullRange([]).max, greaterThan(fullRange([]).min));
    final c = fullRange([5, 5, 5, 5]);
    expect(c.max, greaterThan(c.min));
    final n = fullRange([-50, 20]);
    expect(n.min, lessThan(-50));
  });

  test('moving average smooths a spike and keeps length and ends', () {
    final out = movingAverage([0, 0, 30, 0, 0]);
    expect(out.length, 5);
    expect(out.first, 0);
    expect(out.last, 0);
    expect(out[2], 10);
  });

  test('moving average of short or flat data is unchanged', () {
    expect(movingAverage([1, 2]), [1, 2]);
    expect(movingAverage([4, 4, 4, 4]), [4, 4, 4, 4]);
  });

  test('normalizeToRange maps onto 0..1 and survives degenerate input', () {
    const r = ChartRange(0, 200);
    expect(normalizeToRange(0, r), 0);
    expect(normalizeToRange(100, r), 0.5);
    expect(normalizeToRange(200, r), 1);
    expect(normalizeToRange(5, const ChartRange(3, 3)), 0);
    expect(normalizeToRange(double.nan, r), 0);
  });
}
