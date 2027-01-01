import 'dart:math' as math;

import 'package:fin_wise/models/loan.dart';
import 'package:fin_wise/services/domain/live_month.dart';
import 'package:fin_wise/services/domain/month_close.dart';
import 'package:fin_wise/services/domain/sheet_values.dart';
import 'package:fin_wise/utils/amount_input.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  loanAccrualTests();
  int serial(int y, int m, [int d = 1]) => dateSerial(DateTime(y, m, d));

  List<dynamic> netWorthRow(int y, int m,
          {double income = 1000,
          double savings = 5000,
          double variable = 0,
          double loans = 300}) =>
      [serial(y, m), income, savings, 2000, 100, 400, variable, 0, loans];

  MonthClosePlan plan({
    List<List<dynamic>>? netWorth,
    List<List<dynamic>>? budget,
    List<List<dynamic>> log = const [],
    List<List<dynamic>>? incomes,
    int capacity = 100,
    int budgetCapacity = 100,
    DateTime? now,
    double? savings,
    double? assets,
  }) =>
      buildMonthClosePlan(
        netWorth: netWorth ?? [netWorthRow(2026, 11)],
        budget: budget ??
            [
              [serial(2026, 11), 1000, 20, 200, 10, 100, 40],
            ],
        log: log,
        incomes: incomes ??
            [
              ['', 'Salary', 1200],
            ],
        netWorthCapacity: capacity,
        budgetCapacity: budgetCapacity,
        now: now ?? DateTime(2026, 12, 5),
        savings: savings,
        assets: assets,
      );

  List<CellBlock> writes(MonthClosePlan p) => monthCloseWrites(
        p,
        netWorthRange: 'NW',
        budgetRange: 'B',
        logRange: 'L',
        incomesRange: 'I',
        netWorthFirstRow1: 2,
      );

  final mixedLog = [
    [serial(2026, 11, 2), 'Food', 'a', 10],
    [serial(2026, 12, 1), 'Food', 'b', 20],
    <dynamic>[],
    [serial(2026, 11, 30), 'Fun', 'c', 5.5],
    [serial(2026, 12, 4), 'Fun', 'd', 7],
  ];

  test('an error cell blocks the close instead of freezing 0', () {
    final row = netWorthRow(2026, 11)..[3] = '#N/A';
    final p = plan(netWorth: [row]);
    expect(p.blocked, MonthCloseBlock.invalidValue);
    expect(p.detail, 'Net Worth D2: "#N/A"');
  });

  test('closing November on 5 December keeps December at the top', () {
    final p = plan(
      netWorth: [netWorthRow(2026, 11, savings: 5000, variable: 15.5)],
      log: mixedLog,
    );
    expect(p.blocked, isNull);
    expect(p.variable, 15.5);
    expect(p.savings, 5000);
    expect(p.deletedEntries, 2);
    expect(p.keptEntries.map((e) => e[2]), ['b', 'd']);

    final log = writes(p).last;
    expect(log.range, 'L');
    expect(log.row, 0);
    expect(log.values.length, 5);
    expect(log.values[0], [serial(2026, 12, 1), 'Food', 'b', 20]);
    expect(log.values[1], [serial(2026, 12, 4), 'Fun', 'd', 7]);
    for (final row in log.values.skip(2)) {
      expect(row, ['', '', '', '']);
    }
  });

  test('the new month starts live, with the configured income', () {
    final p0 = plan(log: mixedLog);
    final blocks = writes(p0);
    expect(blocks[0].values.single, [1000, 4984.5, 2000, 100, 400, 15.5]);
    expect(blocks[1].values.single, [300]);

    final open = blocks[2];
    expect(open.row, 1);
    expect(open.values.single[0], serial(2026, 12));
    expect(open.values.single[1], startsWith('=SUMIFS('));
    expect(open.values.single[1], contains("'Incomes'"));
    expect(p0.nextIncome, 1200);
    expect(open.values.single[2], startsWith('=C2+B3-'));
    expect(open.values.single[4], LiveMonth.assets);

    // Net Worth's own formula cell is rewritten, so a damaged one is healed.
    expect(blocks[4].range, 'NW');
    expect(blocks[4].col, 7);
    expect(blocks[4].values.single, ['=IF(\$A3="","",C3+D3+E3)']);

    expect(blocks[5].range, 'B');
    expect(blocks[5].row, 1);
    expect(blocks[5].values.single, [serial(2026, 12), 1200, 20]);
    expect(blocks[6].values.single, [10]);
    // Without the Budget's first row, its formula cells are left alone.
    expect(blocks.where((b) => b.range == 'B' && b.col == 5), isEmpty);
    final healed = monthCloseWrites(
      p0,
      netWorthRange: 'NW',
      budgetRange: 'B',
      logRange: 'L',
      netWorthFirstRow1: 2,
      budgetFirstRow1: 2,
    ).where((b) => b.range == 'B' && b.col == 5).single;
    expect(healed.values.single.length, 5);
    expect(healed.values.single[1], contains('IF(B3>0,H3/B3*100,0)'));
    expect(healed.values.single[4], contains('B3*I3/100'));
  });

  test('month close keeps recurring incomes and clears the month\'s one-offs',
      () {
    final p = plan(incomes: [
      ['', 'Salary', 1000],
      [serial(2026, 11, 15), 'Bonus', 300],
      <dynamic>[],
      [serial(2026, 12, 3), 'Gift', 50],
      [serial(2026, 10, 1), 'Old', 7],
    ]);
    expect(p.deletedIncomes, 1);
    expect(p.nextIncome, 1050);
    expect(p.keptIncomes.map((e) => e[1]), ['Salary', 'Gift', 'Old']);

    final block = writes(p).firstWhere((b) => b.range == 'I');
    expect(block.values.length, 5);
    expect(block.values[0], ['', 'Salary', 1000]);
    expect(block.values[1], [serial(2026, 12, 3), 'Gift', 50]);
    expect(block.values[3], ['', '', '']);
    expect(block.values[4], ['', '', '']);
  });

  test('entries the sheet could not date still reduce savings', () {
    // Sheet counted only 10 of the 15.5 spent.
    final p = plan(
      netWorth: [netWorthRow(2026, 11, savings: 5000, variable: 10)],
      log: [
        [serial(2026, 11, 2), 'Food', '', 10],
        ['15.11.2026', 'Food', '', 5.5],
      ],
    );
    expect(p.variable, 15.5);
    expect(p.savings, 4994.5);
  });

  test('undated and older entries are kept and reported', () {
    final p = plan(log: [
      ['soon', 'Food', '', 10],
      [serial(2026, 10, 31), 'Food', '', 4],
      [serial(2026, 11, 1), 'Food', '', 1],
    ]);
    expect(p.variable, 1);
    expect(p.undatedEntries, 1);
    expect(p.olderEntries, 1);
    expect(p.keptEntries.length, 2);
  });

  test('a month in progress is locked until it ends', () {
    expect(plan(now: DateTime(2026, 11, 30, 23)).blocked,
        MonthCloseBlock.inProgress);
    expect(plan(now: DateTime(2026, 12)).blocked, isNull);
  });

  test('closing twice is blocked once the new month exists', () {
    final p = plan(netWorth: [netWorthRow(2026, 11), netWorthRow(2026, 12)]);
    expect(p.blocked, MonthCloseBlock.inProgress);
    expect(p.sameOutcome(plan()), isFalse);
  });

  test('overdue months close one at a time', () {
    final log = [
      [serial(2026, 9, 5), 'Food', 'sep', 1],
      [serial(2026, 10, 5), 'Food', 'oct', 2],
      [serial(2026, 11, 5), 'Food', 'nov', 3],
    ];
    final p = plan(
      netWorth: [netWorthRow(2026, 9)],
      budget: const [],
      log: log,
    );
    expect(p.month, DateTime(2026, 9));
    expect(p.variable, 1);
    expect(p.keptEntries.map((e) => e[2]), ['oct', 'nov']);
    expect(p.budgetPercents, [0, 0]);
    expect(p.budgetIndex, 0);
  });

  test('December rolls into January', () {
    final p = plan(
      netWorth: [netWorthRow(2026, 12)],
      now: DateTime(2027, 1, 1),
    );
    expect(p.next, DateTime(2027));
    expect(writes(p)[2].values.single[0], serial(2027, 1));
  });

  test('an existing Budget row is not duplicated', () {
    final p = plan(budget: [
      [serial(2026, 11), 1000, 20, 0, 10, 0, 40],
      ['Dec 2026', 1000, 25, 0, 10, 0, 40],
    ]);
    expect(p.budgetIndex, isNull);
    expect(writes(p).where((b) => b.range == 'B'), isEmpty);
  });

  test('unreadable periods and full tables block the close', () {
    expect(
        plan(netWorth: [
          ['???'],
        ]).blocked,
        MonthCloseBlock.invalidPeriod);
    expect(
        plan(budget: [
          ['x'],
        ]).detail,
        contains('Budget 2'));
    expect(plan(netWorth: const []).blocked, MonthCloseBlock.noMonth);
    expect(plan(capacity: 1).blocked, MonthCloseBlock.tableFull);
    expect(plan(budgetCapacity: 1).blocked, MonthCloseBlock.tableFull);
  });

  test('overrides replace the closing values', () {
    final p = plan(savings: 4321, assets: 50);
    expect(p.savings, 4321);
    expect(p.computedSavings, 5000);
    expect(p.netWorth, 4321 + 2000 + 50);
    expect(writes(p)[0].values.single[3], 50);
    // The new open month nets its assets with a formula.
    expect(writes(p)[2].values.single[4], LiveMonth.assets);
  });

  test('a corrected-savings copy of the plan matches a fresh plan', () {
    final reviewed = plan(log: mixedLog).withSavings(4321);
    expect(plan(log: mixedLog, savings: 4321).sameOutcome(reviewed), isTrue);
    expect(reviewed.savings, 4321);
  });

  test('a new entry after the preview forces another review', () {
    expect(plan(log: mixedLog).sameOutcome(plan(log: mixedLog)), isTrue);
    expect(
        plan(log: mixedLog).sameOutcome(plan(log: [
          ...mixedLog,
          [serial(2026, 11, 9), 'Food', '', 1],
        ])),
        isFalse);
  });

  test('the log text is never turned into a formula', () {
    expect(writes(plan(log: mixedLog)).last.literal, isTrue);
  });

  test('amounts accept a comma or a dot', () {
    expect(parseAmount('12,5'), 12.5);
    expect(parseAmount('1.234,56'), 1234.56);
    expect(parseAmount('1,234.56'), 1234.56);
    expect(parseAmount('-3'), -3);
    expect(parseAmount('abc'), isNull);
    expect(parseAmount(''), isNull);
  });
}

