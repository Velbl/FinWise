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
  /// **'Spending'**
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

  /// No description provided for @navInvest.
  ///
  /// In en, this message translates to:
  /// **'Invest'**
  String get navInvest;

  /// No description provided for @segSpending.
  ///
  /// In en, this message translates to:
  /// **'Spending'**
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
  /// **'Monthly Update'**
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
  /// **'Monthly update'**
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

  /// No description provided for @incomeThisMonthHint.
  ///
  /// In en, this message translates to:
  /// **'Add and Remove change this month only.'**
  String get incomeThisMonthHint;

  /// No description provided for @incomeMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly income'**
  String get incomeMonthly;

  /// No description provided for @incomeMonthlyHint.
  ///
  /// In en, this message translates to:
  /// **'Every new month starts with this amount. Changing it also moves the current month by the difference.'**
  String get incomeMonthlyHint;

  /// No description provided for @incomeFailed.
  ///
  /// In en, this message translates to:
  /// **'Income could not be loaded or saved. Please try again.'**
  String get incomeFailed;

  /// No description provided for @spendingLogFull.
  ///
  /// In en, this message translates to:
  /// **'The Spending Log is full. Run the monthly update or delete entries in the sheet.'**
  String get spendingLogFull;

  /// No description provided for @categoriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categoriesTitle;

  /// No description provided for @categoriesSpending.
  ///
  /// In en, this message translates to:
  /// **'Spending'**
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
  /// **'Add spending'**
  String get addSpendingTitle;

  /// No description provided for @addSpendingDescription.
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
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
  /// **'Spending'**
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
  /// **'NET WORTH MIX'**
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
  /// **'Repayment term'**
  String get loanTermLabel;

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
  /// **'Monthly Update'**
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
