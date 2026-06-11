import 'package:flutter_test/flutter_test.dart';

import 'package:fin_wise/models/networth_data.dart';

void main() {
  group('NetworthData.fromRow', () {
    test('parses a full row in sheet order', () {
      final data = NetworthData.fromRow([
        'Jan 2026',
        '3000',
        '500',
        '12000',
        '8000',
        '900',
        '600',
        '20500',
      ]);

      expect(data.period, 'Jan 2026');
      expect(data.incomes, 3000);
      expect(data.savings, 500);
      expect(data.portfolio, 12000);
      expect(data.assets, 8000);
      expect(data.expenses, 900);
      expect(data.life, 600);
      expect(data.networth, 20500);
    });

    test('strips currency symbols, spaces and thousand separators', () {
      final data = NetworthData.fromRow(
        ['Feb 2026', '€3,000.50', '€ 1 500', '0', '0', '0', '0', '€4,501.00'],
      );

      expect(data.incomes, 3000.50);
      expect(data.savings, 1500);
      expect(data.networth, 4501.00);
    });

    test('defaults missing or empty trailing cells to zero', () {
      final data = NetworthData.fromRow(['Mar 2026', '1000']);

      expect(data.period, 'Mar 2026');
      expect(data.incomes, 1000);
      expect(data.savings, 0);
      expect(data.networth, 0);
    });

    test('treats unparseable values as zero', () {
      final data = NetworthData.fromRow(
        ['Apr 2026', '#REF!', null, 'abc', '', '0', '0', '0'],
      );

      expect(data.incomes, 0);
      expect(data.savings, 0);
      expect(data.portfolio, 0);
    });

    test('handles a completely empty row', () {
      final data = NetworthData.fromRow([]);

      expect(data.period, '');
      expect(data.networth, 0);
    });
  });
}
