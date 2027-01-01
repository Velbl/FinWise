import '../models/compounding_data.dart';
import '../models/goal.dart';
import '../models/asset.dart';
import '../models/income_entry.dart';
import '../models/loan.dart';
import '../models/networth_data.dart';
import '../models/portfolio_data.dart';
import '../models/spending_entry.dart';
import 'domain/budget_service.dart';
import 'domain/categories_service.dart';
import 'domain/fixed_expenses_service.dart';
import 'domain/goals_service.dart';
import 'domain/assets_service.dart';
import 'domain/incomes_service.dart';
import 'domain/ledger.dart';
import 'domain/loans_service.dart';
import 'domain/month_close.dart';
import 'domain/month_close_service.dart';
import 'domain/net_worth_service.dart';
import 'domain/portfolio_service.dart';
import 'domain/projection_backfill.dart';
import 'domain/projection_service.dart';
import 'app_settings_service.dart';
import 'domain/sheet_values.dart' show parsePeriod;
import 'domain/spending_service.dart';
import 'google_auth_service.dart';
import 'tax/tax_profile.dart';
import 'sheet_schema.dart';
import 'sheets_client.dart';
import 'template_service.dart';

/// The single data-access seam between the UI layer and the v2026.3
/// spreadsheet.
///
/// Pages and the provider call this facade; it delegates to the per-domain
/// services in `domain/`, which address the sheet exclusively through named
/// ranges ([SheetsClient]). The legacy v2026.2 god-service has been retired
/// from the app path — only `migration_service` still reads old sheets.
class FinanceRepository {
  static final FinanceRepository _instance = FinanceRepository._internal();
  factory FinanceRepository() => _instance;
  FinanceRepository._internal();

  final SheetsClient client = SheetsClient();

  final NetWorthService _netWorth = NetWorthService();
  final MonthCloseService _monthClose = MonthCloseService();
  final BudgetService _budget = BudgetService();
  final SpendingService _spending = SpendingService();
  final IncomesService _incomes = IncomesService();
  final CategoriesService _categories = CategoriesService();
  final FixedExpensesService _fixedExpenses = FixedExpensesService();
  final GoalsService _goals = GoalsService();
  final LoansService _loans = LoansService();
  final AssetsService _assets = AssetsService();
  final PortfolioService _portfolio = PortfolioService();
  final ProjectionService _projection = ProjectionService();

  // -------------------------------------------------------------------
  // Session
  // -------------------------------------------------------------------

  /// Whether the app can use the active spreadsheet (throws if unknown).
  Future<SheetCompatibility> checkCompatibility() => client.compatibility();

  /// Sign out and drop everything tied to the account. The app root rebuilds
  /// on [GoogleAuthService.sessionEpoch], which discards the provider cache
  /// and returns to the login page.
  Future<void> signOut() async {
    await GoogleAuthService().signOut();
    client.invalidate();
    await AppSettingsService().clearAccountData();
    await TaxProfileStore().clear();
    GoogleAuthService().endSession();
  }

  // -------------------------------------------------------------------
  // Net worth
  // -------------------------------------------------------------------

  Future<List<NetworthData>?> fetchNetworthData() =>
      _netWorth.fetchNetworthData();

  /// What closing the open month would do (see [MonthClosePlan]).
  Future<MonthClosePlan> previewMonthClose({
    double? savings,
    double? portfolio,
    double? assets,
  }) =>
      _monthClose.plan(savings: savings, portfolio: portfolio, assets: assets);

  /// Close the month the user reviewed; null on success.
  Future<MonthCloseBlock?> closeMonth(
    MonthClosePlan reviewed, {
    double? savings,
    double? portfolio,
    double? assets,
  }) async {
    final block = await _monthClose.close(reviewed,
        savings: savings, portfolio: portfolio, assets: assets);
    // A December close ends a year: record its Actual values. Best effort;
    // the Projection page retries when it opens.
    if (block == null) await backfillProjectionActuals();
    return block;
  }

