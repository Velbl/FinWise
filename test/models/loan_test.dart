import 'package:flutter_test/flutter_test.dart';

import 'package:fin_wise/models/loan.dart';
import 'package:fin_wise/models/loan_data.dart';

void main() {
  group('Loan derived values', () {
    Loan makeLoan({
      double principalAmount = 10000,
      double outstandingBalance = 7500,
      double? completedFromExcel,
    }) {
      return Loan(
        id: 'l1',
        name: 'Car loan',
        principalAmount: principalAmount,
        monthlyPayment: 250,
        installment: 250,
        outstandingBalance: outstandingBalance,
        totalPaymentsMade: principalAmount - outstandingBalance,
        completedFromExcel: completedFromExcel,
      );
    }

    test('prefers sheet-computed completion when present', () {
      expect(makeLoan(completedFromExcel: 33.4).completionPercentage, 33);
    });

    test('falls back to principal/outstanding calculation', () {
      expect(makeLoan().completionPercentage, 25);
    });

    test('clamps completion to [0,100]', () {
      expect(makeLoan(completedFromExcel: 140).completionPercentage, 100);
      expect(makeLoan(completedFromExcel: -5).completionPercentage, 0);
    });

    test('reports fully paid when nothing is outstanding', () {
      expect(makeLoan(outstandingBalance: 0).isFullyPaid, isTrue);
      expect(makeLoan(outstandingBalance: 0.01).isFullyPaid, isFalse);
    });

    test('copyWith switches between installment and payoff date', () {
      final byDate = makeLoan().copyWith(
        targetDate: DateTime(2028, 5),
        clearInstallment: true,
      );
      expect(byDate.installment, isNull);
      expect(byDate.targetDate, DateTime(2028, 5));

      final byInstallment =
          byDate.copyWith(installment: 300, clearTargetDate: true);
      expect(byInstallment.installment, 300);
      expect(byInstallment.targetDate, isNull);

      // Null arguments keep the current values.
      expect(byInstallment.copyWith(name: 'x').installment, 300);
    });
  });

  group('Loan term helpers', () {
    test('months to repay round up a partial last installment', () {
      expect(monthsToRepay(1000, 250), 4);
      expect(monthsToRepay(1001, 250), 5);
      expect(monthsToRepay(0, 250), 0);
      expect(monthsToRepay(1000, 0), 0);
    });

    test('months until a payoff month count whole months', () {
      final now = DateTime(2026, 12, 3);
      expect(monthsUntil(DateTime(2027, 12, 1), now: now), 12);
      expect(monthsUntil(DateTime(2026, 12, 1), now: now), 0);
      expect(monthsUntil(DateTime(2025, 1, 1), now: now), 0);
    });
  });

  group('LoanCalculator', () {
    test('matches the standard mortgage formula', () {
      // 100k at 5% over 30 years -> 536.82/month (standard reference value).
      final payment = LoanCalculator.calculateMonthlyPayment(
        loanAmount: 100000,
        annualInterestRate: 5,
        termMonths: 360,
      );

      expect(payment, closeTo(536.82, 0.01));
    });

    test('zero-interest loans divide evenly', () {
      final payment = LoanCalculator.calculateMonthlyPayment(
        loanAmount: 12000,
        annualInterestRate: 0,
        termMonths: 12,
      );

      expect(payment, 1000);
    });

    test('amortization schedule pays the loan down to zero', () {
      final scenario = LoanCalculator.generateAmortizationSchedule(
        scenarioName: 'baseline',
        loanAmount: 10000,
        annualInterestRate: 4,
        termMonths: 24,
      );

      expect(scenario.payments, hasLength(24));
      expect(scenario.payments.last.remainingBalance, closeTo(0, 0.01));

      // Total principal across the schedule equals the loan amount.
      final totalPrincipal =
          scenario.payments.fold<double>(0, (sum, p) => sum + p.principal);
      expect(totalPrincipal, closeTo(10000, 0.01));

      // Interest accrues on a declining balance, so it must shrink.
      expect(
        scenario.payments.first.interest,
        greaterThan(scenario.payments.last.interest),
      );
    });
  });
}
