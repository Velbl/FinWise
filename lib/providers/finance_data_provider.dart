import 'package:flutter/foundation.dart';
import '../services/finance_repository.dart';
import '../models/networth_data.dart';
import '../models/goal.dart';
import '../models/loan.dart';
import '../models/portfolio_data.dart';
import '../models/spending_entry.dart';

/// Centralized state management for all financial data
/// Implements caching with smart invalidation to minimize API calls
class FinanceDataProvider with ChangeNotifier {
  final FinanceRepository _sheetsService = FinanceRepository();

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  // Sign-out disposes the provider while loads may still be in flight.
  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  // Cache duration (5 minutes)
  static const Duration _cacheDuration = Duration(minutes: 5);

  // Networth Data
  List<NetworthData>? _networthData;
  DateTime? _networthDataTimestamp;
  bool _isLoadingNetworthData = false;

  // Plan Savings
  double? _planSavings;
  DateTime? _planSavingsTimestamp;

  // Plan Life Expenses
  double? _planLife;
  DateTime? _planLifeTimestamp;

  // Actual Life Expenses
  double? _actualLifeExpenses;
  double? _lastMonthLifeExpenses; // previous calendar month total (for MoM)
  DateTime? _actualLifeExpensesTimestamp;

  // Life Expenses Table
  Map<String, double>? _lifeExpensesTable;
  Map<String, DateTime?>? _lifeExpensesTimestamps;
  List<SpendingEntry>? _spendingEntries;
  DateTime? _lifeExpensesTableTimestamp;
  String? _lifeExpensesLastModified;
  bool _isLoadingLifeExpenses = false;

  // Fixed Expenses
  Map<String, double>? _fixedExpenses;
  Map<String, String>? _fixedExpenseDescriptions;
  DateTime? _fixedExpensesTimestamp;
  bool _isLoadingFixedExpenses = false;

  // Goals
  List<Goal>? _goals;
  DateTime? _goalsTimestamp;
  bool _isLoadingGoals = false;

  // Loans
  List<Loan>? _loans;
  DateTime? _loansTimestamp;
  bool _isLoadingLoans = false;

  // Portfolio
  PortfolioData? _portfolioData;
  DateTime? _portfolioTimestamp;
  bool _isLoadingPortfolio = false;

  // Investment History (for Portfolio trend chart)
  Map<String, double>? _investmentHistory;
  DateTime? _investmentHistoryTimestamp;
  bool _isLoadingInvestmentHistory = false;

  // Budget Plan Data
  Map<String, dynamic>? _budgetPlanData;
  Map<String, dynamic>? _previousMonthPlan; // prior month row (for MoM)
  DateTime? _budgetPlanDataTimestamp;
  bool _isLoadingBudgetPlan = false;

  // Monthly Update Data
  Map<String, dynamic>? _monthlyUpdateData;
  DateTime? _monthlyUpdateDataTimestamp;
  bool _isLoadingMonthlyUpdate = false;

  // Getters
  List<NetworthData>? get networthData => _networthData;
  bool get isLoadingNetworthData => _isLoadingNetworthData;

  double? get planSavings => _planSavings;
  double? get planLife => _planLife;
  double? get actualLifeExpenses => _actualLifeExpenses;
  double? get lastMonthLifeExpenses => _lastMonthLifeExpenses;

  Map<String, double>? get lifeExpensesTable => _lifeExpensesTable;
  Map<String, DateTime?>? get lifeExpensesTimestamps => _lifeExpensesTimestamps;
  List<SpendingEntry>? get spendingEntries => _spendingEntries;
  String? get lifeExpensesLastModified => _lifeExpensesLastModified;
  bool get isLoadingLifeExpenses => _isLoadingLifeExpenses;

  Map<String, double>? get fixedExpenses => _fixedExpenses;
  Map<String, String>? get fixedExpenseDescriptions =>
      _fixedExpenseDescriptions;
  bool get isLoadingFixedExpenses => _isLoadingFixedExpenses;

  List<Goal>? get goals => _goals;
  bool get isLoadingGoals => _isLoadingGoals;

  List<Loan>? get loans => _loans;
  bool get isLoadingLoans => _isLoadingLoans;

  PortfolioData? get portfolioData => _portfolioData;
  bool get isLoadingPortfolio => _isLoadingPortfolio;

  Map<String, double>? get investmentHistory => _investmentHistory;
  bool get isLoadingInvestmentHistory => _isLoadingInvestmentHistory;