  // -------------------------------------------------------------------
  // Incomes / budget plan
  // -------------------------------------------------------------------

  Future<double?> fetchLatestIncome() => _netWorth.fetchLatestIncome();

  /// The Incomes table: recurring sources and one-offs. The open month's
  /// income is a formula over it; after every write the budget's income cell
  /// follows, so its percent formulas compute against the new income.
  Future<List<IncomeEntry>?> fetchIncomeEntries() => _incomes.fetchEntries();

  Future<bool> addIncome({
    required String source,
    required double amount,
    DateTime? date,
  }) async {
    final ok = await _incomes.add(source: source, amount: amount, date: date);
    return ok && await _syncBudgetIncome();
  }

  Future<bool> updateIncome(
    IncomeEntry entry, {
    required String source,
    required double amount,
    DateTime? date,
  }) async {
    final ok = await _incomes.update(entry,
        source: source, amount: amount, date: date);
    return ok && await _syncBudgetIncome();
  }

  /// Set the amount of the recurring source called [source], adding it when
  /// it doesn't exist (used where the user types "my monthly income").
  Future<bool> setRecurringIncome(String source, double amount) async {
    final entries = await _incomes.fetchEntries();
    if (entries == null) return false;
    for (final entry in entries) {
      if (entry.isRecurring && entry.source == source) {
        return updateIncome(entry, source: source, amount: amount);
      }
    }
    return addIncome(source: source, amount: amount);
  }

  Future<bool> deleteIncome(IncomeEntry entry) async {
    final ok = await _incomes.delete(entry);
    return ok && await _syncBudgetIncome();
  }

  Future<bool> _syncBudgetIncome() async {
    final open = await _netWorth.fetchLatestIncome();
    if (open == null) return false;
    return _budget.syncIncome(open);
  }

  Future<Map<String, dynamic>?> fetchCurrentMonthPlan() =>
      _budget.fetchCurrentMonthPlan();

  Future<Map<String, dynamic>?> fetchPreviousMonthPlan() =>
      _budget.fetchPreviousMonthPlan();

  Future<bool> updateCurrentMonthPlan({
    required double savingsPercent,
    required double savings,
    required double investmentsPercent,
    required double investments,
    Map<String, dynamic>? planStructure,
  }) =>
      _budget.updateCurrentMonthPlan(
        savingsPercent: savingsPercent,
        savings: savings,
        investmentsPercent: investmentsPercent,
        investments: investments,
        planStructure: planStructure,
      );

  Future<double?> fetchLatestPlanLife() => _budget.fetchLatestPlanLife();

  // -------------------------------------------------------------------
  // Spending Log (life expenses)
  // -------------------------------------------------------------------

  Future<double?> fetchActualLifeExpenses() =>
      _spending.fetchActualLifeExpenses();

  /// Spending of the previous calendar month, from Net Worth.
  Future<double?> fetchLastMonthLifeExpenses() {
    final now = DateTime.now();
    return _netWorth.variableExpensesOf(DateTime(now.year, now.month - 1));
  }

  Future<List<Map<String, dynamic>>?> fetchLifeExpensesTable() =>
      _spending.fetchLifeExpensesTable();

  /// Individual current-month Spending Log entries (newest first).
  Future<List<SpendingEntry>?> fetchSpendingEntries() =>
      _spending.fetchSpendingEntries();

  Future<bool> updateLifeExpensesTableBatch(
    Map<String, double> expenses, {
    Map<String, DateTime?>? timestamps,
  }) =>
      _spending.updateLifeExpensesTableBatch(expenses, timestamps: timestamps);

  Future<String?> fetchLifeExpensesTimestamp() =>
      _spending.fetchLifeExpensesTimestamp();

  /// Clear a single Spending Log entry.
  Future<bool> deleteSpendingEntry(SpendingEntry entry) =>
      _spending.deleteEntry(entry);

