// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Serbian (`sr`).
class AppLocalizationsSr extends AppLocalizations {
  AppLocalizationsSr([String locale = 'sr']) : super(locale);

  @override
  String get appTitle => 'FinWise';

  @override
  String get navHome => 'Početna';

  @override
  String get navSpending => 'Troškovi';

  @override
  String get navBudget => 'Budžet';

  @override
  String get navGoals => 'Ciljevi';

  @override
  String get navInvest => 'Ulaganja';

  @override
  String get segSpending => 'Troškovi';

  @override
  String get segFixed => 'Fiksni';

  @override
  String get segPlan => 'Plan';

  @override
  String get segTrends => 'Trendovi';

  @override
  String get segGoals => 'Ciljevi';

  @override
  String get segLoans => 'Krediti';

  @override
  String get segPortfolio => 'Portfolio';

  @override
  String get segProjection => 'Projekcija';

  @override
  String get commonSave => 'Sačuvaj';

  @override
  String get commonCancel => 'Otkaži';

  @override
  String get commonDelete => 'Obriši';

  @override
  String get commonEdit => 'Izmeni';

  @override
  String get commonAdd => 'Dodaj';

  @override
  String get commonRemove => 'Ukloni';

  @override
  String get commonRetry => 'Pokušaj ponovo';

  @override
  String get commonSkip => 'Preskoči';

  @override
  String get commonContinue => 'Nastavi';

  @override
  String get commonGetStarted => 'Započni';

  @override
  String get labelThisMonth => 'Ovog meseca';

  @override
  String get labelTotal => 'Ukupno';

  @override
  String get labelLastModified => 'Poslednja izmena';

  @override
  String get labelByCategory => 'Po kategoriji';

  @override
  String get spendingAllExpenses => 'Svi troškovi';

  @override
  String get spendingEmptyTitle => 'Još nema unetih troškova';

  @override
  String get spendingEmptyHint => 'Dodirnite + da dodate prvi trošak';

  @override
  String spendingDeleteFailed(Object error) {
    return 'Brisanje nije uspelo: $error';
  }

  @override
  String get fixedAllExpenses => 'Svi fiksni troškovi';

  @override
  String get fixedEmptyTitle => 'Još nema fiksnih troškova';

  @override
  String get fixedEmptyHint => 'Dodirnite + da dodate prvi trošak';

  @override
  String get settingsLanguage => 'Jezik';

  @override
  String get settingsCurrency => 'Valuta';

  @override
  String get settingsHideValues => 'Sakrij vrednosti';

  @override
  String get settingsShowValues => 'Prikaži vrednosti';

  @override
  String get languageEnglish => 'Engleski';

  @override
  String get languageSerbian => 'Srpski';

  @override
  String get onboardWelcomeTitle => 'Dobrodošli u FinWise';

  @override
  String get onboardWelcomeBody =>
      'Pratite prihode, troškove, ciljeve i ulaganja — sve uz podršku vašeg Google Sheet dokumenta. Hajde da podesimo osnovno. Možete preskočiti i uraditi ovo kasnije u bilo kom trenutku.';

  @override
  String get onboardIncomeTitle => 'Vaš mesečni prihod';

  @override
  String get onboardIncomeBody =>
      'Ovo određuje vaš budžet i ciljeve štednje. Možete ga promeniti kad god vam se prihod promeni.';

  @override
  String get onboardIncomeLabel => 'Mesečni prihod';

  @override
  String get onboardIncomeError =>
      'Prihod nije sačuvan — možete ga podesiti kasnije.';

  @override
  String get onboardBudgetTitle => 'Vaš budžet je spreman';

  @override
  String get onboardBudgetBody =>
      'FinWise vam je postavio razuman budžet. Pregledajte i prilagodite koliko ide na štednju, ulaganja i troškove — ili zadržite podrazumevane vrednosti i podesite kasnije u kartici Budžet.';

  @override
  String get onboardReviewBudget => 'Pregledaj i prilagodi budžet';
}
