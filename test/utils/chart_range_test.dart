import 'package:fin_wise/utils/chart_range.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('keeps full range without outliers', () {
    final r = robustRange([10, 11, 12, 13, 14, 15, 16, 17, 18]);
    expect(r.clipped, false);
    expect(r.max, greaterThanOrEqualTo(18));
  });

  test('clips a huge peak', () {
    final r = robustRange([10, 11, 12, 13, 14, 15, 16, 17, 10000]);
    expect(r.clipped, true);
    expect(r.max, lessThan(100));
  });

  test('handles empty and constant data', () {
    expect(robustRange([]).max, greaterThan(robustRange([]).min));
    final c = robustRange([5, 5, 5, 5, 5, 5, 5, 5]);
    expect(c.max, greaterThan(c.min));
  });
}
