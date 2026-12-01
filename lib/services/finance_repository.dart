import '../models/compounding_data.dart';
import '../models/goal.dart';
import '../models/loan.dart';
import '../models/networth_data.dart';
import '../models/portfolio_data.dart';
import '../models/spending_entry.dart';
import 'domain/budget_service.dart';
import 'domain/fixed_expenses_service.dart';
import 'domain/goals_service.dart';
import 'domain/loans_service.dart';
import 'domain/net_worth_service.dart';
import 'domain/portfolio_service.dart';
import 'domain/projection_service.dart';
import 'app_settings_service.dart';
import 'domain/spending_service.dart';
import 'google_auth_service.dart';
import 'sheet_schema.dart';
import 'sheets_client.dart';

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
  final BudgetService _budget = BudgetService();
  final SpendingService _spending = SpendingService();
  final FixedExpensesService _fixedExpenses = FixedExpensesService();
  final GoalsService _goals = GoalsService();
  final LoansService _loans = LoansService();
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
    GoogleAuthService().endSession();
  }

  // -------------------------------------------------------------------
  // Net worth
  // -------------------------------------------------------------------

  Future<List<NetworthData>?> fetchNetworthData() =>
      _netWorth.fetchNetworthData();

  Future<Map<String, dynamic>?> fetchCurrentMonthNetworth() =>
      _netWorth.fetchCurrentMonthNetworth();

  Future<Map<String, Map<String, double>>?> calculateNetworthDifferences({
    required double savings,
    required double assets,
    required double portfolio,
    required double lifeExpenses,
    required double fixedExpenses,
  }) =>
      _netWorth.calculateNetworthDifferences(
        savings: savings,
        assets: assets,
        portfolio: portfolio,
        lifeExpenses: lifeExpenses,
        fixedExpenses: fixedExpenses,
      );

  Future<bool> clearNetworthReferences(
          Map<String, Map<String, double>>? differences) =>
      _netWorth.clearNetworthReferences(differences);

  Future<bool> addNewMonthColumn(String newMonthPeriod) =>
      _netWorth.addNewMonthColumn(newMonthPeriod);

  // -------------------------------------------------------------------
  // Incomes / budget plan
  // -------------------------------------------------------------------

  Future<double?> fetchLatestIncome() => _netWorth.fetchLatestIncome();

  Future<bool> updateLatestIncome(double newValue) async {
    final updated = await _netWorth.updateLatestIncome(newValue);
    if (updated) {
      // Keep the budget's percent formulas computing against the new income.
      await _budget.syncIncome(newValue);
    }
    return updated;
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

  Future<double?> fetchLatestPlanSavings() => _budget.fetchLatestPlanSavings();

  Future<double?> fetchLatestPlanLife() => _budget.fetchLatestPlanLife();

  // -------------------------------------------------------------------
  // Spending Log (life expenses)
  // -------------------------------------------------------------------

  Future<double?> fetchActualLifeExpenses() =>
      _spending.fetchActualLifeExpenses();

  Future<double?> fetchLastMonthLifeExpenses() =>
      _spending.fetchLastMonthLifeExpenses();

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

  Future<bool> clearLifeExpensesTable() => _spending.clearLifeExpensesTable();

  Future<String?> fetchLifeExpensesTimestamp() =>
      _spending.fetchLifeExpensesTimestamp();

  Future<bool> deleteLifeExpenseRow(String name) =>
      _spending.deleteLifeExpenseRow(name);

  /// Delete a single Spending Log entry by its row offset.
  Future<bool> deleteSpendingEntryAt(int rowOffset) =>
      _spending.deleteEntryAt(rowOffset);

  /// Spending categories for the add-entry dropdown.
  Future<List<String>> fetchSpendingCategories() => _spending.fetchCategories();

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

  Future<bool> deleteFixedExpenseRow(String name) =>
      _fixedExpenses.deleteFixedExpenseRow(name);

  Future<void> addOrUpdateLoanFixedExpense(
          String loanName, double monthlyPaymentEur) =>
      _fixedExpenses.addOrUpdateLoanFixedExpense(loanName, monthlyPaymentEur);

  Future<void> removeLoanFixedExpense(String loanName) =>
      _fixedExpenses.removeLoanFixedExpense(loanName);

  // -------------------------------------------------------------------
  // Goals
  // -------------------------------------------------------------------

  Future<List<Goal>?> fetchGoals() => _goals.fetchGoals();

  Future<bool> updateGoals(List<Goal> goals) => _goals.updateGoals(goals);

  Future<bool> addGoal(Goal goal) => _goals.addGoal(goal);

  Future<bool> deleteGoal(Goal goal) => _goals.deleteGoal(goal);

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

  Future<Map<String, double>?> fetchInvestmentHistory() =>
      _portfolio.fetchInvestmentHistory();

  Future<bool> addInvestment(PortfolioInvestment investment) =>
      _portfolio.addInvestment(investment);

  Future<bool> updateInvestment(
          String oldName, PortfolioInvestment updatedInvestment) =>
      _portfolio.updateInvestment(oldName, updatedInvestment);

  Future<bool> deleteInvestment(PortfolioInvestment investment) =>
      _portfolio.deleteInvestment(investment);

  Future<bool> appendLedgerEntry({
    required String holding,
    required double amountEur,
    required double units,
    double price = 0,
    double commission = 0,
    DateTime? date,
  }) =>
      _portfolio.appendLedgerEntry(
        holding: holding,
        amountEur: amountEur,
        units: units,
        price: price,
        commission: commission,
        date: date,
      );

  Future<double> fetchContributionsThisMonth() =>
      _portfolio.fetchContributionsThisMonth();

  Future<double?> resolveTickerPrice(String ticker) =>
      _portfolio.resolveTickerPrice(ticker);

  // -------------------------------------------------------------------
  // Performance — entirely formula-driven in v2026.3 (rows activate as Net
  // Worth periods appear), so there is nothing to write.
  // -------------------------------------------------------------------

  Future<bool> updatePerformanceTable([String? newPeriod]) async => true;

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
}
