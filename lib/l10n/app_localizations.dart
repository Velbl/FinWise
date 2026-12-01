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

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'FinWise'**
  String get appTitle;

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

  /// No description provided for @commonCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get commonCreate;

  /// No description provided for @commonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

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

  /// No description provided for @dashSavingsRate.
  ///
  /// In en, this message translates to:
  /// **'SAVINGS RATE'**
  String get dashSavingsRate;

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

  /// No description provided for @detailMonthlySavings.
  ///
  /// In en, this message translates to:
  /// **'Monthly Savings'**
  String get detailMonthlySavings;

  /// No description provided for @detailMonthsLeft.
  ///
  /// In en, this message translates to:
  /// **'Months Left'**
  String get detailMonthsLeft;

  /// No description provided for @detailRemainingAmount.
  ///
  /// In en, this message translates to:
  /// **'Remaining Amount'**
  String get detailRemainingAmount;

  /// No description provided for @detailTargetDate.
  ///
  /// In en, this message translates to:
  /// **'Target Date'**
  String get detailTargetDate;

  /// No description provided for @detailOutstanding.
  ///
  /// In en, this message translates to:
  /// **'Outstanding'**
  String get detailOutstanding;

  /// No description provided for @detailMonthlyPayment.
  ///
  /// In en, this message translates to:
  /// **'Monthly Payment'**
  String get detailMonthlyPayment;

  /// No description provided for @detailTotalPaid.
  ///
  /// In en, this message translates to:
  /// **'Total Paid'**
  String get detailTotalPaid;

  /// No description provided for @detailInterestRate.
  ///
  /// In en, this message translates to:
  /// **'Interest Rate'**
  String get detailInterestRate;

  /// No description provided for @detailNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get detailNotSet;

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

  /// No description provided for @labelTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get labelTotal;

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

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageSerbian.
  ///
  /// In en, this message translates to:
  /// **'Serbian'**
  String get languageSerbian;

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
