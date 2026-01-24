import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/analytics_data.dart';
import '../providers/finance_data_provider.dart';
import '../services/app_settings_service.dart';
import '../widgets/analytics_chart.dart';
import '../widgets/info_card.dart';
import '../widgets/settings_button.dart';
import 'statistics_page.dart';
import 'net_worth_breakdown_page.dart';
import 'budget_config_page.dart';
import 'portfolio_page.dart';

class AnalyticsPage extends StatefulWidget {
  const AnalyticsPage({super.key});

  @override
  State<AnalyticsPage> createState() => _AnalyticsPageState();
}

// Helper function to format numbers with settings service
String formatNumber(double number) {
  final settings = AppSettingsService();
  return settings.formatCurrency(number);
}

class _AnalyticsPageState extends State<AnalyticsPage> {
  TimePeriod _selectedPeriod = TimePeriod.oneMonth;

  void _onPeriodSelected(TimePeriod period) {
    setState(() {
      _selectedPeriod = period;
    });
  }

  /// Build AnalyticsData from provider data
  AnalyticsData _buildAnalyticsData(FinanceDataProvider provider) {
    if (provider.networthData == null || provider.networthData!.isEmpty) {
      return AnalyticsData.empty();
    }

    var analyticsData = AnalyticsData.fromNetworthData(provider.networthData!);

    // Update with planned data if available
    if (provider.planSavings != null || provider.planLife != null || provider.actualLifeExpenses != null) {
      final goalProgress = provider.planSavings != null && provider.planSavings! > 0
          ? (1.0 - (analyticsData.actualExpenses / provider.planSavings!)).clamp(0.0, 1.0)
          : 0.0;

      analyticsData = AnalyticsData(
        balanceHistory: analyticsData.balanceHistory,
        currentBalance: analyticsData.currentBalance,
        changeAmount: analyticsData.changeAmount,
        changePercentage: analyticsData.changePercentage,
        totalIncome: analyticsData.totalIncome,
        totalExpenses: analyticsData.totalExpenses,
        spendingVsIncome: analyticsData.spendingVsIncome,
        biggestExpenseCategory: analyticsData.biggestExpenseCategory,
        goalProgress: goalProgress,
        netWorth: analyticsData.netWorth,
        netWorthHistory: analyticsData.netWorthHistory,
        currentPeriod: analyticsData.currentPeriod,
        rawData: analyticsData.rawData,
        plannedSavings: provider.planSavings,
        actualExpenses: analyticsData.actualExpenses,
        plannedLife: provider.planLife,
        actualLife: provider.actualLifeExpenses ?? analyticsData.actualLife,
      );
    }

    return analyticsData;
  }

