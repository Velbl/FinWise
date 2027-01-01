import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_sr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('sr')
  ];

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navSpending.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get navSpending;

  /// No description provided for @navBudget.
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get navBudget;

  /// No description provided for @navGoals.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get navGoals;

  /// No description provided for @navLoans.
  ///
  /// In en, this message translates to:
  /// **'Loans'**
  String get navLoans;

  /// No description provided for @navIncomes.
  ///
  /// In en, this message translates to:
  /// **'Incomes'**
  String get navIncomes;

  /// No description provided for @navOutcomes.
  ///
  /// In en, this message translates to:
  /// **'Outcomes'**
  String get navOutcomes;

  /// No description provided for @navAssets.
  ///
  /// In en, this message translates to:
  /// **'Assets'**
  String get navAssets;

  /// No description provided for @navPortfolio.
  ///
  /// In en, this message translates to:
  /// **'Portfolio'**
  String get navPortfolio;

  /// No description provided for @navInvest.
  ///
  /// In en, this message translates to:
  /// **'Invest'**
  String get navInvest;

  /// No description provided for @segSpending.
  ///
  /// In en, this message translates to:
  /// **'Variable'**
  String get segSpending;

  /// No description provided for @segFixed.
  ///
  /// In en, this message translates to:
  /// **'Fixed'**
  String get segFixed;

  /// No description provided for @segPlan.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get segPlan;

  /// No description provided for @segTrends.
  ///
  /// In en, this message translates to:
  /// **'Trends'**
  String get segTrends;

  /// No description provided for @segGoals.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get segGoals;

  /// No description provided for @segLoans.
  ///
  /// In en, this message translates to:
  /// **'Loans'**
  String get segLoans;

  /// No description provided for @segPortfolio.
  ///
  /// In en, this message translates to:
  /// **'Portfolio'**
  String get segPortfolio;

  /// No description provided for @segProjection.
  ///
  /// In en, this message translates to:
  /// **'Projection'**
  String get segProjection;

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// No description provided for @commonEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get commonEdit;

  /// No description provided for @commonAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get commonAdd;

  /// No description provided for @commonRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get commonRemove;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetry;

  /// No description provided for @commonSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get commonSkip;

  /// No description provided for @commonContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get commonContinue;

  /// No description provided for @commonGetStarted.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get commonGetStarted;

  /// No description provided for @commonSort.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get commonSort;

  /// No description provided for @dashNetWorth.
  ///
  /// In en, this message translates to:
  /// **'NET WORTH'**
  String get dashNetWorth;

  /// No description provided for @dashBudgetUsed.
  ///
  /// In en, this message translates to:
  /// **'BUDGET USED'**
  String get dashBudgetUsed;

  /// No description provided for @dashLeftThisMonth.
  ///
  /// In en, this message translates to:
  /// **'LEFT THIS MONTH'**
  String get dashLeftThisMonth;

  /// No description provided for @dashOfIncome.
  ///
  /// In en, this message translates to:
  /// **'{percent}% of income'**
  String dashOfIncome(int percent);

  /// No description provided for @dashSavingsTarget.
  ///
  /// In en, this message translates to:
  /// **'Savings plan {percent}%'**
  String dashSavingsTarget(int percent);

  /// No description provided for @dashSavingsPlan.
  ///
  /// In en, this message translates to:
  /// **'SAVINGS PLAN'**
  String get dashSavingsPlan;

  /// No description provided for @dashSavingsPlanChip.
  ///
  /// In en, this message translates to:
  /// **'Savings plan {percent}%'**
  String dashSavingsPlanChip(int percent);

  /// No description provided for @dashPlanned.
  ///
  /// In en, this message translates to:
  /// **'{amount} planned'**
  String dashPlanned(String amount);

  /// No description provided for @dashNoData.
  ///
  /// In en, this message translates to:
  /// **'No data yet'**
  String get dashNoData;

  /// No description provided for @dashNoLoans.
  ///
  /// In en, this message translates to:
  /// **'No loans'**
  String get dashNoLoans;

  /// No description provided for @dashOnBudget.
  ///
  /// In en, this message translates to:
  /// **'On budget'**
  String get dashOnBudget;

  /// No description provided for @dashOverBudget.
  ///
  /// In en, this message translates to:
  /// **'Over budget'**
  String get dashOverBudget;

  /// No description provided for @dashMonthlyUpdate.
  ///
  /// In en, this message translates to:
  /// **'Close this month'**
  String get dashMonthlyUpdate;

  /// No description provided for @dashVsLastMonth.
  ///
  /// In en, this message translates to:
  /// **'vs last month'**
  String get dashVsLastMonth;

  /// No description provided for @goalsTotalTarget.
  ///
  /// In en, this message translates to:
  /// **'Total Target'**
  String get goalsTotalTarget;

  /// No description provided for @goalsSavedSoFar.
  ///
  /// In en, this message translates to:
  /// **'Saved So Far'**
  String get goalsSavedSoFar;

  /// No description provided for @labelRemaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get labelRemaining;

  /// No description provided for @goalsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No goals yet'**
  String get goalsEmptyTitle;

  /// No description provided for @goalsEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Tap + to add a goal'**
  String get goalsEmptyHint;

  /// No description provided for @goalsSortTitle.
  ///
  /// In en, this message translates to:
  /// **'Sort Goals'**
  String get goalsSortTitle;

  /// No description provided for @loansTotalOutstanding.
  ///
  /// In en, this message translates to:
  /// **'Total Outstanding'**
  String get loansTotalOutstanding;

  /// No description provided for @loansMonthlyPayments.
  ///
  /// In en, this message translates to:
  /// **'Monthly Payments'**
  String get loansMonthlyPayments;

  /// No description provided for @loansSortTitle.
  ///
  /// In en, this message translates to:
  /// **'Sort Loans'**
  String get loansSortTitle;

  /// No description provided for @loansEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No loans yet'**
  String get loansEmptyTitle;

  /// No description provided for @loanCalculator.
  ///
  /// In en, this message translates to:
  /// **'Loan Calculator'**
  String get loanCalculator;

  /// No description provided for @sortNameAsc.
  ///
  /// In en, this message translates to:
  /// **'Name (A-Z)'**
  String get sortNameAsc;

  /// No description provided for @sortNameDesc.
  ///
  /// In en, this message translates to:
  /// **'Name (Z-A)'**
  String get sortNameDesc;

  /// No description provided for @sortProgressAsc.
  ///
  /// In en, this message translates to:
  /// **'Progress (Low to High)'**
  String get sortProgressAsc;

  /// No description provided for @sortProgressDesc.
  ///
  /// In en, this message translates to:
  /// **'Progress (High to Low)'**
  String get sortProgressDesc;

  /// No description provided for @sortOutstandingAsc.
  ///
  /// In en, this message translates to:
  /// **'Outstanding (Low to High)'**
  String get sortOutstandingAsc;

  /// No description provided for @sortOutstandingDesc.
  ///
  /// In en, this message translates to:
  /// **'Outstanding (High to Low)'**
  String get sortOutstandingDesc;

  /// No description provided for @sortNewest.
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get sortNewest;

  /// No description provided for @sortOldest.
  ///
  /// In en, this message translates to:
  /// **'Oldest first'**
  String get sortOldest;

  /// No description provided for @sortAmountDesc.
  ///
  /// In en, this message translates to:
  /// **'Amount (High to Low)'**
  String get sortAmountDesc;

  /// No description provided for @sortAmountAsc.
  ///
  /// In en, this message translates to:
  /// **'Amount (Low to High)'**
  String get sortAmountAsc;

  /// No description provided for @sortDescAsc.
  ///
  /// In en, this message translates to:
  /// **'Description (A-Z)'**
  String get sortDescAsc;

  /// No description provided for @sortDescDesc.
  ///
  /// In en, this message translates to:
  /// **'Description (Z-A)'**
  String get sortDescDesc;

  /// No description provided for @emergencyTitle.
  ///
  /// In en, this message translates to:
  /// **'Emergency Fund'**
  String get emergencyTitle;

  /// No description provided for @emergencyFullyFunded.
  ///
  /// In en, this message translates to:
  /// **'Fully funded'**
  String get emergencyFullyFunded;

  /// No description provided for @emergencySetup.
  ///
  /// In en, this message translates to:
  /// **'Set up emergency fund'**
  String get emergencySetup;

  /// No description provided for @emergencyTargetReached.
  ///
  /// In en, this message translates to:
  /// **'Target reached 🎉'**
  String get emergencyTargetReached;

  /// No description provided for @emergencyBody.
  ///
  /// In en, this message translates to:
  /// **'Your safety net for unexpected costs. Most experts suggest 3–6 months of essential expenses.'**
  String get emergencyBody;

  /// No description provided for @emergencyMonthsCovered.
  ///
  /// In en, this message translates to:
  /// **'≈ {months} months covered'**
  String emergencyMonthsCovered(String months);

  /// No description provided for @emergencyToGo.
  ///
  /// In en, this message translates to:
  /// **'{amount} to go'**
  String emergencyToGo(String amount);

  /// No description provided for @catNoEntries.
  ///
  /// In en, this message translates to:
  /// **'No entries this month'**
  String get catNoEntries;

  /// No description provided for @catEntryCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 entry} other{{count} entries}}'**
  String catEntryCount(int count);

  /// No description provided for @goalDeleteAction.
  ///
  /// In en, this message translates to:
  /// **'Delete goal'**
  String get goalDeleteAction;

  /// No description provided for @loanDeleteAction.
  ///
  /// In en, this message translates to:
  /// **'Delete loan'**
  String get loanDeleteAction;

  /// No description provided for @labelThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This Month'**
  String get labelThisMonth;

  /// No description provided for @labelLastModified.
  ///
  /// In en, this message translates to:
  /// **'Last Modified'**
  String get labelLastModified;

  /// No description provided for @labelByCategory.
  ///
  /// In en, this message translates to:
  /// **'By category'**
  String get labelByCategory;

  /// No description provided for @spendingAllExpenses.
  ///
  /// In en, this message translates to:
  /// **'All expenses'**
  String get spendingAllExpenses;

  /// No description provided for @spendingEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No expenses logged yet'**
  String get spendingEmptyTitle;

  /// No description provided for @spendingEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Tap + to add your first expense'**
  String get spendingEmptyHint;

  /// No description provided for @spendingChangeCategory.
  ///
  /// In en, this message translates to:
  /// **'Change category'**
  String get spendingChangeCategory;

  /// No description provided for @spendingCategoryChangeFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not change the category'**
  String get spendingCategoryChangeFailed;

  /// No description provided for @spendingDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete entry: {error}'**
  String spendingDeleteFailed(Object error);

  /// No description provided for @fixedAllExpenses.
  ///
  /// In en, this message translates to:
  /// **'All fixed expenses'**
  String get fixedAllExpenses;

  /// No description provided for @fixedEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No fixed expenses yet'**
  String get fixedEmptyTitle;

  /// No description provided for @fixedEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Tap + to add your first expense'**
  String get fixedEmptyHint;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @settingsCurrency.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get settingsCurrency;

  /// No description provided for @settingsHideValues.
  ///
  /// In en, this message translates to:
  /// **'Hide Values'**
  String get settingsHideValues;

  /// No description provided for @settingsShowValues.
  ///
  /// In en, this message translates to:
  /// **'Show Values'**
  String get settingsShowValues;

  /// No description provided for @settingsSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get settingsSignOut;

  /// No description provided for @signOutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Sign out of FinWise? Your data stays in your Google Sheet.'**
  String get signOutConfirm;

  /// No description provided for @signOutFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not sign out. Please try again.'**
  String get signOutFailed;

  /// No description provided for @upgradeTitle.
  ///
  /// In en, this message translates to:
  /// **'Your sheet needs an upgrade'**
  String get upgradeTitle;

  /// No description provided for @upgradeBody.
  ///
  /// In en, this message translates to:
  /// **'Your data will be copied into a new FinWise spreadsheet and checked. The contents of your current sheet are not changed; once everything checks out it is renamed to \"FinWise (archive v2026.2)\". If any check fails, your current sheet stays in place.'**
  String get upgradeBody;

  /// No description provided for @upgradeAction.
  ///
  /// In en, this message translates to:
  /// **'Upgrade now'**
  String get upgradeAction;

  /// No description provided for @upgradeInProgress.
  ///
  /// In en, this message translates to:
  /// **'Copying and checking your data. This can take a few minutes; keep the app open.'**
  String get upgradeInProgress;

  /// No description provided for @upgradeFailed.
  ///
  /// In en, this message translates to:
  /// **'The upgrade was not applied. Your data is still in your current sheet.'**
  String get upgradeFailed;

  /// No description provided for @upgradeDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Upgrade complete'**
  String get upgradeDoneTitle;

  /// No description provided for @upgradeDoneBody.
  ///
  /// In en, this message translates to:
  /// **'Your data was copied and verified.'**
  String get upgradeDoneBody;

  /// No description provided for @upgradeUnrecognizedTitle.
  ///
  /// In en, this message translates to:
  /// **'Spreadsheet not recognized'**
  String get upgradeUnrecognizedTitle;

  /// No description provided for @upgradeUnrecognizedBody.
  ///
  /// In en, this message translates to:
  /// **'FinWise found a spreadsheet in your Drive with \"FinWise\" in its name, but this version of the app can\'t read it. Update the app, or rename that file if it isn\'t your FinWise sheet, then try again.'**
  String get upgradeUnrecognizedBody;

  /// No description provided for @onboardWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to FinWise'**
  String get onboardWelcomeTitle;

  /// No description provided for @onboardWelcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Track your income, spending, goals and investments — all backed by your own Google Sheet. Let\'s set up the essentials. You can skip and do this later anytime.'**
  String get onboardWelcomeBody;

  /// No description provided for @onboardIncomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Your monthly income'**
  String get onboardIncomeTitle;

  /// No description provided for @onboardIncomeBody.
  ///
  /// In en, this message translates to:
  /// **'This drives your budget and savings targets. You can change it whenever your income changes.'**
  String get onboardIncomeBody;

  /// No description provided for @onboardIncomeLabel.
  ///
  /// In en, this message translates to:
  /// **'Monthly income'**
  String get onboardIncomeLabel;

  /// No description provided for @onboardIncomeError.
  ///
  /// In en, this message translates to:
  /// **'Could not save income — you can set it later.'**
  String get onboardIncomeError;

  /// No description provided for @onboardLanguageLabel.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get onboardLanguageLabel;

  /// No description provided for @onboardCurrencyLabel.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get onboardCurrencyLabel;

  /// No description provided for @onboardCurrencyHint.
  ///
  /// In en, this message translates to:
  /// **'The app shows amounts in this currency. You can change it later in settings.'**
  String get onboardCurrencyHint;

  /// No description provided for @onboardBudgetTitle.
  ///
  /// In en, this message translates to:
  /// **'Your budget is ready'**
  String get onboardBudgetTitle;

  /// No description provided for @onboardBudgetBody.
  ///
  /// In en, this message translates to:
  /// **'FinWise started you with a sensible budget. Review and adjust how much goes to savings, investments and spending — or keep the defaults and fine-tune later from the Budget tab.'**
  String get onboardBudgetBody;

  /// No description provided for @tourIncomesTitle.
  ///
  /// In en, this message translates to:
  /// **'Incomes'**
  String get tourIncomesTitle;

  /// No description provided for @tourIncomesBody.
  ///
  /// In en, this message translates to:
  /// **'Add your recurring salary and one-off income. It drives your budget and savings.'**
  String get tourIncomesBody;

  /// No description provided for @tourOutcomesTitle.
  ///
  /// In en, this message translates to:
  /// **'Outcomes'**
  String get tourOutcomesTitle;

  /// No description provided for @tourOutcomesBody.
  ///
  /// In en, this message translates to:
  /// **'Log everyday spending, keep fixed expenses in order and follow your loans, all in one tab.'**
  String get tourOutcomesBody;

  /// No description provided for @tourHomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get tourHomeTitle;

  /// No description provided for @tourHomeBody.
  ///
  /// In en, this message translates to:
  /// **'Your control room: net worth, budget, goals and trends at a glance. Tap a tile to open the details.'**
  String get tourHomeBody;

  /// No description provided for @tourAssetsTitle.
  ///
  /// In en, this message translates to:
  /// **'Assets'**
  String get tourAssetsTitle;

  /// No description provided for @tourAssetsBody.
  ///
  /// In en, this message translates to:
  /// **'Track what you own, such as property or a car, and the loan linked to each asset.'**
  String get tourAssetsBody;

  /// No description provided for @tourPortfolioTitle.
  ///
  /// In en, this message translates to:
  /// **'Portfolio'**
  String get tourPortfolioTitle;

  /// No description provided for @tourPortfolioBody.
  ///
  /// In en, this message translates to:
  /// **'Follow investments, import IBKR trades, prepare the tax report and project future growth.'**
  String get tourPortfolioBody;

  /// No description provided for @tourDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get tourDone;

  /// No description provided for @settingsTakeTour.
  ///
  /// In en, this message translates to:
  /// **'Take the tour'**
  String get settingsTakeTour;

  /// No description provided for @onboardReviewBudget.
  ///
  /// In en, this message translates to:
  /// **'Review & adjust budget'**
  String get onboardReviewBudget;

  /// No description provided for @upgradeInPlaceBody.
  ///
  /// In en, this message translates to:
  /// **'This version of the app needs new columns and formulas in your FinWise sheet. A backup with \"archive\" in its name is made first, then your sheet is updated and checked.'**
  String get upgradeInPlaceBody;

  /// No description provided for @upgradeInPlaceDoneBody.
  ///
  /// In en, this message translates to:
  /// **'Your sheet was updated and checked.'**
  String get upgradeInPlaceDoneBody;

  /// No description provided for @upgradeInPlaceFailed.
  ///
  /// In en, this message translates to:
  /// **'The upgrade did not finish. If a backup is listed below, it holds your data from before the upgrade. You can try again.'**
  String get upgradeInPlaceFailed;

  /// No description provided for @monthCloseTitle.
  ///
  /// In en, this message translates to:
  /// **'Close this month'**
  String get monthCloseTitle;

  /// No description provided for @monthCloseIntro.
  ///
  /// In en, this message translates to:
  /// **'Closes {month} and opens {next}. Check the values before you confirm.'**
  String monthCloseIntro(String month, String next);

  /// No description provided for @monthCloseIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get monthCloseIncome;

  /// No description provided for @monthCloseFixed.
  ///
  /// In en, this message translates to:
  /// **'Fixed expenses'**
  String get monthCloseFixed;

  /// No description provided for @monthCloseVariable.
  ///
  /// In en, this message translates to:
  /// **'Variable expenses'**
  String get monthCloseVariable;

  /// No description provided for @monthCloseSavings.
  ///
  /// In en, this message translates to:
  /// **'Savings'**
  String get monthCloseSavings;

  /// No description provided for @monthCloseLoans.
  ///
  /// In en, this message translates to:
  /// **'Loans outstanding'**
  String get monthCloseLoans;

  /// No description provided for @monthCloseAssets.
  ///
  /// In en, this message translates to:
  /// **'Assets'**
  String get monthCloseAssets;

  /// No description provided for @monthClosePortfolio.
  ///
  /// In en, this message translates to:
  /// **'Portfolio'**
  String get monthClosePortfolio;

  /// No description provided for @monthCloseCorrectSavings.
  ///
  /// In en, this message translates to:
  /// **'Correct savings to match the bank'**
  String get monthCloseCorrectSavings;

  /// No description provided for @monthCloseCorrectSavingsHint.
  ///
  /// In en, this message translates to:
  /// **'Only if your real balance differs from the calculated one.'**
  String get monthCloseCorrectSavingsHint;

  /// No description provided for @monthCloseBudgetRow.
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get monthCloseBudgetRow;

  /// No description provided for @monthCloseBudgetCopied.
  ///
  /// In en, this message translates to:
  /// **'New row, same percentages'**
  String get monthCloseBudgetCopied;

  /// No description provided for @monthCloseBudgetExists.
  ///
  /// In en, this message translates to:
  /// **'Already exists'**
  String get monthCloseBudgetExists;

  /// No description provided for @monthCloseLog.
  ///
  /// In en, this message translates to:
  /// **'Spending Log'**
  String get monthCloseLog;

  /// No description provided for @monthCloseLogDeleted.
  ///
  /// In en, this message translates to:
  /// **'Entries removed'**
  String get monthCloseLogDeleted;

  /// No description provided for @monthCloseLogKept.
  ///
  /// In en, this message translates to:
  /// **'Entries kept'**
  String get monthCloseLogKept;

  /// No description provided for @monthCloseUndated.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} entry without a valid date is kept.} other{{count} entries without a valid date are kept.}}'**
  String monthCloseUndated(int count);

  /// No description provided for @monthCloseOlder.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} entry from an earlier month is kept; it is not part of this month.} other{{count} entries from earlier months are kept; they are not part of this month.}}'**
  String monthCloseOlder(int count);

  /// No description provided for @monthCloseAction.
  ///
  /// In en, this message translates to:
  /// **'Close {month}'**
  String monthCloseAction(String month);

  /// No description provided for @monthCloseConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Close {month}?'**
  String monthCloseConfirmTitle(String month);

  /// No description provided for @monthCloseConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Its total is saved in Net Worth and {count} entries are removed from the Spending Log. This can\'t be undone in the app.'**
  String monthCloseConfirmBody(int count);

  /// No description provided for @monthCloseDone.
  ///
  /// In en, this message translates to:
  /// **'{month} is closed.'**
  String monthCloseDone(String month);

  /// No description provided for @monthCloseInProgress.
  ///
  /// In en, this message translates to:
  /// **'This month is still in progress. You can close it once it has ended.'**
  String get monthCloseInProgress;

  /// No description provided for @monthCloseNoMonth.
  ///
  /// In en, this message translates to:
  /// **'Net Worth has no month to close.'**
  String get monthCloseNoMonth;

  /// No description provided for @monthCloseUnreadable.
  ///
  /// In en, this message translates to:
  /// **'The sheet could not be read. Check your connection and try again.'**
  String get monthCloseUnreadable;

  /// No description provided for @monthCloseInvalidPeriod.
  ///
  /// In en, this message translates to:
  /// **'Can\'t read this period: {detail}'**
  String monthCloseInvalidPeriod(String detail);

  /// No description provided for @monthCloseTableFull.
  ///
  /// In en, this message translates to:
  /// **'The {table} table has no free rows.'**
  String monthCloseTableFull(String table);

  /// No description provided for @monthCloseChanged.
  ///
  /// In en, this message translates to:
  /// **'The data changed in the meantime. Check the new values and confirm again.'**
  String get monthCloseChanged;

  /// No description provided for @monthCloseWriteFailed.
  ///
  /// In en, this message translates to:
  /// **'Closing the month failed. Reload the page to see whether it was applied.'**
  String get monthCloseWriteFailed;

  /// No description provided for @monthCloseInvalidAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter valid amounts.'**
  String get monthCloseInvalidAmount;

  /// No description provided for @incomeThisMonth.
  ///
  /// In en, this message translates to:
  /// **'Income this month'**
  String get incomeThisMonth;

  /// No description provided for @spendingLogFull.
  ///
  /// In en, this message translates to:
  /// **'The Spending Log is full. Close the month or delete entries in the sheet.'**
  String get spendingLogFull;

  /// No description provided for @categoriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categoriesTitle;

  /// No description provided for @categoriesSpending.
  ///
  /// In en, this message translates to:
  /// **'Variable'**
  String get categoriesSpending;

  /// No description provided for @categoriesFixed.
  ///
  /// In en, this message translates to:
  /// **'Fixed expenses'**
  String get categoriesFixed;

  /// No description provided for @categoriesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No categories yet.'**
  String get categoriesEmpty;

  /// No description provided for @categoryName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get categoryName;

  /// No description provided for @categoryAdd.
  ///
  /// In en, this message translates to:
  /// **'Add category'**
  String get categoryAdd;

  /// No description provided for @categoryRename.
  ///
  /// In en, this message translates to:
  /// **'Rename category'**
  String get categoryRename;

  /// No description provided for @categoryInvalid.
  ///
  /// In en, this message translates to:
  /// **'This name can\'t be used. Avoid * ? ~ < > and a leading = + - @ \', and \"(auto)\" at the end.'**
  String get categoryInvalid;

  /// No description provided for @categoryDuplicate.
  ///
  /// In en, this message translates to:
  /// **'A category with this name already exists.'**
  String get categoryDuplicate;

  /// No description provided for @categoryFull.
  ///
  /// In en, this message translates to:
  /// **'There is no room for more categories (30).'**
  String get categoryFull;

  /// No description provided for @categoryMissing.
  ///
  /// In en, this message translates to:
  /// **'This category no longer exists.'**
  String get categoryMissing;

  /// No description provided for @categoryFailed.
  ///
  /// In en, this message translates to:
  /// **'Categories could not be loaded or saved. Please try again.'**
  String get categoryFailed;

  /// No description provided for @categoryDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"?'**
  String categoryDeleteTitle(String name);

  /// No description provided for @categoryDeleteUnused.
  ///
  /// In en, this message translates to:
  /// **'Nothing uses this category.'**
  String get categoryDeleteUnused;

  /// No description provided for @categoryDeleteEntries.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} entry uses it ({amount}).} other{{count} entries use it ({amount}).}}'**
  String categoryDeleteEntries(int count, String amount);

  /// No description provided for @categoryDeleteFixed.
  ///
  /// In en, this message translates to:
  /// **'Its fixed expense of {amount} is deleted too.'**
  String categoryDeleteFixed(String amount);

  /// No description provided for @categoryKeepName.
  ///
  /// In en, this message translates to:
  /// **'Leave the entries as they are'**
  String get categoryKeepName;

  /// No description provided for @categoryMoveTo.
  ///
  /// In en, this message translates to:
  /// **'Move entries to {name}'**
  String categoryMoveTo(String name);

  /// No description provided for @categorySaveFirst.
  ///
  /// In en, this message translates to:
  /// **'Save your changes first.'**
  String get categorySaveFirst;

  /// No description provided for @fixedAutoRow.
  ///
  /// In en, this message translates to:
  /// **'This row is calculated from Loans or Goals and can\'t be edited here.'**
  String get fixedAutoRow;

  /// No description provided for @ledgerTitle.
  ///
  /// In en, this message translates to:
  /// **'Contributions'**
  String get ledgerTitle;

  /// No description provided for @ledgerEmpty.
  ///
  /// In en, this message translates to:
  /// **'No purchases or sales yet.'**
  String get ledgerEmpty;

  /// No description provided for @ledgerRepairFailed.
  ///
  /// In en, this message translates to:
  /// **'The Contributions sheet could not be checked or repaired: {error}'**
  String ledgerRepairFailed(String error);

  /// No description provided for @ledgerFailed.
  ///
  /// In en, this message translates to:
  /// **'Contributions could not be loaded.'**
  String get ledgerFailed;

  /// No description provided for @ledgerProfitYear.
  ///
  /// In en, this message translates to:
  /// **'Realized in {year}'**
  String ledgerProfitYear(String year);

  /// No description provided for @ledgerProfitAll.
  ///
  /// In en, this message translates to:
  /// **'Realized in total'**
  String get ledgerProfitAll;

  /// No description provided for @ledgerNoPurchase.
  ///
  /// In en, this message translates to:
  /// **'no profit'**
  String get ledgerNoPurchase;

  /// No description provided for @ledgerNoPurchaseHint.
  ///
  /// In en, this message translates to:
  /// **'The ledger has too few purchased units for this sale, so its profit is unknown.'**
  String get ledgerNoPurchaseHint;

  /// No description provided for @ledgerOpenMonthHint.
  ///
  /// In en, this message translates to:
  /// **'A purchase dated in the current month is taken from Savings. For a holding you already own, pick the date you bought it.'**
  String get ledgerOpenMonthHint;

  /// No description provided for @ibkrTitle.
  ///
  /// In en, this message translates to:
  /// **'Import from IBKR'**
  String get ibkrTitle;

  /// No description provided for @ibkrIntro.
  ///
  /// In en, this message translates to:
  /// **'Pick one or more Activity Statements in CSV (English), e.g. one per year. Stocks and ETFs from the Trades section are imported. For correct tax, import every year since the first purchase.'**
  String get ibkrIntro;

  /// No description provided for @ibkrPick.
  ///
  /// In en, this message translates to:
  /// **'Choose CSV files'**
  String get ibkrPick;

  /// No description provided for @ibkrNotRecognized.
  ///
  /// In en, this message translates to:
  /// **'This file has no Trades section of an IBKR Activity Statement.'**
  String get ibkrNotRecognized;

  /// No description provided for @ibkrNotRecognizedFiles.
  ///
  /// In en, this message translates to:
  /// **'These files have no Trades section of an IBKR Activity Statement: {files}'**
  String ibkrNotRecognizedFiles(String files);

  /// No description provided for @ibkrHoldingFailed.
  ///
  /// In en, this message translates to:
  /// **'Holding {name} could not be added. No trades were imported.'**
  String ibkrHoldingFailed(String name);

  /// No description provided for @ibkrWriteFailed.
  ///
  /// In en, this message translates to:
  /// **'The trades were not imported. The Contributions table may be full.'**
  String get ibkrWriteFailed;

  /// No description provided for @ibkrDone.
  ///
  /// In en, this message translates to:
  /// **'Trades imported'**
  String get ibkrDone;

  /// No description provided for @ibkrCorporate.
  ///
  /// In en, this message translates to:
  /// **'The file contains corporate actions (splits, mergers). They are not imported, so check the units of those holdings and file their taxes manually.'**
  String get ibkrCorporate;

  /// No description provided for @ibkrSkipped.
  ///
  /// In en, this message translates to:
  /// **'These rows will not be imported:'**
  String get ibkrSkipped;

  /// No description provided for @ibkrSavingsNote.
  ///
  /// In en, this message translates to:
  /// **'Trades dated in the current month change Savings.'**
  String get ibkrSavingsNote;

  /// No description provided for @ibkrImport.
  ///
  /// In en, this message translates to:
  /// **'Import trades: {count}'**
  String ibkrImport(int count);

  /// No description provided for @ibkrCounts.
  ///
  /// In en, this message translates to:
  /// **'New: {fresh}  ·  already imported: {known}'**
  String ibkrCounts(int fresh, int known);

  /// No description provided for @ibkrSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get ibkrSkip;

  /// No description provided for @ibkrNewHolding.
  ///
  /// In en, this message translates to:
  /// **'{name} (new)'**
  String ibkrNewHolding(String name);

  /// No description provided for @ibkrReplaceNote.
  ///
  /// In en, this message translates to:
  /// **'{count} rows of {name} that were not imported will be replaced, so units aren\'t counted twice.'**
  String ibkrReplaceNote(int count, String name);

  /// No description provided for @taxTitle.
  ///
  /// In en, this message translates to:
  /// **'Capital gains tax'**
  String get taxTitle;

  /// No description provided for @taxDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Informational calculation, not tax advice. It covers stocks and ETFs in the Contributions ledger, using the dates and prices recorded there. Options, short sales, splits and losses from earlier years are not supported. Dividends have a separate return. Check everything before filing.'**
  String get taxDisclaimer;

  /// No description provided for @taxCalculate.
  ///
  /// In en, this message translates to:
  /// **'Calculate'**
  String get taxCalculate;

  /// No description provided for @taxProblems.
  ///
  /// In en, this message translates to:
  /// **'The documents can\'t be made until these sales are fixed, e.g. by importing the missing purchases.'**
  String get taxProblems;

  /// No description provided for @taxExcluded.
  ///
  /// In en, this message translates to:
  /// **'Not included (no units recorded):'**
  String get taxExcluded;

  /// No description provided for @taxRunning.
  ///
  /// In en, this message translates to:
  /// **'This half-year isn\'t over yet, so the tax return can\'t be made.'**
  String get taxRunning;

  /// No description provided for @taxNoSales.
  ///
  /// In en, this message translates to:
  /// **'No sales in this period.'**
  String get taxNoSales;

  /// No description provided for @taxExempt.
  ///
  /// In en, this message translates to:
  /// **'exempt (10 years)'**
  String get taxExempt;

  /// No description provided for @taxGain.
  ///
  /// In en, this message translates to:
  /// **'Total gain'**
  String get taxGain;

  /// No description provided for @taxLoss.
  ///
  /// In en, this message translates to:
  /// **'Total loss'**
  String get taxLoss;

  /// No description provided for @taxBase.
  ///
  /// In en, this message translates to:
  /// **'Tax base'**
  String get taxBase;

  /// No description provided for @taxDue.
  ///
  /// In en, this message translates to:
  /// **'Tax (15%)'**
  String get taxDue;

  /// No description provided for @taxDeadline.
  ///
  /// In en, this message translates to:
  /// **'Filing deadline: {date}'**
  String taxDeadline(String date);

  /// No description provided for @taxXml.
  ///
  /// In en, this message translates to:
  /// **'Make PPDG-3R (XML)'**
  String get taxXml;

  /// No description provided for @taxExcel.
  ///
  /// In en, this message translates to:
  /// **'Make overview (Excel)'**
  String get taxExcel;

  /// No description provided for @taxSaved.
  ///
  /// In en, this message translates to:
  /// **'{file} saved to Google Drive, folder {folder}'**
  String taxSaved(String file, String folder);

  /// No description provided for @taxSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'The file could not be saved to Google Drive.'**
  String get taxSaveFailed;

  /// No description provided for @taxRateMissing.
  ///
  /// In en, this message translates to:
  /// **'No NBS rate for {currency} on {date}.'**
  String taxRateMissing(String currency, String date);

  /// No description provided for @taxRatesFailed.
  ///
  /// In en, this message translates to:
  /// **'The NBS rates could not be loaded. Check the connection and try again.'**
  String get taxRatesFailed;

  /// No description provided for @taxProfile.
  ///
  /// In en, this message translates to:
  /// **'Taxpayer data'**
  String get taxProfile;

  /// No description provided for @taxProfileNote.
  ///
  /// In en, this message translates to:
  /// **'Remembered only on this device and deleted when you sign out. The XML contains this data and is saved to your Google Drive, folder {folder}.'**
  String taxProfileNote(String folder);

  /// No description provided for @taxProfileIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Fill in every field: JMBG has 13 digits, the municipality code 3.'**
  String get taxProfileIncomplete;

  /// No description provided for @taxName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get taxName;

  /// No description provided for @taxAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get taxAddress;

  /// No description provided for @taxCity.
  ///
  /// In en, this message translates to:
  /// **'Municipality code'**
  String get taxCity;

  /// No description provided for @taxPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get taxPhone;

  /// No description provided for @taxIbkrAccount.
  ///
  /// In en, this message translates to:
  /// **'IBKR account (e.g. U1234567)'**
  String get taxIbkrAccount;

  /// No description provided for @taxNoPurchase.
  ///
  /// In en, this message translates to:
  /// **'{sale}: {units} sold units have no purchase.'**
  String taxNoPurchase(String sale, String units);

  /// No description provided for @taxNoOriginal.
  ///
  /// In en, this message translates to:
  /// **'{sale}: no original price for {dates}.'**
  String taxNoOriginal(String sale, String dates);

  /// No description provided for @ibkrUnsupported.
  ///
  /// In en, this message translates to:
  /// **'{row} (not supported)'**
  String ibkrUnsupported(String row);

  /// No description provided for @ibkrUnreadable.
  ///
  /// In en, this message translates to:
  /// **'{row} (unreadable)'**
  String ibkrUnreadable(String row);

  /// No description provided for @ibkrCancelled.
  ///
  /// In en, this message translates to:
  /// **'{row} (cancelled)'**
  String ibkrCancelled(String row);

  /// No description provided for @monthCloseInvalidValue.
  ///
  /// In en, this message translates to:
  /// **'This cell shows an error or text instead of an amount: {detail}. If it is a portfolio price, wait a little and try again.'**
  String monthCloseInvalidValue(String detail);

  /// No description provided for @ledgerAddFailed.
  ///
  /// In en, this message translates to:
  /// **'The holding or its purchase could not be saved. The table may be full.'**
  String get ledgerAddFailed;

  /// No description provided for @ledgerCommission.
  ///
  /// In en, this message translates to:
  /// **'fee {amount}'**
  String ledgerCommission(String amount);

  /// No description provided for @ledgerCommissionsTotal.
  ///
  /// In en, this message translates to:
  /// **'Trading fees in total: {amount} (included in the profit)'**
  String ledgerCommissionsTotal(String amount);

  /// No description provided for @dividendsTitle.
  ///
  /// In en, this message translates to:
  /// **'Dividends (PP OPO)'**
  String get dividendsTitle;

  /// No description provided for @dividendsIntro.
  ///
  /// In en, this message translates to:
  /// **'Pick one or more IBKR Activity Statements in CSV (English). Each dividend gets its own PP OPO return, due 30 days after the payment.'**
  String get dividendsIntro;

  /// No description provided for @dividendsDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Informational calculation, not tax advice. Interest on late returns is left at 0 in the XML: check it on ePorezi. Interest on cash and bonds is not supported. Check everything before filing.'**
  String get dividendsDisclaimer;

  /// No description provided for @dividendsNotRecognized.
  ///
  /// In en, this message translates to:
  /// **'One of the files is not an IBKR Activity Statement.'**
  String get dividendsNotRecognized;

  /// No description provided for @dividendsNone.
  ///
  /// In en, this message translates to:
  /// **'The files contain no dividends.'**
  String get dividendsNone;

  /// No description provided for @dividendsUnreadable.
  ///
  /// In en, this message translates to:
  /// **'These rows could not be read:'**
  String get dividendsUnreadable;

  /// No description provided for @dividendsUncredited.
  ///
  /// In en, this message translates to:
  /// **'This tax withheld abroad could not be matched to one dividend and is not deducted:'**
  String get dividendsUncredited;

  /// No description provided for @dividendsForeign.
  ///
  /// In en, this message translates to:
  /// **'withheld abroad {amount}'**
  String dividendsForeign(String amount);

  /// No description provided for @dividendsDue.
  ///
  /// In en, this message translates to:
  /// **'Tax due: {amount} RSD'**
  String dividendsDue(String amount);

  /// No description provided for @dividendsDueTotal.
  ///
  /// In en, this message translates to:
  /// **'Tax due in total'**
  String get dividendsDueTotal;

  /// No description provided for @dividendsLate.
  ///
  /// In en, this message translates to:
  /// **'Late, deadline was {date}'**
  String dividendsLate(String date);

  /// No description provided for @dividendsEstimated.
  ///
  /// In en, this message translates to:
  /// **'NBS has no {currency} rate. Converted with the rate from the statement, so check it.'**
  String dividendsEstimated(String currency);

  /// No description provided for @dividendsXml.
  ///
  /// In en, this message translates to:
  /// **'Make XML'**
  String get dividendsXml;

  /// No description provided for @dividendsXmlAll.
  ///
  /// In en, this message translates to:
  /// **'Make all XML files: {count}'**
  String dividendsXmlAll(int count);

  /// No description provided for @dividendsSaved.
  ///
  /// In en, this message translates to:
  /// **'{count} files saved to Google Drive, folder {folder}'**
  String dividendsSaved(int count, String folder);

  /// No description provided for @dividendsSavedPart.
  ///
  /// In en, this message translates to:
  /// **'Saved {done} of {count} files. The rest could not be saved to Google Drive.'**
  String dividendsSavedPart(int done, int count);

  /// No description provided for @addSpendingTitle.
  ///
  /// In en, this message translates to:
  /// **'Add variable expense'**
  String get addSpendingTitle;

  /// No description provided for @addSpendingDescription.
  ///
  /// In en, this message translates to:
  /// **'Name of expense'**
  String get addSpendingDescription;

  /// No description provided for @addSpendingAnother.
  ///
  /// In en, this message translates to:
  /// **'Add another'**
  String get addSpendingAnother;

  /// No description provided for @addSpendingNoCategories.
  ///
  /// In en, this message translates to:
  /// **'No spending categories yet. Add them under Categories.'**
  String get addSpendingNoCategories;

  /// No description provided for @addSpendingAdded.
  ///
  /// In en, this message translates to:
  /// **'Added {amount} · {category}'**
  String addSpendingAdded(String amount, String category);

  /// No description provided for @addSpendingCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get addSpendingCategory;

  /// No description provided for @addSpendingPickCategory.
  ///
  /// In en, this message translates to:
  /// **'Choose a category'**
  String get addSpendingPickCategory;

  /// No description provided for @addSpendingNameHint.
  ///
  /// In en, this message translates to:
  /// **'Tap to enter a name'**
  String get addSpendingNameHint;

  /// No description provided for @addSpendingNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get addSpendingNext;

  /// No description provided for @addSpendingBackspace.
  ///
  /// In en, this message translates to:
  /// **'Delete last digit'**
  String get addSpendingBackspace;

  /// No description provided for @addSpendingFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not add spending: {error}'**
  String addSpendingFailed(String error);

  /// No description provided for @spendingDeleted.
  ///
  /// In en, this message translates to:
  /// **'Entry deleted'**
  String get spendingDeleted;

  /// No description provided for @commonUndo.
  ///
  /// In en, this message translates to:
  /// **'UNDO'**
  String get commonUndo;

  /// No description provided for @fabSpending.
  ///
  /// In en, this message translates to:
  /// **'Variable'**
  String get fabSpending;

  /// No description provided for @dashSpentThisMonth.
  ///
  /// In en, this message translates to:
  /// **'SPENT THIS MONTH'**
  String get dashSpentThisMonth;

  /// No description provided for @dashVariableOfPlan.
  ///
  /// In en, this message translates to:
  /// **'Variable {spent} of {plan}'**
  String dashVariableOfPlan(String spent, String plan);

  /// No description provided for @dashNoVariablePlan.
  ///
  /// In en, this message translates to:
  /// **'No variable budget set'**
  String get dashNoVariablePlan;

  /// No description provided for @dashDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{days} days left'**
  String dashDaysLeft(int days);

  /// No description provided for @dashSavedOfIncome.
  ///
  /// In en, this message translates to:
  /// **'Saving {percent}% · plan {plan}%'**
  String dashSavedOfIncome(int percent, int plan);

  /// No description provided for @dashGoalsActive.
  ///
  /// In en, this message translates to:
  /// **'{count} active'**
  String dashGoalsActive(int count);

  /// No description provided for @dashGoalsAvg.
  ///
  /// In en, this message translates to:
  /// **'{percent}% avg progress'**
  String dashGoalsAvg(int percent);

  /// No description provided for @dashLoansPaid.
  ///
  /// In en, this message translates to:
  /// **'{percent}% paid off'**
  String dashLoansPaid(int percent);

  /// No description provided for @dashPortfolio.
  ///
  /// In en, this message translates to:
  /// **'PORTFOLIO'**
  String get dashPortfolio;

  /// No description provided for @dashMix.
  ///
  /// In en, this message translates to:
  /// **'NET WORTH'**
  String get dashMix;

  /// No description provided for @dashGoals.
  ///
  /// In en, this message translates to:
  /// **'GOALS'**
  String get dashGoals;

  /// No description provided for @dashLoans.
  ///
  /// In en, this message translates to:
  /// **'LOANS'**
  String get dashLoans;

  /// No description provided for @mixSavings.
  ///
  /// In en, this message translates to:
  /// **'Savings'**
  String get mixSavings;

  /// No description provided for @mixPortfolio.
  ///
  /// In en, this message translates to:
  /// **'Portfolio'**
  String get mixPortfolio;

  /// No description provided for @mixAssets.
  ///
  /// In en, this message translates to:
  /// **'Assets'**
  String get mixAssets;

  /// No description provided for @spendingPlanned.
  ///
  /// In en, this message translates to:
  /// **'of {plan} planned · {left} left'**
  String spendingPlanned(String plan, String left);

  /// No description provided for @spendingOverPlan.
  ///
  /// In en, this message translates to:
  /// **'of {plan} planned · {over} over'**
  String spendingOverPlan(String plan, String over);

  /// No description provided for @projCalculator.
  ///
  /// In en, this message translates to:
  /// **'Calculator'**
  String get projCalculator;

  /// No description provided for @projPlan.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get projPlan;

  /// No description provided for @projActual.
  ///
  /// In en, this message translates to:
  /// **'Actual'**
  String get projActual;

  /// No description provided for @loanTermLabel.
  ///
  /// In en, this message translates to:
  /// **'Repayment term: choose one option'**
  String get loanTermLabel;

  /// No description provided for @loanOptionOfferTitle.
  ///
  /// In en, this message translates to:
  /// **'Option A: I know the installment'**
  String get loanOptionOfferTitle;

  /// No description provided for @loanOptionOfferHint.
  ///
  /// In en, this message translates to:
  /// **'From the bank\'s offer. The installment stays as you enter it.'**
  String get loanOptionOfferHint;

  /// No description provided for @loanOptionDateTitle.
  ///
  /// In en, this message translates to:
  /// **'Option B: I must repay by a date'**
  String get loanOptionDateTitle;

  /// No description provided for @loanOptionDateHint.
  ///
  /// In en, this message translates to:
  /// **'The app calculates the monthly installment for you.'**
  String get loanOptionDateHint;

  /// No description provided for @loanOptionDateResult.
  ///
  /// In en, this message translates to:
  /// **'Monthly installment: {amount}'**
  String loanOptionDateResult(String amount);

  /// No description provided for @loanOptionSavingTitle.
  ///
  /// In en, this message translates to:
  /// **'Option C: I set aside a fixed amount'**
  String get loanOptionSavingTitle;

  /// No description provided for @loanOptionSavingHint.
  ///
  /// In en, this message translates to:
  /// **'No interest. The payoff date is calculated from the amount.'**
  String get loanOptionSavingHint;

  /// No description provided for @loanSavingPreview.
  ///
  /// In en, this message translates to:
  /// **'Paid off in {months} months · {date}'**
  String loanSavingPreview(int months, String date);

  /// No description provided for @loanTermInstallment.
  ///
  /// In en, this message translates to:
  /// **'Installment'**
  String get loanTermInstallment;

  /// No description provided for @loanTermEndDate.
  ///
  /// In en, this message translates to:
  /// **'End date'**
  String get loanTermEndDate;

  /// No description provided for @loanTermMonths.
  ///
  /// In en, this message translates to:
  /// **'Months'**
  String get loanTermMonths;

  /// No description provided for @loanInstallmentLabel.
  ///
  /// In en, this message translates to:
  /// **'Monthly installment'**
  String get loanInstallmentLabel;

  /// No description provided for @loanEndDatePick.
  ///
  /// In en, this message translates to:
  /// **'Month of the last installment'**
  String get loanEndDatePick;

  /// No description provided for @loanMonthsLabel.
  ///
  /// In en, this message translates to:
  /// **'Number of months'**
  String get loanMonthsLabel;

  /// No description provided for @loanTermPreview.
  ///
  /// In en, this message translates to:
  /// **'{months} months · paid off {date}'**
  String loanTermPreview(int months, String date);

  /// No description provided for @projPlanOverview.
  ///
  /// In en, this message translates to:
  /// **'Plan Overview'**
  String get projPlanOverview;

  /// No description provided for @projInvested.
  ///
  /// In en, this message translates to:
  /// **'Invested'**
  String get projInvested;

  /// No description provided for @projInterest.
  ///
  /// In en, this message translates to:
  /// **'Interest'**
  String get projInterest;

  /// No description provided for @projTotalInterest.
  ///
  /// In en, this message translates to:
  /// **'Total Interest'**
  String get projTotalInterest;

  /// No description provided for @projTotalValue.
  ///
  /// In en, this message translates to:
  /// **'Total Value'**
  String get projTotalValue;

  /// No description provided for @projTotalInterestEarned.
  ///
  /// In en, this message translates to:
  /// **'Total Interest Earned'**
  String get projTotalInterestEarned;

  /// No description provided for @projAddYear.
  ///
  /// In en, this message translates to:
  /// **'Add Year'**
  String get projAddYear;

  /// No description provided for @projSavePlan.
  ///
  /// In en, this message translates to:
  /// **'Save Plan'**
  String get projSavePlan;

  /// No description provided for @projSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving...'**
  String get projSaving;

  /// No description provided for @budgetTitle.
  ///
  /// In en, this message translates to:
  /// **'Budget Configuration'**
  String get budgetTitle;

  /// No description provided for @budgetMonthlyUpdate.
  ///
  /// In en, this message translates to:
  /// **'Close this month'**
  String get budgetMonthlyUpdate;

  /// No description provided for @budgetMonthlyIncomes.
  ///
  /// In en, this message translates to:
  /// **'Monthly Incomes'**
  String get budgetMonthlyIncomes;

  /// No description provided for @budgetSavings.
  ///
  /// In en, this message translates to:
  /// **'Savings'**
  String get budgetSavings;

  /// No description provided for @budgetInvestments.
  ///
  /// In en, this message translates to:
  /// **'Investments'**
  String get budgetInvestments;

  /// No description provided for @budgetPercentage.
  ///
  /// In en, this message translates to:
  /// **'Percentage'**
  String get budgetPercentage;

  /// No description provided for @budgetAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get budgetAmount;

  /// No description provided for @budgetExpenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get budgetExpenses;

  /// No description provided for @budgetLife.
  ///
  /// In en, this message translates to:
  /// **'Life'**
  String get budgetLife;

  /// No description provided for @budgetSavePlan.
  ///
  /// In en, this message translates to:
  /// **'Save Budget Plan'**
  String get budgetSavePlan;

  /// No description provided for @goalMonthlySavings.
  ///
  /// In en, this message translates to:
  /// **'Monthly Savings'**
  String get goalMonthlySavings;

  /// No description provided for @goalRemainingAmount.
  ///
  /// In en, this message translates to:
  /// **'Remaining Amount'**
  String get goalRemainingAmount;

  /// No description provided for @goalTargetDate.
  ///
  /// In en, this message translates to:
  /// **'Target Date'**
  String get goalTargetDate;

  /// No description provided for @goalMonthsLeft.
  ///
  /// In en, this message translates to:
  /// **'Months Left'**
  String get goalMonthsLeft;

  /// No description provided for @projYear.
  ///
  /// In en, this message translates to:
  /// **'Year {year}'**
  String projYear(int year);

  /// No description provided for @goalAmountOf.
  ///
  /// In en, this message translates to:
  /// **'{current} of {target}'**
  String goalAmountOf(String current, String target);

  /// No description provided for @commonAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get commonAmount;

  /// No description provided for @commonName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get commonName;

  /// No description provided for @commonDescriptionOptional.
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get commonDescriptionOptional;

  /// No description provided for @commonCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get commonCreate;

  /// No description provided for @commonYear.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get commonYear;

  /// No description provided for @commonTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get commonTotal;

  /// No description provided for @commonAmountToRemove.
  ///
  /// In en, this message translates to:
  /// **'Amount to Remove'**
  String get commonAmountToRemove;

  /// No description provided for @commonAmountToSubtractHint.
  ///
  /// In en, this message translates to:
  /// **'Enter amount to subtract'**
  String get commonAmountToSubtractHint;

  /// No description provided for @commonNoData.
  ///
  /// In en, this message translates to:
  /// **'No data available'**
  String get commonNoData;

  /// No description provided for @commonError.
  ///
  /// In en, this message translates to:
  /// **'Error: {error}'**
  String commonError(String error);

  /// No description provided for @commonSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to save: {error}'**
  String commonSaveFailed(String error);

  /// No description provided for @commonFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed: {error}'**
  String commonFailed(String error);

  /// No description provided for @goalSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to save goal'**
  String get goalSaveFailed;

  /// No description provided for @goalDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete goal'**
  String get goalDeleteFailed;

  /// No description provided for @goalAddFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to add goal'**
  String get goalAddFailed;

  /// No description provided for @goalName.
  ///
  /// In en, this message translates to:
  /// **'Goal Name'**
  String get goalName;

  /// No description provided for @goalNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., New Car, Vacation'**
  String get goalNameHint;

  /// No description provided for @goalTargetPrice.
  ///
  /// In en, this message translates to:
  /// **'Target Price'**
  String get goalTargetPrice;

  /// No description provided for @goalTargetPriceHint.
  ///
  /// In en, this message translates to:
  /// **'Total amount needed'**
  String get goalTargetPriceHint;

  /// No description provided for @goalTargetDateHint.
  ///
  /// In en, this message translates to:
  /// **'When do you want to achieve this?'**
  String get goalTargetDateHint;

  /// No description provided for @goalAmountSaved.
  ///
  /// In en, this message translates to:
  /// **'Amount Saved'**
  String get goalAmountSaved;

  /// No description provided for @goalAmountSavedHint.
  ///
  /// In en, this message translates to:
  /// **'How much have you saved? (update monthly)'**
  String get goalAmountSavedHint;

  /// No description provided for @goalAmountToAdd.
  ///
  /// In en, this message translates to:
  /// **'Amount to Add'**
  String get goalAmountToAdd;

  /// No description provided for @goalAmountToAddHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your monthly savings'**
  String get goalAmountToAddHint;

  /// No description provided for @goalByMonths.
  ///
  /// In en, this message translates to:
  /// **'Or set by number of months'**
  String get goalByMonths;

  /// No description provided for @goalByMonthsHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., 12 fills the date 1 year out'**
  String get goalByMonthsHint;

  /// No description provided for @goalMonthsSuffix.
  ///
  /// In en, this message translates to:
  /// **'months'**
  String get goalMonthsSuffix;

  /// No description provided for @emergencyTargetAmount.
  ///
  /// In en, this message translates to:
  /// **'Target amount'**
  String get emergencyTargetAmount;

  /// No description provided for @emergencyQuickPick.
  ///
  /// In en, this message translates to:
  /// **'Quick pick'**
  String get emergencyQuickPick;

  /// No description provided for @emergencyCreated.
  ///
  /// In en, this message translates to:
  /// **'Emergency fund created'**
  String get emergencyCreated;

  /// No description provided for @emergencyCreateFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to create emergency fund'**
  String get emergencyCreateFailed;

  /// No description provided for @loanSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to save loan'**
  String get loanSaveFailed;

  /// No description provided for @loanDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete loan'**
  String get loanDeleteFailed;

  /// No description provided for @loanAddFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to add loan'**
  String get loanAddFailed;

  /// No description provided for @loanName.
  ///
  /// In en, this message translates to:
  /// **'Loan Name'**
  String get loanName;

  /// No description provided for @loanNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., Home Loan, Car Loan'**
  String get loanNameHint;

  /// No description provided for @loanPrincipal.
  ///
  /// In en, this message translates to:
  /// **'Principal Amount'**
  String get loanPrincipal;

  /// No description provided for @loanPrincipalTotal.
  ///
  /// In en, this message translates to:
  /// **'Principal Amount (Total Loan)'**
  String get loanPrincipalTotal;

  /// No description provided for @loanPrincipalHint.
  ///
  /// In en, this message translates to:
  /// **'Original loan amount'**
  String get loanPrincipalHint;

  /// No description provided for @loanTotalPaid.
  ///
  /// In en, this message translates to:
  /// **'Principal paid'**
  String get loanTotalPaid;

  /// No description provided for @loanInterestPaid.
  ///
  /// In en, this message translates to:
  /// **'Interest paid (optional)'**
  String get loanInterestPaid;

  /// No description provided for @loanInterestRate.
  ///
  /// In en, this message translates to:
  /// **'Interest rate % (optional)'**
  String get loanInterestRate;

  /// No description provided for @loanStartDate.
  ///
  /// In en, this message translates to:
  /// **'Loan start month (optional)'**
  String get loanStartDate;

  /// No description provided for @loanStartDateHint.
  ///
  /// In en, this message translates to:
  /// **'Fills in principal and interest paid so far. You can still edit them.'**
  String get loanStartDateHint;

  /// No description provided for @loanSummaryInterestPaid.
  ///
  /// In en, this message translates to:
  /// **'Interest paid'**
  String get loanSummaryInterestPaid;

  /// No description provided for @loanPayoffDate.
  ///
  /// In en, this message translates to:
  /// **'Payoff date'**
  String get loanPayoffDate;

  /// No description provided for @fixedLoansHeader.
  ///
  /// In en, this message translates to:
  /// **'Loans (included in Loan payments)'**
  String get fixedLoansHeader;

  /// No description provided for @loanTotalPaidHint.
  ///
  /// In en, this message translates to:
  /// **'Principal repaid so far (update monthly)'**
  String get loanTotalPaidHint;

  /// No description provided for @loanPaymentAmount.
  ///
  /// In en, this message translates to:
  /// **'Payment Amount'**
  String get loanPaymentAmount;

  /// No description provided for @loanPaymentHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your monthly payment'**
  String get loanPaymentHint;

  /// No description provided for @loansSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving loans...'**
  String get loansSaving;

  /// No description provided for @projDiff.
  ///
  /// In en, this message translates to:
  /// **'Diff'**
  String get projDiff;

  /// No description provided for @projInitialInvestment.
  ///
  /// In en, this message translates to:
  /// **'Initial Investment'**
  String get projInitialInvestment;

  /// No description provided for @projMonthlyContribution.
  ///
  /// In en, this message translates to:
  /// **'Monthly Contribution'**
  String get projMonthlyContribution;

  /// No description provided for @projExpectedReturn.
  ///
  /// In en, this message translates to:
  /// **'Expected Annual Return'**
  String get projExpectedReturn;

  /// No description provided for @projInvestmentPeriod.
  ///
  /// In en, this message translates to:
  /// **'Investment Period'**
  String get projInvestmentPeriod;

  /// No description provided for @projTotalPrincipal.
  ///
  /// In en, this message translates to:
  /// **'Total Principal'**
  String get projTotalPrincipal;

  /// No description provided for @projPrincipal.
  ///
  /// In en, this message translates to:
  /// **'Principal'**
  String get projPrincipal;

  /// No description provided for @projConfigurePlan.
  ///
  /// In en, this message translates to:
  /// **'Configure plan'**
  String get projConfigurePlan;

  /// No description provided for @projTotalInvested.
  ///
  /// In en, this message translates to:
  /// **'Total Invested'**
  String get projTotalInvested;

  /// No description provided for @projDeleteYearTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Year?'**
  String get projDeleteYearTitle;

  /// No description provided for @projAddPerformanceYear.
  ///
  /// In en, this message translates to:
  /// **'Add Performance Year'**
  String get projAddPerformanceYear;

  /// No description provided for @loanCalcYears.
  ///
  /// In en, this message translates to:
  /// **'Years'**
  String get loanCalcYears;

  /// No description provided for @loanCalcBalance.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get loanCalcBalance;

  /// No description provided for @loanCalcPrincipalInterest.
  ///
  /// In en, this message translates to:
  /// **'Principal/Interest'**
  String get loanCalcPrincipalInterest;

  /// No description provided for @loanCalcApartmentPrice.
  ///
  /// In en, this message translates to:
  /// **'Total Apartment Price'**
  String get loanCalcApartmentPrice;

  /// No description provided for @loanCalcDownPayment.
  ///
  /// In en, this message translates to:
  /// **'Down Payment'**
  String get loanCalcDownPayment;

  /// No description provided for @loanCalcVariableRate.
  ///
  /// In en, this message translates to:
  /// **'Variable Interest Rate'**
  String get loanCalcVariableRate;

  /// No description provided for @loanCalcFixedPeriod.
  ///
  /// In en, this message translates to:
  /// **'Fixed Rate Period'**
  String get loanCalcFixedPeriod;

  /// No description provided for @loanCalcTerm.
  ///
  /// In en, this message translates to:
  /// **'Loan Term'**
  String get loanCalcTerm;

  /// No description provided for @loanCalcExtraPayment.
  ///
  /// In en, this message translates to:
  /// **'Recurring Monthly Extra Payment'**
  String get loanCalcExtraPayment;

  /// No description provided for @loanCalcStandardMonthly.
  ///
  /// In en, this message translates to:
  /// **'Standard Monthly'**
  String get loanCalcStandardMonthly;

  /// No description provided for @loanCalcStandardInterest.
  ///
  /// In en, this message translates to:
  /// **'Standard Interest'**
  String get loanCalcStandardInterest;

  /// No description provided for @loanCalcMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get loanCalcMonth;

  /// No description provided for @loanCalcFileName.
  ///
  /// In en, this message translates to:
  /// **'Enter file name'**
  String get loanCalcFileName;

  /// No description provided for @loanCalcExtraPerMonth.
  ///
  /// In en, this message translates to:
  /// **'Extra per month'**
  String get loanCalcExtraPerMonth;

  /// No description provided for @fixedCategoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Category (e.g., Rent, Bills)'**
  String get fixedCategoryLabel;

  /// No description provided for @fixedSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to save fixed expenses'**
  String get fixedSaveFailed;

  /// No description provided for @spendingNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name (e.g., Groceries, Lunch)'**
  String get spendingNameLabel;

  /// No description provided for @loginSignInFailed.
  ///
  /// In en, this message translates to:
  /// **'Sign in failed. Please try again.'**
  String get loginSignInFailed;

  /// No description provided for @budgetSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to save budget plan'**
  String get budgetSaveFailed;

  /// No description provided for @portfolioAddInvestment.
  ///
  /// In en, this message translates to:
  /// **'Add Investment'**
  String get portfolioAddInvestment;

  /// No description provided for @portfolioInvestmentName.
  ///
  /// In en, this message translates to:
  /// **'Investment Name'**
  String get portfolioInvestmentName;

  /// No description provided for @portfolioCurrentBalance.
  ///
  /// In en, this message translates to:
  /// **'Current Balance'**
  String get portfolioCurrentBalance;

  /// No description provided for @portfolioUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to update investment'**
  String get portfolioUpdateFailed;

  /// No description provided for @portfolioDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete investment'**
  String get portfolioDeleteFailed;

  /// No description provided for @portfolioRecordFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to record — is the sheet upgraded?'**
  String get portfolioRecordFailed;

  /// No description provided for @portfolioBuy.
  ///
  /// In en, this message translates to:
  /// **'Buy / add to position'**
  String get portfolioBuy;

  /// No description provided for @portfolioBuyHint.
  ///
  /// In en, this message translates to:
  /// **'Record a purchase (date, units, price)'**
  String get portfolioBuyHint;

  /// No description provided for @portfolioSell.
  ///
  /// In en, this message translates to:
  /// **'Sell / withdraw'**
  String get portfolioSell;

  /// No description provided for @portfolioSellHint.
  ///
  /// In en, this message translates to:
  /// **'Record a sale (date, units, price)'**
  String get portfolioSellHint;

  /// No description provided for @portfolioEditName.
  ///
  /// In en, this message translates to:
  /// **'Edit name'**
  String get portfolioEditName;

  /// No description provided for @portfolioEditNameHint.
  ///
  /// In en, this message translates to:
  /// **'Rename this holding'**
  String get portfolioEditNameHint;

  /// No description provided for @portfolioRemoveHint.
  ///
  /// In en, this message translates to:
  /// **'Remove this holding from the sheet'**
  String get portfolioRemoveHint;

  /// No description provided for @portfolioCompounding.
  ///
  /// In en, this message translates to:
  /// **'Compounding'**
  String get portfolioCompounding;

  /// No description provided for @expensesNoData.
  ///
  /// In en, this message translates to:
  /// **'No expenses data found'**
  String get expensesNoData;

  /// No description provided for @expensesLoadError.
  ///
  /// In en, this message translates to:
  /// **'Error loading expenses: {error}'**
  String expensesLoadError(String error);

  /// No description provided for @goalsLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load goals. Check the connection to your FinWise sheet.'**
  String get goalsLoadError;

  /// No description provided for @loansLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load loans. Check the connection to your FinWise sheet.'**
  String get loansLoadError;

  /// No description provided for @budgetLoadNoData.
  ///
  /// In en, this message translates to:
  /// **'Could not load plan data'**
  String get budgetLoadNoData;

  /// No description provided for @budgetLoadError.
  ///
  /// In en, this message translates to:
  /// **'Error loading plan data: {error}'**
  String budgetLoadError(String error);

  /// No description provided for @portfolioLoadError.
  ///
  /// In en, this message translates to:
  /// **'Error loading portfolio: {error}'**
  String portfolioLoadError(String error);

  /// No description provided for @portfolioNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., S&P 500'**
  String get portfolioNameHint;

  /// No description provided for @portfolioTickerLabel.
  ///
  /// In en, this message translates to:
  /// **'Ticker (optional)'**
  String get portfolioTickerLabel;

  /// No description provided for @portfolioTickerHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., NASDAQ:VOO'**
  String get portfolioTickerHint;

  /// No description provided for @portfolioAsOf.
  ///
  /// In en, this message translates to:
  /// **'As of: {date}'**
  String portfolioAsOf(String date);

  /// No description provided for @portfolioUnitsHeld.
  ///
  /// In en, this message translates to:
  /// **'Units held'**
  String get portfolioUnitsHeld;

  /// No description provided for @portfolioAvgPrice.
  ///
  /// In en, this message translates to:
  /// **'Average price per unit'**
  String get portfolioAvgPrice;

  /// No description provided for @portfolioTotalCostNet.
  ///
  /// In en, this message translates to:
  /// **'Total cost (net)'**
  String get portfolioTotalCostNet;

  /// No description provided for @portfolioCommission.
  ///
  /// In en, this message translates to:
  /// **'Commission / fees (optional)'**
  String get portfolioCommission;

  /// No description provided for @portfolioCurrentValue.
  ///
  /// In en, this message translates to:
  /// **'Current value'**
  String get portfolioCurrentValue;

  /// No description provided for @portfolioCostBasis.
  ///
  /// In en, this message translates to:
  /// **'Amount invested (cost basis)'**
  String get portfolioCostBasis;

  /// No description provided for @portfolioCostBasisHint.
  ///
  /// In en, this message translates to:
  /// **'defaults to current value'**
  String get portfolioCostBasisHint;

  /// No description provided for @portfolioEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Investment'**
  String get portfolioEditTitle;

  /// No description provided for @portfolioDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Investment'**
  String get portfolioDeleteTitle;

  /// No description provided for @portfolioDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete \"{name}\"?'**
  String portfolioDeleteConfirm(String name);

  /// No description provided for @portfolioBuyTitle.
  ///
  /// In en, this message translates to:
  /// **'Buy {name}'**
  String portfolioBuyTitle(String name);

  /// No description provided for @portfolioSellTitle.
  ///
  /// In en, this message translates to:
  /// **'Sell {name}'**
  String portfolioSellTitle(String name);

  /// No description provided for @portfolioDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Date: {date}'**
  String portfolioDateLabel(String date);

  /// No description provided for @portfolioBuyAction.
  ///
  /// In en, this message translates to:
  /// **'Buy'**
  String get portfolioBuyAction;

  /// No description provided for @portfolioSellAction.
  ///
  /// In en, this message translates to:
  /// **'Sell'**
  String get portfolioSellAction;

  /// No description provided for @portfolioNumUnits.
  ///
  /// In en, this message translates to:
  /// **'Number of units'**
  String get portfolioNumUnits;

  /// No description provided for @portfolioPricePerUnit.
  ///
  /// In en, this message translates to:
  /// **'Price per unit'**
  String get portfolioPricePerUnit;

  /// No description provided for @portfolioTotalAmount.
  ///
  /// In en, this message translates to:
  /// **'Total amount'**
  String get portfolioTotalAmount;

  /// No description provided for @portfolioLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading your portfolio...'**
  String get portfolioLoading;

  /// No description provided for @portfolioTotalBalance.
  ///
  /// In en, this message translates to:
  /// **'Total Balance'**
  String get portfolioTotalBalance;

  /// No description provided for @portfolioTotalInvested.
  ///
  /// In en, this message translates to:
  /// **'Total Invested'**
  String get portfolioTotalInvested;

  /// No description provided for @portfolioProfit.
  ///
  /// In en, this message translates to:
  /// **'Profit'**
  String get portfolioProfit;

  /// No description provided for @portfolioNoContributions.
  ///
  /// In en, this message translates to:
  /// **'No contributions yet this month'**
  String get portfolioNoContributions;

  /// No description provided for @portfolioInvestedThisMonth.
  ///
  /// In en, this message translates to:
  /// **'Invested this month: {amount}'**
  String portfolioInvestedThisMonth(String amount);

  /// No description provided for @portfolioTrend.
  ///
  /// In en, this message translates to:
  /// **'Portfolio Trend'**
  String get portfolioTrend;

  /// No description provided for @portfolioBalance.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get portfolioBalance;

  /// No description provided for @portfolioEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No investments yet'**
  String get portfolioEmptyTitle;

  /// No description provided for @portfolioEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Tap + to add an investment'**
  String get portfolioEmptyHint;

  /// No description provided for @portfolioInvestmentsCount.
  ///
  /// In en, this message translates to:
  /// **'Investments ({count})'**
  String portfolioInvestmentsCount(int count);

  /// No description provided for @statAllMetrics.
  ///
  /// In en, this message translates to:
  /// **'All Metrics'**
  String get statAllMetrics;

  /// No description provided for @statIncomes.
  ///
  /// In en, this message translates to:
  /// **'Incomes'**
  String get statIncomes;

  /// No description provided for @statNetWorth.
  ///
  /// In en, this message translates to:
  /// **'Net Worth'**
  String get statNetWorth;

  /// No description provided for @statNetWorthTrend.
  ///
  /// In en, this message translates to:
  /// **'Net Worth Trend'**
  String get statNetWorthTrend;

  /// No description provided for @statYearlyAverages.
  ///
  /// In en, this message translates to:
  /// **'Yearly Averages'**
  String get statYearlyAverages;

  /// No description provided for @statSavingsDelta.
  ///
  /// In en, this message translates to:
  /// **'Savings (Monthly Δ)'**
  String get statSavingsDelta;

  /// No description provided for @statLifeExpenses.
  ///
  /// In en, this message translates to:
  /// **'Variable expenses'**
  String get statLifeExpenses;

  /// No description provided for @statAnnualSummary.
  ///
  /// In en, this message translates to:
  /// **'Annual Summary'**
  String get statAnnualSummary;

  /// No description provided for @statDataHistory.
  ///
  /// In en, this message translates to:
  /// **'Data History'**
  String get statDataHistory;

  /// No description provided for @whatIfTitle.
  ///
  /// In en, this message translates to:
  /// **'What if I pay extra?'**
  String get whatIfTitle;

  /// No description provided for @whatIfPaidOff.
  ///
  /// In en, this message translates to:
  /// **'This loan is already paid off. 🎉'**
  String get whatIfPaidOff;

  /// No description provided for @whatIfNoPayment.
  ///
  /// In en, this message translates to:
  /// **'Add a monthly payment to this loan to model extra payments.'**
  String get whatIfNoPayment;

  /// No description provided for @whatIfModel.
  ///
  /// In en, this message translates to:
  /// **'Model an extra amount on top of your {amount} monthly payment.'**
  String whatIfModel(String amount);

  /// No description provided for @whatIfPayoffTime.
  ///
  /// In en, this message translates to:
  /// **'Payoff time'**
  String get whatIfPayoffTime;

  /// No description provided for @whatIfAddAmount.
  ///
  /// In en, this message translates to:
  /// **'Add an amount to see your savings.'**
  String get whatIfAddAmount;

  /// No description provided for @whatIfSooner.
  ///
  /// In en, this message translates to:
  /// **'Pay off {duration} sooner.'**
  String whatIfSooner(String duration);

  /// No description provided for @whatIfYears.
  ///
  /// In en, this message translates to:
  /// **'{years}y'**
  String whatIfYears(int years);

  /// No description provided for @nwAssets.
  ///
  /// In en, this message translates to:
  /// **'Assets'**
  String get nwAssets;

  /// No description provided for @nwPortfolio.
  ///
  /// In en, this message translates to:
  /// **'Portfolio'**
  String get nwPortfolio;

  /// No description provided for @nwBreakdownTitle.
  ///
  /// In en, this message translates to:
  /// **'Net Worth Breakdown'**
  String get nwBreakdownTitle;

  /// No description provided for @nwNoAllocation.
  ///
  /// In en, this message translates to:
  /// **'No allocation data'**
  String get nwNoAllocation;

  /// No description provided for @nwTotalNetWorth.
  ///
  /// In en, this message translates to:
  /// **'Total Net Worth'**
  String get nwTotalNetWorth;

  /// No description provided for @nwTapHint.
  ///
  /// In en, this message translates to:
  /// **'Tap on any category to view details'**
  String get nwTapHint;

  /// No description provided for @incomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get incomeTitle;

  /// No description provided for @spendingExpenseFallback.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get spendingExpenseFallback;

  /// No description provided for @commonOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get commonOther;

  /// No description provided for @commonDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get commonDiscard;

  /// No description provided for @commonNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get commonNotSet;

  /// No description provided for @commonUnsavedTitle.
  ///
  /// In en, this message translates to:
  /// **'Unsaved Changes'**
  String get commonUnsavedTitle;

  /// No description provided for @commonUnsavedBody.
  ///
  /// In en, this message translates to:
  /// **'You have unsaved changes. Do you want to discard them?'**
  String get commonUnsavedBody;

  /// No description provided for @commonUnsavedBanner.
  ///
  /// In en, this message translates to:
  /// **'You have unsaved changes'**
  String get commonUnsavedBanner;

  /// No description provided for @commonSortBy.
  ///
  /// In en, this message translates to:
  /// **'Sort By'**
  String get commonSortBy;

  /// No description provided for @sortValueAsc.
  ///
  /// In en, this message translates to:
  /// **'Value (Low to High)'**
  String get sortValueAsc;

  /// No description provided for @sortValueDesc.
  ///
  /// In en, this message translates to:
  /// **'Value (High to Low)'**
  String get sortValueDesc;

  /// No description provided for @sortUpdatedNewest.
  ///
  /// In en, this message translates to:
  /// **'Recently Updated (Newest)'**
  String get sortUpdatedNewest;

  /// No description provided for @sortUpdatedOldest.
  ///
  /// In en, this message translates to:
  /// **'Recently Updated (Oldest)'**
  String get sortUpdatedOldest;

  /// No description provided for @lifeAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Life Expense'**
  String get lifeAddTitle;

  /// No description provided for @fixedDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Expense'**
  String get fixedDeleteTitle;

  /// No description provided for @fixedDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete \"{name}\"?'**
  String fixedDeleteConfirm(String name);

  /// No description provided for @fixedExpensesTitle.
  ///
  /// In en, this message translates to:
  /// **'Fixed Expenses'**
  String get fixedExpensesTitle;

  /// No description provided for @detailEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit {name}'**
  String detailEditTitle(String name);

  /// No description provided for @detailMonthlyPaymentAmt.
  ///
  /// In en, this message translates to:
  /// **'Monthly Payment: {amount}'**
  String detailMonthlyPaymentAmt(String amount);

  /// No description provided for @detailOutstandingAmt.
  ///
  /// In en, this message translates to:
  /// **'Outstanding: {amount}'**
  String detailOutstandingAmt(String amount);

  /// No description provided for @detailMonthsLeftN.
  ///
  /// In en, this message translates to:
  /// **'Months Left: {count}'**
  String detailMonthsLeftN(String count);

  /// No description provided for @detailCompletedPct.
  ///
  /// In en, this message translates to:
  /// **'Completed: {percent}%'**
  String detailCompletedPct(String percent);

  /// No description provided for @detailTotalPaidAmt.
  ///
  /// In en, this message translates to:
  /// **'Principal paid: {amount}'**
  String detailTotalPaidAmt(String amount);

  /// No description provided for @detailDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete \"{name}\"?\n\nThis will remove the entire row from the spreadsheet.'**
  String detailDeleteConfirm(String name);

  /// No description provided for @loanAddPayment.
  ///
  /// In en, this message translates to:
  /// **'Add Payment'**
  String get loanAddPayment;

  /// No description provided for @loanRemovePayment.
  ///
  /// In en, this message translates to:
  /// **'Remove Payment'**
  String get loanRemovePayment;

  /// No description provided for @loanPaymentRemoved.
  ///
  /// In en, this message translates to:
  /// **'Payment removed successfully'**
  String get loanPaymentRemoved;

  /// No description provided for @loanDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Loan'**
  String get loanDeleteTitle;

  /// No description provided for @loanMonthlyPayment.
  ///
  /// In en, this message translates to:
  /// **'Monthly Payment'**
  String get loanMonthlyPayment;

  /// No description provided for @loanFromDate.
  ///
  /// In en, this message translates to:
  /// **'From date'**
  String get loanFromDate;

  /// No description provided for @loanOutstanding.
  ///
  /// In en, this message translates to:
  /// **'Outstanding'**
  String get loanOutstanding;

  /// No description provided for @loansEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Tap + to add a loan'**
  String get loansEmptyHint;

  /// No description provided for @goalMonthlySavingsAmt.
  ///
  /// In en, this message translates to:
  /// **'Monthly Savings: {amount}'**
  String goalMonthlySavingsAmt(String amount);

  /// No description provided for @goalRemainingAmt.
  ///
  /// In en, this message translates to:
  /// **'Remaining: {amount}'**
  String goalRemainingAmt(String amount);

  /// No description provided for @goalProgressPct.
  ///
  /// In en, this message translates to:
  /// **'Progress: {percent}%'**
  String goalProgressPct(String percent);

  /// No description provided for @goalAddSavings.
  ///
  /// In en, this message translates to:
  /// **'Add Savings'**
  String get goalAddSavings;

  /// No description provided for @goalRemoveSavings.
  ///
  /// In en, this message translates to:
  /// **'Remove Savings'**
  String get goalRemoveSavings;

  /// No description provided for @goalSavingsRemoved.
  ///
  /// In en, this message translates to:
  /// **'Savings removed successfully'**
  String get goalSavingsRemoved;

  /// No description provided for @goalDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Goal'**
  String get goalDeleteTitle;

  /// No description provided for @goalCurrentSavedAmt.
  ///
  /// In en, this message translates to:
  /// **'Current Amount Saved: {amount}'**
  String goalCurrentSavedAmt(String amount);

  /// No description provided for @goalTargetAmt.
  ///
  /// In en, this message translates to:
  /// **'Target: {amount}'**
  String goalTargetAmt(String amount);

  /// No description provided for @goalTargetMonthYear.
  ///
  /// In en, this message translates to:
  /// **'Target: {month}/{year}'**
  String goalTargetMonthYear(int month, int year);

  /// No description provided for @portfolioRecordingBuy.
  ///
  /// In en, this message translates to:
  /// **'Recording purchase…'**
  String get portfolioRecordingBuy;

  /// No description provided for @portfolioRecordingSell.
  ///
  /// In en, this message translates to:
  /// **'Recording sale…'**
  String get portfolioRecordingSell;

  /// No description provided for @lcExportTitle.
  ///
  /// In en, this message translates to:
  /// **'Export Document'**
  String get lcExportTitle;

  /// No description provided for @lcEnterFileName.
  ///
  /// In en, this message translates to:
  /// **'Enter file name:'**
  String get lcEnterFileName;

  /// No description provided for @lcExport.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get lcExport;

  /// No description provided for @lcApartmentDetails.
  ///
  /// In en, this message translates to:
  /// **'Apartment Details'**
  String get lcApartmentDetails;

  /// No description provided for @lcDownPaymentAmount.
  ///
  /// In en, this message translates to:
  /// **'Down Payment Amount:'**
  String get lcDownPaymentAmount;

  /// No description provided for @lcLoanAmount.
  ///
  /// In en, this message translates to:
  /// **'Loan Amount:'**
  String get lcLoanAmount;

  /// No description provided for @lcLoanTerms.
  ///
  /// In en, this message translates to:
  /// **'Loan Terms'**
  String get lcLoanTerms;

  /// No description provided for @lcRateType.
  ///
  /// In en, this message translates to:
  /// **'Interest Rate Type'**
  String get lcRateType;

  /// No description provided for @lcFixed.
  ///
  /// In en, this message translates to:
  /// **'Fixed'**
  String get lcFixed;

  /// No description provided for @lcCombined.
  ///
  /// In en, this message translates to:
  /// **'Combined'**
  String get lcCombined;

  /// No description provided for @lcVariable.
  ///
  /// In en, this message translates to:
  /// **'Variable'**
  String get lcVariable;

  /// No description provided for @lcFixedRate.
  ///
  /// In en, this message translates to:
  /// **'Fixed Interest Rate'**
  String get lcFixedRate;

  /// No description provided for @lcAnnualRate.
  ///
  /// In en, this message translates to:
  /// **'Annual Interest Rate'**
  String get lcAnnualRate;

  /// No description provided for @lcUnit.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get lcUnit;

  /// No description provided for @lcExtraPayments.
  ///
  /// In en, this message translates to:
  /// **'Extra Payments (Optional)'**
  String get lcExtraPayments;

  /// No description provided for @lcAddEarly.
  ///
  /// In en, this message translates to:
  /// **'Add One-Time Early Payments'**
  String get lcAddEarly;

  /// No description provided for @lcEarlyCount.
  ///
  /// In en, this message translates to:
  /// **'Early Payments ({count})'**
  String lcEarlyCount(int count);

  /// No description provided for @lcRequired.
  ///
  /// In en, this message translates to:
  /// **'This field is required'**
  String get lcRequired;

  /// No description provided for @lcInvalidNumber.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid number'**
  String get lcInvalidNumber;

  /// No description provided for @lcPositiveNumber.
  ///
  /// In en, this message translates to:
  /// **'Please enter a positive number'**
  String get lcPositiveNumber;

  /// No description provided for @lcExporting.
  ///
  /// In en, this message translates to:
  /// **'Exporting...'**
  String get lcExporting;

  /// No description provided for @lcExportExcel.
  ///
  /// In en, this message translates to:
  /// **'Export to Excel'**
  String get lcExportExcel;

  /// No description provided for @lcReduceTermStrategy.
  ///
  /// In en, this message translates to:
  /// **'Reduce Term Strategy'**
  String get lcReduceTermStrategy;

  /// No description provided for @lcTimeSaved.
  ///
  /// In en, this message translates to:
  /// **'Time Saved'**
  String get lcTimeSaved;

  /// No description provided for @lcMonthsShort.
  ///
  /// In en, this message translates to:
  /// **'{count} mo'**
  String lcMonthsShort(int count);

  /// No description provided for @lcInterestSaved.
  ///
  /// In en, this message translates to:
  /// **'Interest Saved'**
  String get lcInterestSaved;

  /// No description provided for @lcReducePaymentStrategy.
  ///
  /// In en, this message translates to:
  /// **'Reduce Payment Strategy'**
  String get lcReducePaymentStrategy;

  /// No description provided for @lcNewPayment.
  ///
  /// In en, this message translates to:
  /// **'New Payment'**
  String get lcNewPayment;

  /// No description provided for @lcAmortization.
  ///
  /// In en, this message translates to:
  /// **'Amortization'**
  String get lcAmortization;

  /// No description provided for @lcYearly.
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get lcYearly;

  /// No description provided for @lcEarlyPayment.
  ///
  /// In en, this message translates to:
  /// **'Early Payment'**
  String get lcEarlyPayment;

  /// No description provided for @lcExtraPayment.
  ///
  /// In en, this message translates to:
  /// **'Extra Payment'**
  String get lcExtraPayment;

  /// No description provided for @lcOneTimePayment.
  ///
  /// In en, this message translates to:
  /// **'One-Time Payment'**
  String get lcOneTimePayment;

  /// No description provided for @lcRemaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get lcRemaining;

  /// No description provided for @lcStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get lcStandard;

  /// No description provided for @lcReduceTerm.
  ///
  /// In en, this message translates to:
  /// **'Reduce Term'**
  String get lcReduceTerm;

  /// No description provided for @lcReducePayment.
  ///
  /// In en, this message translates to:
  /// **'Reduce Payment'**
  String get lcReducePayment;

  /// No description provided for @lcOneTimeEarly.
  ///
  /// In en, this message translates to:
  /// **'One-Time Early Payments'**
  String get lcOneTimeEarly;

  /// No description provided for @lcNoEarly.
  ///
  /// In en, this message translates to:
  /// **'No early payments scheduled'**
  String get lcNoEarly;

  /// No description provided for @lcPeriodYearsMonths.
  ///
  /// In en, this message translates to:
  /// **'{years}y {months}m'**
  String lcPeriodYearsMonths(int years, int months);

  /// No description provided for @lcPeriodMonths.
  ///
  /// In en, this message translates to:
  /// **'{months}m'**
  String lcPeriodMonths(int months);

  /// No description provided for @lcTooltipYearsMonths.
  ///
  /// In en, this message translates to:
  /// **'Y{years}M{months}'**
  String lcTooltipYearsMonths(int years, int months);

  /// No description provided for @lcTooltipMonths.
  ///
  /// In en, this message translates to:
  /// **'M{months}'**
  String lcTooltipMonths(int months);

  /// No description provided for @lcPrincipalAmount.
  ///
  /// In en, this message translates to:
  /// **'Principal: {amount}'**
  String lcPrincipalAmount(String amount);

  /// No description provided for @lcInterestAmount.
  ///
  /// In en, this message translates to:
  /// **'Interest: {amount}'**
  String lcInterestAmount(String amount);

  /// No description provided for @lcTotalAmount.
  ///
  /// In en, this message translates to:
  /// **'Total: {amount}'**
  String lcTotalAmount(String amount);

  /// No description provided for @loginChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking your FinWise data...'**
  String get loginChecking;

  /// No description provided for @loginSigningIn.
  ///
  /// In en, this message translates to:
  /// **'Signing in...'**
  String get loginSigningIn;

  /// No description provided for @loginTaglineA.
  ///
  /// In en, this message translates to:
  /// **'Manage Finances. '**
  String get loginTaglineA;

  /// No description provided for @loginTaglineB.
  ///
  /// In en, this message translates to:
  /// **'Wisely.'**
  String get loginTaglineB;

  /// No description provided for @loginContinueGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get loginContinueGoogle;

  /// No description provided for @mainLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading your financial data...'**
  String get mainLoading;

  /// No description provided for @projReturnOnPrincipal.
  ///
  /// In en, this message translates to:
  /// **'{percent}% return on principal'**
  String projReturnOnPrincipal(String percent);

  /// No description provided for @projAge.
  ///
  /// In en, this message translates to:
  /// **'Age'**
  String get projAge;

  /// No description provided for @projReturn.
  ///
  /// In en, this message translates to:
  /// **'Return'**
  String get projReturn;

  /// No description provided for @projInflation.
  ///
  /// In en, this message translates to:
  /// **'Inflation'**
  String get projInflation;

  /// No description provided for @projParameters.
  ///
  /// In en, this message translates to:
  /// **'Investment Parameters'**
  String get projParameters;

  /// No description provided for @projCalculate.
  ///
  /// In en, this message translates to:
  /// **'Calculate'**
  String get projCalculate;

  /// No description provided for @projResults.
  ///
  /// In en, this message translates to:
  /// **'Results'**
  String get projResults;

  /// No description provided for @projGrowth.
  ///
  /// In en, this message translates to:
  /// **'Growth Over Time'**
  String get projGrowth;

  /// No description provided for @projBreakdown.
  ///
  /// In en, this message translates to:
  /// **'Year-by-Year Breakdown'**
  String get projBreakdown;

  /// No description provided for @projConfigureTitle.
  ///
  /// In en, this message translates to:
  /// **'Configure projection'**
  String get projConfigureTitle;

  /// No description provided for @projConfigureHint.
  ///
  /// In en, this message translates to:
  /// **'Sets one plan row per year from your inputs.'**
  String get projConfigureHint;

  /// No description provided for @projStartYear.
  ///
  /// In en, this message translates to:
  /// **'Start year'**
  String get projStartYear;

  /// No description provided for @projYearsToProject.
  ///
  /// In en, this message translates to:
  /// **'Years to project'**
  String get projYearsToProject;

  /// No description provided for @projYearsSuffix.
  ///
  /// In en, this message translates to:
  /// **'yrs'**
  String get projYearsSuffix;

  /// No description provided for @projGeneratePlan.
  ///
  /// In en, this message translates to:
  /// **'Generate plan'**
  String get projGeneratePlan;

  /// No description provided for @projRebaseTitle.
  ///
  /// In en, this message translates to:
  /// **'Start from actual value'**
  String get projRebaseTitle;

  /// No description provided for @projRebaseHint.
  ///
  /// In en, this message translates to:
  /// **'A plan year starts from last year\'s actual portfolio value when it is filled'**
  String get projRebaseHint;

  /// No description provided for @projRebaseFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not change the setting'**
  String get projRebaseFailed;

  /// No description provided for @projNoPlanTitle.
  ///
  /// In en, this message translates to:
  /// **'No compounding plan yet'**
  String get projNoPlanTitle;

  /// No description provided for @projNoPlanHint.
  ///
  /// In en, this message translates to:
  /// **'Generate a projection from a few inputs'**
  String get projNoPlanHint;

  /// No description provided for @projMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get projMonthly;

  /// No description provided for @projDeleteYearConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete year {year}?'**
  String projDeleteYearConfirm(int year);

  /// No description provided for @projPerformanceOverview.
  ///
  /// In en, this message translates to:
  /// **'Performance Overview'**
  String get projPerformanceOverview;

  /// No description provided for @projNoPerformanceTitle.
  ///
  /// In en, this message translates to:
  /// **'No performance data yet'**
  String get projNoPerformanceTitle;

  /// No description provided for @projNoPerformanceHint.
  ///
  /// In en, this message translates to:
  /// **'Add your yearly investment performance'**
  String get projNoPerformanceHint;

  /// No description provided for @projPlanVsPerformance.
  ///
  /// In en, this message translates to:
  /// **'Plan vs Performance'**
  String get projPlanVsPerformance;

  /// No description provided for @portfolioModeUnitsPrice.
  ///
  /// In en, this message translates to:
  /// **'Units & price'**
  String get portfolioModeUnitsPrice;

  /// No description provided for @portfolioModeTotalUnits.
  ///
  /// In en, this message translates to:
  /// **'Total & units'**
  String get portfolioModeTotalUnits;

  /// No description provided for @portfolioEnterName.
  ///
  /// In en, this message translates to:
  /// **'Enter a name.'**
  String get portfolioEnterName;

  /// No description provided for @portfolioCouldNotPrice.
  ///
  /// In en, this message translates to:
  /// **'Could not price \"{ticker}\", or missing units/price. Check the entry.'**
  String portfolioCouldNotPrice(String ticker);

  /// No description provided for @portfolioEnterValue.
  ///
  /// In en, this message translates to:
  /// **'Enter a current value.'**
  String get portfolioEnterValue;

  /// No description provided for @portfolioDerivedTotal.
  ///
  /// In en, this message translates to:
  /// **'Total: {amount}'**
  String portfolioDerivedTotal(String amount);

  /// No description provided for @portfolioDerivedPricePerUnit.
  ///
  /// In en, this message translates to:
  /// **'Price/unit: {amount}'**
  String portfolioDerivedPricePerUnit(String amount);

  /// No description provided for @portfolioEnterTradeFields.
  ///
  /// In en, this message translates to:
  /// **'Enter the units and price (or total) for this trade.'**
  String get portfolioEnterTradeFields;

  /// No description provided for @portfolioBought.
  ///
  /// In en, this message translates to:
  /// **'Bought {units}u of {name}'**
  String portfolioBought(String units, String name);

  /// No description provided for @portfolioSold.
  ///
  /// In en, this message translates to:
  /// **'Sold {units}u of {name}'**
  String portfolioSold(String units, String name);

  /// No description provided for @fixedNoCategories.
  ///
  /// In en, this message translates to:
  /// **'No fixed categories yet. Add them under Categories.'**
  String get fixedNoCategories;

  /// No description provided for @fixedAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Fixed Expense'**
  String get fixedAddTitle;

  /// No description provided for @fixedEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Fixed Expense'**
  String get fixedEditTitle;

  /// No description provided for @goalAddNew.
  ///
  /// In en, this message translates to:
  /// **'Add New Goal'**
  String get goalAddNew;

  /// No description provided for @loanAddNew.
  ///
  /// In en, this message translates to:
  /// **'Add New Loan'**
  String get loanAddNew;

  /// No description provided for @emergencyDialogPrompt.
  ///
  /// In en, this message translates to:
  /// **'How much do you want to set aside for emergencies?'**
  String get emergencyDialogPrompt;

  /// No description provided for @emergencyQuickPickChip.
  ///
  /// In en, this message translates to:
  /// **'{months} months · {amount}'**
  String emergencyQuickPickChip(int months, String amount);

  /// No description provided for @loginSetupFailed.
  ///
  /// In en, this message translates to:
  /// **'Setup failed: {error}'**
  String loginSetupFailed(String error);

  /// No description provided for @mainDataLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Some data failed to load: {error}'**
  String mainDataLoadFailed(String error);

  /// No description provided for @fixedDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete \"{category}\". Try again.'**
  String fixedDeleteFailed(String category);

  /// No description provided for @loanCalcExportOk.
  ///
  /// In en, this message translates to:
  /// **'Excel file exported successfully: {file}'**
  String loanCalcExportOk(String file);

  /// No description provided for @loanCalcExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Error exporting Excel: {error}'**
  String loanCalcExportFailed(String error);

  /// No description provided for @categoryGroceries.
  ///
  /// In en, this message translates to:
  /// **'Groceries'**
  String get categoryGroceries;

  /// No description provided for @categoryDiningOut.
  ///
  /// In en, this message translates to:
  /// **'Dining out'**
  String get categoryDiningOut;

  /// No description provided for @categoryTransport.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get categoryTransport;

  /// No description provided for @categoryEntertainment.
  ///
  /// In en, this message translates to:
  /// **'Entertainment'**
  String get categoryEntertainment;

  /// No description provided for @categoryShopping.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get categoryShopping;

  /// No description provided for @categoryHealth.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get categoryHealth;

  /// No description provided for @categoryTravel.
  ///
  /// In en, this message translates to:
  /// **'Travel'**
  String get categoryTravel;

  /// No description provided for @categorySubscriptions.
  ///
  /// In en, this message translates to:
  /// **'Subscriptions'**
  String get categorySubscriptions;

  /// No description provided for @categoryEducation.
  ///
  /// In en, this message translates to:
  /// **'Education'**
  String get categoryEducation;

  /// No description provided for @categoryGifts.
  ///
  /// In en, this message translates to:
  /// **'Gifts'**
  String get categoryGifts;

  /// No description provided for @categoryFamily.
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get categoryFamily;

  /// No description provided for @categoryPets.
  ///
  /// In en, this message translates to:
  /// **'Pets'**
  String get categoryPets;

  /// No description provided for @categoryHobbies.
  ///
  /// In en, this message translates to:
  /// **'Hobbies'**
  String get categoryHobbies;

  /// No description provided for @categoryPersonalCare.
  ///
  /// In en, this message translates to:
  /// **'Personal care'**
  String get categoryPersonalCare;

  /// No description provided for @categoryFees.
  ///
  /// In en, this message translates to:
  /// **'Fees'**
  String get categoryFees;

  /// No description provided for @categoryOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get categoryOther;

  /// No description provided for @categoryRentMortgage.
  ///
  /// In en, this message translates to:
  /// **'Rent / Mortgage'**
  String get categoryRentMortgage;

  /// No description provided for @categoryUtilities.
  ///
  /// In en, this message translates to:
  /// **'Utilities'**
  String get categoryUtilities;

  /// No description provided for @categoryInsurance.
  ///
  /// In en, this message translates to:
  /// **'Insurance'**
  String get categoryInsurance;

  /// No description provided for @categoryPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get categoryPhone;

  /// No description provided for @categoryInternet.
  ///
  /// In en, this message translates to:
  /// **'Internet'**
  String get categoryInternet;

  /// No description provided for @categoryTransportPass.
  ///
  /// In en, this message translates to:
  /// **'Transport pass'**
  String get categoryTransportPass;

  /// No description provided for @incomeThisMonthHint.
  ///
  /// In en, this message translates to:
  /// **'Recurring sources plus this month\'s one-offs.'**
  String get incomeThisMonthHint;

  /// No description provided for @incomeRecurring.
  ///
  /// In en, this message translates to:
  /// **'Recurring sources'**
  String get incomeRecurring;

  /// No description provided for @incomeOneOffs.
  ///
  /// In en, this message translates to:
  /// **'One-off entries'**
  String get incomeOneOffs;

  /// No description provided for @incomeHistory.
  ///
  /// In en, this message translates to:
  /// **'Last 6 months'**
  String get incomeHistory;

  /// No description provided for @incomeAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add income'**
  String get incomeAddTitle;

  /// No description provided for @incomeEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit income'**
  String get incomeEditTitle;

  /// No description provided for @incomeSource.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get incomeSource;

  /// No description provided for @incomeRepeats.
  ///
  /// In en, this message translates to:
  /// **'Repeats every month'**
  String get incomeRepeats;

  /// No description provided for @incomeDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get incomeDate;

  /// No description provided for @incomeEmptyRecurring.
  ///
  /// In en, this message translates to:
  /// **'No recurring income yet. Add your salary or other regular income.'**
  String get incomeEmptyRecurring;

  /// No description provided for @incomeEmptyOneOff.
  ///
  /// In en, this message translates to:
  /// **'No one-off income this month.'**
  String get incomeEmptyOneOff;

  /// No description provided for @incomeSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the income. Please try again.'**
  String get incomeSaveFailed;

  /// No description provided for @incomeFull.
  ///
  /// In en, this message translates to:
  /// **'The Incomes table is full.'**
  String get incomeFull;

  /// No description provided for @incomeDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this income?'**
  String get incomeDeleteTitle;

  /// No description provided for @assetsLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load assets.'**
  String get assetsLoadError;

  /// No description provided for @assetsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No assets yet. Add a flat, a car or anything you own.'**
  String get assetsEmpty;

  /// No description provided for @assetsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add asset'**
  String get assetsAdd;

  /// No description provided for @assetsEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit asset'**
  String get assetsEditTitle;

  /// No description provided for @assetsPotential.
  ///
  /// In en, this message translates to:
  /// **'Potential'**
  String get assetsPotential;

  /// No description provided for @assetsPotentialInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'What is Potential?'**
  String get assetsPotentialInfoTitle;

  /// No description provided for @assetsPotentialInfo.
  ///
  /// In en, this message translates to:
  /// **'Potential is what you would keep if you sold the asset today: its value now, minus the outstanding principal of the linked loan, minus the selling costs.'**
  String get assetsPotentialInfo;

  /// No description provided for @assetsNetWorthNote.
  ///
  /// In en, this message translates to:
  /// **'Net worth counts each asset\'s value minus its linked loan; assets without a loan count in full.'**
  String get assetsNetWorthNote;

  /// No description provided for @assetsTotalPotential.
  ///
  /// In en, this message translates to:
  /// **'Total potential'**
  String get assetsTotalPotential;

  /// No description provided for @assetsTotalValue.
  ///
  /// In en, this message translates to:
  /// **'Total value'**
  String get assetsTotalValue;

  /// No description provided for @assetsLoansLinked.
  ///
  /// In en, this message translates to:
  /// **'Linked loans'**
  String get assetsLoansLinked;

  /// No description provided for @assetsPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get assetsPaid;

  /// No description provided for @assetsValueNow.
  ///
  /// In en, this message translates to:
  /// **'Value now'**
  String get assetsValueNow;

  /// No description provided for @assetsPurchaseCosts.
  ///
  /// In en, this message translates to:
  /// **'Purchase costs (optional)'**
  String get assetsPurchaseCosts;

  /// No description provided for @assetsSellingCost.
  ///
  /// In en, this message translates to:
  /// **'Selling cost % (optional)'**
  String get assetsSellingCost;

  /// No description provided for @assetsLinkedLoan.
  ///
  /// In en, this message translates to:
  /// **'Linked loan'**
  String get assetsLinkedLoan;

  /// No description provided for @assetsNoLoan.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get assetsNoLoan;

  /// No description provided for @assetsLoanOutstanding.
  ///
  /// In en, this message translates to:
  /// **'Loan outstanding'**
  String get assetsLoanOutstanding;

  /// No description provided for @assetsSellingCosts.
  ///
  /// In en, this message translates to:
  /// **'Selling costs'**
  String get assetsSellingCosts;

  /// No description provided for @assetsProfit.
  ///
  /// In en, this message translates to:
  /// **'Profit / loss'**
  String get assetsProfit;

  /// No description provided for @assetsProfitExclInterest.
  ///
  /// In en, this message translates to:
  /// **'Profit / loss (excl. interest)'**
  String get assetsProfitExclInterest;

  /// No description provided for @assetsDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this asset?'**
  String get assetsDeleteTitle;

  /// No description provided for @assetsSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the asset. Please try again.'**
  String get assetsSaveFailed;

  /// No description provided for @assetsFull.
  ///
  /// In en, this message translates to:
  /// **'The Assets table is full.'**
  String get assetsFull;

  /// No description provided for @assetsEditHint.
  ///
  /// In en, this message translates to:
  /// **'Change the values or the linked loan'**
  String get assetsEditHint;

  /// No description provided for @assetsDeleteHint.
  ///
  /// In en, this message translates to:
  /// **'Remove it from the Assets table'**
  String get assetsDeleteHint;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'sr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'sr':
      return AppLocalizationsSr();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