  /// Move a Spending Log entry to another category.
  Future<bool> changeSpendingEntryCategory(
          SpendingEntry entry, String category) =>
      _spending.changeCategory(entry, category);

  // -------------------------------------------------------------------
  // Categories
  // -------------------------------------------------------------------

  /// Categories of [kind]; null when unreadable.
  Future<List<String>?> fetchCategories(CategoryKind kind) =>
      _categories.fetch(kind);

  Future<CategoryUsage?> categoryUsage(CategoryKind kind, String name) =>
      _categories.usage(kind, name);

  Future<CategoryProblem?> addCategory(CategoryKind kind, String name) =>
      _categories.add(kind, name);

  Future<CategoryProblem?> renameCategory(
          CategoryKind kind, String from, String to) =>
      _categories.rename(kind, from, to);

  Future<CategoryProblem?> deleteCategory(CategoryKind kind, String name,
          {String? moveTo}) =>
      _categories.delete(kind, name, moveTo: moveTo);

  /// Append a dated entry to the Spending Log.
  Future<bool> addSpendingEntry({
    required String category,
    required double amount,
    String description = '',
    DateTime? date,
  }) =>
      _spending.addEntry(
        category: category,
        amount: amount,
        description: description,
        date: date,
      );

  // -------------------------------------------------------------------
  // Fixed expenses
  // -------------------------------------------------------------------

  Future<Map<String, double>?> fetchFixedExpensesFromFinances() =>
      _fixedExpenses.fetchFixedExpensesFromFinances();

  Future<Map<String, String>?> fetchFixedExpenseDescriptions() =>
      _fixedExpenses.fetchFixedExpenseDescriptions();

  Future<bool> updateFixedExpensesInFinances(
    Map<String, double> expenses, {
    Map<String, String>? descriptions,
  }) =>
      _fixedExpenses.updateFixedExpensesInFinances(expenses,
          descriptions: descriptions);

  // -------------------------------------------------------------------
  // Goals
  // -------------------------------------------------------------------

  Future<List<Goal>?> fetchGoals() => _goals.fetchGoals();

  Future<bool> updateGoals(List<Goal> goals) => _goals.updateGoals(goals);

  Future<bool> addGoal(Goal goal) => _goals.addGoal(goal);

  Future<bool> deleteGoal(Goal goal) => _goals.deleteGoal(goal);

  // -------------------------------------------------------------------
  // Assets
  // -------------------------------------------------------------------

  /// The Assets table. The open month's Assets in Net Worth is a formula over
  /// it (value minus the linked loans' outstanding principal).
  Future<List<Asset>?> fetchAssets() => _assets.fetchAssets();

  Future<bool> addAsset(Asset asset) => _assets.addAsset(asset);

  Future<bool> updateAsset(Asset old, Asset asset) =>
      _assets.replaceAsset(old, asset);

  Future<bool> deleteAsset(Asset asset) => _assets.deleteAsset(asset);

  // -------------------------------------------------------------------
  // Loans
  // -------------------------------------------------------------------

  Future<List<Loan>?> fetchLoans() => _loans.fetchLoans();

  Future<bool> updateLoans(List<Loan> loans) => _loans.updateLoans(loans);

  Future<bool> addLoan(Loan loan) => _loans.addLoan(loan);

  Future<bool> deleteLoan(Loan loan) => _loans.deleteLoan(loan);

  // -------------------------------------------------------------------
  // Portfolio
  // -------------------------------------------------------------------

  Future<PortfolioData?> fetchPortfolioInvestments() =>
      _portfolio.fetchPortfolioInvestments();

  Future<Map<DateTime, double>?> fetchInvestmentHistory() =>
      _portfolio.fetchInvestmentHistory();

  Future<bool> addInvestment(PortfolioInvestment investment) =>
      _portfolio.addInvestment(investment);

