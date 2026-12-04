// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get navHome => 'Home';

  @override
  String get navSpending => 'Spending';

  @override
  String get navBudget => 'Budget';

  @override
  String get navGoals => 'Goals';

  @override
  String get navLoans => 'Loans';

  @override
  String get navInvest => 'Invest';

  @override
  String get segSpending => 'Spending';

  @override
  String get segFixed => 'Fixed';

  @override
  String get segPlan => 'Plan';

  @override
  String get segTrends => 'Trends';

  @override
  String get segGoals => 'Goals';

  @override
  String get segLoans => 'Loans';

  @override
  String get segPortfolio => 'Portfolio';

  @override
  String get segProjection => 'Projection';

  @override
  String get commonSave => 'Save';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonEdit => 'Edit';

  @override
  String get commonAdd => 'Add';

  @override
  String get commonRemove => 'Remove';

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonSkip => 'Skip';

  @override
  String get commonContinue => 'Continue';

  @override
  String get commonGetStarted => 'Get started';

  @override
  String get commonSort => 'Sort';

  @override
  String get dashNetWorth => 'NET WORTH';

  @override
  String get dashBudgetUsed => 'BUDGET USED';

  @override
  String get dashLeftThisMonth => 'LEFT THIS MONTH';

  @override
  String dashOfIncome(int percent) {
    return '$percent% of income';
  }

  @override
  String dashSavingsTarget(int percent) {
    return 'Savings plan $percent%';
  }

  @override
  String get dashSavingsPlan => 'SAVINGS PLAN';

  @override
  String dashSavingsPlanChip(int percent) {
    return 'Savings plan $percent%';
  }

  @override
  String dashPlanned(String amount) {
    return '$amount planned';
  }

  @override
  String get dashNoData => 'No data yet';

  @override
  String get dashNoLoans => 'No loans';

  @override
  String get dashOnBudget => 'On budget';

  @override
  String get dashOverBudget => 'Over budget';

  @override
  String get dashMonthlyUpdate => 'Monthly Update';

  @override
  String get dashVsLastMonth => 'vs last month';

  @override
  String get goalsTotalTarget => 'Total Target';

  @override
  String get goalsSavedSoFar => 'Saved So Far';

  @override
  String get labelRemaining => 'Remaining';

  @override
  String get goalsEmptyTitle => 'No goals yet';

  @override
  String get goalsEmptyHint => 'Tap + to add a goal';

  @override
  String get goalsSortTitle => 'Sort Goals';

  @override
  String get loansTotalOutstanding => 'Total Outstanding';

  @override
  String get loansMonthlyPayments => 'Monthly Payments';

  @override
  String get loansSortTitle => 'Sort Loans';

  @override
  String get loansEmptyTitle => 'No loans yet';

  @override
  String get loanCalculator => 'Loan Calculator';

  @override
  String get sortNameAsc => 'Name (A-Z)';

  @override
  String get sortNameDesc => 'Name (Z-A)';

  @override
  String get sortProgressAsc => 'Progress (Low to High)';

  @override
  String get sortProgressDesc => 'Progress (High to Low)';

  @override
  String get sortOutstandingAsc => 'Outstanding (Low to High)';

  @override
  String get sortOutstandingDesc => 'Outstanding (High to Low)';

  @override
  String get sortNewest => 'Newest first';

  @override
  String get sortOldest => 'Oldest first';

  @override
  String get sortAmountDesc => 'Amount (High to Low)';

  @override
  String get sortAmountAsc => 'Amount (Low to High)';

  @override
  String get sortDescAsc => 'Description (A-Z)';

  @override
  String get sortDescDesc => 'Description (Z-A)';

  @override
  String get emergencyTitle => 'Emergency Fund';

  @override
  String get emergencyFullyFunded => 'Fully funded';

  @override
  String get emergencySetup => 'Set up emergency fund';

  @override
  String get emergencyTargetReached => 'Target reached 🎉';

  @override
  String get emergencyBody =>
      'Your safety net for unexpected costs. Most experts suggest 3–6 months of essential expenses.';

  @override
  String emergencyMonthsCovered(String months) {
    return '≈ $months months covered';
  }

  @override
  String emergencyToGo(String amount) {
    return '$amount to go';
  }

  @override
  String get catNoEntries => 'No entries this month';

  @override
  String catEntryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries',
      one: '1 entry',
    );
    return '$_temp0';
  }

  @override
  String get goalDeleteAction => 'Delete goal';

  @override
  String get loanDeleteAction => 'Delete loan';

  @override
  String get labelThisMonth => 'This Month';

  @override
  String get labelLastModified => 'Last Modified';

  @override
  String get labelByCategory => 'By category';

  @override
  String get spendingAllExpenses => 'All expenses';

  @override
  String get spendingEmptyTitle => 'No expenses logged yet';

  @override
  String get spendingEmptyHint => 'Tap + to add your first expense';

  @override
  String spendingDeleteFailed(Object error) {
    return 'Could not delete entry: $error';
  }

  @override
  String get fixedAllExpenses => 'All fixed expenses';

  @override
  String get fixedEmptyTitle => 'No fixed expenses yet';

  @override
  String get fixedEmptyHint => 'Tap + to add your first expense';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsCurrency => 'Currency';

  @override
  String get settingsHideValues => 'Hide Values';

  @override
  String get settingsShowValues => 'Show Values';

  @override
  String get settingsSignOut => 'Sign out';

  @override
  String get signOutConfirm =>
      'Sign out of FinWise? Your data stays in your Google Sheet.';

  @override
  String get signOutFailed => 'Could not sign out. Please try again.';

  @override
  String get upgradeTitle => 'Your sheet needs an upgrade';

  @override
  String get upgradeBody =>
      'Your data will be copied into a new FinWise spreadsheet and checked. The contents of your current sheet are not changed; once everything checks out it is renamed to \"FinWise (archive v2026.2)\". If any check fails, your current sheet stays in place.';

  @override
  String get upgradeAction => 'Upgrade now';

  @override
  String get upgradeInProgress =>
      'Copying and checking your data. This can take a few minutes; keep the app open.';

  @override
  String get upgradeFailed =>
      'The upgrade was not applied. Your data is still in your current sheet.';

  @override
  String get upgradeDoneTitle => 'Upgrade complete';

  @override
  String get upgradeDoneBody => 'Your data was copied and verified.';

  @override
  String get upgradeUnrecognizedTitle => 'Spreadsheet not recognized';

  @override
  String get upgradeUnrecognizedBody =>
      'FinWise found a spreadsheet in your Drive with \"FinWise\" in its name, but this version of the app can\'t read it. Update the app, or rename that file if it isn\'t your FinWise sheet, then try again.';

  @override
  String get onboardWelcomeTitle => 'Welcome to FinWise';

  @override
  String get onboardWelcomeBody =>
      'Track your income, spending, goals and investments — all backed by your own Google Sheet. Let\'s set up the essentials. You can skip and do this later anytime.';

  @override
  String get onboardIncomeTitle => 'Your monthly income';

  @override
  String get onboardIncomeBody =>
      'This drives your budget and savings targets. You can change it whenever your income changes.';

  @override
  String get onboardIncomeLabel => 'Monthly income';

  @override
  String get onboardIncomeError =>
      'Could not save income — you can set it later.';

  @override
  String get onboardLanguageLabel => 'Language';

  @override
  String get onboardCurrencyLabel => 'Currency';

  @override
  String get onboardCurrencyHint =>
      'The app shows amounts in this currency. You can change it later in settings.';

  @override
  String get onboardBudgetTitle => 'Your budget is ready';

  @override
  String get onboardBudgetBody =>
      'FinWise started you with a sensible budget. Review and adjust how much goes to savings, investments and spending — or keep the defaults and fine-tune later from the Budget tab.';

  @override
  String get onboardReviewBudget => 'Review & adjust budget';

  @override
  String get upgradeInPlaceBody =>
      'This version of the app needs new columns and formulas in your FinWise sheet. A backup with \"archive\" in its name is made first, then your sheet is updated and checked.';

  @override
  String get upgradeInPlaceDoneBody => 'Your sheet was updated and checked.';

  @override
  String get upgradeInPlaceFailed =>
      'The upgrade did not finish. If a backup is listed below, it holds your data from before the upgrade. You can try again.';

  @override
  String get monthCloseTitle => 'Monthly update';

  @override
  String monthCloseIntro(String month, String next) {
    return 'Closes $month and opens $next. Check the values before you confirm.';
  }

  @override
  String get monthCloseIncome => 'Income';

  @override
  String get monthCloseFixed => 'Fixed expenses';

  @override
  String get monthCloseVariable => 'Variable expenses';

  @override
  String get monthCloseSavings => 'Savings';

  @override
  String get monthCloseLoans => 'Loans outstanding';

  @override
  String get monthCloseAssets => 'Assets';

  @override
  String get monthClosePortfolio => 'Portfolio';

  @override
  String get monthCloseCorrectSavings => 'Correct savings to match the bank';

  @override
  String get monthCloseCorrectSavingsHint =>
      'Only if your real balance differs from the calculated one.';

  @override
  String get monthCloseBudgetRow => 'Budget';

  @override
  String get monthCloseBudgetCopied => 'New row, same percentages';

  @override
  String get monthCloseBudgetExists => 'Already exists';

  @override
  String get monthCloseLog => 'Spending Log';

  @override
  String get monthCloseLogDeleted => 'Entries removed';

  @override
  String get monthCloseLogKept => 'Entries kept';

  @override
  String monthCloseUndated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries without a valid date are kept.',
      one: '$count entry without a valid date is kept.',
    );
    return '$_temp0';
  }

  @override
  String monthCloseOlder(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count entries from earlier months are kept; they are not part of this month.',
      one:
          '$count entry from an earlier month is kept; it is not part of this month.',
    );
    return '$_temp0';
  }

  @override
  String monthCloseAction(String month) {
    return 'Close $month';
  }

  @override
  String monthCloseConfirmTitle(String month) {
    return 'Close $month?';
  }

  @override
  String monthCloseConfirmBody(int count) {
    return 'Its total is saved in Net Worth and $count entries are removed from the Spending Log. This can\'t be undone in the app.';
  }

  @override
  String monthCloseDone(String month) {
    return '$month is closed.';
  }

  @override
  String get monthCloseInProgress =>
      'This month is still in progress. You can close it once it has ended.';

  @override
  String get monthCloseNoMonth => 'Net Worth has no month to close.';

  @override
  String get monthCloseUnreadable =>
      'The sheet could not be read. Check your connection and try again.';

  @override
  String monthCloseInvalidPeriod(String detail) {
    return 'Can\'t read this period: $detail';
  }

  @override
  String monthCloseTableFull(String table) {
    return 'The $table table has no free rows.';
  }

  @override
  String get monthCloseChanged =>
      'The data changed in the meantime. Check the new values and confirm again.';

  @override
  String get monthCloseWriteFailed =>
      'Closing the month failed. Reload the page to see whether it was applied.';

  @override
  String get monthCloseInvalidAmount => 'Enter valid amounts.';

  @override
  String get incomeThisMonth => 'Income this month';

  @override
  String get incomeThisMonthHint => 'Add and Remove change this month only.';

  @override
  String get incomeMonthly => 'Monthly income';

  @override
  String get incomeMonthlyHint =>
      'Every new month starts with this amount. Changing it also moves the current month by the difference.';

  @override
  String get incomeFailed =>
      'Income could not be loaded or saved. Please try again.';

  @override
  String get spendingLogFull =>
      'The Spending Log is full. Run the monthly update or delete entries in the sheet.';

  @override
  String get categoriesTitle => 'Categories';

  @override
  String get categoriesSpending => 'Spending';

  @override
  String get categoriesFixed => 'Fixed expenses';

  @override
  String get categoriesEmpty => 'No categories yet.';

  @override
  String get categoryName => 'Name';

  @override
  String get categoryAdd => 'Add category';

  @override
  String get categoryRename => 'Rename category';

  @override
  String get categoryInvalid =>
      'This name can\'t be used. Avoid * ? ~ < > and a leading = + - @ \', and \"(auto)\" at the end.';

  @override
  String get categoryDuplicate => 'A category with this name already exists.';

  @override
  String get categoryFull => 'There is no room for more categories (30).';

  @override
  String get categoryMissing => 'This category no longer exists.';

  @override
  String get categoryFailed =>
      'Categories could not be loaded or saved. Please try again.';

  @override
  String categoryDeleteTitle(String name) {
    return 'Delete \"$name\"?';
  }

  @override
  String get categoryDeleteUnused => 'Nothing uses this category.';

  @override
  String categoryDeleteEntries(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries use it ($amount).',
      one: '$count entry uses it ($amount).',
    );
    return '$_temp0';
  }

  @override
  String categoryDeleteFixed(String amount) {
    return 'Its fixed expense of $amount is deleted too.';
  }

  @override
  String get categoryKeepName => 'Leave the entries as they are';

  @override
  String categoryMoveTo(String name) {
    return 'Move entries to $name';
  }

  @override
  String get categorySaveFirst => 'Save your changes first.';

  @override
  String get fixedAutoRow =>
      'This row is calculated from Loans or Goals and can\'t be edited here.';

  @override
  String get ledgerTitle => 'Contributions';

  @override
  String get ledgerEmpty => 'No purchases or sales yet.';

  @override
  String ledgerRepairFailed(String error) {
    return 'The Contributions sheet could not be checked or repaired: $error';
  }

  @override
  String get ledgerFailed => 'Contributions could not be loaded.';

  @override
  String ledgerProfitYear(String year) {
    return 'Realized in $year';
  }

  @override
  String get ledgerProfitAll => 'Realized in total';

  @override
  String get ledgerNoPurchase => 'no profit';

  @override
  String get ledgerNoPurchaseHint =>
      'The ledger has too few purchased units for this sale, so its profit is unknown.';

  @override
  String get ledgerOpenMonthHint =>
      'A purchase dated in the current month is taken from Savings. For a holding you already own, pick the date you bought it.';

  @override
  String get ibkrTitle => 'Import from IBKR';

  @override
  String get ibkrIntro =>
      'Pick one or more Activity Statements in CSV (English), e.g. one per year. Stocks and ETFs from the Trades section are imported. For correct tax, import every year since the first purchase.';

  @override
  String get ibkrPick => 'Choose CSV files';

  @override
  String get ibkrNotRecognized =>
      'This file has no Trades section of an IBKR Activity Statement.';

  @override
  String ibkrNotRecognizedFiles(String files) {
    return 'These files have no Trades section of an IBKR Activity Statement: $files';
  }

  @override
  String ibkrHoldingFailed(String name) {
    return 'Holding $name could not be added. No trades were imported.';
  }

  @override
  String get ibkrWriteFailed =>
      'The trades were not imported. The Contributions table may be full.';

  @override
  String get ibkrDone => 'Trades imported';

  @override
  String get ibkrCorporate =>
      'The file contains corporate actions (splits, mergers). They are not imported, so check the units of those holdings and file their taxes manually.';

  @override
  String get ibkrSkipped => 'These rows will not be imported:';

  @override
  String get ibkrSavingsNote =>
      'Trades dated in the current month change Savings.';

  @override
  String ibkrImport(int count) {
    return 'Import trades: $count';
  }

  @override
  String ibkrCounts(int fresh, int known) {
    return 'New: $fresh  ·  already imported: $known';
  }

  @override
  String get ibkrSkip => 'Skip';

  @override
  String ibkrNewHolding(String name) {
    return '$name (new)';
  }

  @override
  String ibkrReplaceNote(int count, String name) {
    return '$count rows of $name that were not imported will be replaced, so units aren\'t counted twice.';
  }

  @override
  String get taxTitle => 'Capital gains tax';

  @override
  String get taxDisclaimer =>
      'Informational calculation, not tax advice. It covers stocks and ETFs in the Contributions ledger, using the dates and prices recorded there. Options, short sales, splits and losses from earlier years are not supported. Dividends have a separate return. Check everything before filing.';

  @override
  String get taxCalculate => 'Calculate';

  @override
  String get taxProblems =>
      'The documents can\'t be made until these sales are fixed, e.g. by importing the missing purchases.';

  @override
  String get taxExcluded => 'Not included (no units recorded):';

  @override
  String get taxRunning =>
      'This half-year isn\'t over yet, so the tax return can\'t be made.';

  @override
  String get taxNoSales => 'No sales in this period.';

  @override
  String get taxExempt => 'exempt (10 years)';

  @override
  String get taxGain => 'Total gain';

  @override
  String get taxLoss => 'Total loss';

  @override
  String get taxBase => 'Tax base';

  @override
  String get taxDue => 'Tax (15%)';

  @override
  String taxDeadline(String date) {
    return 'Filing deadline: $date';
  }

  @override
  String get taxXml => 'Make PPDG-3R (XML)';

  @override
  String get taxExcel => 'Make overview (Excel)';

  @override
  String taxSaved(String file, String folder) {
    return '$file saved to Google Drive, folder $folder';
  }

  @override
  String get taxSaveFailed => 'The file could not be saved to Google Drive.';

  @override
  String taxRateMissing(String currency, String date) {
    return 'No NBS rate for $currency on $date.';
  }

  @override
  String get taxRatesFailed =>
      'The NBS rates could not be loaded. Check the connection and try again.';

  @override
  String get taxProfile => 'Taxpayer data';

  @override
  String taxProfileNote(String folder) {
    return 'Remembered only on this device and deleted when you sign out. The XML contains this data and is saved to your Google Drive, folder $folder.';
  }

  @override
  String get taxProfileIncomplete =>
      'Fill in every field: JMBG has 13 digits, the municipality code 3.';

  @override
  String get taxName => 'Full name';

  @override
  String get taxAddress => 'Address';

  @override
  String get taxCity => 'Municipality code';

  @override
  String get taxPhone => 'Phone';

  @override
  String get taxIbkrAccount => 'IBKR account (e.g. U1234567)';

  @override
  String taxNoPurchase(String sale, String units) {
    return '$sale: $units sold units have no purchase.';
  }

  @override
  String taxNoOriginal(String sale, String dates) {
    return '$sale: no original price for $dates.';
  }

  @override
  String ibkrUnsupported(String row) {
    return '$row (not supported)';
  }

  @override
  String ibkrUnreadable(String row) {
    return '$row (unreadable)';
  }

  @override
  String ibkrCancelled(String row) {
    return '$row (cancelled)';
  }

  @override
  String monthCloseInvalidValue(String detail) {
    return 'This cell shows an error or text instead of an amount: $detail. If it is a portfolio price, wait a little and try again.';
  }

  @override
  String get ledgerAddFailed =>
      'The holding or its purchase could not be saved. The table may be full.';

  @override
  String ledgerCommission(String amount) {
    return 'fee $amount';
  }

  @override
  String ledgerCommissionsTotal(String amount) {
    return 'Trading fees in total: $amount (included in the profit)';
  }

  @override
  String get dividendsTitle => 'Dividends (PP OPO)';

  @override
  String get dividendsIntro =>
      'Pick one or more IBKR Activity Statements in CSV (English). Each dividend gets its own PP OPO return, due 30 days after the payment.';

  @override
  String get dividendsDisclaimer =>
      'Informational calculation, not tax advice. Interest on late returns is left at 0 in the XML: check it on ePorezi. Interest on cash and bonds is not supported. Check everything before filing.';

  @override
  String get dividendsNotRecognized =>
      'One of the files is not an IBKR Activity Statement.';

  @override
  String get dividendsNone => 'The files contain no dividends.';

  @override
  String get dividendsUnreadable => 'These rows could not be read:';

  @override
  String get dividendsUncredited =>
      'This tax withheld abroad could not be matched to one dividend and is not deducted:';

  @override
  String dividendsForeign(String amount) {
    return 'withheld abroad $amount';
  }

  @override
  String dividendsDue(String amount) {
    return 'Tax due: $amount RSD';
  }

  @override
  String get dividendsDueTotal => 'Tax due in total';

  @override
  String dividendsLate(String date) {
    return 'Late, deadline was $date';
  }

  @override
  String dividendsEstimated(String currency) {
    return 'NBS has no $currency rate. Converted with the rate from the statement, so check it.';
  }

  @override
  String get dividendsXml => 'Make XML';

  @override
  String dividendsXmlAll(int count) {
    return 'Make all XML files: $count';
  }

  @override
  String dividendsSaved(int count, String folder) {
    return '$count files saved to Google Drive, folder $folder';
  }

  @override
  String dividendsSavedPart(int done, int count) {
    return 'Saved $done of $count files. The rest could not be saved to Google Drive.';
  }

  @override
  String get addSpendingTitle => 'Add spending';

  @override
  String get addSpendingDescription => 'Description (optional)';

  @override
  String get addSpendingAnother => 'Add another';

  @override
  String get addSpendingNoCategories =>
      'No spending categories yet. Add them under Categories.';

  @override
  String addSpendingAdded(String amount, String category) {
    return 'Added $amount · $category';
  }

  @override
  String addSpendingFailed(String error) {
    return 'Could not add spending: $error';
  }

  @override
  String get spendingDeleted => 'Entry deleted';

  @override
  String get commonUndo => 'UNDO';

  @override
  String get fabSpending => 'Spending';

  @override
  String get dashSpentThisMonth => 'SPENT THIS MONTH';

  @override
  String dashVariableOfPlan(String spent, String plan) {
    return 'Variable $spent of $plan';
  }

  @override
  String get dashNoVariablePlan => 'No variable budget set';

  @override
  String dashDaysLeft(int days) {
    return '$days days left';
  }

  @override
  String dashSavedOfIncome(int percent, int plan) {
    return 'Saving $percent% · plan $plan%';
  }

  @override
  String dashGoalsActive(int count) {
    return '$count active';
  }

  @override
  String dashGoalsAvg(int percent) {
    return '$percent% avg progress';
  }

  @override
  String dashLoansPaid(int percent) {
    return '$percent% paid off';
  }

  @override
  String get dashPortfolio => 'PORTFOLIO';

  @override
  String get dashMix => 'NET WORTH MIX';

  @override
  String get dashGoals => 'GOALS';

  @override
  String get dashLoans => 'LOANS';

  @override
  String get mixSavings => 'Savings';

  @override
  String get mixPortfolio => 'Portfolio';

  @override
  String get mixAssets => 'Assets';

  @override
  String spendingPlanned(String plan, String left) {
    return 'of $plan planned · $left left';
  }

  @override
  String spendingOverPlan(String plan, String over) {
    return 'of $plan planned · $over over';
  }

  @override
  String get projCalculator => 'Calculator';

  @override
  String get projPlan => 'Plan';

  @override
  String get projActual => 'Actual';

  @override
  String get loanTermLabel => 'Repayment term';

  @override
  String get loanTermInstallment => 'Installment';

  @override
  String get loanTermEndDate => 'End date';

  @override
  String get loanTermMonths => 'Months';

  @override
  String get loanInstallmentLabel => 'Monthly installment';

  @override
  String get loanEndDatePick => 'Month of the last installment';

  @override
  String get loanMonthsLabel => 'Number of months';

  @override
  String loanTermPreview(int months, String date) {
    return '$months months · paid off $date';
  }

  @override
  String get projPlanOverview => 'Plan Overview';

  @override
  String get projInvested => 'Invested';

  @override
  String get projInterest => 'Interest';

  @override
  String get projTotalInterest => 'Total Interest';

  @override
  String get projTotalValue => 'Total Value';

  @override
  String get projTotalInterestEarned => 'Total Interest Earned';

  @override
  String get projAddYear => 'Add Year';

  @override
  String get projSavePlan => 'Save Plan';

  @override
  String get projSaving => 'Saving...';

  @override
  String get budgetTitle => 'Budget Configuration';

  @override
  String get budgetMonthlyUpdate => 'Monthly Update';

  @override
  String get budgetMonthlyIncomes => 'Monthly Incomes';

  @override
  String get budgetSavings => 'Savings';

  @override
  String get budgetInvestments => 'Investments';

  @override
  String get budgetPercentage => 'Percentage';

  @override
  String get budgetAmount => 'Amount';

  @override
  String get budgetExpenses => 'Expenses';

  @override
  String get budgetLife => 'Life';

  @override
  String get budgetSavePlan => 'Save Budget Plan';

  @override
  String get goalMonthlySavings => 'Monthly Savings';

  @override
  String get goalRemainingAmount => 'Remaining Amount';

  @override
  String get goalTargetDate => 'Target Date';

  @override
  String get goalMonthsLeft => 'Months Left';

  @override
  String projYear(int year) {
    return 'Year $year';
  }

  @override
  String goalAmountOf(String current, String target) {
    return '$current of $target';
  }
}
