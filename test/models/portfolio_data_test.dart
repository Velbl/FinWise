import 'package:flutter_test/flutter_test.dart';

import 'package:fin_wise/models/portfolio_data.dart';

void main() {
  group('PortfolioInvestment.fromRow', () {
    test('parses name and balance', () {
      final inv = PortfolioInvestment.fromRow(['S&P 500', '€12,345.67']);

      expect(inv.name, 'S&P 500');
      expect(inv.balance, 12345.67);
    });

    test('defaults balance to zero when missing or unparseable', () {
      expect(PortfolioInvestment.fromRow(['Gold']).balance, 0);
      expect(PortfolioInvestment.fromRow(['Gold', 'n/a']).balance, 0);
    });

    test('throws on an empty row', () {
      expect(() => PortfolioInvestment.fromRow([]), throwsException);
    });

    test('throws on an empty name', () {
      expect(() => PortfolioInvestment.fromRow(['  ', '100']), throwsException);
    });
  });

  group('PortfolioSummary.fromRow', () {
    test('reads totals from columns C-E of the first data row', () {
      final summary = PortfolioSummary.fromRow(
        ['S&P 500', '12000', '€10,000', '€12,500', '25.0%'],
      );

      expect(summary.totalInvested, 10000);
      expect(summary.totalBalance, 12500);
      expect(summary.profitPercent, 25.0);
      expect(summary.absoluteProfit, 2500);
      expect(summary.isPositive, isTrue);
    });

    test('parses profit percent with a comma decimal separator', () {
      // Unlike the amount columns, the profit column treats ',' as a
      // decimal separator (European locale).
      final summary =
          PortfolioSummary.fromRow(['x', '0', '100', '120', '20,5%']);

      expect(summary.profitPercent, 20.5);
    });

    test('defaults to zeros on a short row', () {
      final summary = PortfolioSummary.fromRow(['Only name']);

      expect(summary.totalInvested, 0);
      expect(summary.totalBalance, 0);
      expect(summary.profitPercent, 0);
      expect(summary.isPositive, isFalse);
    });
  });
}
