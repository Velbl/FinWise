import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/analytics_data.dart';
import '../services/google_sheets_service.dart';
import '../services/app_settings_service.dart';
import '../widgets/analytics_chart.dart';
import '../widgets/info_card.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/settings_button.dart';
import 'statistics_page.dart';
import 'incomes_page.dart';
import 'expenses_page.dart';
import 'goals_page.dart';
import 'portfolio_page.dart';
import 'net_worth_breakdown_page.dart';
import 'budget_config_page.dart';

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
  late AnalyticsData _analyticsData;
  final GoogleSheetsService _sheetsService = GoogleSheetsService();
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _analyticsData = AnalyticsData.mock();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final networthData = await _sheetsService.fetchNetworthData();

      if (networthData != null && networthData.isNotEmpty) {
        // Fetch planned data from Plan sheet
        final plannedSavings = await _sheetsService.fetchLatestPlanSavings();
        final plannedLife = await _sheetsService.fetchLatestPlanLife();

        // Fetch actual Life expenses from Finances sheet Life Expenses table
        final actualLife = await _sheetsService.fetchActualLifeExpenses();

        // Create analytics data
        var analyticsData = AnalyticsData.fromNetworthData(networthData);

        // Update with planned data if available
        if (plannedSavings != null || plannedLife != null || actualLife != null) {
          // Calculate goal progress: if actualExpenses <= plannedSavings, goal is achieved
          // Progress = 1.0 - (actualExpenses / plannedSavings)
          // If actualExpenses == plannedSavings → 0%
          // If actualExpenses < plannedSavings → positive %
          // If actualExpenses > plannedSavings → negative % (clamped to 0)
          final goalProgress = plannedSavings != null && plannedSavings > 0
              ? (1.0 - (analyticsData.actualExpenses / plannedSavings)).clamp(0.0, 1.0)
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
            plannedSavings: plannedSavings,
            actualExpenses: analyticsData.actualExpenses,
            plannedLife: plannedLife,
            actualLife: actualLife ?? analyticsData.actualLife, // Use fetched value or fallback
          );
        }

        setState(() {
          _analyticsData = analyticsData;
          _isLoading = false;
        });
      } else {
        setState(() {
          _errorMessage = 'No data found in FinWise spreadsheet';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error loading data: $e';
        _isLoading = false;
      });
    }
  }

  void _onPeriodSelected(TimePeriod period) {
    setState(() {
      _selectedPeriod = period;
    });
  }

  /// Get filtered analytics data based on selected time period
  AnalyticsData get _filteredAnalyticsData {
    return _analyticsData.filterByPeriod(_selectedPeriod);
  }

  void _onNavBarTap(int index) async {
    // Handle navigation to other pages
    if (index == 0) {
      // Incomes
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const IncomesPage()),
      );
      // Reload data when returning from Incomes page
      _loadData();
    } else if (index == 1) {
      // Expenses
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const ExpensesPage()),
      );
      // Reload data when returning from Expenses page
      _loadData();
    } else if (index == 2) {
      // Analytics - already on this page
      return;
    } else if (index == 3) {
      // Goals
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const GoalsPage()),
      );
      // Reload data when returning from Goals page
      _loadData();
    } else if (index == 4) {
      // Portfolio
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const PortfolioPage()),
      );
      // Reload data when returning from Portfolio page
      _loadData();
    }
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
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFF4ECDC4),
                      ),
                    )
                  : _errorMessage != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24.0),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.error_outline,
                                  color: Color(0xFFFF6B6B),
                                  size: 64,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  _errorMessage!,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 24),
                                ElevatedButton(
                                  onPressed: _loadData,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF4ECDC4),
                                    foregroundColor: Colors.white,
                                  ),
                                  child: const Text('Retry'),
                                ),
                              ],
                            ),
                          ),
                        )
                      : LayoutBuilder(
                          builder: (context, constraints) {
                            return SingleChildScrollView(
                              padding: EdgeInsets.symmetric(
                                  horizontal: horizontalPadding),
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
        ListenableBuilder(
          listenable: AppSettingsService(),
          builder: (context, child) => const SettingsButton(),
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

  Widget _buildMainChart(double availableHeight) {
    final filteredData = _filteredAnalyticsData;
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
                  analyticsData: _analyticsData,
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

  Widget _buildInfoCards() {
    final filteredData = _filteredAnalyticsData;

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
                            analyticsData: _analyticsData,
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
                  child: InfoCard(
                    title: 'Portfolio',
                    height: cardHeight,
                    content: const PortfolioCard(),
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
                            plannedLife: _analyticsData.plannedLife,
                            actualLife: _analyticsData.actualLife,
                          ),
                        ),
                      );
                      // Reload data when returning from Budget config page
                      _loadData();
                    },
                    child: InfoCard(
                      title: 'Budget',
                      height: cardHeight,
                      content: BudgetCard(
                        plannedLife: _analyticsData.plannedLife,
                        actualLife: _analyticsData.actualLife,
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
                            analyticsData: _analyticsData,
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
