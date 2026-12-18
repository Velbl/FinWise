import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../providers/finance_data_provider.dart';
import 'dashboard_home_page.dart';
import 'assets_page.dart';
import 'compounding_page.dart';
import 'fixed_expenses_config_page.dart';
import 'incomes_page.dart';
import 'life_expenses_page.dart';
import 'loans_page.dart';
import 'onboarding_page.dart';
import 'portfolio_page.dart';
import 'segmented_domain_page.dart';
import '../utils/app_nav.dart';

/// Main navigation container using IndexedStack for instant page switching
/// Eliminates redundant data loading by keeping all pages alive
class MainNavigation extends StatefulWidget {
  /// True the first time a brand-new user reaches the app, so we offer the
  /// optional onboarding flow over the dashboard.
  final bool isNewUser;

  const MainNavigation({super.key, this.isNewUser = false});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation>
    with WidgetsBindingObserver {
  int _currentIndex = _homeIndex; // Start on Home (dashboard)
  bool _isInitialized = false;

  // Tab indices — mirror the v2026.3 sheet domains
  static const int _incomesIndex = AppNav.incomes;
  static const int _outcomesIndex = AppNav.outcomes;
  static const int _homeIndex = AppNav.home;
  static const int _assetsIndex = AppNav.assets;
  static const int _portfolioIndex = AppNav.portfolio;

  // Selected segment of each segmented tab, so AppNav can switch it.
  final _segments = {
    _outcomesIndex: ValueNotifier<int>(0),
    _portfolioIndex: ValueNotifier<int>(0),
  };

  void _goTo(int tab, int? segment) {
    Navigator.of(context).popUntil((r) => r.isFirst);
    if (segment != null) _segments[tab]?.value = segment;
    if (_currentIndex != tab) setState(() => _currentIndex = tab);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final provider = Provider.of<FinanceDataProvider>(context, listen: false);
    if (state == AppLifecycleState.paused) {
      provider.markPaused();
    } else if (state == AppLifecycleState.resumed) {
      provider.refreshOnResume();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    AppNav.register(null);
    for (final n in _segments.values) {
      n.dispose();
    }
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AppNav.register(_goTo);
    _loadInitialData();
    if (widget.isNewUser) {
      // Show the optional onboarding over the dashboard once it's mounted.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _startOnboarding();
      });
    }
  }

  Future<void> _startOnboarding() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => const OnboardingPage(),
      ),
    );
    // Onboarding may have set income/budget — refresh so the dashboard and
    // budget tab reflect it immediately.
    if (!mounted) return;
    final provider = Provider.of<FinanceDataProvider>(context, listen: false);
    await provider.invalidateIncome();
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
            content: Text(
                AppLocalizations.of(context).mainDataLoadFailed(displayMsg)),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: AppLocalizations.of(context).commonRetry,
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
                const IncomesPage(), // 0 Incomes
                _buildOutcomesTab(), // 1 Outcomes
                const DashboardHomePage(), // 2 Home (control-room dashboard)
                const AssetsPage(), // 3 Assets (placeholder)
                _buildPortfolioTab(), // 4 Portfolio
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
  final _loansKey = GlobalKey();
  final _portfolioKey = GlobalKey();
  final _projectionKey = GlobalKey();

  Widget _buildOutcomesTab() {
    final t = AppLocalizations.of(context);
    return SegmentedDomainPage(
      segment: _segments[_outcomesIndex],
      leftLabel: t.segSpending,
      leftIcon: Icons.receipt_long,
      left: LifeExpensesPage(key: _spendingLogKey, embedded: true),
      leftKey: _spendingLogKey,
      rightLabel: t.segFixed,
      rightIcon: Icons.event_repeat,
      right: FixedExpensesConfigPage(key: _fixedKey, embedded: true),
      rightKey: _fixedKey,
      thirdLabel: t.segLoans,
      thirdIcon: Icons.account_balance,
      third: LoansPage(key: _loansKey, embedded: true),
      thirdKey: _loansKey,
    );
  }

  Widget _buildPortfolioTab() {
    final t = AppLocalizations.of(context);
    return SegmentedDomainPage(
      segment: _segments[_portfolioIndex],
      leftLabel: t.segPortfolio,
      leftIcon: Icons.pie_chart,
      left: PortfolioPage(key: _portfolioKey, embedded: true),
      leftKey: _portfolioKey,
      rightLabel: t.segProjection,
      rightIcon: Icons.auto_graph,
      right: CompoundingPage(key: _projectionKey, embedded: true),
      rightKey: _projectionKey,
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
            Text(
              AppLocalizations.of(context).mainLoading,
              style: const TextStyle(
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
    final t = AppLocalizations.of(context);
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
              index: _incomesIndex,
              icon: Icons.payments,
              label: t.navIncomes,
            ),
            _buildNavItem(
              index: _outcomesIndex,
              icon: Icons.shopping_cart,
              label: t.navOutcomes,
            ),
            _buildNavItem(
              index: _homeIndex,
              icon: Icons.dashboard_rounded,
              label: t.navHome,
            ),
            _buildNavItem(
              index: _assetsIndex,
              icon: Icons.savings,
              label: t.navAssets,
            ),
            _buildNavItem(
              index: _portfolioIndex,
              icon: Icons.trending_up,
              label: t.navPortfolio,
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