  Map<String, dynamic>? get budgetPlanData => _budgetPlanData;
  Map<String, dynamic>? get previousMonthPlan => _previousMonthPlan;
  bool get isLoadingBudgetPlan => _isLoadingBudgetPlan;

  Map<String, dynamic>? get monthlyUpdateData => _monthlyUpdateData;
  bool get isLoadingMonthlyUpdate => _isLoadingMonthlyUpdate;

  // Derived getters
  double? get currentIncome {
    if (_networthData == null || _networthData!.isEmpty) return null;
    return _networthData!.last.incomes;
  }

  double? get currentSavings {
    if (_networthData == null || _networthData!.isEmpty) return null;
    return _networthData!.last.savings;
  }

  double? get currentPortfolio {
    if (_networthData == null || _networthData!.isEmpty) return null;
    return _networthData!.last.portfolio;
  }

  double? get currentAssets {
    if (_networthData == null || _networthData!.isEmpty) return null;
    return _networthData!.last.assets;
  }

  double? get currentExpenses {
    if (_networthData == null || _networthData!.isEmpty) return null;
    return _networthData!.last.expenses;
  }

  double? get currentLifeExpenses {
    if (_networthData == null || _networthData!.isEmpty) return null;
    return _networthData!.last.life;
  }

  double? get currentNetWorth {
    if (_networthData == null || _networthData!.isEmpty) return null;
    return _networthData!.last.networth;
  }

  /// Check if cached data is still valid
  bool _isCacheValid(DateTime? timestamp) {
    if (timestamp == null) return false;
    return DateTime.now().difference(timestamp) < _cacheDuration;
  }

  /// Load networth data with caching
  Future<void> loadNetworthData({bool forceRefresh = false}) async {
    if (!forceRefresh && _isCacheValid(_networthDataTimestamp)) {
      return; // Use cached data
    }

    if (_isLoadingNetworthData) return; // Prevent duplicate requests

    _isLoadingNetworthData = true;
    notifyListeners();

    try {
      _networthData = await _sheetsService.fetchNetworthData();
      _networthDataTimestamp = DateTime.now();
    } catch (e) {
      debugPrint('Error loading networth data: $e');
      rethrow;
    } finally {
      _isLoadingNetworthData = false;
      notifyListeners();
    }
  }

  /// Load plan savings with caching
  Future<void> loadPlanSavings({bool forceRefresh = false}) async {
    if (!forceRefresh && _isCacheValid(_planSavingsTimestamp)) {
      return;
    }

    try {
      _planSavings = await _sheetsService.fetchLatestPlanSavings();
      _planSavingsTimestamp = DateTime.now();
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading plan savings: $e');
      rethrow;
    }
  }

  /// Load plan life expenses with caching
  Future<void> loadPlanLife({bool forceRefresh = false}) async {
    if (!forceRefresh && _isCacheValid(_planLifeTimestamp)) {
      return;
    }

    try {
      _planLife = await _sheetsService.fetchLatestPlanLife();
      _planLifeTimestamp = DateTime.now();
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading plan life: $e');
      rethrow;
    }
  }

  /// Load actual life expenses with caching
  Future<void> loadActualLifeExpenses({bool forceRefresh = false}) async {
    if (!forceRefresh && _isCacheValid(_actualLifeExpensesTimestamp)) {
      return;
    }

    try {
      _actualLifeExpenses = await _sheetsService.fetchActualLifeExpenses();
      _lastMonthLifeExpenses =
          await _sheetsService.fetchLastMonthLifeExpenses();
      _actualLifeExpensesTimestamp = DateTime.now();
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading actual life expenses: $e');
      rethrow;
    }
  }

  /// Load life expenses table with caching
  Future<void> loadLifeExpensesTable({bool forceRefresh = false}) async {
    if (!forceRefresh && _isCacheValid(_lifeExpensesTableTimestamp)) {
      return;
    }

    if (_isLoadingLifeExpenses) return;

    _isLoadingLifeExpenses = true;
    notifyListeners();

    try {
      final results = await Future.wait([
        _sheetsService.fetchLifeExpensesTable(),
        _sheetsService.fetchLifeExpensesTimestamp(),
        _sheetsService.fetchSpendingEntries(),
      ]);

      // Convert List<Map<String, dynamic>> to Map<String, double> + timestamps
      final lifeExpensesList = results[0] as List<Map<String, dynamic>>?;
      if (lifeExpensesList != null) {
        _lifeExpensesTable = {
          for (var item in lifeExpensesList)
            item['name'].toString(): (item['amount'] as num).toDouble()
        };
        _lifeExpensesTimestamps = {
          for (var item in lifeExpensesList)
            item['name'].toString(): item['lastUpdated'] != null
                ? DateTime.tryParse(item['lastUpdated'].toString())
                : null,
        };
      }

      _lifeExpensesLastModified = results[1] as String?;
      _spendingEntries = results[2] as List<SpendingEntry>?;
      _lifeExpensesTableTimestamp = DateTime.now();
    } catch (e) {
      debugPrint('Error loading life expenses table: $e');
      rethrow;
    } finally {
      _isLoadingLifeExpenses = false;
      notifyListeners();
    }
  }

