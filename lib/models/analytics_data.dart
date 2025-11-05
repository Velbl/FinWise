/// Model classes for Analytics data
class AnalyticsData {
  final List<ChartPoint> balanceHistory;
  final double currentBalance;
  final double changeAmount;
  final double changePercentage;
  final double totalIncome;
  final double totalExpenses;
  final double spendingVsIncome;
  final ExpenseCategory biggestExpenseCategory;
  final double goalProgress;
  final double netWorth;
  final List<ChartPoint> netWorthHistory;

  AnalyticsData({
    required this.balanceHistory,
    required this.currentBalance,
    required this.changeAmount,
    required this.changePercentage,
    required this.totalIncome,
    required this.totalExpenses,
    required this.spendingVsIncome,
    required this.biggestExpenseCategory,
    required this.goalProgress,
    required this.netWorth,
    required this.netWorthHistory,
  });

  /// Factory method to create mock data for demo purposes
  factory AnalyticsData.mock() {
    return AnalyticsData(
      balanceHistory: [
        ChartPoint(0, 3200),
        ChartPoint(1, 3800),
        ChartPoint(2, 4200),
        ChartPoint(3, 3900),
        ChartPoint(4, 4500),
        ChartPoint(5, 4800),
        ChartPoint(6, 5043),
      ],
      currentBalance: 5043,
      changeAmount: 1206,
      changePercentage: 31,
      totalIncome: 8500,
      totalExpenses: 3457,
      spendingVsIncome: 3000,
      biggestExpenseCategory: ExpenseCategory('Food', 1299),
      goalProgress: 0.75,
      netWorth: 12430,
      netWorthHistory: [
        ChartPoint(0, 10000),
        ChartPoint(1, 10500),
        ChartPoint(2, 11200),
        ChartPoint(3, 11800),
        ChartPoint(4, 12100),
        ChartPoint(5, 12430),
      ],
    );
  }
}

class ChartPoint {
  final double x;
  final double y;

  ChartPoint(this.x, this.y);
}

class ExpenseCategory {
  final String name;
  final double amount;

  ExpenseCategory(this.name, this.amount);
}

enum TimePeriod {
  oneWeek('1W'),
  oneMonth('1M'),
  sixMonths('6M'),
  oneYear('1Y'),
  all('All');

  final String label;
  const TimePeriod(this.label);
}
