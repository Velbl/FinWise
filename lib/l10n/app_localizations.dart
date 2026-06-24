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