  /// Load fixed expenses with caching
  Future<void> loadFixedExpenses({bool forceRefresh = false}) async {
    if (!forceRefresh && _isCacheValid(_fixedExpensesTimestamp)) {
      return;
    }

    if (_isLoadingFixedExpenses) return;

    _isLoadingFixedExpenses = true;
    notifyListeners();

    try {
      final result = await _sheetsService.fetchFixedExpensesFromFinances();
      _fixedExpenses = result;
      _fixedExpenseDescriptions =
          await _sheetsService.fetchFixedExpenseDescriptions();
      _fixedExpensesTimestamp = DateTime.now();
    } catch (e) {
      debugPrint('Error loading fixed expenses: $e');
      rethrow;
    } finally {
      _isLoadingFixedExpenses = false;
      notifyListeners();
    }
  }

  /// Load goals with caching
  Future<void> loadGoals({bool forceRefresh = false}) async {
    if (!forceRefresh && _isCacheValid(_goalsTimestamp)) {
      return;
    }

    if (_isLoadingGoals) return;

    _isLoadingGoals = true;
    notifyListeners();

    try {
      final result = await _sheetsService.fetchGoals();
      _goals = result;
      _goalsTimestamp = DateTime.now();
    } catch (e) {
      debugPrint('Error loading goals: $e');
      rethrow;
    } finally {
      _isLoadingGoals = false;
      notifyListeners();
    }
  }

  /// Load loans with caching
  Future<void> loadLoans({bool forceRefresh = false}) async {
    if (!forceRefresh && _isCacheValid(_loansTimestamp)) {
      return;
    }

    if (_isLoadingLoans) return;

    _isLoadingLoans = true;
    notifyListeners();

    try {
      final result = await _sheetsService.fetchLoans();
      _loans = result;
      _loansTimestamp = DateTime.now();
    } catch (e) {
      debugPrint('Error loading loans: $e');
      rethrow;
    } finally {
      _isLoadingLoans = false;
      notifyListeners();
    }
  }

  /// Load portfolio with caching
  Future<void> loadPortfolio({bool forceRefresh = false}) async {
    if (!forceRefresh && _isCacheValid(_portfolioTimestamp)) {
      return;
    }

    if (_isLoadingPortfolio) return;

    _isLoadingPortfolio = true;
    notifyListeners();

    try {
      final result = await _sheetsService.fetchPortfolioInvestments();
      _portfolioData = result;
      _portfolioTimestamp = DateTime.now();
    } catch (e) {
      debugPrint('Error loading portfolio: $e');
      rethrow;
    } finally {
      _isLoadingPortfolio = false;
      notifyListeners();
    }
  }

  /// Load investment history with caching (for Portfolio trend chart)
  Future<void> loadInvestmentHistory({bool forceRefresh = false}) async {
    if (!forceRefresh && _isCacheValid(_investmentHistoryTimestamp)) {
      return;
    }

    if (_isLoadingInvestmentHistory) return;

    _isLoadingInvestmentHistory = true;
    notifyListeners();

    try {
      final result = await _sheetsService.fetchInvestmentHistory();
      _investmentHistory = result;
      _investmentHistoryTimestamp = DateTime.now();
    } catch (e) {
      debugPrint('Error loading investment history: $e');
      rethrow;
    } finally {
      _isLoadingInvestmentHistory = false;
      notifyListeners();
    }
  }