void loanAccrualTests() {
  Loan loan({double? installment, double? rate, double outstanding = 100000}) =>
      Loan(
        id: 'l',
        name: 'Mortgage',
        principalAmount: 120000,
        installment: installment,
        interestRate: rate,
        interestPaid: 50,
        outstandingBalance: outstanding,
        totalPaymentsMade: 20000,
        monthlyPayment: installment ?? 0,
      );

  test('a month splits the installment into interest and principal', () {
    final accruals = buildLoanAccruals([
      loan(installment: 658, rate: 4.5),
      loan(installment: 500),
      loan(rate: 4.5),
    ]);
    expect(accruals, hasLength(1));
    expect(accruals.single.row, 0);
    expect(accruals.single.principalPaid, closeTo(20000 + 658 - 375, 1e-6));
    expect(accruals.single.interestPaid, closeTo(50 + 375, 1e-6));
  });

  test('principal never exceeds what is left or goes negative', () {
    final last =
        loanMonthAccrual(loan(installment: 658, rate: 4.5, outstanding: 100))!;
    expect(last.principal, 100);
    final low = loanMonthAccrual(loan(installment: 100, rate: 4.5))!;
    expect(low.principal, 0);
    expect(loanMonthAccrual(loan(installment: 658, rate: 4.5, outstanding: 0)),
        isNull);
  });

  test('the rate is implied by the installment and the number of months', () {
    // 100000 over 360 months at 4.5% nominal.
    const r = 0.045 / 12;
    final pay = 100000 * r / (1 - math.pow(1 + r, -360));
    expect(impliedAnnualRate(100000, pay, 360), closeTo(4.5, 1e-6));
    expect(impliedAnnualRate(1000, 100, 10), 0);

    final loan = Loan(
      id: 'l',
      name: 'Mortgage',
      principalAmount: 100000,
      installment: pay,
      termMonths: 360,
      outstandingBalance: 100000,
      totalPaymentsMade: 0,
      monthlyPayment: pay,
    );
    expect(loan.effectiveRate, closeTo(4.5, 1e-6));
    final split = loanMonthAccrual(loan)!;
    expect(split.interest, closeTo(375, 1e-4));
    expect(split.principal, closeTo(pay - 375, 1e-4));
    // An entered rate (variable-rate change) wins over the implied one.
    expect(loan.copyWith(interestRate: 6).effectiveRate, 6);
  });

  test('months to repay follow the rate', () {
    expect(monthsToRepay(1000, 100), 10);
    expect(monthsToRepay(1000, 100, ratePercent: 12), 11);
    expect(monthsToRepay(1000, 5, ratePercent: 12), 0);
  });
}
