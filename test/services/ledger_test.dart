import 'package:fin_wise/services/domain/ledger.dart';
import 'package:fin_wise/services/domain/sheet_values.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  LedgerTrade buy(int day, double units, double amount,
          {String holding = 'ETF'}) =>
      LedgerTrade(
          date: DateTime(2026, 1, day),
          holding: holding,
          amount: amount,
          units: units);
  LedgerTrade sell(int day, double units, double proceeds,
          {String holding = 'ETF'}) =>
      LedgerTrade(
          date: DateTime(2026, 1, day),
          holding: holding,
          amount: -proceeds,
          units: -units);

  test('a partial sale uses the oldest lot first', () {
    final result = matchSales([
      buy(1, 10, 100),
      buy(2, 10, 200),
      sell(3, 15, 300),
    ]).single;
    expect(result.lots.map((l) => l.units), [10, 5]);
    // 300 − (100 + 5 × 20)
    expect(result.profit, closeTo(100, 1e-9));
  });

  test('the rest of a lot serves the next sale', () {
    final results = matchSales([
      buy(1, 10, 100),
      sell(2, 4, 60),
      sell(3, 6, 50),
    ]);
    expect(results[0].profit, closeTo(20, 1e-9));
    expect(results[1].profit, closeTo(-10, 1e-9));
  });

  test('ledger order does not matter, dates do', () {
    final result = matchSales([
      sell(5, 5, 100),
      buy(3, 5, 80),
      buy(1, 5, 20),
    ]).single;
    expect(result.profit, closeTo(80, 1e-9));
  });

  test('holdings are independent and case-insensitive', () {
    final results = matchSales([
      buy(1, 1, 10),
      buy(1, 1, 99, holding: 'Other'),
      sell(2, 1, 30, holding: 'etf'),
    ]);
    expect(results.single.profit, closeTo(20, 1e-9));
  });

  test('selling more than was bought has no profit', () {
    final result = matchSales([buy(1, 1, 10), sell(2, 3, 90)]).single;
    expect(result.unmatchedUnits, closeTo(2, 1e-9));
    expect(result.complete, isFalse);
    expect(result.profit, isNull);
  });

  test('a later purchase cannot cover an earlier sale', () {
    expect(matchSales([sell(1, 1, 10), buy(2, 1, 5)]).single.profit, isNull);
  });

  test('a manual withdrawal without units has no profit', () {
    expect(matchSales([buy(1, 0, 100), sell(2, 0, 40)]).single.profit, isNull);
  });

  test('profit column leaves purchases and blank rows empty', () {
    expect(
      realizedProfits([buy(1, 1, 10), null, sell(2, 1, 15)]),
      ['', '', 5.0],
    );
  });

  test('rows round-trip', () {
    final row = LedgerTrade.fromRow([
      dateSerial(DateTime(2026, 5, 4)), 'VOO', -90, -1, 92, 2, //
      'SELL', 12.5, 'usd', 100, 2.2, 'T1',
    ])!;
    expect(row.date, DateTime(2026, 5, 4));
    expect(row.isSale, isTrue);
    expect(row.currency, 'USD');
    expect(row.hasOriginal, isTrue);
    expect(row.mainCells, ['2026-05-04', 'VOO', -90, -1, 92, 2]);
    expect(row.originalCells, ['USD', 100, 2.2, 'T1']);
    expect(LedgerTrade.fromRow(const ['', '']), isNull);
    expect(LedgerTrade.fromRow(const ['2026-01-01', 'A', 5, 1])!.hasOriginal,
        isFalse);
  });

  test('invested history includes earlier, undated and sold amounts', () {
    final byMonth = investedByMonth([
      const MapEntry(null, 5.0),
      MapEntry(DateTime(2025, 1, 10), 100.0),
      MapEntry(DateTime(2025, 3, 2), 50.0),
      MapEntry(DateTime(2025, 3, 31), -30.0),
    ]);
    expect(investedThrough(byMonth, DateTime(2024, 12)), 5);
    expect(investedThrough(byMonth, DateTime(2025, 2)), 105);
    expect(investedThrough(byMonth, DateTime(2025, 3)), 125);
    expect(investedThrough(byMonth, null), 0);
  });
}