  /// Load budget plan with caching
  Future<void> loadBudgetPlan({bool forceRefresh = false}) async {
    if (!forceRefresh && _isCacheValid(_budgetPlanDataTimestamp)) {
      return;
    }

    if (_isLoadingBudgetPlan) return;

    _isLoadingBudgetPlan = true;
    notifyListeners();

    try {
      final planData = await _sheetsService.fetchCurrentMonthPlan();

      if (planData != null) {
        // Fetch incomes if not in plan
        double? incomes = planData['incomes'] as double?;
        if (incomes == null || incomes == 0) {
          incomes = await _sheetsService.fetchLatestIncome();
          planData['incomes'] = incomes;
        }
      }

      _budgetPlanData = planData;
      _previousMonthPlan = await _sheetsService.fetchPreviousMonthPlan();
      _budgetPlanDataTimestamp = DateTime.now();
    } catch (e) {
      debugPrint('Error loading budget plan: $e');
      rethrow;
    } finally {
      _isLoadingBudgetPlan = false;
      notifyListeners();
    }
  }

  /// Load monthly update data with caching
  Future<void> loadMonthlyUpdateData({bool forceRefresh = false}) async {
    if (!forceRefresh && _isCacheValid(_monthlyUpdateDataTimestamp)) {
      return;
    }

    if (_isLoadingMonthlyUpdate) return;

    _isLoadingMonthlyUpdate = true;
    notifyListeners();

    try {
      final data = await _sheetsService.fetchCurrentMonthNetworth();
      _monthlyUpdateData = data;
      _monthlyUpdateDataTimestamp = DateTime.now();
    } catch (e) {
      debugPrint('Error loading monthly update data: $e');
      rethrow;
    } finally {
      _isLoadingMonthlyUpdate = false;
      notifyListeners();
    }
  }

  /// Load all analytics data (for Analytics page)
  Future<void> loadAnalyticsData({bool forceRefresh = false}) async {
    await Future.wait([
      loadNetworthData(forceRefresh: forceRefresh),
      loadPlanSavings(forceRefresh: forceRefresh),
      loadPlanLife(forceRefresh: forceRefresh),
      loadActualLifeExpenses(forceRefresh: forceRefresh),
      loadPortfolio(forceRefresh: forceRefresh),
      loadInvestmentHistory(forceRefresh: forceRefresh),
    ]);
  }

  /// Invalidate specific cache when data is modified
  void invalidateNetworthData() {
    _networthDataTimestamp = null;
    _planSavingsTimestamp = null;
    _planLifeTimestamp = null;
    _actualLifeExpensesTimestamp = null;
  }

  void invalidateLifeExpenses() {
    _lifeExpensesTableTimestamp = null;
    _actualLifeExpensesTimestamp = null;
    // Also invalidate networth since life expenses affect it
    invalidateNetworthData();
  }

  void invalidateFixedExpenses() {
    _fixedExpensesTimestamp = null;
  }

  void invalidateGoals() {
    _goalsTimestamp = null;
  }

  void invalidateLoans() {
    _loansTimestamp = null;
  }

  void invalidatePortfolio() {
    _portfolioTimestamp = null;
    // Also invalidate networth since portfolio affects it
    invalidateNetworthData();
  }

  void invalidateBudgetPlan() {
    _budgetPlanDataTimestamp = null;
    // Also invalidate networth since budget plan affects it
    invalidateNetworthData();
  }

  void invalidateMonthlyUpdate() {
    _monthlyUpdateDataTimestamp = null;
    // Also invalidate networth and other related data
    invalidateNetworthData();
    invalidateBudgetPlan();
  }

  /// Clear all cache
  void clearAllCache() {
    _networthData = null;
    _networthDataTimestamp = null;
    _planSavings = null;
    _planSavingsTimestamp = null;
    _planLife = null;
    _planLifeTimestamp = null;
    _actualLifeExpenses = null;
    _lastMonthLifeExpenses = null;
    _actualLifeExpensesTimestamp = null;
    _lifeExpensesTable = null;
    _lifeExpensesTimestamps = null;
    _spendingEntries = null;
    _lifeExpensesTableTimestamp = null;
    _lifeExpensesLastModified = null;
    _fixedExpenses = null;
    _fixedExpenseDescriptions = null;
    _fixedExpensesTimestamp = null;
    _goals = null;
    _goalsTimestamp = null;
    _loans = null;
    _loansTimestamp = null;
    _portfolioData = null;
    _portfolioTimestamp = null;
    _investmentHistory = null;
    _investmentHistoryTimestamp = null;
    _budgetPlanData = null;
    _previousMonthPlan = null;
    _budgetPlanDataTimestamp = null;
    _monthlyUpdateData = null;
    _monthlyUpdateDataTimestamp = null;
    notifyListeners();
  }

  /// Manual refresh all data
  Future<void> refreshAll() async {
    clearAllCache();
    await loadAnalyticsData(forceRefresh: true);
  }
}
