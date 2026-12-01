import 'package:fin_wise/services/domain/live_month.dart';
import 'package:fin_wise/services/domain/sheet_values.dart';
import 'package:fin_wise/services/domain/upgrade_plan.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  UpgradePlan plan({
    required List<List<dynamic>> netWorth,
    List<List<dynamic>> budget = const [],
    List<List<dynamic>> fixed = const [],
    List<List<dynamic>> log = const [],
    List<List<dynamic>> contributions = const [],
    double loans = 0,
  }) =>
      buildUpgradePlan(
        netWorth: netWorth,
        budget: budget,
        fixedExpenses: fixed,
        spendingLog: log,
        contributions: contributions,
        loansOutstanding: loans,
        now: DateTime(2026, 12, 5),
      );

  group('parsePeriod', () {
    test('reads every style older sheets contain', () {
      final december = DateTime(2025, 12);
      for (final value in [
        'Dec 2025',
        'December 2025',
        'Dec 1, 2025',
        'Dec 15, 2025',
        '2025-12',
        '2025-12-01',
        '01.12.2025',
        'dec 2025',
        dateSerial(december),
      ]) {
        expect(parsePeriod(value), december, reason: '$value');
      }
      expect(parsePeriod('avg 2025'), DateTime(2025, 8));
    });

    test('rejects text that is not a month', () {
      for (final value in ['', 'Total', '2025-13', 'Foo 2025', 5]) {
        expect(parsePeriod(value), isNull, reason: '$value');
      }
    });
  });

  test('a single month keeps its savings through the opening balance', () {
    final result = plan(
      netWorth: [
        ['Dec 2026', 1000, 5000, 0, 200, 0, 0],
      ],
      fixed: [
        ['Rent', 300],
        [LiveMonth.goalContributionsRow, 100],
      ],
      log: [
        ['2026-12-02', 'Food', '', 50],
        ['2026-11-30', 'Food', '', 999],
      ],
      contributions: [
        ['2026-12-01', 'ETF', 200],
      ],
    );
    expect(result.errors, isEmpty);
    // 1000 − 300 (goals excluded) − 50 − 200 = 450 of flow so far.
    expect(result.openingSavings, 4550);
    expect(result.savingsCorrection, 0);
    expect(result.openRow, 2);
    expect(result.fixedCategories, ['Rent']);
    expect(result.newBudgetPercents, [0, 0, 0]);
  });

  test('later months keep their savings through a correction', () {
    final result = plan(
      netWorth: [
        ['Nov 2026', 900, 4000, 0, 0, 0, 0],
        ['Dec 2026', 1000, 4000, 0, 0, 0, 0],
      ],
      budget: [
        ['Nov 2026', 900, 20, 180, 10, 90, 30],
      ],
      loans: 700,
    );
    expect(result.savingsCorrection, -1000);
    expect(result.openingSavings, 0);
    expect(result.closedLoans, [700]);
    expect(result.newBudgetPercents, [20, 10, 30]);
    expect(LiveMonth.savings(3, correction: -1000), endsWith('-1000.00'));
  });

  test('unreadable or repeated periods stop the upgrade', () {
    expect(
      plan(netWorth: [
        ['Nov 2026'],
        ['???'],
      ]).errors.single,
      contains('Net Worth row 3'),
    );
    expect(
      plan(netWorth: [
        ['Dec 2026'],
        ['Dec 2026'],
      ]).errors.single,
      contains('not after'),
    );
    expect(
      plan(netWorth: [
        ['Dec 2026'],
      ], budget: [
        ['x'],
      ]).errors.single,
      contains('Budget row 2'),
    );
  });

  test('an interrupted run keeps the loans it already froze', () {
    final result = plan(
      netWorth: [
        ['Nov 2026', 0, 0, 0, 0, 0, 0, 0, 650],
        ['Dec 2026', 0, 0, 0, 0, 0, 0, 0, 700],
      ],
      loans: 700,
    );
    expect(result.closedLoans, [650]);
  });

  test('an empty sheet starts with the current month', () {
    final result = plan(netWorth: []);
    expect(result.netWorthPeriods, [DateTime(2026, 12)]);
    expect(result.openRow, 2);
  });

  test('first-row savings start from the opening balance', () {
    expect(LiveMonth.savings(2), startsWith("='Settings'!\$E\$4+B2-"));
    expect(LiveMonth.savings(3), startsWith('=C2+B3-'));
  });
}
