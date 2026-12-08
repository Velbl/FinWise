import 'package:fin_wise/models/spending_entry.dart';
import 'package:fin_wise/services/domain/sheet_values.dart';
import 'package:fin_wise/services/domain/spending_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final day = DateTime(2026, 12, 3);
  List<dynamic> row(String category, double amount, [String note = '']) =>
      [dateSerial(day), category, note, amount];
  SpendingEntry entry(String category, double amount, int offset) =>
      SpendingEntry(
        date: day,
        category: category,
        description: '',
        amount: amount,
        rowOffset: offset,
      );

  group('freeLogRows', () {
    test('fills holes before the end', () {
      final rows = [
        row('Food', 1),
        <dynamic>[],
        row('Fun', 2),
        ['', '', '', ''],
      ];
      expect(freeLogRows(rows, 10, 1), [1]);
      expect(freeLogRows(rows, 10, 3), [1, 3, 4]);
    });

    test('a partly filled row is not free', () {
      expect(
          freeLogRows([
            ['', '', 'note only', ''],
          ], 5, 1),
          [1]);
    });

    test('a full log has no room', () {
      expect(freeLogRows([row('a', 1), row('b', 2)], 2, 1), isNull);
      expect(freeLogRows([row('a', 1)], 2, 2), isNull);
    });
  });

  group('entry order', () {
    SpendingEntry at(DateTime d, int offset, [String name = 'x']) =>
        SpendingEntry(
            date: d,
            category: 'c',
            description: name,
            amount: 1,
            rowOffset: offset);

    test('newest first, same day by row, not by name', () {
      final list = [
        at(day, 0, 'Apple'),
        at(DateTime(2026, 12, 4), 1),
        at(day, 2, 'Zebra'),
        at(day, 1, 'Mango'),
      ]..sort(compareNewestFirst);
      expect(list.map((e) => e.rowOffset), [1, 2, 1, 0]);
      expect(list[1].description, 'Zebra');
    });

    test('oldest first reverses the tie-break', () {
      final list = [at(day, 2), at(day, 0), at(day, 1)]
        ..sort(compareOldestFirst);
      expect(list.map((e) => e.rowOffset), [0, 1, 2]);
    });
  });

  group('findLogEntry', () {
    test('uses the remembered row when it still matches', () {
      final rows = [row('Food', 5), row('Food', 5)];
      expect(findLogEntry(rows, entry('Food', 5, 1)), 1);
    });

    test('finds an entry that moved', () {
      final rows = [row('Food', 5), row('Fun', 7)];
      expect(findLogEntry(rows, entry('Food', 5, 1)), 0);
    });

    test('never returns a different entry', () {
      final rows = [row('Food', 5), row('Food', 5, 'lunch')];
      expect(findLogEntry(rows, entry('Food', 6, 0)), -1);
      expect(findLogEntry(rows, entry('Fun', 5, 0)), -1);
      expect(findLogEntry(const [], entry('Food', 5, 3)), -1);
    });
  });

  test('serials keep their calendar day across DST changes', () {
    for (final date in [
      DateTime(2026, 3, 29),
      DateTime(2026, 7, 1),
      DateTime(2026, 10, 25),
      DateTime(2026, 12, 31),
    ]) {
      expect(asDate(dateSerial(date)), date);
    }
  });

  test('pre-filled formula rows do not hide the first free row', () {
    expect(
        firstFreeIndex([
          ['a', 1],
          ['', '', 'formula'],
          ['', '', 'formula'],
        ]),
        1);
  });
}
