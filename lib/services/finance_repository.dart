import 'package:googleapis/drive/v3.dart' as drive;
import 'package:googleapis/sheets/v4.dart' as sheets;

import '../models/compounding_data.dart';
import '../models/goal.dart';
import '../models/loan.dart';
import '../models/networth_data.dart';
import '../models/portfolio_data.dart';
import 'domain/budget_service.dart';
import 'domain/fixed_expenses_service.dart';
import 'domain/goals_service.dart';
import 'domain/loans_service.dart';
import 'domain/net_worth_service.dart';
import 'domain/portfolio_service.dart';
import 'domain/projection_service.dart';
import 'domain/spending_service.dart';
import 'google_sheets_service.dart';
import 'sheets_client.dart';

/// The single data-access seam between the UI layer and the spreadsheet.
///
/// Every method dispatches on the active spreadsheet's schema version:
/// v2026.3 sheets are served by the domain services in `domain/` (named
/// ranges via [SheetsClient]), anything older falls back to the legacy
/// [GoogleSheetsService]. Phase 4 deletes the legacy delegate after
/// migration.
class FinanceRepository {
  static final FinanceRepository _instance = FinanceRepository._internal();
  factory FinanceRepository() => _instance;
  FinanceRepository._internal();

  final GoogleSheetsService _legacy = GoogleSheetsService();
  final SheetsClient client = SheetsClient();

  final NetWorthService _netWorth = NetWorthService();
  final BudgetService _budget = BudgetService();
  final SpendingService _spending = SpendingService();
  final FixedExpensesService _fixedExpenses = FixedExpensesService();
  final GoalsService _goals = GoalsService();
  final LoansService _loans = LoansService();
  final PortfolioService _portfolio = PortfolioService();
  final ProjectionService _projection = ProjectionService();

  /// Schema version of the active spreadsheet ('2026.2' or '2026.3').
  Future<String> schemaVersion() => client.schemaVersion();

  Future<bool> get _isV3 => client.isV3();

  // -------------------------------------------------------------------
  // Generic / discovery (used by main.dart's spreadsheet preview;
  // schema-agnostic, so always legacy)
  // -------------------------------------------------------------------

  Future<drive.File?> findSpreadsheetByName(String name) =>
      _legacy.findSpreadsheetByName(name);

  Future<List<List<dynamic>>?> fetchSheetData({
    required String spreadsheetId,
    required String range,
  }) =>
      _legacy.fetchSheetData(spreadsheetId: spreadsheetId, range: range);

  Future<sheets.Spreadsheet?> getSpreadsheetMetadata({
    required String spreadsheetId,
  }) =>
      _legacy.getSpreadsheetMetadata(spreadsheetId: spreadsheetId);

  // -------------------------------------------------------------------
  // Net worth
  // -------------------------------------------------------------------

  Future<List<NetworthData>?> fetchNetworthData() async =>
      await _isV3 ? _netWorth.fetchNetworthData() : _legacy.fetchNetworthData();

  Future<Map<String, dynamic>?> fetchCurrentMonthNetworth() async => await _isV3
      ? _netWorth.fetchCurrentMonthNetworth()
      : _legacy.fetchCurrentMonthNetworth();

  Future<Map<String, Map<String, double>>?> calculateNetworthDifferences({
    required double savings,
    required double assets,
    required double portfolio,
    required double lifeExpenses,
    required double fixedExpenses,
  }) async =>
      await _isV3
          ? _netWorth.calculateNetworthDifferences(
              savings: savings,
              assets: assets,
              portfolio: portfolio,
              lifeExpenses: lifeExpenses,
              fixedExpenses: fixedExpenses,
            )
          : _legacy.calculateNetworthDifferences(
              savings: savings,
              assets: assets,
              portfolio: portfolio,
              lifeExpenses: lifeExpenses,
              fixedExpenses: fixedExpenses,
            );

  Future<bool> clearNetworthReferences(
          Map<String, Map<String, double>>? differences) async =>
      await _isV3
          ? _netWorth.clearNetworthReferences(differences)
          : _legacy.clearNetworthReferences(differences);

  Future<bool> addNewMonthColumn(String newMonthPeriod) async => await _isV3
      ? _netWorth.addNewMonthColumn(newMonthPeriod)
      : _legacy.addNewMonthColumn(newMonthPeriod);

  // -------------------------------------------------------------------
  // Incomes / budget plan
  // -------------------------------------------------------------------

  Future<double?> fetchLatestIncome() async =>
      await _isV3 ? _netWorth.fetchLatestIncome() : _legacy.fetchLatestIncome();

