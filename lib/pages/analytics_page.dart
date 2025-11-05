import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/analytics_data.dart';
import '../widgets/analytics_chart.dart';
import '../widgets/info_card.dart';
import '../widgets/bottom_nav_bar.dart';

class AnalyticsPage extends StatefulWidget {
  const AnalyticsPage({super.key});

  @override
  State<AnalyticsPage> createState() => _AnalyticsPageState();
}

// Helper function to format numbers with dot separators
String formatNumber(double number) {
  final formatter = NumberFormat('#,##0', 'de_DE');
  return formatter.format(number);
}

class _AnalyticsPageState extends State<AnalyticsPage> {
  TimePeriod _selectedPeriod = TimePeriod.oneMonth;
  late AnalyticsData _analyticsData;

  @override
  void initState() {
    super.initState();
    _analyticsData = AnalyticsData.mock();
  }

  void _onPeriodSelected(TimePeriod period) {
    setState(() {
      _selectedPeriod = period;
      // In a real app, you would fetch new data based on the selected period
    });
  }

  void _onNavBarTap(int index) {
    // Handle navigation to other pages
    // In a real app, you would use Navigator or a state management solution
    debugPrint('Navigation to index: $index');
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final horizontalPadding = screenWidth > 600 ? 40.0 : 16.0;

    return Scaffold(
      backgroundColor: const Color(0xFF14161F),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 16),
                        _buildHeader(),
                        const SizedBox(height: 16),
                        _buildPeriodSelector(),
                        const SizedBox(height: 16),
                        _buildMainChart(constraints.maxHeight),
                        const SizedBox(height: 16),
                        _buildInfoCards(),
                        const SizedBox(height: 12),
                      ],
                    ),
                  );
                },
              ),
            ),
            BottomNavBar(
              currentIndex: 2, // Analytics tab
              onTap: _onNavBarTap,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return const Text(
      'Analytics',
      style: TextStyle(
        color: Colors.white,
        fontSize: 28,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildPeriodSelector() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: TimePeriod.values.map((period) {
        final isSelected = period == _selectedPeriod;
        return _PeriodButton(
          label: period.label,
          isSelected: isSelected,
          onTap: () => _onPeriodSelected(period),
        );
      }).toList(),
    );
  }

  Widget _buildMainChart(double availableHeight) {
    final isPositive = _analyticsData.changeAmount >= 0;
    final changeColor = isPositive ? const Color(0xFF4ECDC4) : const Color(0xFFFF6B6B);

    return LayoutBuilder(
      builder: (context, constraints) {
        // Calculate adaptive chart height based on available screen space
        // Reserve space for: header(40) + period(60) + info cards(280) + spacing(80) + bottom nav(90)
        final reservedSpace = 550.0;
        final adaptiveHeight = (availableHeight - reservedSpace).clamp(200.0, 350.0);

        final chartHeight = constraints.maxWidth > 600 ? 250.0 : adaptiveHeight;
        final balanceFontSize = constraints.maxWidth > 600 ? 36.0 : 30.0;

        return Container(
          height: chartHeight,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF1E2432),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Stack(
            children: [
              AnalyticsChart(
                data: _analyticsData.balanceHistory,
                lineColor: const Color(0xFF4A9FFF),
              ),
              Positioned(
                top: 0,
                left: 0,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '€${formatNumber(_analyticsData.currentBalance)}',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: balanceFontSize,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          '${isPositive ? '+' : ''}€${formatNumber(_analyticsData.changeAmount)} ',
                          style: TextStyle(
                            color: changeColor,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          '(${isPositive ? '+' : ''}${_analyticsData.changePercentage.toStringAsFixed(0)}%)',
                          style: TextStyle(
                            color: changeColor.withOpacity(0.7),
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInfoCards() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardHeight = constraints.maxWidth > 600 ? 160.0 : 130.0;
        final cardSpacing = constraints.maxWidth > 600 ? 20.0 : 12.0;

        return Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: InfoCard(
                    title: 'Spending vs Income',
                    height: cardHeight,
                    content: SpendingVsIncomeCard(
                      amount: _analyticsData.spendingVsIncome,
                    ),
                  ),
                ),
                SizedBox(width: cardSpacing),
                Expanded(
                  child: InfoCard(
                    title: 'Biggest Expense Category',
                    height: cardHeight,
                    content: BiggestExpenseCard(
                      category: _analyticsData.biggestExpenseCategory.name,
                      amount: _analyticsData.biggestExpenseCategory.amount,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: cardSpacing),
            Row(
              children: [
                Expanded(
                  child: InfoCard(
                    title: 'Goal Progress',
                    height: cardHeight,
                    content: GoalProgressCard(
                      progress: _analyticsData.goalProgress,
                    ),
                  ),
                ),
                SizedBox(width: cardSpacing),
                Expanded(
                  child: InfoCard(
                    title: 'Net Worth Trend',
                    height: cardHeight,
                    content: NetWorthTrendCard(
                      chart: MiniLineChart(
                        data: _analyticsData.netWorthHistory,
                        lineColor: const Color(0xFF4A9FFF),
                      ),
                      amount: _analyticsData.netWorth,
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _PeriodButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _PeriodButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF4ECDC4).withOpacity(0.15)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: isSelected
              ? Border.all(color: const Color(0xFF4ECDC4), width: 1)
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected
                ? const Color(0xFF4ECDC4)
                : Colors.white.withOpacity(0.5),
            fontSize: 14,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
