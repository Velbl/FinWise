// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'FinWise';

  @override
  String get navHome => 'Home';

  @override
  String get navSpending => 'Spending';

  @override
  String get navBudget => 'Budget';

  @override
  String get navGoals => 'Goals';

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
  String get labelThisMonth => 'This Month';

  @override
  String get labelTotal => 'Total';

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
  String get languageEnglish => 'English';

  @override
  String get languageSerbian => 'Serbian';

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
  String get onboardBudgetTitle => 'Your budget is ready';

  @override
  String get onboardBudgetBody =>
      'FinWise started you with a sensible budget. Review and adjust how much goes to savings, investments and spending — or keep the defaults and fine-tune later from the Budget tab.';

  @override
  String get onboardReviewBudget => 'Review & adjust budget';
}