  Future<bool> updateLatestIncome(double newValue) async {
    if (!await _isV3) return _legacy.updateLatestIncome(newValue);
    final updated = await _netWorth.updateLatestIncome(newValue);
    if (updated) {
      // Keep the budget's percent formulas computing against the new income.
      await _budget.syncIncome(newValue);
    }
    return updated;
  }

  Future<Map<String, dynamic>?> fetchCurrentMonthPlan() async => await _isV3
      ? _budget.fetchCurrentMonthPlan()
      : _legacy.fetchCurrentMonthPlan();

  Future<bool> updateCurrentMonthPlan({
    required double savingsPercent,
    required double savings,
    required double investmentsPercent,
    required double investments,
    Map<String, dynamic>? planStructure,
  }) async =>
      await _isV3
          ? _budget.updateCurrentMonthPlan(
              savingsPercent: savingsPercent,
              savings: savings,
              investmentsPercent: investmentsPercent,
              investments: investments,
              planStructure: planStructure,
            )
          : _legacy.updateCurrentMonthPlan(
              savingsPercent: savingsPercent,
              savings: savings,
              investmentsPercent: investmentsPercent,
              investments: investments,
              planStructure: planStructure,
            );

  Future<double?> fetchLatestPlanSavings() async => await _isV3
      ? _budget.fetchLatestPlanSavings()
      : _legacy.fetchLatestPlanSavings();

  Future<double?> fetchLatestPlanLife() async => await _isV3
      ? _budget.fetchLatestPlanLife()
      : _legacy.fetchLatestPlanLife();

  // -------------------------------------------------------------------
  // Life expenses (v2026.3: Spending Log)
  // -------------------------------------------------------------------

  Future<double?> fetchActualLifeExpenses() async => await _isV3
      ? _spending.fetchActualLifeExpenses()
      : _legacy.fetchActualLifeExpenses();

  Future<List<Map<String, dynamic>>?> fetchLifeExpensesTable() async =>
      await _isV3
          ? _spending.fetchLifeExpensesTable()
          : _legacy.fetchLifeExpensesTable();

  Future<bool> updateLifeExpensesTableBatch(
    Map<String, double> expenses, {
    Map<String, DateTime?>? timestamps,
  }) async =>
      await _isV3
          ? _spending.updateLifeExpensesTableBatch(expenses,
              timestamps: timestamps)
          : _legacy.updateLifeExpensesTableBatch(expenses,
              timestamps: timestamps);

  Future<bool> clearLifeExpensesTable() async => await _isV3
      ? _spending.clearLifeExpensesTable()
      : _legacy.clearLifeExpensesTable();

  Future<String?> fetchLifeExpensesTimestamp() async => await _isV3
      ? _spending.fetchLifeExpensesTimestamp()
      : _legacy.fetchLifeExpensesTimestamp();

  Future<bool> deleteLifeExpenseRow(String name) async => await _isV3
      ? _spending.deleteLifeExpenseRow(name)
      : _legacy.deleteLifeExpenseRow(name);

  /// Spending categories for the add-entry dropdown. Empty on the legacy
  /// schema — the UI falls back to the free-text flow there.
  Future<List<String>> fetchSpendingCategories() async {
    if (await _isV3) return _spending.fetchCategories();
    return const [];
  }

  /// Append a dated entry to the v3 Spending Log. On the legacy schema the
  /// description doubles as the row name (no category/date columns exist).
  Future<bool> addSpendingEntry({
    required String category,
    required double amount,
    String description = '',
    DateTime? date,
  }) async {
    if (await _isV3) {
      return _spending.addEntry(
        category: category,
        amount: amount,
        description: description,
        date: date,
      );
    }
    final name = description.isNotEmpty ? description : category;
    return _legacy.updateLifeExpensesTableBatch({name: amount});
  }

  // -------------------------------------------------------------------
  // Fixed expenses
  // -------------------------------------------------------------------

  Future<Map<String, double>?> fetchFixedExpensesFromFinances() async =>
      await _isV3
          ? _fixedExpenses.fetchFixedExpensesFromFinances()
          : _legacy.fetchFixedExpensesFromFinances();

  Future<bool> updateFixedExpensesInFinances(
          Map<String, double> expenses) async =>
      await _isV3
          ? _fixedExpenses.updateFixedExpensesInFinances(expenses)
          : _legacy.updateFixedExpensesInFinances(expenses);

  Future<bool> deleteFixedExpenseRow(String name) async => await _isV3
      ? _fixedExpenses.deleteFixedExpenseRow(name)
      : _legacy.deleteFixedExpenseRow(name);

