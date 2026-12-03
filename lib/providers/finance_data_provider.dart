import 'dart:async';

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

  // Keys of [_inFlight] / [_reloadRequested].
  static const _kNetworth = 'networth';
  static const _kLifeExpenses = 'lifeExpenses';
  static const _kFixedExpenses = 'fixedExpenses';
  static const _kGoals = 'goals';
  static const _kLoans = 'loans';
  static const _kPortfolio = 'portfolio';
  static const _kInvestmentHistory = 'investmentHistory';
  static const _kBudgetPlan = 'budgetPlan';

  /// Loads in progress, by domain.
  final Map<String, Future<void>> _inFlight = {};

  /// Domains whose running load may have read the sheet before the latest
  /// write: it reads once more before it completes.
  final Set<String> _reloadRequested = {};

  /// Runs [fetch] for [key] unless a load is already running. A forced load
  /// that finds one running makes it read again and waits for that result,
  /// so a caller that just wrote never gets the data from before its write.
  Future<void> _load(
      String key, bool forceRefresh, Future<void> Function() fetch) {
    final running = _inFlight[key];
    if (running != null) {
      if (forceRefresh) _reloadRequested.add(key);
      return running;
    }
    final done = Completer<void>();
    _inFlight[key] = done.future;
    () async {
      notifyListeners();
      try {
        do {
          _reloadRequested.remove(key);
          await fetch();
        } while (_reloadRequested.contains(key) && !_disposed);
        done.complete();
      } catch (e, stack) {
        debugPrint('Error loading $key: $e');
        done.completeError(e, stack);
      } finally {
        _inFlight.remove(key);
        _reloadRequested.remove(key);
        notifyListeners();
      }
    }();
    return done.future;
  }

  // Networth Data
  List<NetworthData>? _networthData;
  DateTime? _networthDataTimestamp;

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

  // Fixed Expenses
  Map<String, double>? _fixedExpenses;
  Map<String, String>? _fixedExpenseDescriptions;
  DateTime? _fixedExpensesTimestamp;

  // Goals
  List<Goal>? _goals;
  DateTime? _goalsTimestamp;

  // Loans
  List<Loan>? _loans;
  DateTime? _loansTimestamp;

  // Portfolio
  PortfolioData? _portfolioData;
  DateTime? _portfolioTimestamp;

  // Investment History (for Portfolio trend chart)
  Map<DateTime, double>? _investmentHistory;
  DateTime? _investmentHistoryTimestamp;

  // Budget Plan Data
  Map<String, dynamic>? _budgetPlanData;
  Map<String, dynamic>? _previousMonthPlan; // prior month row (for MoM)
  DateTime? _budgetPlanDataTimestamp;

  // Getters
  List<NetworthData>? get networthData => _networthData;
  bool get isLoadingNetworthData => _inFlight.containsKey(_kNetworth);

  double? get planLife => _planLife;
  double? get actualLifeExpenses => _actualLifeExpenses;
  double? get lastMonthLifeExpenses => _lastMonthLifeExpenses;

  Map<String, double>? get lifeExpensesTable => _lifeExpensesTable;
  Map<String, DateTime?>? get lifeExpensesTimestamps => _lifeExpensesTimestamps;
  List<SpendingEntry>? get spendingEntries => _spendingEntries;
  String? get lifeExpensesLastModified => _lifeExpensesLastModified;

  Map<String, double>? get fixedExpenses => _fixedExpenses;
  Map<String, String>? get fixedExpenseDescriptions =>
      _fixedExpenseDescriptions;

  List<Goal>? get goals => _goals;

  List<Loan>? get loans => _loans;

  PortfolioData? get portfolioData => _portfolioData;

  Map<DateTime, double>? get investmentHistory => _investmentHistory;

  Map<String, dynamic>? get budgetPlanData => _budgetPlanData;
  Map<String, dynamic>? get previousMonthPlan => _previousMonthPlan;

  // Derived getters
  double? get currentIncome {
    if (_networthData == null || _networthData!.isEmpty) return null;
    return _networthData!.last.incomes;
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
    return _load(_kNetworth, forceRefresh, () async {
      _networthData = await _sheetsService.fetchNetworthData();
      _networthDataTimestamp = DateTime.now();
    });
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
    return _load(_kLifeExpenses, forceRefresh, () async {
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
    });
  }

  /// Load fixed expenses with caching
  Future<void> loadFixedExpenses({bool forceRefresh = false}) async {
    if (!forceRefresh && _isCacheValid(_fixedExpensesTimestamp)) {
      return;
    }
    return _load(_kFixedExpenses, forceRefresh, () async {
      _fixedExpenses = await _sheetsService.fetchFixedExpensesFromFinances();
      _fixedExpenseDescriptions =
          await _sheetsService.fetchFixedExpenseDescriptions();
      _fixedExpensesTimestamp = DateTime.now();
    });
  }

  /// Load goals with caching
  Future<void> loadGoals({bool forceRefresh = false}) async {
    if (!forceRefresh && _isCacheValid(_goalsTimestamp)) {
      return;
    }
    return _load(_kGoals, forceRefresh, () async {
      _goals = await _sheetsService.fetchGoals();
      _goalsTimestamp = DateTime.now();
    });
  }

  /// Load loans with caching
  Future<void> loadLoans({bool forceRefresh = false}) async {
    if (!forceRefresh && _isCacheValid(_loansTimestamp)) {
      return;
    }
    return _load(_kLoans, forceRefresh, () async {
      _loans = await _sheetsService.fetchLoans();
      _loansTimestamp = DateTime.now();
    });
  }

  /// Load portfolio with caching
  Future<void> loadPortfolio({bool forceRefresh = false}) async {
    if (!forceRefresh && _isCacheValid(_portfolioTimestamp)) {
      return;
    }
    return _load(_kPortfolio, forceRefresh, () async {
      _portfolioData = await _sheetsService.fetchPortfolioInvestments();
      _portfolioTimestamp = DateTime.now();
    });
  }

  /// Load investment history with caching (for Portfolio trend chart)
  Future<void> loadInvestmentHistory({bool forceRefresh = false}) async {
    if (!forceRefresh && _isCacheValid(_investmentHistoryTimestamp)) {
      return;
    }
    return _load(_kInvestmentHistory, forceRefresh, () async {
      _investmentHistory = await _sheetsService.fetchInvestmentHistory();
      _investmentHistoryTimestamp = DateTime.now();
    });
  }

  /// Load budget plan with caching
  Future<void> loadBudgetPlan({bool forceRefresh = false}) async {
    if (!forceRefresh && _isCacheValid(_budgetPlanDataTimestamp)) {
      return;
    }
    return _load(_kBudgetPlan, forceRefresh, () async {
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
    });
  }

  /// Load all analytics data (for Analytics page)
  Future<void> loadAnalyticsData({bool forceRefresh = false}) async {
    await Future.wait([
      loadNetworthData(forceRefresh: forceRefresh),
      loadPlanLife(forceRefresh: forceRefresh),
      loadActualLifeExpenses(forceRefresh: forceRefresh),
      loadPortfolio(forceRefresh: forceRefresh),
      loadInvestmentHistory(forceRefresh: forceRefresh),
    ]);
  }

  /// Reload everything that depends on the open month.
  Future<void> reloadMonth() => Future.wait([
        loadAnalyticsData(forceRefresh: true),
        loadBudgetPlan(forceRefresh: true),
        loadLifeExpensesTable(forceRefresh: true),
        loadFixedExpenses(forceRefresh: true),
        loadGoals(forceRefresh: true),
        loadLoans(forceRefresh: true),
      ]);

  /// Invalidate specific cache when data is modified
  void invalidateNetworthData() {
    _networthDataTimestamp = null;
    _planLifeTimestamp = null;
    _actualLifeExpensesTimestamp = null;
  }

  /// The open month is calculated by the sheet from every other domain, so
  /// Savings and net worth are re-read after each change.
  void _refreshOpenMonth() {
    invalidateNetworthData();
    Future.wait([
      loadNetworthData(forceRefresh: true),
      loadActualLifeExpenses(forceRefresh: true),
    ]).catchError((Object e) {
      debugPrint('Refreshing the open month failed: $e');
      return <void>[];
    });
  }

  void invalidateIncome() {
    invalidateBudgetPlan();
    _refreshOpenMonth();
  }

  void invalidateLifeExpenses() {
    _lifeExpensesTableTimestamp = null;
    _refreshOpenMonth();
  }

  void invalidateFixedExpenses() {
    _fixedExpensesTimestamp = null;
    _refreshOpenMonth();
  }

  void invalidateGoals() {
    _goalsTimestamp = null;
    _fixedExpensesTimestamp = null; // goal contributions are a fixed expense
    _refreshOpenMonth();
  }

  void invalidateLoans() {
    _loansTimestamp = null;
    _fixedExpensesTimestamp = null; // loan payments are a fixed expense
    _refreshOpenMonth();
  }

  void invalidatePortfolio() {
    _portfolioTimestamp = null;
    _investmentHistoryTimestamp = null;
    loadInvestmentHistory().catchError((Object e) {
      debugPrint('Investment history refresh failed: $e');
    });
    _refreshOpenMonth();
  }

  void invalidateBudgetPlan() {
    _budgetPlanDataTimestamp = null;
    // Also invalidate networth since budget plan affects it
    invalidateNetworthData();
  }

  /// Clear all cache
  void clearAllCache() {
    _networthData = null;
    _networthDataTimestamp = null;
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
    notifyListeners();
  }
}
