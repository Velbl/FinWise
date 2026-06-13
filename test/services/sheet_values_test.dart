import 'package:fin_wise/services/domain/sheet_values.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('asDouble', () {
    test('passes through numbers', () {
      expect(asDouble(1234.56), 1234.56);
      expect(asDouble(7), 7.0);
    });

    test('strips currency/percent formatting from strings', () {
      expect(asDouble('1,234.56 €'), 1234.56);
      expect(asDouble('12.5%'), 12.5);
      expect(asDouble(r'$99'), 99.0);
    });

    test('returns null for blanks and junk', () {
      expect(asDouble(null), isNull);
      expect(asDouble(''), isNull);
      expect(asDouble('n/a'), isNull);
    });
  });

  group('asDate', () {
    test('converts Sheets serial numbers (epoch 1899-12-30)', () {
      expect(asDate(1), DateTime(1899, 12, 31));
      expect(asDate(45000), DateTime(2023, 3, 15));
    });

    test('parses ISO and dd/MM/yyyy strings', () {
      expect(asDate('2026-06-12'), DateTime(2026, 6, 12));
      expect(asDate('12/06/2026'), DateTime(2026, 6, 12));
      expect(asDate('12.06.2026'), DateTime(2026, 6, 12));
    });

    test('returns null when unparseable', () {
      expect(asDate(''), isNull);
      expect(asDate('soon'), isNull);
    });
  });

  group('dateOut', () {
    test('emits zero-padded ISO dates', () {
      expect(dateOut(DateTime(2026, 6, 5)), '2026-06-05');
      expect(dateOut(DateTime(2026, 11, 30)), '2026-11-30');
    });

    test('round-trips through asDate', () {
      final date = DateTime(2025, 1, 31);
      expect(asDate(dateOut(date)), date);
    });
  });

  group('colLetter', () {
    test('single letters', () {
      expect(colLetter(0), 'A');
      expect(colLetter(15), 'P');
      expect(colLetter(25), 'Z');
    });

    test('double letters past Z', () {
      expect(colLetter(26), 'AA');
      expect(colLetter(27), 'AB');
    });
  });

  group('periodLabel', () {
    test('converts date serials to "MMM d, yyyy"', () {
      // 45992 == 2025-12-01 in Sheets serial days.
      final serial =
          DateTime(2025, 12, 1).difference(DateTime(1899, 12, 30)).inDays;
      expect(periodLabel(serial), 'Dec 1, 2025');
    });

    test('passes text periods through unchanged', () {
      expect(periodLabel('Dec 1, 2025'), 'Dec 1, 2025');
      expect(periodLabel('2024-01'), '2024-01');
    });

    test('does not treat plain years or small numbers as serials', () {
      expect(periodLabel(2024), '2024');
      expect(periodLabel(''), '');
    });
  });

  group('rowIsEmpty', () {
    test('empty list and blank first cell are empty', () {
      expect(rowIsEmpty([]), isTrue);
      expect(rowIsEmpty(['']), isTrue);
      expect(rowIsEmpty([' ', 42]), isTrue);
    });

    test('first cell with content is not empty', () {
      expect(rowIsEmpty(['Jan 2026']), isFalse);
      expect(rowIsEmpty([0]), isFalse);
    });
  });
}