  Future<void> addOrUpdateLoanFixedExpense(
          String loanName, double monthlyPaymentEur) async =>
      await _isV3
          ? _fixedExpenses.addOrUpdateLoanFixedExpense(
              loanName, monthlyPaymentEur)
          : _legacy.addOrUpdateLoanFixedExpense(loanName, monthlyPaymentEur);

  Future<void> removeLoanFixedExpense(String loanName) async => await _isV3
      ? _fixedExpenses.removeLoanFixedExpense(loanName)
      : _legacy.removeLoanFixedExpense(loanName);

  // -------------------------------------------------------------------
  // Goals
  // -------------------------------------------------------------------

  Future<List<Goal>?> fetchGoals() async =>
      await _isV3 ? _goals.fetchGoals() : _legacy.fetchGoals();

  Future<bool> updateGoals(List<Goal> goals) async =>
      await _isV3 ? _goals.updateGoals(goals) : _legacy.updateGoals(goals);

  Future<bool> addGoal(Goal goal) async =>
      await _isV3 ? _goals.addGoal(goal) : _legacy.addGoal(goal);

  Future<bool> deleteGoal(Goal goal) async =>
      await _isV3 ? _goals.deleteGoal(goal) : _legacy.deleteGoal(goal);

  // -------------------------------------------------------------------
  // Loans
  // -------------------------------------------------------------------

  Future<List<Loan>?> fetchLoans() async =>
      await _isV3 ? _loans.fetchLoans() : _legacy.fetchLoans();

  Future<bool> updateLoans(List<Loan> loans) async =>
      await _isV3 ? _loans.updateLoans(loans) : _legacy.updateLoans(loans);

  Future<bool> addLoan(Loan loan) async =>
      await _isV3 ? _loans.addLoan(loan) : _legacy.addLoan(loan);

  Future<bool> deleteLoan(Loan loan) async =>
      await _isV3 ? _loans.deleteLoan(loan) : _legacy.deleteLoan(loan);

  // -------------------------------------------------------------------
  // Portfolio
  // -------------------------------------------------------------------

  Future<PortfolioData?> fetchPortfolioInvestments() async => await _isV3
      ? _portfolio.fetchPortfolioInvestments()
      : _legacy.fetchPortfolioInvestments();

  Future<Map<String, double>?> fetchInvestmentHistory() async => await _isV3
      ? _portfolio.fetchInvestmentHistory()
      : _legacy.fetchInvestmentHistory();

  Future<bool> addInvestment(PortfolioInvestment investment) async =>
      await _isV3
          ? _portfolio.addInvestment(investment)
          : _legacy.addInvestment(investment);

  Future<bool> updateInvestment(
          String oldName, PortfolioInvestment updatedInvestment) async =>
      await _isV3
          ? _portfolio.updateInvestment(oldName, updatedInvestment)
          : _legacy.updateInvestment(oldName, updatedInvestment);

  Future<bool> deleteInvestment(PortfolioInvestment investment) async =>
      await _isV3
          ? _portfolio.deleteInvestment(investment)
          : _legacy.deleteInvestment(investment);

  // -------------------------------------------------------------------
  // Performance
  // -------------------------------------------------------------------

  Future<bool> updatePerformanceTable([String? newPeriod]) async {
    // v3: the Performance sheet is entirely formula-driven — rows activate
    // as Net Worth periods appear, so there is nothing to write.
    if (await _isV3) return true;
    return _legacy.updatePerformanceTable(newPeriod);
  }

  // -------------------------------------------------------------------
  // Compounding (v2026.3: Projection)
  // -------------------------------------------------------------------

  Future<List<CompoundingPlanYear>?> fetchCompoundingPlan() async => await _isV3
      ? _projection.fetchCompoundingPlan()
      : _legacy.fetchCompoundingPlan();

  Future<List<CompoundingPerformanceYear>?>
      fetchCompoundingPerformance() async => await _isV3
          ? _projection.fetchCompoundingPerformance()
          : _legacy.fetchCompoundingPerformance();

  Future<bool> updateCompoundingPlan(
          List<CompoundingPlanYear> planYears) async =>
      await _isV3
          ? _projection.updateCompoundingPlan(planYears)
          : _legacy.updateCompoundingPlan(planYears);

  Future<bool> addCompoundingPerformanceYear(
          CompoundingPerformanceYear year) async =>
      await _isV3
          ? _projection.addCompoundingPerformanceYear(year)
          : _legacy.addCompoundingPerformanceYear(year);

  Future<bool> deleteCompoundingPerformanceYear(int year) async => await _isV3
      ? _projection.deleteCompoundingPerformanceYear(year)
      : _legacy.deleteCompoundingPerformanceYear(year);
}
