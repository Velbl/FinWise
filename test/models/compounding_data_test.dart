import 'package:flutter_test/flutter_test.dart';

import 'package:fin_wise/models/compounding_data.dart';

void main() {
  group('CompoundingPlanYear.fromRow', () {
    test('parses a full 12-column row', () {
      final year = CompoundingPlanYear.fromRow([
        '2026',
        'Engineer',
        '30',
        '€60,000',
        '500',
        '6000',
        '2.5%',
        '7%',
        '4.5%',
        '6000',
        '6420',
        '420',
      ]);

      expect(year.calendarYear, 2026);
      expect(year.jobDescription, 'Engineer');
      expect(year.age, 30);
      expect(year.forecastedAnnualGrossSalary, 60000);
      expect(year.monthlyInvestment, 500);
      expect(year.annualInvestment, 6000);
      expect(year.inflationRate, 2.5);
      expect(year.annualInterestRate, 7);
      expect(year.annualROI, 4.5);
      expect(year.invested, 6000);
      expect(year.principalAmount, 6420);
      expect(year.forecastedInterest, 420);
    });

    test('round-trips through toRow with the same column order', () {
      final original = CompoundingPlanYear.fromRow(
        [2026, 'Engineer', 30, 60000, 500, 6000, 2.5, 7, 4.5, 6000, 6420, 420],
      );
      final reparsed = CompoundingPlanYear.fromRow(original.toRow());

      expect(reparsed.calendarYear, original.calendarYear);
      expect(reparsed.monthlyInvestment, original.monthlyInvestment);
      expect(reparsed.forecastedInterest, original.forecastedInterest);
    });

    test('defaults missing cells to zero/empty', () {
      final year = CompoundingPlanYear.fromRow(['2026']);

      expect(year.calendarYear, 2026);
      expect(year.jobDescription, '');
      expect(year.monthlyInvestment, 0);
    });
  });

  group('CompoundingPerformanceYear.fromRow', () {
    test('parses a full 15-column row', () {
      final year = CompoundingPerformanceYear.fromRow([
        '2025',
        'Engineer',
        '29',
        '55000',
        '5000',
        '3%',
        '8%',
        '5%',
        '400',
        '388',
        '5000',
        '5400',
        '400',
        '388',
        '8%',
      ]);

      expect(year.calendarYear, 2025);
      expect(year.annualInvestment, 5000);
      expect(year.annualInterestNominal, 400);
      expect(year.totalInvested, 5000);
      expect(year.totalPrincipalAmount, 5400);
      expect(year.totalROI, 8);
    });

    test("parses split-year labels like \"23'-24'\"", () {
      final year = CompoundingPerformanceYear.fromRow(["23'-24'"]);

      // Characterization: the parser's doc comment promises the end year
      // (2024), but the separator regex doesn't match "'-" and the
      // fallback picks the first two digits. Revisit during migration.
      expect(year.calendarYear, 2023);
      expect(year.yearLabel, "23'-24'");
    });

    test('expands two-digit years to 20xx', () {
      expect(CompoundingPerformanceYear.fromRow(['26']).calendarYear, 2026);
    });
  });
}