  Future<bool> updateInvestment(
          String oldName, PortfolioInvestment updatedInvestment) =>
      _portfolio.updateInvestment(oldName, updatedInvestment);

  Future<bool> deleteInvestment(PortfolioInvestment investment) =>
      _portfolio.deleteInvestment(investment);

  /// The Contributions ledger in sheet order; null when unreadable.
  Future<List<LedgerTrade>?> fetchLedger() => _portfolio.fetchLedger();

  /// See [TemplateService.repairContributionsTable].
  Future<bool> repairContributionsTable() =>
      TemplateService().repairContributionsTable();

  String? get contributionsRepairError => TemplateService().repairError;

  /// Both first restore a Contributions table whose rows were deleted in
  /// Google Sheets, so its shrunken range doesn't look full.
  Future<bool> appendLedgerEntry(LedgerTrade trade) async =>
      await TemplateService().repairContributionsTable() &&
      await _portfolio.appendLedgerEntry(trade);

  Future<bool> importTrades(
    List<LedgerTrade> trades, {
    Set<String> replacedHoldings = const {},
  }) async =>
      await TemplateService().repairContributionsTable() &&
      await _portfolio.importTrades(trades, replacedHoldings: replacedHoldings);

  /// Rewrites the ledger sorted by date when it isn't; true when nothing
  /// had to change or the rewrite succeeded.
  Future<bool> sortLedger() async {
    final ledger = await _portfolio.fetchLedger();
    if (ledger == null) return false;
    for (var i = 1; i < ledger.length; i++) {
      if (ledger[i].date.isBefore(ledger[i - 1].date)) {
        return _portfolio.importTrades(const []);
      }
    }
    return true;
  }

  Future<double> fetchContributionsThisMonth() =>
      _portfolio.fetchContributionsThisMonth();

  Future<double?> resolveTickerPrice(String ticker) =>
      _portfolio.resolveTickerPrice(ticker);

  // -------------------------------------------------------------------
  // Projection (compounding)
  // -------------------------------------------------------------------

  Future<List<CompoundingPlanYear>?> fetchCompoundingPlan() =>
      _projection.fetchCompoundingPlan();

  Future<List<CompoundingPerformanceYear>?> fetchCompoundingPerformance() =>
      _projection.fetchCompoundingPerformance();

  Future<bool> updateCompoundingPlan(List<CompoundingPlanYear> planYears) =>
      _projection.updateCompoundingPlan(planYears);

  Future<bool> addCompoundingPerformanceYear(CompoundingPerformanceYear year) =>
      _projection.addCompoundingPerformanceYear(year);

  Future<bool> deleteCompoundingPerformanceYear(int year) =>
      _projection.deleteCompoundingPerformanceYear(year);

  Future<bool?> fetchProjectionRebase() => _projection.fetchRebase();

  Future<bool> setProjectionRebase(bool on) => _projection.setRebase(on);

  /// Writes the Actual values of plan years that have ended from the closed
  /// December Net Worth rows and the Contributions ledger; blank cells only.
  /// Returns the number of years filled, null on a read/write failure.
  Future<int?> backfillProjectionActuals() async {
    final netWorth = await _netWorth.fetchNetworthData();
    final ledger = await _portfolio.fetchLedger();
    if (netWorth == null || ledger == null) return null;
    final closed = <ClosedMonthPortfolio>[];
    // The last row is the open month: not final yet.
    for (final row in netWorth.take(netWorth.length - 1)) {
      final month = parsePeriod(row.period);
      if (month != null) closed.add(ClosedMonthPortfolio(month, row.portfolio));
    }
    final open = netWorth.isEmpty ? null : parsePeriod(netWorth.last.period);
    return _projection.backfillActuals(
      liveYear: open?.year,
      closedMonths: closed,
      ledger: [for (final t in ledger) LedgerAmount(t.date, t.amount)],
      now: DateTime.now(),
    );
  }
}