  Widget _buildLoadingScreen() {
    return Container(
      color: const Color(0xFF14161F),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: const Color(0xFF1E2432),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.account_balance_wallet,
                size: 48,
                color: Color(0xFF4ECDC4),
              ),
            ),
            const SizedBox(height: 32),
            const Text(
              'FinWise',
              style: TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Loading your analytics...',
              style: TextStyle(
                color: Color(0xFF9CA3AF),
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 32),
            const SizedBox(
              width: 40,
              height: 40,
              child: CircularProgressIndicator(
                color: Color(0xFF4ECDC4),
                strokeWidth: 3,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final horizontalPadding = screenWidth > 600 ? 40.0 : 16.0;

    return Consumer<FinanceDataProvider>(
      builder: (context, provider, child) {
        final isLoading = provider.isLoadingNetworthData;
        final analyticsData = _buildAnalyticsData(provider);
        final filteredData = analyticsData.filterByPeriod(_selectedPeriod);

        return Container(
          color: const Color(0xFF14161F),
          child: SafeArea(
            bottom: false,
            child: isLoading
                ? _buildLoadingScreen()
                : LayoutBuilder(
                    builder: (context, constraints) {
                      return SingleChildScrollView(
                        padding: EdgeInsets.symmetric(
                            horizontal: horizontalPadding),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 16),
                            _buildHeader(provider),
                            const SizedBox(height: 16),
                            _buildPeriodSelector(),
                            const SizedBox(height: 16),
                            _buildMainChart(constraints.maxHeight, filteredData, analyticsData),
                            const SizedBox(height: 16),
                            _buildInfoCards(filteredData, analyticsData),
                            const SizedBox(height: 12),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(FinanceDataProvider provider) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          'Analytics',
          style: TextStyle(
            color: Colors.white,
            fontSize: 28,
            fontWeight: FontWeight.bold,
          ),
        ),
        Row(
          children: [
            IconButton(
              icon: const Icon(Icons.refresh, color: Colors.white),
              onPressed: () {
                provider.refreshAll();
              },
            ),
            ListenableBuilder(
              listenable: AppSettingsService(),
              builder: (context, child) => const SettingsButton(),
            ),
          ],
        ),
      ],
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

  Widget _buildMainChart(double availableHeight, AnalyticsData filteredData, AnalyticsData analyticsData) {
    final isPositive = filteredData.changeAmount >= 0;
    final changeColor = isPositive ? const Color(0xFF4ECDC4) : const Color(0xFFFF6B6B);

    return ListenableBuilder(
      listenable: AppSettingsService(),
      builder: (context, child) {
        return LayoutBuilder(
      builder: (context, constraints) {
        // Calculate adaptive chart height based on available screen space
        // Reserve space for: header(40) + period(60) + info cards(280) + spacing(80) + bottom nav(90)
        const reservedSpace = 550.0;
        final adaptiveHeight = (availableHeight - reservedSpace).clamp(200.0, 350.0);

        final chartHeight = constraints.maxWidth > 600 ? 250.0 : adaptiveHeight;
        final balanceFontSize = constraints.maxWidth > 600 ? 36.0 : 30.0;

        return GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => StatisticsPage(
                  analyticsData: analyticsData,
                  initialMetric: 'savings',
                  selectedPeriod: _selectedPeriod,
                ),
              ),
            );
          },
          child: Container(
            height: chartHeight,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1E2432),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Stack(
              children: [
                AnalyticsChart(
                  data: filteredData.balanceHistory,
                  lineColor: const Color(0xFF4A9FFF),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        formatNumber(filteredData.currentBalance),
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
                            '${isPositive ? '+' : ''}${formatNumber(filteredData.changeAmount)} ',
                            style: TextStyle(
                              color: changeColor,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            '(${isPositive ? '+' : ''}${filteredData.changePercentage.toStringAsFixed(0)}%)',
                            style: TextStyle(
                              color: changeColor.withValues(alpha: 0.7),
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
          ),
        );
      },
        );
      },
    );
  }

  Widget _buildInfoCards(AnalyticsData filteredData, AnalyticsData analyticsData) {

    return ListenableBuilder(
      listenable: AppSettingsService(),
      builder: (context, child) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final cardHeight = constraints.maxWidth > 600 ? 160.0 : 130.0;
            final cardSpacing = constraints.maxWidth > 600 ? 20.0 : 12.0;

            return Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => NetWorthBreakdownPage(
                            savings: filteredData.currentBalance,
                            portfolio: filteredData.rawData.isNotEmpty
                                ? filteredData.rawData.last.portfolio
                                : 0,
                            assets: filteredData.rawData.isNotEmpty
                                ? filteredData.rawData.last.assets
                                : 0,
                            analyticsData: analyticsData,
                            selectedPeriod: _selectedPeriod,
                          ),
                        ),
                      );
                    },
                    child: InfoCard(
                      title: 'Net Worth Breakdown',
                      height: cardHeight,
                      content: AssetAllocationCard(
                        savings: filteredData.currentBalance,
                        portfolio: filteredData.rawData.isNotEmpty
                            ? filteredData.rawData.last.portfolio
                            : 0,
                        assets: filteredData.rawData.isNotEmpty
                            ? filteredData.rawData.last.assets
                            : 0,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: cardSpacing),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const PortfolioPage(),
                        ),
                      );
                    },
                    child: InfoCard(
                      title: 'Portfolio',
                      height: cardHeight,
                      content: Consumer<FinanceDataProvider>(
                        builder: (context, provider, child) {
                          final portfolioData = provider.portfolioData;
                          // Build portfolio history from networth data
                          final portfolioHistory = filteredData.rawData.isNotEmpty
                              ? filteredData.rawData.asMap().entries.map((entry) {
                                  return ChartPoint(
                                    entry.key.toDouble(),
                                    entry.value.portfolio,
                                    label: entry.value.period,
                                  );
                                }).toList()
                              : null;
                          return PortfolioCard(
                            totalInvested: portfolioData?.summary.totalInvested,
                            totalBalance: portfolioData?.summary.totalBalance,
                            profitPercent: portfolioData?.summary.profitPercent,
                            portfolioHistory: portfolioHistory,
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: cardSpacing),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => BudgetConfigPage(
                            plannedLife: analyticsData.plannedLife,
                            actualLife: analyticsData.actualLife,
                          ),
                        ),
                      );
                      // Data will auto-refresh from provider when returning
                    },
                    child: InfoCard(
                      title: 'Budget',
                      height: cardHeight,
                      content: BudgetCard(
                        plannedLife: analyticsData.plannedLife,
                        actualLife: analyticsData.actualLife,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: cardSpacing),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => StatisticsPage(
                            analyticsData: analyticsData,
                            selectedPeriod: _selectedPeriod,
                          ),
                        ),
                      );
                    },
                    child: InfoCard(
                      title: 'Net Worth Trend',
                      height: cardHeight,
                      content: NetWorthTrendCard(
                        chart: MiniLineChart(
                          data: filteredData.netWorthHistory,
                          lineColor: const Color(0xFF4ECDC4),
                        ),
                        amount: filteredData.netWorth,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
          },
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
              ? const Color(0xFF4ECDC4).withValues(alpha: 0.15)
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
                : Colors.white.withValues(alpha: 0.5),
            fontSize: 14,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
