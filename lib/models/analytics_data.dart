import 'networth_data.dart';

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
  final String? currentPeriod; // e.g., "Jan 2024"
  final List<NetworthData> rawData; // Store raw data for statistics
  final double? plannedSavings; // Planned savings from Plan sheet
  final double actualExpenses; // Actual expenses (life + expenses)
  final double? plannedLife; // Planned Life expenses from Plan sheet
  final double actualLife; // Actual Life expenses from Performance sheet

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
    this.currentPeriod,
    required this.rawData,
    this.plannedSavings,
    required this.actualExpenses,
    this.plannedLife,
    required this.actualLife,
  });

  /// Factory method to create AnalyticsData from NetworthData list
  /// Uses Savings column for balance history
  /// Uses NetWorth column for net worth trend
  /// Uses Life + Expenses for spending vs income value
  factory AnalyticsData.fromNetworthData(List<NetworthData> networthData) {
    if (networthData.isEmpty) {
      return AnalyticsData.empty();
    }

    // Create balance history from Savings column
    final balanceHistory = <ChartPoint>[];
    for (int i = 0; i < networthData.length; i++) {
      balanceHistory.add(ChartPoint(
        i.toDouble(),
        networthData[i].savings,
        label: networthData[i].period,
      ));
    }

    // Create net worth history from NetWorth column
    final netWorthHistory = <ChartPoint>[];
    for (int i = 0; i < networthData.length; i++) {
      netWorthHistory.add(ChartPoint(
        i.toDouble(),
        networthData[i].networth,
        label: networthData[i].period,
      ));
    }

    // Get latest values
    final latestData = networthData.last;
    final currentBalance = latestData.savings;
    final currentNetWorth = latestData.networth;

    // Calculate change in balance (if we have at least 2 data points)
    // Change is calculated from FIRST to LAST data point in the range
    double changeAmount = 0;
    double changePercentage = 0;
    if (networthData.length > 1) {
      final firstBalance = networthData.first.savings;
      changeAmount = currentBalance - firstBalance;
      if (firstBalance > 0) {
        changePercentage = (changeAmount / firstBalance * 100);
      }
    }

    // Calculate spending vs income: Life + Expenses
    final spendingVsIncome = latestData.life + latestData.expenses;

    // Calculate total income and expenses from latest period
    final totalIncome = latestData.incomes;
    final totalExpenses = latestData.expenses + latestData.life;
    final actualExpenses = latestData.expenses + latestData.life;
    final actualLife = latestData.life;

    // Determine biggest expense category (Life vs Expenses)
    final biggestExpenseCategory = latestData.life > latestData.expenses
        ? ExpenseCategory('Life', latestData.life)
        : ExpenseCategory('Expenses', latestData.expenses);

    // Goal progress will be calculated in analytics_page when we have plannedSavings
    // For now, use a placeholder
    const goalProgress = 0.0;

    // Get current period from latest data (format the period string)
    final currentPeriod = latestData.period;

    return AnalyticsData(
      balanceHistory: balanceHistory,
      currentBalance: currentBalance,
      changeAmount: changeAmount,
      changePercentage: changePercentage,
      totalIncome: totalIncome,
      totalExpenses: totalExpenses,
      spendingVsIncome: spendingVsIncome,
      biggestExpenseCategory: biggestExpenseCategory,
      goalProgress: goalProgress,
      netWorth: currentNetWorth,
      netWorthHistory: netWorthHistory,
      currentPeriod: currentPeriod,
      rawData: networthData,
      plannedSavings: null, // Will be set in analytics_page
      actualExpenses: actualExpenses,
      plannedLife: null, // Will be set in analytics_page
      actualLife: actualLife,
    );
  }

  /// Filter raw data based on the selected time period
  /// Returns a new AnalyticsData object with filtered data
  AnalyticsData filterByPeriod(TimePeriod period) {
    if (period == TimePeriod.all || rawData.isEmpty) {
      return this; // Return unchanged if "All" is selected or no data
    }

    final monthsToFilter = period.monthsToFilter;
    if (monthsToFilter == null) {
      return this;
    }

    // Calculate how many data points to keep
    // We need +1 month to calculate the change properly
    // For example, for 1M we need 2 months (current + previous)
    // This gives us the data points needed to show change over the period
    final dataPointsNeeded = monthsToFilter + 1;

    final filteredData = rawData.length <= dataPointsNeeded
        ? rawData
        : rawData.sublist(rawData.length - dataPointsNeeded);

    // Create new AnalyticsData from filtered data
    if (filteredData.isEmpty) {
      return this;
    }

    return AnalyticsData.fromNetworthData(filteredData);
  }

  /// Factory method to create empty data for new users with no history
  factory AnalyticsData.empty() {
    return AnalyticsData(
      balanceHistory: [ChartPoint(0, 0)],
      currentBalance: 0,
      changeAmount: 0,
      changePercentage: 0,
      totalIncome: 0,
      totalExpenses: 0,
      spendingVsIncome: 0,
      biggestExpenseCategory: ExpenseCategory('None', 0),
      goalProgress: 0,
      netWorth: 0,
      netWorthHistory: [ChartPoint(0, 0)],
      currentPeriod: null,
      rawData: [],
      plannedSavings: 0,
      actualExpenses: 0,
      plannedLife: 0,
      actualLife: 0,
    );
  }
}

class ChartPoint {
  final double x;
  final double y;
  final String? label; // Period label (e.g., "Jan 2024")

  ChartPoint(this.x, this.y, {this.label});
}

class ExpenseCategory {
  final String name;
  final double amount;

  ExpenseCategory(this.name, this.amount);
}

enum TimePeriod {
  oneMonth('1M'),
  sixMonths('6M'),
  oneYear('1Y'),
  all('All');

  final String label;
  const TimePeriod(this.label);

  /// Returns the number of months to filter (null means all)
  int? get monthsToFilter {
    switch (this) {
      case TimePeriod.oneMonth:
        return 1;
      case TimePeriod.sixMonths:
        return 6;
      case TimePeriod.oneYear:
        return 12;
      case TimePeriod.all:
        return null;
    }
  }
}
