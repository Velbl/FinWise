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
  String get navSpending => 'Expenses';

  @override
  String get navBudget => 'Budget';

  @override
  String get navGoals => 'Goals';

  @override
  String get navLoans => 'Loans';

  @override
  String get navIncomes => 'Incomes';

  @override
  String get navOutcomes => 'Outcomes';

  @override
  String get navAssets => 'Assets';

  @override
  String get navPortfolio => 'Portfolio';

  @override
  String get navInvest => 'Invest';

  @override
  String get segSpending => 'Variable';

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
  String get dashMonthlyUpdate => 'Close this month';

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
  String get spendingChangeCategory => 'Change category';

  @override
  String get spendingCategoryChangeFailed => 'Could not change the category';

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
  String get tourIncomesTitle => 'Incomes';

  @override
  String get tourIncomesBody =>
      'Add your recurring salary and one-off income. It drives your budget and savings.';

  @override
  String get tourOutcomesTitle => 'Outcomes';

  @override
  String get tourOutcomesBody =>
      'Log everyday spending, keep fixed expenses in order and follow your loans, all in one tab.';

  @override
  String get tourHomeTitle => 'Home';

  @override
  String get tourHomeBody =>
      'Your control room: net worth, budget, goals and trends at a glance. Tap a tile to open the details.';

  @override
  String get tourAssetsTitle => 'Assets';

  @override
  String get tourAssetsBody =>
      'Track what you own, such as property or a car, and the loan linked to each asset.';

  @override
  String get tourPortfolioTitle => 'Portfolio';

  @override
  String get tourPortfolioBody =>
      'Follow investments, import IBKR trades, prepare the tax report and project future growth.';

  @override
  String get tourDone => 'Done';

  @override
  String get settingsTakeTour => 'Take the tour';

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
  String get monthCloseTitle => 'Close this month';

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
  String get spendingLogFull =>
      'The Spending Log is full. Close the month or delete entries in the sheet.';

  @override
  String get categoriesTitle => 'Categories';

  @override
  String get categoriesSpending => 'Variable';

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
  String get addSpendingTitle => 'Add variable expense';

  @override
  String get addSpendingDescription => 'Name of expense';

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
  String get addSpendingCategory => 'Category';

  @override
  String get addSpendingPickCategory => 'Choose a category';

  @override
  String get addSpendingNameHint => 'Tap to enter a name';

  @override
  String get addSpendingNext => 'Next';

  @override
  String get addSpendingBackspace => 'Delete last digit';

  @override
  String addSpendingFailed(String error) {
    return 'Could not add spending: $error';
  }

  @override
  String get spendingDeleted => 'Entry deleted';

  @override
  String get commonUndo => 'UNDO';

  @override
  String get fabSpending => 'Variable';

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
  String get dashMix => 'NET WORTH';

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
  String get loanTermLabel => 'Repayment term: choose one option';

  @override
  String get loanOptionOfferTitle => 'Option A: I know the installment';

  @override
  String get loanOptionOfferHint =>
      'From the bank\'s offer. The installment stays as you enter it.';

  @override
  String get loanOptionDateTitle => 'Option B: I must repay by a date';

  @override
  String get loanOptionDateHint =>
      'The app calculates the monthly installment for you.';

  @override
  String loanOptionDateResult(String amount) {
    return 'Monthly installment: $amount';
  }

  @override
  String get loanOptionSavingTitle => 'Option C: I set aside a fixed amount';

  @override
  String get loanOptionSavingHint =>
      'No interest. The payoff date is calculated from the amount.';

  @override
  String loanSavingPreview(int months, String date) {
    return 'Paid off in $months months · $date';
  }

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
  String get budgetMonthlyUpdate => 'Close this month';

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

  @override
  String get commonAmount => 'Amount';

  @override
  String get commonName => 'Name';

  @override
  String get commonDescriptionOptional => 'Description (optional)';

  @override
  String get commonCreate => 'Create';

  @override
  String get commonYear => 'Year';

  @override
  String get commonTotal => 'Total';

  @override
  String get commonAmountToRemove => 'Amount to Remove';

  @override
  String get commonAmountToSubtractHint => 'Enter amount to subtract';

  @override
  String get commonNoData => 'No data available';

  @override
  String commonError(String error) {
    return 'Error: $error';
  }

  @override
  String commonSaveFailed(String error) {
    return 'Failed to save: $error';
  }

  @override
  String commonFailed(String error) {
    return 'Failed: $error';
  }

  @override
  String get goalSaveFailed => 'Failed to save goal';

  @override
  String get goalDeleteFailed => 'Failed to delete goal';

  @override
  String get goalAddFailed => 'Failed to add goal';

  @override
  String get goalName => 'Goal Name';

  @override
  String get goalNameHint => 'e.g., New Car, Vacation';

  @override
  String get goalTargetPrice => 'Target Price';

  @override
  String get goalTargetPriceHint => 'Total amount needed';

  @override
  String get goalTargetDateHint => 'When do you want to achieve this?';

  @override
  String get goalAmountSaved => 'Amount Saved';

  @override
  String get goalAmountSavedHint => 'How much have you saved? (update monthly)';

  @override
  String get goalAmountToAdd => 'Amount to Add';

  @override
  String get goalAmountToAddHint => 'Enter your monthly savings';

  @override
  String get goalByMonths => 'Or set by number of months';

  @override
  String get goalByMonthsHint => 'e.g., 12 fills the date 1 year out';

  @override
  String get goalMonthsSuffix => 'months';

  @override
  String get emergencyTargetAmount => 'Target amount';

  @override
  String get emergencyQuickPick => 'Quick pick';

  @override
  String get emergencyCreated => 'Emergency fund created';

  @override
  String get emergencyCreateFailed => 'Failed to create emergency fund';

  @override
  String get loanSaveFailed => 'Failed to save loan';

  @override
  String get loanDeleteFailed => 'Failed to delete loan';

  @override
  String get loanAddFailed => 'Failed to add loan';

  @override
  String get loanName => 'Loan Name';

  @override
  String get loanNameHint => 'e.g., Home Loan, Car Loan';

  @override
  String get loanPrincipal => 'Principal Amount';

  @override
  String get loanPrincipalTotal => 'Principal Amount (Total Loan)';

  @override
  String get loanPrincipalHint => 'Original loan amount';

  @override
  String get loanTotalPaid => 'Principal paid';

  @override
  String get loanInterestPaid => 'Interest paid (optional)';

  @override
  String get loanInterestRate => 'Interest rate % (optional)';

  @override
  String get loanStartDate => 'Loan start month (optional)';

  @override
  String get loanStartDateHint =>
      'Fills in principal and interest paid so far. You can still edit them.';

  @override
  String get loanSummaryInterestPaid => 'Interest paid';

  @override
  String get loanPayoffDate => 'Payoff date';

  @override
  String get fixedLoansHeader => 'Loans (included in Loan payments)';

  @override
  String get loanTotalPaidHint => 'Principal repaid so far (update monthly)';

  @override
  String get loanPaymentAmount => 'Payment Amount';

  @override
  String get loanPaymentHint => 'Enter your monthly payment';

  @override
  String get loansSaving => 'Saving loans...';

  @override
  String get projDiff => 'Diff';

  @override
  String get projInitialInvestment => 'Initial Investment';

  @override
  String get projMonthlyContribution => 'Monthly Contribution';

  @override
  String get projExpectedReturn => 'Expected Annual Return';

  @override
  String get projInvestmentPeriod => 'Investment Period';

  @override
  String get projTotalPrincipal => 'Total Principal';

  @override
  String get projPrincipal => 'Principal';

  @override
  String get projConfigurePlan => 'Configure plan';

  @override
  String get projTotalInvested => 'Total Invested';

  @override
  String get projDeleteYearTitle => 'Delete Year?';

  @override
  String get projAddPerformanceYear => 'Add Performance Year';

  @override
  String get loanCalcYears => 'Years';

  @override
  String get loanCalcBalance => 'Balance';

  @override
  String get loanCalcPrincipalInterest => 'Principal/Interest';

  @override
  String get loanCalcApartmentPrice => 'Total Apartment Price';

  @override
  String get loanCalcDownPayment => 'Down Payment';

  @override
  String get loanCalcVariableRate => 'Variable Interest Rate';

  @override
  String get loanCalcFixedPeriod => 'Fixed Rate Period';

  @override
  String get loanCalcTerm => 'Loan Term';

  @override
  String get loanCalcExtraPayment => 'Recurring Monthly Extra Payment';

  @override
  String get loanCalcStandardMonthly => 'Standard Monthly';

  @override
  String get loanCalcStandardInterest => 'Standard Interest';

  @override
  String get loanCalcMonth => 'Month';

  @override
  String get loanCalcFileName => 'Enter file name';

  @override
  String get loanCalcExtraPerMonth => 'Extra per month';

  @override
  String get fixedCategoryLabel => 'Category (e.g., Rent, Bills)';

  @override
  String get fixedSaveFailed => 'Failed to save fixed expenses';

  @override
  String get spendingNameLabel => 'Name (e.g., Groceries, Lunch)';

  @override
  String get loginSignInFailed => 'Sign in failed. Please try again.';

  @override
  String get budgetSaveFailed => 'Failed to save budget plan';

  @override
  String get portfolioAddInvestment => 'Add Investment';

  @override
  String get portfolioInvestmentName => 'Investment Name';

  @override
  String get portfolioCurrentBalance => 'Current Balance';

  @override
  String get portfolioUpdateFailed => 'Failed to update investment';

  @override
  String get portfolioDeleteFailed => 'Failed to delete investment';

  @override
  String get portfolioRecordFailed =>
      'Failed to record — is the sheet upgraded?';

  @override
  String get portfolioBuy => 'Buy / add to position';

  @override
  String get portfolioBuyHint => 'Record a purchase (date, units, price)';

  @override
  String get portfolioSell => 'Sell / withdraw';

  @override
  String get portfolioSellHint => 'Record a sale (date, units, price)';

  @override
  String get portfolioEditName => 'Edit name';

  @override
  String get portfolioEditNameHint => 'Rename this holding';

  @override
  String get portfolioRemoveHint => 'Remove this holding from the sheet';

  @override
  String get portfolioCompounding => 'Compounding';

  @override
  String get expensesNoData => 'No expenses data found';

  @override
  String expensesLoadError(String error) {
    return 'Error loading expenses: $error';
  }

  @override
  String get goalsLoadError =>
      'Could not load goals. Check the connection to your FinWise sheet.';

  @override
  String get loansLoadError =>
      'Could not load loans. Check the connection to your FinWise sheet.';

  @override
  String get budgetLoadNoData => 'Could not load plan data';

  @override
  String budgetLoadError(String error) {
    return 'Error loading plan data: $error';
  }

  @override
  String portfolioLoadError(String error) {
    return 'Error loading portfolio: $error';
  }

  @override
  String get portfolioNameHint => 'e.g., S&P 500';

  @override
  String get portfolioTickerLabel => 'Ticker (optional)';

  @override
  String get portfolioTickerHint => 'e.g., NASDAQ:VOO';

  @override
  String portfolioAsOf(String date) {
    return 'As of: $date';
  }

  @override
  String get portfolioUnitsHeld => 'Units held';

  @override
  String get portfolioAvgPrice => 'Average price per unit';

  @override
  String get portfolioTotalCostNet => 'Total cost (net)';

  @override
  String get portfolioCommission => 'Commission / fees (optional)';

  @override
  String get portfolioCurrentValue => 'Current value';

  @override
  String get portfolioCostBasis => 'Amount invested (cost basis)';

  @override
  String get portfolioCostBasisHint => 'defaults to current value';

  @override
  String get portfolioEditTitle => 'Edit Investment';

  @override
  String get portfolioDeleteTitle => 'Delete Investment';

  @override
  String portfolioDeleteConfirm(String name) {
    return 'Are you sure you want to delete \"$name\"?';
  }

  @override
  String portfolioBuyTitle(String name) {
    return 'Buy $name';
  }

  @override
  String portfolioSellTitle(String name) {
    return 'Sell $name';
  }

  @override
  String portfolioDateLabel(String date) {
    return 'Date: $date';
  }

  @override
  String get portfolioBuyAction => 'Buy';

  @override
  String get portfolioSellAction => 'Sell';

  @override
  String get portfolioNumUnits => 'Number of units';

  @override
  String get portfolioPricePerUnit => 'Price per unit';

  @override
  String get portfolioTotalAmount => 'Total amount';

  @override
  String get portfolioLoading => 'Loading your portfolio...';

  @override
  String get portfolioTotalBalance => 'Total Balance';

  @override
  String get portfolioTotalInvested => 'Total Invested';

  @override
  String get portfolioProfit => 'Profit';

  @override
  String get portfolioNoContributions => 'No contributions yet this month';

  @override
  String portfolioInvestedThisMonth(String amount) {
    return 'Invested this month: $amount';
  }

  @override
  String get portfolioTrend => 'Portfolio Trend';

  @override
  String get portfolioBalance => 'Balance';

  @override
  String get portfolioEmptyTitle => 'No investments yet';

  @override
  String get portfolioEmptyHint => 'Tap + to add an investment';

  @override
  String portfolioInvestmentsCount(int count) {
    return 'Investments ($count)';
  }

  @override
  String get statAllMetrics => 'All Metrics';

  @override
  String get statIncomes => 'Incomes';

  @override
  String get statNetWorth => 'Net Worth';

  @override
  String get statNetWorthTrend => 'Net Worth Trend';

  @override
  String get statYearlyAverages => 'Yearly Averages';

  @override
  String get statSavingsDelta => 'Savings (Monthly Δ)';

  @override
  String get statLifeExpenses => 'Variable expenses';

  @override
  String get statAnnualSummary => 'Annual Summary';

  @override
  String get statDataHistory => 'Data History';

  @override
  String get whatIfTitle => 'What if I pay extra?';

  @override
  String get whatIfPaidOff => 'This loan is already paid off. 🎉';

  @override
  String get whatIfNoPayment =>
      'Add a monthly payment to this loan to model extra payments.';

  @override
  String whatIfModel(String amount) {
    return 'Model an extra amount on top of your $amount monthly payment.';
  }

  @override
  String get whatIfPayoffTime => 'Payoff time';

  @override
  String get whatIfAddAmount => 'Add an amount to see your savings.';

  @override
  String whatIfSooner(String duration) {
    return 'Pay off $duration sooner.';
  }

  @override
  String whatIfYears(int years) {
    return '${years}y';
  }

  @override
  String get nwAssets => 'Assets';

  @override
  String get nwPortfolio => 'Portfolio';

  @override
  String get nwBreakdownTitle => 'Net Worth Breakdown';

  @override
  String get nwNoAllocation => 'No allocation data';

  @override
  String get nwTotalNetWorth => 'Total Net Worth';

  @override
  String get nwTapHint => 'Tap on any category to view details';

  @override
  String get incomeTitle => 'Income';

  @override
  String get spendingExpenseFallback => 'Expense';

  @override
  String get commonOther => 'Other';

  @override
  String get commonDiscard => 'Discard';

  @override
  String get commonNotSet => 'Not set';

  @override
  String get commonUnsavedTitle => 'Unsaved Changes';

  @override
  String get commonUnsavedBody =>
      'You have unsaved changes. Do you want to discard them?';

  @override
  String get commonUnsavedBanner => 'You have unsaved changes';

  @override
  String get commonSortBy => 'Sort By';

  @override
  String get sortValueAsc => 'Value (Low to High)';

  @override
  String get sortValueDesc => 'Value (High to Low)';

  @override
  String get sortUpdatedNewest => 'Recently Updated (Newest)';

  @override
  String get sortUpdatedOldest => 'Recently Updated (Oldest)';

  @override
  String get lifeAddTitle => 'Add Life Expense';

  @override
  String get fixedDeleteTitle => 'Delete Expense';

  @override
  String fixedDeleteConfirm(String name) {
    return 'Are you sure you want to delete \"$name\"?';
  }

  @override
  String get fixedExpensesTitle => 'Fixed Expenses';

  @override
  String detailEditTitle(String name) {
    return 'Edit $name';
  }

  @override
  String detailMonthlyPaymentAmt(String amount) {
    return 'Monthly Payment: $amount';
  }

  @override
  String detailOutstandingAmt(String amount) {
    return 'Outstanding: $amount';
  }

  @override
  String detailMonthsLeftN(String count) {
    return 'Months Left: $count';
  }

  @override
  String detailCompletedPct(String percent) {
    return 'Completed: $percent%';
  }

  @override
  String detailTotalPaidAmt(String amount) {
    return 'Principal paid: $amount';
  }

  @override
  String detailDeleteConfirm(String name) {
    return 'Are you sure you want to delete \"$name\"?\n\nThis will remove the entire row from the spreadsheet.';
  }

  @override
  String get loanAddPayment => 'Add Payment';

  @override
  String get loanRemovePayment => 'Remove Payment';

  @override
  String get loanPaymentRemoved => 'Payment removed successfully';

  @override
  String get loanDeleteTitle => 'Delete Loan';

  @override
  String get loanMonthlyPayment => 'Monthly Payment';

  @override
  String get loanFromDate => 'From date';

  @override
  String get loanOutstanding => 'Outstanding';

  @override
  String get loansEmptyHint => 'Tap + to add a loan';

  @override
  String goalMonthlySavingsAmt(String amount) {
    return 'Monthly Savings: $amount';
  }

  @override
  String goalRemainingAmt(String amount) {
    return 'Remaining: $amount';
  }

  @override
  String goalProgressPct(String percent) {
    return 'Progress: $percent%';
  }

  @override
  String get goalAddSavings => 'Add Savings';

  @override
  String get goalRemoveSavings => 'Remove Savings';

  @override
  String get goalSavingsRemoved => 'Savings removed successfully';

  @override
  String get goalDeleteTitle => 'Delete Goal';

  @override
  String goalCurrentSavedAmt(String amount) {
    return 'Current Amount Saved: $amount';
  }

  @override
  String goalTargetAmt(String amount) {
    return 'Target: $amount';
  }

  @override
  String goalTargetMonthYear(int month, int year) {
    return 'Target: $month/$year';
  }

  @override
  String get portfolioRecordingBuy => 'Recording purchase…';

  @override
  String get portfolioRecordingSell => 'Recording sale…';

  @override
  String get lcExportTitle => 'Export Document';

  @override
  String get lcEnterFileName => 'Enter file name:';

  @override
  String get lcExport => 'Export';

  @override
  String get lcApartmentDetails => 'Apartment Details';

  @override
  String get lcDownPaymentAmount => 'Down Payment Amount:';

  @override
  String get lcLoanAmount => 'Loan Amount:';

  @override
  String get lcLoanTerms => 'Loan Terms';

  @override
  String get lcRateType => 'Interest Rate Type';

  @override
  String get lcFixed => 'Fixed';

  @override
  String get lcCombined => 'Combined';

  @override
  String get lcVariable => 'Variable';

  @override
  String get lcFixedRate => 'Fixed Interest Rate';

  @override
  String get lcAnnualRate => 'Annual Interest Rate';

  @override
  String get lcUnit => 'Unit';

  @override
  String get lcExtraPayments => 'Extra Payments (Optional)';

  @override
  String get lcAddEarly => 'Add One-Time Early Payments';

  @override
  String lcEarlyCount(int count) {
    return 'Early Payments ($count)';
  }

  @override
  String get lcRequired => 'This field is required';

  @override
  String get lcInvalidNumber => 'Please enter a valid number';

  @override
  String get lcPositiveNumber => 'Please enter a positive number';

  @override
  String get lcExporting => 'Exporting...';

  @override
  String get lcExportExcel => 'Export to Excel';

  @override
  String get lcReduceTermStrategy => 'Reduce Term Strategy';

  @override
  String get lcTimeSaved => 'Time Saved';

  @override
  String lcMonthsShort(int count) {
    return '$count mo';
  }

  @override
  String get lcInterestSaved => 'Interest Saved';

  @override
  String get lcReducePaymentStrategy => 'Reduce Payment Strategy';

  @override
  String get lcNewPayment => 'New Payment';

  @override
  String get lcAmortization => 'Amortization';

  @override
  String get lcYearly => 'Yearly';

  @override
  String get lcEarlyPayment => 'Early Payment';

  @override
  String get lcExtraPayment => 'Extra Payment';

  @override
  String get lcOneTimePayment => 'One-Time Payment';

  @override
  String get lcRemaining => 'Remaining';

  @override
  String get lcStandard => 'Standard';

  @override
  String get lcReduceTerm => 'Reduce Term';

  @override
  String get lcReducePayment => 'Reduce Payment';

  @override
  String get lcOneTimeEarly => 'One-Time Early Payments';

  @override
  String get lcNoEarly => 'No early payments scheduled';

  @override
  String lcPeriodYearsMonths(int years, int months) {
    return '${years}y ${months}m';
  }

  @override
  String lcPeriodMonths(int months) {
    return '${months}m';
  }

  @override
  String lcTooltipYearsMonths(int years, int months) {
    return 'Y${years}M$months';
  }

  @override
  String lcTooltipMonths(int months) {
    return 'M$months';
  }

  @override
  String lcPrincipalAmount(String amount) {
    return 'Principal: $amount';
  }

  @override
  String lcInterestAmount(String amount) {
    return 'Interest: $amount';
  }

  @override
  String lcTotalAmount(String amount) {
    return 'Total: $amount';
  }

  @override
  String get loginChecking => 'Checking your FinWise data...';

  @override
  String get loginSigningIn => 'Signing in...';

  @override
  String get loginTaglineA => 'Manage Finances. ';

  @override
  String get loginTaglineB => 'Wisely.';

  @override
  String get loginContinueGoogle => 'Continue with Google';

  @override
  String get mainLoading => 'Loading your financial data...';

  @override
  String projReturnOnPrincipal(String percent) {
    return '$percent% return on principal';
  }

  @override
  String get projAge => 'Age';

  @override
  String get projReturn => 'Return';

  @override
  String get projInflation => 'Inflation';

  @override
  String get projParameters => 'Investment Parameters';

  @override
  String get projCalculate => 'Calculate';

  @override
  String get projResults => 'Results';

  @override
  String get projGrowth => 'Growth Over Time';

  @override
  String get projBreakdown => 'Year-by-Year Breakdown';

  @override
  String get projConfigureTitle => 'Configure projection';

  @override
  String get projConfigureHint =>
      'Sets one plan row per year from your inputs.';

  @override
  String get projStartYear => 'Start year';

  @override
  String get projYearsToProject => 'Years to project';

  @override
  String get projYearsSuffix => 'yrs';

  @override
  String get projGeneratePlan => 'Generate plan';

  @override
  String get projRebaseTitle => 'Start from actual value';

  @override
  String get projRebaseHint =>
      'A plan year starts from last year\'s actual portfolio value when it is filled';

  @override
  String get projRebaseFailed => 'Could not change the setting';

  @override
  String get projNoPlanTitle => 'No compounding plan yet';

  @override
  String get projNoPlanHint => 'Generate a projection from a few inputs';

  @override
  String get projMonthly => 'Monthly';

  @override
  String projDeleteYearConfirm(int year) {
    return 'Are you sure you want to delete year $year?';
  }

  @override
  String get projPerformanceOverview => 'Performance Overview';

  @override
  String get projNoPerformanceTitle => 'No performance data yet';

  @override
  String get projNoPerformanceHint => 'Add your yearly investment performance';

  @override
  String get projPlanVsPerformance => 'Plan vs Performance';

  @override
  String get portfolioModeUnitsPrice => 'Units & price';

  @override
  String get portfolioModeTotalUnits => 'Total & units';

  @override
  String get portfolioEnterName => 'Enter a name.';

  @override
  String portfolioCouldNotPrice(String ticker) {
    return 'Could not price \"$ticker\", or missing units/price. Check the entry.';
  }

  @override
  String get portfolioEnterValue => 'Enter a current value.';

  @override
  String portfolioDerivedTotal(String amount) {
    return 'Total: $amount';
  }

  @override
  String portfolioDerivedPricePerUnit(String amount) {
    return 'Price/unit: $amount';
  }

  @override
  String get portfolioEnterTradeFields =>
      'Enter the units and price (or total) for this trade.';

  @override
  String portfolioBought(String units, String name) {
    return 'Bought ${units}u of $name';
  }

  @override
  String portfolioSold(String units, String name) {
    return 'Sold ${units}u of $name';
  }

  @override
  String get fixedNoCategories =>
      'No fixed categories yet. Add them under Categories.';

  @override
  String get fixedAddTitle => 'Add Fixed Expense';

  @override
  String get fixedEditTitle => 'Edit Fixed Expense';

  @override
  String get goalAddNew => 'Add New Goal';

  @override
  String get loanAddNew => 'Add New Loan';

  @override
  String get emergencyDialogPrompt =>
      'How much do you want to set aside for emergencies?';

  @override
  String emergencyQuickPickChip(int months, String amount) {
    return '$months months · $amount';
  }

  @override
  String loginSetupFailed(String error) {
    return 'Setup failed: $error';
  }

  @override
  String mainDataLoadFailed(String error) {
    return 'Some data failed to load: $error';
  }

  @override
  String fixedDeleteFailed(String category) {
    return 'Failed to delete \"$category\". Try again.';
  }

  @override
  String loanCalcExportOk(String file) {
    return 'Excel file exported successfully: $file';
  }

  @override
  String loanCalcExportFailed(String error) {
    return 'Error exporting Excel: $error';
  }

  @override
  String get categoryGroceries => 'Groceries';

  @override
  String get categoryDiningOut => 'Dining out';

  @override
  String get categoryTransport => 'Transport';

  @override
  String get categoryEntertainment => 'Entertainment';

  @override
  String get categoryShopping => 'Shopping';

  @override
  String get categoryHealth => 'Health';

  @override
  String get categoryTravel => 'Travel';

  @override
  String get categorySubscriptions => 'Subscriptions';

  @override
  String get categoryEducation => 'Education';

  @override
  String get categoryGifts => 'Gifts';

  @override
  String get categoryFamily => 'Family';

  @override
  String get categoryPets => 'Pets';

  @override
  String get categoryHobbies => 'Hobbies';

  @override
  String get categoryPersonalCare => 'Personal care';

  @override
  String get categoryFees => 'Fees';

  @override
  String get categoryOther => 'Other';

  @override
  String get categoryRentMortgage => 'Rent / Mortgage';

  @override
  String get categoryUtilities => 'Utilities';

  @override
  String get categoryInsurance => 'Insurance';

  @override
  String get categoryPhone => 'Phone';

  @override
  String get categoryInternet => 'Internet';

  @override
  String get categoryTransportPass => 'Transport pass';

  @override
  String get incomeThisMonthHint =>
      'Recurring sources plus this month\'s one-offs.';

  @override
  String get incomeRecurring => 'Recurring sources';

  @override
  String get incomeOneOffs => 'One-off entries';

  @override
  String get incomeHistory => 'Last 6 months';

  @override
  String get incomeAddTitle => 'Add income';

  @override
  String get incomeEditTitle => 'Edit income';

  @override
  String get incomeSource => 'Source';

  @override
  String get incomeRepeats => 'Repeats every month';

  @override
  String get incomeDate => 'Date';

  @override
  String get incomeEmptyRecurring =>
      'No recurring income yet. Add your salary or other regular income.';

  @override
  String get incomeEmptyOneOff => 'No one-off income this month.';

  @override
  String get incomeSaveFailed => 'Could not save the income. Please try again.';

  @override
  String get incomeFull => 'The Incomes table is full.';

  @override
  String get incomeDeleteTitle => 'Delete this income?';

  @override
  String get assetsLoadError => 'Could not load assets.';

  @override
  String get assetsEmpty =>
      'No assets yet. Add a flat, a car or anything you own.';

  @override
  String get assetsAdd => 'Add asset';

  @override
  String get assetsEditTitle => 'Edit asset';

  @override
  String get assetsPotential => 'Potential';

  @override
  String get assetsPotentialInfoTitle => 'What is Potential?';

  @override
  String get assetsPotentialInfo =>
      'Potential is what you would keep if you sold the asset today: its value now, minus the outstanding principal of the linked loan, minus the selling costs.';

  @override
  String get assetsNetWorthNote =>
      'Net worth counts each asset\'s value minus its linked loan; assets without a loan count in full.';

  @override
  String get assetsTotalPotential => 'Total potential';

  @override
  String get assetsTotalValue => 'Total value';

  @override
  String get assetsLoansLinked => 'Linked loans';

  @override
  String get assetsPaid => 'Paid';

  @override
  String get assetsValueNow => 'Value now';

  @override
  String get assetsPurchaseCosts => 'Purchase costs (optional)';

  @override
  String get assetsSellingCost => 'Selling cost % (optional)';

  @override
  String get assetsLinkedLoan => 'Linked loan';

  @override
  String get assetsNoLoan => 'None';

  @override
  String get assetsLoanOutstanding => 'Loan outstanding';

  @override
  String get assetsSellingCosts => 'Selling costs';

  @override
  String get assetsProfit => 'Profit / loss';

  @override
  String get assetsProfitExclInterest => 'Profit / loss (excl. interest)';

  @override
  String get assetsDeleteTitle => 'Delete this asset?';

  @override
  String get assetsSaveFailed => 'Could not save the asset. Please try again.';

  @override
  String get assetsFull => 'The Assets table is full.';

  @override
  String get assetsEditHint => 'Change the values or the linked loan';

  @override
  String get assetsDeleteHint => 'Remove it from the Assets table';
}
