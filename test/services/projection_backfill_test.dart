import 'package:fin_wise/services/domain/projection_backfill.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  ClosedMonthPortfolio dec(int y, double v) =>
      ClosedMonthPortfolio(DateTime(y, 12), v);
  LedgerAmount buy(int y, int m, double a) =>
      LedgerAmount(DateTime(y, m, 5), a);

  test('fills an ended year from December and the ledger', () {
    final fills = computeActualBackfill(
      rows: const [
        ProjectionActualRow(year: 2025, value: 1000, invested: 900),
        ProjectionActualRow(year: 2026),
        ProjectionActualRow(year: 2027),
      ],
      closedMonths: [dec(2025, 1000), dec(2026, 2400)],
      ledger: [buy(2025, 3, 900), buy(2026, 2, 600), buy(2026, 9, 400)],
      currentYear: 2027,
    );
    expect(fills, hasLength(1));
    final f = fills.single;
    expect(f.year, 2026);
    expect(f.annual, 1000);
    expect(f.invested, 1900);
    expect(f.value, 2400);
    // (2400 - 1000 - 1000) / 1000 = 40 %
    expect(f.returnPct, 40);
  });

  test('never touches filled cells or the current year', () {
    final fills = computeActualBackfill(
      rows: const [
        ProjectionActualRow(year: 2026, annual: 123),
        ProjectionActualRow(year: 2027),
      ],
      closedMonths: [dec(2026, 500)],
      ledger: [buy(2026, 1, 400)],
      currentYear: 2027,
    );
    expect(fills.single.annual, isNull);
    expect(fills.single.value, 500);
    expect(
        computeActualBackfill(
          rows: const [ProjectionActualRow(year: 2026, value: 1)],
          closedMonths: [dec(2026, 500)],
          ledger: const [],
          currentYear: 2027,
        ),
        isEmpty);
  });

  test('skips years without a closed December or without any data', () {
    expect(
      computeActualBackfill(
        rows: const [ProjectionActualRow(year: 2026)],
        closedMonths: [ClosedMonthPortfolio(DateTime(2026, 11), 900)],
        ledger: [buy(2026, 1, 900)],
        currentYear: 2027,
      ),
      isEmpty,
    );
    expect(
      computeActualBackfill(
        rows: const [ProjectionActualRow(year: 2026)],
        closedMonths: [dec(2026, 0)],
        ledger: const [],
        currentYear: 2027,
      ),
      isEmpty,
    );
  });

  test('first year has no previous value: return is 0; chains years', () {
    final fills = computeActualBackfill(
      rows: const [
        ProjectionActualRow(year: 2025),
        ProjectionActualRow(year: 2026),
      ],
      closedMonths: [dec(2025, 1100), dec(2026, 2500)],
      ledger: [buy(2025, 6, 1000), buy(2026, 6, 1000)],
      currentYear: 2027,
    );
    expect(fills.map((f) => f.returnPct), [0, closeTo(36.36, 0.01)]);
    expect(fills.last.invested, 2000);
  });
  group('live row formulas', () {
    test('build the current year from the ledger and live Portfolio', () {
      final f =
          LiveActualFormulas.forYear(year: 2027, row: 5, previousValue: 'N4');
      expect(f.value, startsWith('=\'Portfolio\'!'));
      expect(f.annual, contains('DATE(2027,1,1)'));
      expect(f.annual, contains('DATE(2028,1,1)'));
      expect(f.invested, isNot(contains('DATE(2027,1,1)')));
      expect(f.returnPct, '=IFERROR((N5-N4-K5)/N4*100,0)');
    });

    test('formula cells count as blank so the year end can freeze them', () {
      expect(actualInputCell('=SUM(A1)'), isNull);
      expect(actualInputCell(12.5), 12.5);
      expect(isFormulaCell('=A1'), isTrue);
    });
  });
}
