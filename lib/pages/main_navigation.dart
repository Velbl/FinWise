import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/analytics_data.dart';
import '../providers/finance_data_provider.dart';
import 'analytics_page.dart';
import 'budget_config_page.dart';
import 'compounding_page.dart';
import 'fixed_expenses_config_page.dart';
import 'goals_page.dart';
import 'life_expenses_page.dart';
import 'loans_page.dart';
import 'portfolio_page.dart';
import 'segmented_domain_page.dart';
import 'statistics_page.dart';

/// Main navigation container using IndexedStack for instant page switching
/// Eliminates redundant data loading by keeping all pages alive
class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0; // Start on Home (dashboard)
  bool _isInitialized = false;

  // Tab indices — mirror the v2026.3 sheet domains
  static const int _homeIndex = 0;
  static const int _spendingIndex = 1;
  static const int _budgetIndex = 2;
  static const int _goalsIndex = 3;
  static const int _investIndex = 4;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  /// Load initial data when the navigation container is first created
  Future<void> _loadInitialData() async {
    final provider = Provider.of<FinanceDataProvider>(context, listen: false);

    try {
      // Load all data on first launch in parallel
      // This includes data for sub-pages to make them load instantly
      await Future.wait([
        provider.loadAnalyticsData(),
        provider.loadFixedExpenses(),
        provider.loadLifeExpensesTable(), // Preload for Life Expenses page
        provider.loadBudgetPlan(), // Preload for Budget page
        provider.loadGoals(),
        provider.loadLoans(), // Preload for Loans page
        provider.loadPortfolio(),
      ]).timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          debugPrint('Initial data loading timed out after 30 seconds');
          throw TimeoutException('Data loading took too long');
        },
      );
    } catch (e) {
      debugPrint('Error loading initial data: $e');
      // Show error to user
      if (mounted) {
        final errorMsg = e.toString();
        final displayMsg =
            errorMsg.length > 50 ? '${errorMsg.substring(0, 50)}...' : errorMsg;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Some data failed to load: $displayMsg'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'Retry',
              textColor: Colors.white,
              onPressed: _loadInitialData,
            ),
          ),
        );
      }
    } finally {
      // ALWAYS set initialized to true, even if loading failed
      // This prevents infinite loading screen
      if (mounted) {
        setState(() {
          _isInitialized = true;
        });
      }
    }
  }

  /// Reload all data (called when user taps reload button)
  Future<void> _reloadData() async {
    setState(() {
      _isInitialized = false; // Show loading screen
    });

    final provider = Provider.of<FinanceDataProvider>(context, listen: false);

    try {
      // Force refresh all data
      await Future.wait([
        provider.loadAnalyticsData(forceRefresh: true),
        provider.loadFixedExpenses(forceRefresh: true),
        provider.loadLifeExpensesTable(forceRefresh: true),
        provider.loadBudgetPlan(forceRefresh: true),
        provider.loadGoals(forceRefresh: true),
        provider.loadLoans(forceRefresh: true),
        provider.loadPortfolio(forceRefresh: true),
      ]);

      setState(() {
        _isInitialized = true;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Data refreshed successfully'),
            backgroundColor: Color(0xFF4ECDC4),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error reloading data: $e');
      setState(() {
        _isInitialized = true;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to refresh data: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          const Color(0xFF14161F), // Fix white space above bottom nav
      body: !_isInitialized
          ? _buildLoadingScreen()
          : IndexedStack(
              index: _currentIndex,
              children: [
                const AnalyticsPage(), // 0 Home (dashboard)
                _buildSpendingTab(), // 1 Spending
                _buildBudgetTab(), // 2 Budget
                _buildGoalsTab(), // 3 Goals
                _buildInvestTab(), // 4 Invest
              ],
            ),
      bottomNavigationBar: _buildBottomNavBar(),
    );
  }

  // ----- Domain tabs (two co-equal peer views behind a segmented toggle) -----
  //
  // Keys are stored once so each segment's State (and its SegmentActionHost
  // actions) survives tab switches and stays resolvable by the container.
  final _spendingLogKey = GlobalKey();
  final _fixedKey = GlobalKey();
  final _budgetPlanKey = GlobalKey();
  final _goalsKey = GlobalKey();
  final _loansKey = GlobalKey();
  final _portfolioKey = GlobalKey();

  Widget _buildSpendingTab() {
    return SegmentedDomainPage(
      leftLabel: 'Spending',
      leftIcon: Icons.receipt_long,
      left: LifeExpensesPage(key: _spendingLogKey, embedded: true),
      leftKey: _spendingLogKey,
      rightLabel: 'Fixed',
      rightIcon: Icons.event_repeat,
      right: FixedExpensesConfigPage(key: _fixedKey, embedded: true),
      rightKey: _fixedKey,
    );
  }

  Widget _buildBudgetTab() {
    // Both peers need provider-loaded data; it is ready by the time the
    // IndexedStack first builds (gated by _isInitialized). Re-read on each
    // build so values stay current; State is preserved across tab switches.
    final provider = context.read<FinanceDataProvider>();
    final networth = provider.networthData ?? const [];
    final analyticsData = AnalyticsData.fromNetworthData(networth);
    final actualLife = provider.actualLifeExpenses ?? 0.0;

    return SegmentedDomainPage(
      leftLabel: 'Plan',
      leftIcon: Icons.tune,
      left: BudgetConfigPage(
          key: _budgetPlanKey, embedded: true, actualLife: actualLife),
      leftKey: _budgetPlanKey,
      rightLabel: 'Trends',
      rightIcon: Icons.insights,
      right: StatisticsPage(embedded: true, analyticsData: analyticsData),
    );
  }

  Widget _buildGoalsTab() {
    return SegmentedDomainPage(
      leftLabel: 'Goals',
      leftIcon: Icons.flag,
      left: GoalsPage(key: _goalsKey, embedded: true),
      leftKey: _goalsKey,
      rightLabel: 'Loans',
      rightIcon: Icons.account_balance,
      right: LoansPage(key: _loansKey, embedded: true),
      rightKey: _loansKey,
    );
  }

  Widget _buildInvestTab() {
    return SegmentedDomainPage(
      leftLabel: 'Portfolio',
      leftIcon: Icons.pie_chart,
      left: PortfolioPage(key: _portfolioKey, embedded: true),
      leftKey: _portfolioKey,
      rightLabel: 'Projection',
      rightIcon: Icons.auto_graph,
      right: const CompoundingPage(embedded: true),
    );
  }

  Widget _buildLoadingScreen() {
    return Container(
      color: const Color(0xFF14161F),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // App icon or logo placeholder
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
            // Loading text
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
              'Loading your financial data...',
              style: TextStyle(
                color: Color(0xFF9CA3AF),
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 32),
            // Animated progress indicator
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

  Widget _buildBottomNavBar() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1E2432),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildNavItem(
              index: _homeIndex,
              icon: Icons.dashboard_rounded,
              label: 'Home',
            ),
            _buildNavItem(
              index: _spendingIndex,
              icon: Icons.shopping_cart,
              label: 'Spending',
            ),
            _buildNavItem(
              index: _budgetIndex,
              icon: Icons.tune,
              label: 'Budget',
            ),
            _buildNavItem(
              index: _goalsIndex,
              icon: Icons.flag,
              label: 'Goals',
            ),
            _buildNavItem(
              index: _investIndex,
              icon: Icons.trending_up,
              label: 'Invest',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required String label,
    bool isCenter = false,
  }) {
    final bool isSelected = _currentIndex == index;
    const Color mintColor = Color(0xFF4ECDC4);
    final Color inactiveColor = Colors.grey.shade400;

    return InkWell(
      onTap: () {
        if (_currentIndex != index) {
          setState(() {
            _currentIndex = index;
          });
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        constraints: const BoxConstraints(minWidth: 64),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon with special styling for center (Analytics)
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: EdgeInsets.all(isCenter && isSelected ? 12 : 8),
              decoration: isCenter && isSelected
                  ? BoxDecoration(
                      color: mintColor,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: mintColor.withValues(alpha: 0.5),
                          blurRadius: 10,
                          spreadRadius: 2,
                        ),
                      ],
                    )
                  : null,
              child: Icon(
                icon,
                color: isSelected
                    ? (isCenter ? const Color(0xFF14161F) : mintColor)
                    : inactiveColor,
                size: isCenter && isSelected ? 28 : 24,
              ),
            ),
            const SizedBox(height: 4),
            // Label
            Text(
              label,
              style: TextStyle(
                color: isSelected ? mintColor : inactiveColor,
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
