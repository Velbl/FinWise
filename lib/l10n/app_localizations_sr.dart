// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Serbian (`sr`).
class AppLocalizationsSr extends AppLocalizations {
  AppLocalizationsSr([String locale = 'sr']) : super(locale);

  @override
  String get navHome => 'Početna';

  @override
  String get navSpending => 'Troškovi';

  @override
  String get navBudget => 'Budžet';

  @override
  String get navGoals => 'Ciljevi';

  @override
  String get navLoans => 'Krediti';

  @override
  String get navIncomes => 'Prihodi';

  @override
  String get navOutcomes => 'Rashodi';

  @override
  String get navAssets => 'Imovina';

  @override
  String get navPortfolio => 'Portfolio';

  @override
  String get navInvest => 'Ulaganja';

  @override
  String get segSpending => 'Dnevni';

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
  String get commonSort => 'Sortiraj';

  @override
  String get dashNetWorth => 'NETO VREDNOST';

  @override
  String get dashBudgetUsed => 'ISKORIŠĆEN BUDŽET';

  @override
  String get dashLeftThisMonth => 'OSTALO OVOG MESECA';

  @override
  String dashOfIncome(int percent) {
    return '$percent% prihoda';
  }

  @override
  String dashSavingsTarget(int percent) {
    return 'Plan štednje $percent%';
  }

  @override
  String get dashSavingsPlan => 'PLAN ŠTEDNJE';

  @override
  String dashSavingsPlanChip(int percent) {
    return 'Plan štednje $percent%';
  }

  @override
  String dashPlanned(String amount) {
    return '$amount po planu';
  }

  @override
  String get dashNoData => 'Još nema podataka';

  @override
  String get dashNoLoans => 'Nema kredita';

  @override
  String get dashOnBudget => 'U okviru budžeta';

  @override
  String get dashOverBudget => 'Preko budžeta';

  @override
  String get dashMonthlyUpdate => 'Zatvori mesec';

  @override
  String get dashVsLastMonth => 'u odnosu na prošli mesec';

  @override
  String get goalsTotalTarget => 'Ukupan cilj';

  @override
  String get goalsSavedSoFar => 'Ušteđeno do sada';

  @override
  String get labelRemaining => 'Preostalo';

  @override
  String get goalsEmptyTitle => 'Još nema ciljeva';

  @override
  String get goalsEmptyHint => 'Dodirnite + da dodate cilj';

  @override
  String get goalsSortTitle => 'Sortiraj ciljeve';

  @override
  String get loansTotalOutstanding => 'Ukupno preostalo';

  @override
  String get loansMonthlyPayments => 'Mesečne rate';

  @override
  String get loansSortTitle => 'Sortiraj kredite';

  @override
  String get loansEmptyTitle => 'Još nema kredita';

  @override
  String get loanCalculator => 'Kalkulator kredita';

  @override
  String get sortNameAsc => 'Naziv (A-Š)';

  @override
  String get sortNameDesc => 'Naziv (Š-A)';

  @override
  String get sortProgressAsc => 'Napredak (rastuće)';

  @override
  String get sortProgressDesc => 'Napredak (opadajuće)';

  @override
  String get sortOutstandingAsc => 'Preostalo (rastuće)';

  @override
  String get sortOutstandingDesc => 'Preostalo (opadajuće)';

  @override
  String get sortNewest => 'Najnovije prvo';

  @override
  String get sortOldest => 'Najstarije prvo';

  @override
  String get sortAmountDesc => 'Iznos (opadajuće)';

  @override
  String get sortAmountAsc => 'Iznos (rastuće)';

  @override
  String get sortDescAsc => 'Opis (A-Š)';

  @override
  String get sortDescDesc => 'Opis (Š-A)';

  @override
  String get emergencyTitle => 'Hitna rezerva';

  @override
  String get emergencyFullyFunded => 'U potpunosti finansirano';

  @override
  String get emergencySetup => 'Postavi hitnu rezervu';

  @override
  String get emergencyTargetReached => 'Cilj dostignut 🎉';

  @override
  String get emergencyBody =>
      'Vaša sigurnosna rezerva za nepredviđene troškove. Većina stručnjaka preporučuje 3–6 meseci osnovnih troškova.';

  @override
  String emergencyMonthsCovered(String months) {
    return '≈ $months meseci pokriveno';
  }

  @override
  String emergencyToGo(String amount) {
    return 'još $amount';
  }

  @override
  String get catNoEntries => 'Nema unosa ovog meseca';

  @override
  String catEntryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unosa',
      few: '$count unosa',
      one: '1 unos',
    );
    return '$_temp0';
  }

  @override
  String get goalDeleteAction => 'Obriši cilj';

  @override
  String get loanDeleteAction => 'Obriši kredit';

  @override
  String get labelThisMonth => 'Ovog meseca';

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
  String get spendingChangeCategory => 'Promeni kategoriju';

  @override
  String get spendingCategoryChangeFailed => 'Promena kategorije nije uspela';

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
  String get settingsSignOut => 'Odjavi se';

  @override
  String get signOutConfirm =>
      'Želite li da se odjavite iz FinWise-a? Vaši podaci ostaju u vašem Google Sheet dokumentu.';

  @override
  String get signOutFailed => 'Odjava nije uspela. Pokušajte ponovo.';

  @override
  String get upgradeTitle => 'Vašu tabelu treba nadograditi';

  @override
  String get upgradeBody =>
      'Vaši podaci će biti kopirani u novu FinWise tabelu i provereni. Sadržaj trenutne tabele se ne menja; kada sve provere prođu, ona se preimenuje u \"FinWise (archive v2026.2)\". Ako neka provera ne prođe, trenutna tabela ostaje na svom mestu.';

  @override
  String get upgradeAction => 'Nadogradi sada';

  @override
  String get upgradeInProgress =>
      'Kopiranje i provera podataka. Može potrajati nekoliko minuta; ne zatvarajte aplikaciju.';

  @override
  String get upgradeFailed =>
      'Nadogradnja nije primenjena. Vaši podaci su i dalje u trenutnoj tabeli.';

  @override
  String get upgradeDoneTitle => 'Nadogradnja je završena';

  @override
  String get upgradeDoneBody => 'Vaši podaci su kopirani i provereni.';

  @override
  String get upgradeUnrecognizedTitle => 'Tabela nije prepoznata';

  @override
  String get upgradeUnrecognizedBody =>
      'FinWise je na vašem Drive-u pronašao tabelu koja u nazivu ima \"FinWise\", ali ova verzija aplikacije ne može da je pročita. Ažurirajte aplikaciju ili preimenujte taj fajl ako to nije vaša FinWise tabela, pa pokušajte ponovo.';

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
  String get onboardLanguageLabel => 'Jezik';

  @override
  String get onboardCurrencyLabel => 'Valuta';

  @override
  String get onboardCurrencyHint =>
      'Aplikacija prikazuje iznose u ovoj valuti. Možete je promeniti kasnije u podešavanjima.';

  @override
  String get onboardBudgetTitle => 'Vaš budžet je spreman';

  @override
  String get onboardBudgetBody =>
      'FinWise vam je postavio razuman budžet. Pregledajte i prilagodite koliko ide na štednju, ulaganja i troškove — ili zadržite podrazumevane vrednosti i podesite kasnije u kartici Budžet.';

  @override
  String get tourIncomesTitle => 'Prihodi';

  @override
  String get tourIncomesBody =>
      'Dodajte redovnu platu i jednokratne prihode. Oni određuju budžet i štednju.';

  @override
  String get tourOutcomesTitle => 'Rashodi';

  @override
  String get tourOutcomesBody =>
      'Beležite svakodnevnu potrošnju, uredite fiksne troškove i pratite kredite, sve na jednom mestu.';

  @override
  String get tourHomeTitle => 'Početna';

  @override
  String get tourHomeBody =>
      'Vaša kontrolna soba: neto vrednost, budžet, ciljevi i trendovi na jednom mestu. Dodirnite karticu za detalje.';

  @override
  String get tourAssetsTitle => 'Imovina';

  @override
  String get tourAssetsBody =>
      'Pratite šta posedujete, na primer nekretninu ili automobil, i kredit povezan sa svakom stavkom.';

  @override
  String get tourPortfolioTitle => 'Portfolio';

  @override
  String get tourPortfolioBody =>
      'Pratite ulaganja, uvezite IBKR transakcije, pripremite poresku prijavu i projektujte budući rast.';

  @override
  String get tourDone => 'Gotovo';

  @override
  String get settingsTakeTour => 'Obilazak aplikacije';

  @override
  String get onboardReviewBudget => 'Pregledaj i prilagodi budžet';

  @override
  String get upgradeInPlaceBody =>
      'Ovoj verziji aplikacije trebaju nove kolone i formule u vašoj FinWise tabeli. Prvo se pravi rezervna kopija sa rečju \"archive\" u nazivu, a zatim se tabela ažurira i proverava.';

  @override
  String get upgradeInPlaceDoneBody => 'Vaša tabela je ažurirana i proverena.';

  @override
  String get upgradeInPlaceFailed =>
      'Nadogradnja nije završena. Ako je ispod navedena rezervna kopija, u njoj su podaci od pre nadogradnje. Možete pokušati ponovo.';

  @override
  String get monthCloseTitle => 'Zatvori mesec';

  @override
  String monthCloseIntro(String month, String next) {
    return 'Zatvara $month i otvara $next. Proverite vrednosti pre potvrde.';
  }

  @override
  String get monthCloseIncome => 'Prihod';

  @override
  String get monthCloseFixed => 'Fiksni troškovi';

  @override
  String get monthCloseVariable => 'Varijabilni troškovi';

  @override
  String get monthCloseSavings => 'Štednja';

  @override
  String get monthCloseLoans => 'Preostali dug';

  @override
  String get monthCloseAssets => 'Imovina';

  @override
  String get monthClosePortfolio => 'Portfolio';

  @override
  String get monthCloseCorrectSavings => 'Uskladi štednju sa bankom';

  @override
  String get monthCloseCorrectSavingsHint =>
      'Samo ako se stvarno stanje razlikuje od izračunatog.';

  @override
  String get monthCloseBudgetRow => 'Budžet';

  @override
  String get monthCloseBudgetCopied => 'Novi red, isti procenti';

  @override
  String get monthCloseBudgetExists => 'Već postoji';

  @override
  String get monthCloseLog => 'Dnevnik troškova';

  @override
  String get monthCloseLogDeleted => 'Uklonjenih stavki';

  @override
  String get monthCloseLogKept => 'Zadržanih stavki';

  @override
  String monthCloseUndated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zadržava se $count stavki bez ispravnog datuma.',
      few: 'Zadržavaju se $count stavke bez ispravnog datuma.',
      one: 'Zadržava se $count stavka bez ispravnog datuma.',
    );
    return '$_temp0';
  }

  @override
  String monthCloseOlder(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Zadržava se $count stavki iz ranijih meseci; ne ulaze u ovaj mesec.',
      few:
          'Zadržavaju se $count stavke iz ranijih meseci; ne ulaze u ovaj mesec.',
      one:
          'Zadržava se $count stavka iz ranijeg meseca; ne ulazi u ovaj mesec.',
    );
    return '$_temp0';
  }

  @override
  String monthCloseAction(String month) {
    return 'Zatvori $month';
  }

  @override
  String monthCloseConfirmTitle(String month) {
    return 'Zatvoriti $month?';
  }

  @override
  String monthCloseConfirmBody(int count) {
    return 'Ukupan iznos se čuva u Net Worth, a iz dnevnika troškova se uklanja stavki: $count. U aplikaciji se ovo ne može poništiti.';
  }

  @override
  String monthCloseDone(String month) {
    return '$month je zatvoren.';
  }

  @override
  String get monthCloseInProgress =>
      'Ovaj mesec još traje. Možete ga zatvoriti kada se završi.';

  @override
  String get monthCloseNoMonth => 'U Net Worth nema meseca za zatvaranje.';

  @override
  String get monthCloseUnreadable =>
      'Tabela nije mogla da se pročita. Proverite vezu i pokušajte ponovo.';

  @override
  String monthCloseInvalidPeriod(String detail) {
    return 'Period ne može da se pročita: $detail';
  }

  @override
  String monthCloseTableFull(String table) {
    return 'Tabela $table nema slobodnih redova.';
  }

  @override
  String get monthCloseChanged =>
      'Podaci su se u međuvremenu promenili. Proverite nove vrednosti i potvrdite ponovo.';

  @override
  String get monthCloseWriteFailed =>
      'Zatvaranje meseca nije uspelo. Ponovo otvorite stranicu da proverite da li je primenjeno.';

  @override
  String get monthCloseInvalidAmount => 'Unesite ispravne iznose.';

  @override
  String get incomeThisMonth => 'Prihod ovog meseca';

  @override
  String get spendingLogFull =>
      'Dnevnik troškova je pun. Zatvorite mesec ili obrišite stavke u tabeli.';

  @override
  String get categoriesTitle => 'Kategorije';

  @override
  String get categoriesSpending => 'Troškovi';

  @override
  String get categoriesFixed => 'Fiksni troškovi';

  @override
  String get categoriesEmpty => 'Još nema kategorija.';

  @override
  String get categoryName => 'Naziv';

  @override
  String get categoryAdd => 'Dodaj kategoriju';

  @override
  String get categoryRename => 'Preimenuj kategoriju';

  @override
  String get categoryInvalid =>
      'Ovaj naziv ne može da se koristi. Izbegnite * ? ~ < > i početni znak = + - @ \', kao i \"(auto)\" na kraju.';

  @override
  String get categoryDuplicate => 'Kategorija sa ovim nazivom već postoji.';

  @override
  String get categoryFull => 'Nema mesta za više kategorija (30).';

  @override
  String get categoryMissing => 'Ova kategorija više ne postoji.';

  @override
  String get categoryFailed =>
      'Kategorije nisu mogle da se učitaju ili sačuvaju. Pokušajte ponovo.';

  @override
  String categoryDeleteTitle(String name) {
    return 'Obrisati \"$name\"?';
  }

  @override
  String get categoryDeleteUnused => 'Ništa ne koristi ovu kategoriju.';

  @override
  String categoryDeleteEntries(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Koristi je $count stavki ($amount).',
      few: 'Koriste je $count stavke ($amount).',
      one: 'Koristi je $count stavka ($amount).',
    );
    return '$_temp0';
  }

  @override
  String categoryDeleteFixed(String amount) {
    return 'Briše se i njen fiksni trošak od $amount.';
  }

  @override
  String get categoryKeepName => 'Ostavi stavke kakve jesu';

  @override
  String categoryMoveTo(String name) {
    return 'Prebaci stavke u $name';
  }

  @override
  String get categorySaveFirst => 'Prvo sačuvajte izmene.';

  @override
  String get fixedAutoRow =>
      'Ovaj red se računa iz kredita ili ciljeva i ovde se ne menja.';

  @override
  String get ledgerTitle => 'Uplate i prodaje';

  @override
  String get ledgerEmpty => 'Još nema kupovina ni prodaja.';

  @override
  String ledgerRepairFailed(String error) {
    return 'Contributions sheet nije mogao da se proveri ni popravi: $error';
  }

  @override
  String get ledgerFailed => 'Uplate nisu mogle da se učitaju.';

  @override
  String ledgerProfitYear(String year) {
    return 'Zarada u $year.';
  }

  @override
  String get ledgerProfitAll => 'Ukupna zarada';

  @override
  String get ledgerNoPurchase => 'bez zarade';

  @override
  String get ledgerNoPurchaseHint =>
      'U evidenciji nema dovoljno kupljenih jedinica za ovu prodaju, pa zarada nije poznata.';

  @override
  String get ledgerOpenMonthHint =>
      'Kupovina sa datumom u tekućem mesecu skida se sa štednje. Za investiciju koju već imate izaberite datum kada ste je kupili.';

  @override
  String get ibkrTitle => 'Uvoz iz IBKR';

  @override
  String get ibkrIntro =>
      'Izaberite jedan ili više Activity Statement-a u CSV formatu (na engleskom), npr. po jedan za svaku godinu. Uvoze se akcije i ETF-ovi iz dela Trades. Za tačan porez uvezite sve godine od prve kupovine.';

  @override
  String get ibkrPick => 'Izaberi CSV fajlove';

  @override
  String get ibkrNotRecognized =>
      'Fajl nema deo Trades iz IBKR Activity Statement-a.';

  @override
  String ibkrNotRecognizedFiles(String files) {
    return 'Ovi fajlovi nemaju deo Trades iz IBKR Activity Statement-a: $files';
  }

  @override
  String ibkrHoldingFailed(String name) {
    return 'Investicija $name nije mogla da se doda. Nijedna transakcija nije uvezena.';
  }

  @override
  String get ibkrWriteFailed =>
      'Transakcije nisu uvezene. Tabela Contributions je možda puna.';

  @override
  String get ibkrDone => 'Transakcije su uvezene';

  @override
  String get ibkrCorporate =>
      'Fajl sadrži korporativne akcije (split, spajanje). One se ne uvoze, pa proverite broj jedinica i prijavu za te hartije uradite ručno.';

  @override
  String get ibkrSkipped => 'Ovi redovi neće biti uvezeni:';

  @override
  String get ibkrSavingsNote =>
      'Transakcije iz tekućeg meseca menjaju štednju.';

  @override
  String ibkrImport(int count) {
    return 'Uvezi transakcije: $count';
  }

  @override
  String ibkrCounts(int fresh, int known) {
    return 'Novo: $fresh  ·  već uvezeno: $known';
  }

  @override
  String get ibkrSkip => 'Preskoči';

  @override
  String ibkrNewHolding(String name) {
    return '$name (novo)';
  }

  @override
  String ibkrReplaceNote(int count, String name) {
    return 'Broj redova za $name koji nisu uvezeni i biće zamenjeni, da se jedinice ne dupliraju: $count.';
  }

  @override
  String get taxTitle => 'Porez na kapitalni dobitak';

  @override
  String get taxDisclaimer =>
      'Obračun je informativan i nije poreski savet. Obuhvata akcije i ETF-ove iz Contributions, po upisanim datumima i cenama. Opcije, short prodaje, splitovi i gubici iz ranijih godina nisu podržani. Dividende imaju posebnu prijavu. Proverite sve pre podnošenja.';

  @override
  String get taxCalculate => 'Izračunaj';

  @override
  String get taxProblems =>
      'Dokumenti ne mogu da se naprave dok se ove prodaje ne srede, npr. uvozom kupovina koje nedostaju.';

  @override
  String get taxExcluded => 'Nije uključeno (nema broja jedinica):';

  @override
  String get taxRunning =>
      'Polugodište još traje, pa prijava ne može da se napravi.';

  @override
  String get taxNoSales => 'Nema prodaja u ovom periodu.';

  @override
  String get taxExempt => 'oslobođeno (10 godina)';

  @override
  String get taxGain => 'Ukupan dobitak';

  @override
  String get taxLoss => 'Ukupan gubitak';

  @override
  String get taxBase => 'Osnovica';

  @override
  String get taxDue => 'Porez (15%)';

  @override
  String taxDeadline(String date) {
    return 'Rok za podnošenje: $date';
  }

  @override
  String get taxXml => 'Napravi PPDG-3R (XML)';

  @override
  String get taxExcel => 'Napravi pregled (Excel)';

  @override
  String taxSaved(String file, String folder) {
    return '$file je sačuvan na Google Drive, folder $folder';
  }

  @override
  String get taxSaveFailed => 'Fajl nije mogao da se sačuva na Google Drive.';

  @override
  String taxRateMissing(String currency, String date) {
    return 'Nema kursa NBS za $currency na dan $date.';
  }

  @override
  String get taxRatesFailed =>
      'Kursevi NBS nisu mogli da se učitaju. Proverite vezu i pokušajte ponovo.';

  @override
  String get taxProfile => 'Podaci o obvezniku';

  @override
  String taxProfileNote(String folder) {
    return 'Pamti se samo na ovom uređaju i briše se kada se odjavite. XML sadrži ove podatke i čuva se na vašem Google Drive-u, folder $folder.';
  }

  @override
  String get taxProfileIncomplete =>
      'Popunite sva polja: JMBG ima 13 cifara, šifra opštine 3.';

  @override
  String get taxName => 'Ime i prezime';

  @override
  String get taxAddress => 'Adresa';

  @override
  String get taxCity => 'Šifra opštine';

  @override
  String get taxPhone => 'Telefon';

  @override
  String get taxIbkrAccount => 'IBKR nalog (npr. U1234567)';

  @override
  String taxNoPurchase(String sale, String units) {
    return '$sale: za $units prodatih jedinica nema kupovine.';
  }

  @override
  String taxNoOriginal(String sale, String dates) {
    return '$sale: nema originalne cene za $dates.';
  }

  @override
  String ibkrUnsupported(String row) {
    return '$row (nije podržano)';
  }

  @override
  String ibkrUnreadable(String row) {
    return '$row (nečitljivo)';
  }

  @override
  String ibkrCancelled(String row) {
    return '$row (otkazano)';
  }

  @override
  String monthCloseInvalidValue(String detail) {
    return 'Ova ćelija prikazuje grešku ili tekst umesto iznosa: $detail. Ako je u pitanju cena iz portfolija, sačekajte malo i pokušajte ponovo.';
  }

  @override
  String get ledgerAddFailed =>
      'Investicija ili njena kupovina nije sačuvana. Tabela je možda puna.';

  @override
  String ledgerCommission(String amount) {
    return 'provizija $amount';
  }

  @override
  String ledgerCommissionsTotal(String amount) {
    return 'Provizije ukupno: $amount (uračunate u zaradu)';
  }

  @override
  String get dividendsTitle => 'Dividende (PP OPO)';

  @override
  String get dividendsIntro =>
      'Izaberite jedan ili više IBKR Activity Statement fajlova u CSV formatu (na engleskom). Svaka dividenda ima svoju PP OPO prijavu, sa rokom od 30 dana od isplate.';

  @override
  String get dividendsDisclaimer =>
      'Obračun je informativan i nije poreski savet. Kamata za zakasnele prijave je u XML-u 0: proverite je na ePorezi. Kamata na novac i obveznice nije podržana. Proverite sve pre podnošenja.';

  @override
  String get dividendsNotRecognized =>
      'Jedan od fajlova nije IBKR Activity Statement.';

  @override
  String get dividendsNone => 'U fajlovima nema dividendi.';

  @override
  String get dividendsUnreadable => 'Ovi redovi nisu mogli da se pročitaju:';

  @override
  String get dividendsUncredited =>
      'Ovaj porez zadržan u inostranstvu nije mogao da se poveže sa jednom dividendom i nije odbijen:';

  @override
  String dividendsForeign(String amount) {
    return 'zadržano u inostranstvu $amount';
  }

  @override
  String dividendsDue(String amount) {
    return 'Porez za uplatu: $amount RSD';
  }

  @override
  String get dividendsDueTotal => 'Porez za uplatu ukupno';

  @override
  String dividendsLate(String date) {
    return 'Kasni, rok je bio $date';
  }

  @override
  String dividendsEstimated(String currency) {
    return 'NBS nema kurs za $currency. Preračunato po kursu iz izveštaja, pa ga proverite.';
  }

  @override
  String get dividendsXml => 'Napravi XML';

  @override
  String dividendsXmlAll(int count) {
    return 'Napravi sve XML fajlove: $count';
  }

  @override
  String dividendsSaved(int count, String folder) {
    return 'Sačuvano fajlova na Google Drive: $count, folder $folder';
  }

  @override
  String dividendsSavedPart(int done, int count) {
    return 'Sačuvano fajlova: $done od $count. Ostali nisu mogli da se sačuvaju na Google Drive.';
  }

  @override
  String get addSpendingTitle => 'Novi trošak';

  @override
  String get addSpendingDescription => 'Naziv troška';

  @override
  String get addSpendingAnother => 'Dodaj još jedan';

  @override
  String get addSpendingNoCategories =>
      'Još nema kategorija troškova. Dodaj ih u Kategorijama.';

  @override
  String addSpendingAdded(String amount, String category) {
    return 'Dodato $amount · $category';
  }

  @override
  String get addSpendingCategory => 'Kategorija';

  @override
  String get addSpendingPickCategory => 'Izaberi kategoriju';

  @override
  String get addSpendingNameHint => 'Dodirni da upišeš naziv';

  @override
  String get addSpendingNext => 'Dalje';

  @override
  String get addSpendingBackspace => 'Obriši poslednju cifru';

  @override
  String addSpendingFailed(String error) {
    return 'Trošak nije dodat: $error';
  }

  @override
  String get spendingDeleted => 'Unos obrisan';

  @override
  String get commonUndo => 'VRATI';

  @override
  String get fabSpending => 'Promenljivi';

  @override
  String get dashSpentThisMonth => 'POTROŠENO OVOG MESECA';

  @override
  String dashVariableOfPlan(String spent, String plan) {
    return 'Promenljivo $spent od $plan';
  }

  @override
  String get dashNoVariablePlan => 'Nema plana za promenljive troškove';

  @override
  String dashDaysLeft(int days) {
    return 'Još $days dana';
  }

  @override
  String dashSavedOfIncome(int percent, int plan) {
    return 'Štedi se $percent% · plan $plan%';
  }

  @override
  String dashGoalsActive(int count) {
    return '$count aktivnih';
  }

  @override
  String dashGoalsAvg(int percent) {
    return '$percent% prosečan napredak';
  }

  @override
  String dashLoansPaid(int percent) {
    return '$percent% otplaćeno';
  }

  @override
  String get dashPortfolio => 'PORTFOLIO';

  @override
  String get dashMix => 'KAPITAL';

  @override
  String get dashGoals => 'CILJEVI';

  @override
  String get dashLoans => 'KREDITI';

  @override
  String get mixSavings => 'Štednja';

  @override
  String get mixPortfolio => 'Portfolio';

  @override
  String get mixAssets => 'Imovina';

  @override
  String spendingPlanned(String plan, String left) {
    return 'od $plan planirano · ostalo $left';
  }

  @override
  String spendingOverPlan(String plan, String over) {
    return 'od $plan planirano · $over preko';
  }

  @override
  String get projCalculator => 'Kalkulator';

  @override
  String get projPlan => 'Plan';

  @override
  String get projActual => 'Ostvareno';

  @override
  String get loanTermLabel => 'Rok otplate: izaberite jednu opciju';

  @override
  String get loanOptionOfferTitle => 'Opcija A: znam mesečnu ratu';

  @override
  String get loanOptionOfferHint =>
      'Iz ponude banke. Rata ostaje onakva kakvu unesete.';

  @override
  String get loanOptionDateTitle => 'Opcija B: moram da vratim do datuma';

  @override
  String get loanOptionDateHint => 'Aplikacija sama izračunava mesečnu ratu.';

  @override
  String loanOptionDateResult(String amount) {
    return 'Mesečna rata: $amount';
  }

  @override
  String get loanOptionSavingTitle => 'Opcija C: odvajam fiksan iznos mesečno';

  @override
  String get loanOptionSavingHint =>
      'Bez kamate. Datum otplate se izračunava iz iznosa.';

  @override
  String loanSavingPreview(int months, String date) {
    return 'Otplaćeno za $months meseci · $date';
  }

  @override
  String get loanTermInstallment => 'Rata';

  @override
  String get loanTermEndDate => 'Datum kraja';

  @override
  String get loanTermMonths => 'Meseci';

  @override
  String get loanInstallmentLabel => 'Mesečna rata';

  @override
  String get loanEndDatePick => 'Mesec poslednje rate';

  @override
  String get loanMonthsLabel => 'Broj meseci';

  @override
  String loanTermPreview(int months, String date) {
    return '$months meseci · otplaćeno $date';
  }

  @override
  String get projPlanOverview => 'Pregled plana';

  @override
  String get projInvested => 'Uloženo';

  @override
  String get projInterest => 'Kamata';

  @override
  String get projTotalInterest => 'Ukupna kamata';

  @override
  String get projTotalValue => 'Ukupna vrednost';

  @override
  String get projTotalInterestEarned => 'Ukupno zarađena kamata';

  @override
  String get projAddYear => 'Dodaj godinu';

  @override
  String get projSavePlan => 'Sačuvaj plan';

  @override
  String get projSaving => 'Čuvanje...';

  @override
  String get budgetTitle => 'Podešavanje budžeta';

  @override
  String get budgetMonthlyUpdate => 'Zatvori mesec';

  @override
  String get budgetMonthlyIncomes => 'Mesečni prihodi';

  @override
  String get budgetSavings => 'Štednja';

  @override
  String get budgetInvestments => 'Ulaganja';

  @override
  String get budgetPercentage => 'Procenat';

  @override
  String get budgetAmount => 'Iznos';

  @override
  String get budgetExpenses => 'Troškovi';

  @override
  String get budgetLife => 'Život';

  @override
  String get budgetSavePlan => 'Sačuvaj plan budžeta';

  @override
  String get goalMonthlySavings => 'Mesečna štednja';

  @override
  String get goalRemainingAmount => 'Preostali iznos';

  @override
  String get goalTargetDate => 'Ciljni datum';

  @override
  String get goalMonthsLeft => 'Preostalo meseci';

  @override
  String projYear(int year) {
    return 'Godina $year';
  }

  @override
  String goalAmountOf(String current, String target) {
    return '$current od $target';
  }

  @override
  String get commonAmount => 'Iznos';

  @override
  String get commonName => 'Naziv';

  @override
  String get commonDescriptionOptional => 'Opis (opciono)';

  @override
  String get commonCreate => 'Napravi';

  @override
  String get commonYear => 'Godina';

  @override
  String get commonTotal => 'Ukupno';

  @override
  String get commonAmountToRemove => 'Iznos za uklanjanje';

  @override
  String get commonAmountToSubtractHint => 'Unesite iznos za oduzimanje';

  @override
  String get commonNoData => 'Nema dostupnih podataka';

  @override
  String commonError(String error) {
    return 'Greška: $error';
  }

  @override
  String commonSaveFailed(String error) {
    return 'Čuvanje nije uspelo: $error';
  }

  @override
  String commonFailed(String error) {
    return 'Nije uspelo: $error';
  }

  @override
  String get goalSaveFailed => 'Čuvanje cilja nije uspelo';

  @override
  String get goalDeleteFailed => 'Brisanje cilja nije uspelo';

  @override
  String get goalAddFailed => 'Dodavanje cilja nije uspelo';

  @override
  String get goalName => 'Naziv cilja';

  @override
  String get goalNameHint => 'npr. Novi automobil, Odmor';

  @override
  String get goalTargetPrice => 'Ciljni iznos';

  @override
  String get goalTargetPriceHint => 'Ukupan potreban iznos';

  @override
  String get goalTargetDateHint => 'Kada želite da to postignete?';

  @override
  String get goalAmountSaved => 'Ušteđeni iznos';

  @override
  String get goalAmountSavedHint => 'Koliko ste uštedeli? (ažurirajte mesečno)';

  @override
  String get goalAmountToAdd => 'Iznos za dodavanje';

  @override
  String get goalAmountToAddHint => 'Unesite svoju mesečnu štednju';

  @override
  String get goalByMonths => 'Ili unesite broj meseci';

  @override
  String get goalByMonthsHint => 'npr. 12 postavlja datum za godinu dana';

  @override
  String get goalMonthsSuffix => 'meseci';

  @override
  String get emergencyTargetAmount => 'Ciljni iznos';

  @override
  String get emergencyQuickPick => 'Brzi izbor';

  @override
  String get emergencyCreated => 'Hitna rezerva je napravljena';

  @override
  String get emergencyCreateFailed => 'Pravljenje hitne rezerve nije uspelo';

  @override
  String get loanSaveFailed => 'Čuvanje kredita nije uspelo';

  @override
  String get loanDeleteFailed => 'Brisanje kredita nije uspelo';

  @override
  String get loanAddFailed => 'Dodavanje kredita nije uspelo';

  @override
  String get loanName => 'Naziv kredita';

  @override
  String get loanNameHint => 'npr. Stambeni kredit, Auto kredit';

  @override
  String get loanPrincipal => 'Iznos glavnice';

  @override
  String get loanPrincipalTotal => 'Iznos glavnice (ukupan kredit)';

  @override
  String get loanPrincipalHint => 'Prvobitni iznos kredita';

  @override
  String get loanTotalPaid => 'Plaćena glavnica';

  @override
  String get loanInterestPaid => 'Plaćena kamata (opciono)';

  @override
  String get loanInterestRate => 'Kamatna stopa % (opciono)';

  @override
  String get loanStartDate => 'Mesec početka kredita (opciono)';

  @override
  String get loanStartDateHint =>
      'Popunjava plaćenu glavnicu i kamatu do sada. Možeš ih i dalje menjati.';

  @override
  String get loanSummaryInterestPaid => 'Plaćena kamata';

  @override
  String get loanPayoffDate => 'Datum otplate';

  @override
  String get fixedLoansHeader => 'Krediti (uključeni u Rate kredita)';

  @override
  String get loanTotalPaidHint => 'Dosad vraćena glavnica (ažurirajte mesečno)';

  @override
  String get loanPaymentAmount => 'Iznos uplate';

  @override
  String get loanPaymentHint => 'Unesite svoju mesečnu uplatu';

  @override
  String get loansSaving => 'Čuvanje kredita...';

  @override
  String get projDiff => 'Razlika';

  @override
  String get projInitialInvestment => 'Početna investicija';

  @override
  String get projMonthlyContribution => 'Mesečna uplata';

  @override
  String get projExpectedReturn => 'Očekivani godišnji prinos';

  @override
  String get projInvestmentPeriod => 'Period investiranja';

  @override
  String get projTotalPrincipal => 'Ukupna glavnica';

  @override
  String get projPrincipal => 'Glavnica';

  @override
  String get projConfigurePlan => 'Podesi plan';

  @override
  String get projTotalInvested => 'Ukupno uloženo';

  @override
  String get projDeleteYearTitle => 'Obrisati godinu?';

  @override
  String get projAddPerformanceYear => 'Dodaj godinu učinka';

  @override
  String get loanCalcYears => 'Godine';

  @override
  String get loanCalcBalance => 'Stanje';

  @override
  String get loanCalcPrincipalInterest => 'Glavnica/Kamata';

  @override
  String get loanCalcApartmentPrice => 'Ukupna cena stana';

  @override
  String get loanCalcDownPayment => 'Učešće';

  @override
  String get loanCalcVariableRate => 'Promenljiva kamatna stopa';

  @override
  String get loanCalcFixedPeriod => 'Period fiksne stope';

  @override
  String get loanCalcTerm => 'Rok otplate';

  @override
  String get loanCalcExtraPayment => 'Redovna mesečna dodatna uplata';

  @override
  String get loanCalcStandardMonthly => 'Standardna rata';

  @override
  String get loanCalcStandardInterest => 'Standardna kamata';

  @override
  String get loanCalcMonth => 'Mesec';

  @override
  String get loanCalcFileName => 'Unesite naziv fajla';

  @override
  String get loanCalcExtraPerMonth => 'Dodatno mesečno';

  @override
  String get fixedCategoryLabel => 'Kategorija (npr. Kirija, Računi)';

  @override
  String get fixedSaveFailed => 'Čuvanje fiksnih troškova nije uspelo';

  @override
  String get spendingNameLabel => 'Naziv (npr. Namirnice, Ručak)';

  @override
  String get loginSignInFailed => 'Prijava nije uspela. Pokušajte ponovo.';

  @override
  String get budgetSaveFailed => 'Čuvanje plana budžeta nije uspelo';

  @override
  String get portfolioAddInvestment => 'Dodaj investiciju';

  @override
  String get portfolioInvestmentName => 'Naziv investicije';

  @override
  String get portfolioCurrentBalance => 'Trenutno stanje';

  @override
  String get portfolioUpdateFailed => 'Ažuriranje investicije nije uspelo';

  @override
  String get portfolioDeleteFailed => 'Brisanje investicije nije uspelo';

  @override
  String get portfolioRecordFailed =>
      'Beleženje nije uspelo — da li je tabela nadograđena?';

  @override
  String get portfolioBuy => 'Kupovina / dodavanje poziciji';

  @override
  String get portfolioBuyHint => 'Evidentiraj kupovinu (datum, jedinice, cena)';

  @override
  String get portfolioSell => 'Prodaja / povlačenje';

  @override
  String get portfolioSellHint => 'Evidentiraj prodaju (datum, jedinice, cena)';

  @override
  String get portfolioEditName => 'Izmeni naziv';

  @override
  String get portfolioEditNameHint => 'Preimenuj ovu poziciju';

  @override
  String get portfolioRemoveHint => 'Ukloni ovu poziciju iz tabele';

  @override
  String get portfolioCompounding => 'Složena kamata';

  @override
  String get expensesNoData => 'Nema podataka o troškovima';

  @override
  String expensesLoadError(String error) {
    return 'Greška pri učitavanju troškova: $error';
  }

  @override
  String get goalsLoadError =>
      'Ciljevi nisu učitani. Proverite vezu sa FinWise tabelom.';

  @override
  String get loansLoadError =>
      'Krediti nisu učitani. Proverite vezu sa FinWise tabelom.';

  @override
  String get budgetLoadNoData => 'Podaci o planu nisu učitani';

  @override
  String budgetLoadError(String error) {
    return 'Greška pri učitavanju podataka o planu: $error';
  }

  @override
  String portfolioLoadError(String error) {
    return 'Greška pri učitavanju portfolija: $error';
  }

  @override
  String get portfolioNameHint => 'npr. S&P 500';

  @override
  String get portfolioTickerLabel => 'Oznaka (opciono)';

  @override
  String get portfolioTickerHint => 'npr. NASDAQ:VOO';

  @override
  String portfolioAsOf(String date) {
    return 'Na dan: $date';
  }

  @override
  String get portfolioUnitsHeld => 'Posedovane jedinice';

  @override
  String get portfolioAvgPrice => 'Prosečna cena po jedinici';

  @override
  String get portfolioTotalCostNet => 'Ukupan trošak (neto)';

  @override
  String get portfolioCommission => 'Provizija / naknade (opciono)';

  @override
  String get portfolioCurrentValue => 'Trenutna vrednost';

  @override
  String get portfolioCostBasis => 'Uloženi iznos (nabavna vrednost)';

  @override
  String get portfolioCostBasisHint => 'podrazumeva trenutnu vrednost';

  @override
  String get portfolioEditTitle => 'Izmeni investiciju';

  @override
  String get portfolioDeleteTitle => 'Obriši investiciju';

  @override
  String portfolioDeleteConfirm(String name) {
    return 'Da li ste sigurni da želite da obrišete „$name“?';
  }

  @override
  String portfolioBuyTitle(String name) {
    return 'Kupovina: $name';
  }

  @override
  String portfolioSellTitle(String name) {
    return 'Prodaja: $name';
  }

  @override
  String portfolioDateLabel(String date) {
    return 'Datum: $date';
  }

  @override
  String get portfolioBuyAction => 'Kupi';

  @override
  String get portfolioSellAction => 'Prodaj';

  @override
  String get portfolioNumUnits => 'Broj jedinica';

  @override
  String get portfolioPricePerUnit => 'Cena po jedinici';

  @override
  String get portfolioTotalAmount => 'Ukupan iznos';

  @override
  String get portfolioLoading => 'Učitavanje portfolija...';

  @override
  String get portfolioTotalBalance => 'Ukupno stanje';

  @override
  String get portfolioTotalInvested => 'Ukupno uloženo';

  @override
  String get portfolioProfit => 'Dobit';

  @override
  String get portfolioNoContributions => 'Još nema uplata ovog meseca';

  @override
  String portfolioInvestedThisMonth(String amount) {
    return 'Uloženo ovog meseca: $amount';
  }

  @override
  String get portfolioTrend => 'Kretanje portfolija';

  @override
  String get portfolioBalance => 'Stanje';

  @override
  String get portfolioEmptyTitle => 'Još nema investicija';

  @override
  String get portfolioEmptyHint => 'Dodirnite + da dodate investiciju';

  @override
  String portfolioInvestmentsCount(int count) {
    return 'Investicije ($count)';
  }

  @override
  String get statAllMetrics => 'Sve metrike';

  @override
  String get statIncomes => 'Prihodi';

  @override
  String get statNetWorth => 'Neto vrednost';

  @override
  String get statNetWorthTrend => 'Kretanje neto vrednosti';

  @override
  String get statYearlyAverages => 'Godišnji proseci';

  @override
  String get statSavingsDelta => 'Štednja (mesečna Δ)';

  @override
  String get statLifeExpenses => 'Promenljivi troškovi';

  @override
  String get statAnnualSummary => 'Godišnji pregled';

  @override
  String get statDataHistory => 'Istorija podataka';

  @override
  String get whatIfTitle => 'Šta ako uplatim više?';

  @override
  String get whatIfPaidOff => 'Ovaj kredit je već otplaćen. 🎉';

  @override
  String get whatIfNoPayment =>
      'Dodajte mesečnu ratu ovom kreditu da biste simulirali dodatne uplate.';

  @override
  String whatIfModel(String amount) {
    return 'Simulirajte dodatni iznos povrh vaše mesečne rate od $amount.';
  }

  @override
  String get whatIfPayoffTime => 'Vreme otplate';

  @override
  String get whatIfAddAmount => 'Unesite iznos da vidite uštedu.';

  @override
  String whatIfSooner(String duration) {
    return 'Otplata je kraća za $duration.';
  }

  @override
  String whatIfYears(int years) {
    return '${years}g';
  }

  @override
  String get nwAssets => 'Imovina';

  @override
  String get nwPortfolio => 'Portfolio';

  @override
  String get nwBreakdownTitle => 'Struktura neto vrednosti';

  @override
  String get nwNoAllocation => 'Nema podataka o raspodeli';

  @override
  String get nwTotalNetWorth => 'Ukupna neto vrednost';

  @override
  String get nwTapHint => 'Dodirnite kategoriju za detalje';

  @override
  String get incomeTitle => 'Prihodi';

  @override
  String get spendingExpenseFallback => 'Trošak';

  @override
  String get commonOther => 'Ostalo';

  @override
  String get commonDiscard => 'Odbaci';

  @override
  String get commonNotSet => 'Nije postavljeno';

  @override
  String get commonUnsavedTitle => 'Nesačuvane izmene';

  @override
  String get commonUnsavedBody =>
      'Imate nesačuvane izmene. Da li želite da ih odbacite?';

  @override
  String get commonUnsavedBanner => 'Imate nesačuvane izmene';

  @override
  String get commonSortBy => 'Sortiraj po';

  @override
  String get sortValueAsc => 'Vrednost (rastuće)';

  @override
  String get sortValueDesc => 'Vrednost (opadajuće)';

  @override
  String get sortUpdatedNewest => 'Nedavno ažurirano (najnovije)';

  @override
  String get sortUpdatedOldest => 'Nedavno ažurirano (najstarije)';

  @override
  String get lifeAddTitle => 'Dodaj životni trošak';

  @override
  String get fixedDeleteTitle => 'Obriši trošak';

  @override
  String fixedDeleteConfirm(String name) {
    return 'Da li ste sigurni da želite da obrišete „$name“?';
  }

  @override
  String get fixedExpensesTitle => 'Fiksni troškovi';

  @override
  String detailEditTitle(String name) {
    return 'Izmeni: $name';
  }

  @override
  String detailMonthlyPaymentAmt(String amount) {
    return 'Mesečna rata: $amount';
  }

  @override
  String detailOutstandingAmt(String amount) {
    return 'Preostali dug: $amount';
  }

  @override
  String detailMonthsLeftN(String count) {
    return 'Preostalo meseci: $count';
  }

  @override
  String detailCompletedPct(String percent) {
    return 'Završeno: $percent%';
  }

  @override
  String detailTotalPaidAmt(String amount) {
    return 'Plaćena glavnica: $amount';
  }

  @override
  String detailDeleteConfirm(String name) {
    return 'Da li ste sigurni da želite da obrišete „$name“?\n\nOvim se briše ceo red iz tabele.';
  }

  @override
  String get loanAddPayment => 'Dodaj uplatu';

  @override
  String get loanRemovePayment => 'Ukloni uplatu';

  @override
  String get loanPaymentRemoved => 'Uplata je uspešno uklonjena';

  @override
  String get loanDeleteTitle => 'Obriši kredit';

  @override
  String get loanMonthlyPayment => 'Mesečna rata';

  @override
  String get loanFromDate => 'Od datuma';

  @override
  String get loanOutstanding => 'Preostali dug';

  @override
  String get loansEmptyHint => 'Dodirnite + da dodate kredit';

  @override
  String goalMonthlySavingsAmt(String amount) {
    return 'Mesečna štednja: $amount';
  }

  @override
  String goalRemainingAmt(String amount) {
    return 'Preostalo: $amount';
  }

  @override
  String goalProgressPct(String percent) {
    return 'Napredak: $percent%';
  }

  @override
  String get goalAddSavings => 'Dodaj štednju';

  @override
  String get goalRemoveSavings => 'Ukloni štednju';

  @override
  String get goalSavingsRemoved => 'Štednja je uspešno uklonjena';

  @override
  String get goalDeleteTitle => 'Obriši cilj';

  @override
  String goalCurrentSavedAmt(String amount) {
    return 'Trenutno ušteđeno: $amount';
  }

  @override
  String goalTargetAmt(String amount) {
    return 'Cilj: $amount';
  }

  @override
  String goalTargetMonthYear(int month, int year) {
    return 'Cilj: $month/$year';
  }

  @override
  String get portfolioRecordingBuy => 'Evidentiranje kupovine…';

  @override
  String get portfolioRecordingSell => 'Evidentiranje prodaje…';

  @override
  String get lcExportTitle => 'Izvezi dokument';

  @override
  String get lcEnterFileName => 'Unesite naziv fajla:';

  @override
  String get lcExport => 'Izvezi';

  @override
  String get lcApartmentDetails => 'Podaci o stanu';

  @override
  String get lcDownPaymentAmount => 'Iznos učešća:';

  @override
  String get lcLoanAmount => 'Iznos kredita:';

  @override
  String get lcLoanTerms => 'Uslovi kredita';

  @override
  String get lcRateType => 'Vrsta kamatne stope';

  @override
  String get lcFixed => 'Fiksna';

  @override
  String get lcCombined => 'Kombinovana';

  @override
  String get lcVariable => 'Promenljiva';

  @override
  String get lcFixedRate => 'Fiksna kamatna stopa';

  @override
  String get lcAnnualRate => 'Godišnja kamatna stopa';

  @override
  String get lcUnit => 'Jedinica';

  @override
  String get lcExtraPayments => 'Dodatne uplate (opciono)';

  @override
  String get lcAddEarly => 'Dodaj jednokratne prevremene uplate';

  @override
  String lcEarlyCount(int count) {
    return 'Prevremene uplate ($count)';
  }

  @override
  String get lcRequired => 'Ovo polje je obavezno';

  @override
  String get lcInvalidNumber => 'Unesite ispravan broj';

  @override
  String get lcPositiveNumber => 'Unesite pozitivan broj';

  @override
  String get lcExporting => 'Izvoz...';

  @override
  String get lcExportExcel => 'Izvezi u Excel';

  @override
  String get lcReduceTermStrategy => 'Strategija skraćenja roka';

  @override
  String get lcTimeSaved => 'Ušteđeno vreme';

  @override
  String lcMonthsShort(int count) {
    return '$count mes.';
  }

  @override
  String get lcInterestSaved => 'Ušteđena kamata';

  @override
  String get lcReducePaymentStrategy => 'Strategija smanjenja rate';

  @override
  String get lcNewPayment => 'Nova rata';

  @override
  String get lcAmortization => 'Amortizacija';

  @override
  String get lcYearly => 'Godišnje';

  @override
  String get lcEarlyPayment => 'Prevremena uplata';

  @override
  String get lcExtraPayment => 'Dodatna uplata';

  @override
  String get lcOneTimePayment => 'Jednokratna uplata';

  @override
  String get lcRemaining => 'Preostalo';

  @override
  String get lcStandard => 'Standardno';

  @override
  String get lcReduceTerm => 'Skraćenje roka';

  @override
  String get lcReducePayment => 'Smanjenje rate';

  @override
  String get lcOneTimeEarly => 'Jednokratne prevremene uplate';

  @override
  String get lcNoEarly => 'Nema zakazanih prevremenih uplata';

  @override
  String lcPeriodYearsMonths(int years, int months) {
    return '${years}g ${months}m';
  }

  @override
  String lcPeriodMonths(int months) {
    return '${months}m';
  }

  @override
  String lcTooltipYearsMonths(int years, int months) {
    return 'G${years}M$months';
  }

  @override
  String lcTooltipMonths(int months) {
    return 'M$months';
  }

  @override
  String lcPrincipalAmount(String amount) {
    return 'Glavnica: $amount';
  }

  @override
  String lcInterestAmount(String amount) {
    return 'Kamata: $amount';
  }

  @override
  String lcTotalAmount(String amount) {
    return 'Ukupno: $amount';
  }

  @override
  String get loginChecking => 'Provera vaših FinWise podataka...';

  @override
  String get loginSigningIn => 'Prijavljivanje...';

  @override
  String get loginTaglineA => 'Upravljajte finansijama. ';

  @override
  String get loginTaglineB => 'Mudro.';

  @override
  String get loginContinueGoogle => 'Nastavi sa Google nalogom';

  @override
  String get mainLoading => 'Učitavanje vaših finansijskih podataka...';

  @override
  String projReturnOnPrincipal(String percent) {
    return '$percent% prinos na glavnicu';
  }

  @override
  String get projAge => 'Starost';

  @override
  String get projReturn => 'Prinos';

  @override
  String get projInflation => 'Inflacija';

  @override
  String get projParameters => 'Parametri investicije';

  @override
  String get projCalculate => 'Izračunaj';

  @override
  String get projResults => 'Rezultati';

  @override
  String get projGrowth => 'Rast tokom vremena';

  @override
  String get projBreakdown => 'Pregled po godinama';

  @override
  String get projConfigureTitle => 'Podesi projekciju';

  @override
  String get projConfigureHint =>
      'Pravi po jedan red plana za svaku godinu na osnovu vaših unosa.';

  @override
  String get projStartYear => 'Početna godina';

  @override
  String get projYearsToProject => 'Godina projekcije';

  @override
  String get projYearsSuffix => 'god.';

  @override
  String get projGeneratePlan => 'Napravi plan';

  @override
  String get projRebaseTitle => 'Kreni od stvarne vrednosti';

  @override
  String get projRebaseHint =>
      'Godina plana počinje od stvarne vrednosti portfolija prošle godine kada je uneta';

  @override
  String get projRebaseFailed => 'Podešavanje nije moguće promeniti';

  @override
  String get projNoPlanTitle => 'Još nema plana složene kamate';

  @override
  String get projNoPlanHint => 'Napravite projekciju na osnovu nekoliko unosa';

  @override
  String get projMonthly => 'Mesečno';

  @override
  String projDeleteYearConfirm(int year) {
    return 'Da li ste sigurni da želite da obrišete godinu $year?';
  }

  @override
  String get projPerformanceOverview => 'Pregled učinka';

  @override
  String get projNoPerformanceTitle => 'Još nema podataka o učinku';

  @override
  String get projNoPerformanceHint =>
      'Dodajte godišnji učinak svojih investicija';

  @override
  String get projPlanVsPerformance => 'Plan naspram učinka';

  @override
  String get portfolioModeUnitsPrice => 'Jedinice i cena';

  @override
  String get portfolioModeTotalUnits => 'Ukupno i jedinice';

  @override
  String get portfolioEnterName => 'Unesite naziv.';

  @override
  String portfolioCouldNotPrice(String ticker) {
    return 'Cena za „$ticker“ nije pronađena ili nedostaju jedinice/cena. Proverite unos.';
  }

  @override
  String get portfolioEnterValue => 'Unesite trenutnu vrednost.';

  @override
  String portfolioDerivedTotal(String amount) {
    return 'Ukupno: $amount';
  }

  @override
  String portfolioDerivedPricePerUnit(String amount) {
    return 'Cena/jedinici: $amount';
  }

  @override
  String get portfolioEnterTradeFields =>
      'Unesite jedinice i cenu (ili ukupan iznos) za ovu transakciju.';

  @override
  String portfolioBought(String units, String name) {
    return 'Kupljeno ${units}j: $name';
  }

  @override
  String portfolioSold(String units, String name) {
    return 'Prodato ${units}j: $name';
  }

  @override
  String get fixedNoCategories =>
      'Još nema kategorija fiksnih troškova. Dodaj ih u Kategorijama.';

  @override
  String get fixedAddTitle => 'Dodaj fiksni trošak';

  @override
  String get fixedEditTitle => 'Izmeni fiksni trošak';

  @override
  String get goalAddNew => 'Dodaj novi cilj';

  @override
  String get loanAddNew => 'Dodaj novi kredit';

  @override
  String get emergencyDialogPrompt =>
      'Koliko želite da izdvojite za hitne slučajeve?';

  @override
  String emergencyQuickPickChip(int months, String amount) {
    return '$months meseci · $amount';
  }

  @override
  String loginSetupFailed(String error) {
    return 'Podešavanje nije uspelo: $error';
  }

  @override
  String mainDataLoadFailed(String error) {
    return 'Neki podaci nisu učitani: $error';
  }

  @override
  String fixedDeleteFailed(String category) {
    return 'Brisanje \"$category\" nije uspelo. Pokušajte ponovo.';
  }

  @override
  String loanCalcExportOk(String file) {
    return 'Excel fajl je uspešno izvezen: $file';
  }

  @override
  String loanCalcExportFailed(String error) {
    return 'Greška pri izvozu Excel fajla: $error';
  }

  @override
  String get categoryGroceries => 'Namirnice';

  @override
  String get categoryDiningOut => 'Restorani';

  @override
  String get categoryTransport => 'Prevoz';

  @override
  String get categoryEntertainment => 'Zabava';

  @override
  String get categoryShopping => 'Kupovina';

  @override
  String get categoryHealth => 'Zdravlje';

  @override
  String get categoryTravel => 'Putovanja';

  @override
  String get categorySubscriptions => 'Pretplate';

  @override
  String get categoryEducation => 'Obrazovanje';

  @override
  String get categoryGifts => 'Pokloni';

  @override
  String get categoryFamily => 'Porodica';

  @override
  String get categoryPets => 'Ljubimci';

  @override
  String get categoryHobbies => 'Hobiji';

  @override
  String get categoryPersonalCare => 'Lična nega';

  @override
  String get categoryFees => 'Naknade';

  @override
  String get categoryOther => 'Ostalo';

  @override
  String get categoryRentMortgage => 'Kirija / Hipoteka';

  @override
  String get categoryUtilities => 'Komunalije';

  @override
  String get categoryInsurance => 'Osiguranje';

  @override
  String get categoryPhone => 'Telefon';

  @override
  String get categoryInternet => 'Internet';

  @override
  String get categoryTransportPass => 'Mesečna karta';

  @override
  String get incomeThisMonthHint =>
      'Stalni izvori plus jednokratni prihodi ovog meseca.';

  @override
  String get incomeRecurring => 'Stalni izvori';

  @override
  String get incomeOneOffs => 'Jednokratni prihodi';

  @override
  String get incomeHistory => 'Poslednjih 6 meseci';

  @override
  String get incomeAddTitle => 'Dodaj prihod';

  @override
  String get incomeEditTitle => 'Izmeni prihod';

  @override
  String get incomeSource => 'Izvor';

  @override
  String get incomeRepeats => 'Ponavlja se svakog meseca';

  @override
  String get incomeDate => 'Datum';

  @override
  String get incomeEmptyRecurring =>
      'Još nema stalnih prihoda. Dodaj platu ili drugi redovan prihod.';

  @override
  String get incomeEmptyOneOff => 'Nema jednokratnih prihoda ovog meseca.';

  @override
  String get incomeSaveFailed => 'Prihod nije sačuvan. Pokušaj ponovo.';

  @override
  String get incomeFull => 'Tabela prihoda je puna.';

  @override
  String get incomeDeleteTitle => 'Obrisati ovaj prihod?';

  @override
  String get assetsLoadError => 'Učitavanje imovine nije uspelo.';

  @override
  String get assetsEmpty =>
      'Još nema imovine. Dodaj stan, auto ili bilo šta što posedujete.';

  @override
  String get assetsAdd => 'Dodaj imovinu';

  @override
  String get assetsEditTitle => 'Izmeni imovinu';

  @override
  String get assetsPotential => 'Potencijal';

  @override
  String get assetsPotentialInfoTitle => 'Šta je potencijal?';

  @override
  String get assetsPotentialInfo =>
      'Potencijal je ono što bi vam ostalo da danas prodate imovinu: njena vrednost sada, minus preostala glavnica povezanog kredita, minus troškovi prodaje.';

  @override
  String get assetsNetWorthNote =>
      'Neto vrednost računa vrednost svake imovine umanjenu za povezani kredit; imovina bez kredita računa se u celosti.';

  @override
  String get assetsTotalPotential => 'Ukupan potencijal';

  @override
  String get assetsTotalValue => 'Ukupna vrednost';

  @override
  String get assetsLoansLinked => 'Povezani krediti';

  @override
  String get assetsPaid => 'Plaćeno';

  @override
  String get assetsValueNow => 'Vrednost sada';

  @override
  String get assetsPurchaseCosts => 'Troškovi kupovine (opciono)';

  @override
  String get assetsSellingCost => 'Troškovi prodaje % (opciono)';

  @override
  String get assetsLinkedLoan => 'Povezani kredit';

  @override
  String get assetsNoLoan => 'Nema';

  @override
  String get assetsLoanOutstanding => 'Preostali kredit';

  @override
  String get assetsSellingCosts => 'Troškovi prodaje';

  @override
  String get assetsProfit => 'Dobit / gubitak';

  @override
  String get assetsProfitExclInterest => 'Dobit / gubitak (bez kamate)';

  @override
  String get assetsDeleteTitle => 'Obrisati ovu imovinu?';

  @override
  String get assetsSaveFailed =>
      'Čuvanje imovine nije uspelo. Pokušajte ponovo.';

  @override
  String get assetsFull => 'Tabela imovine je puna.';

  @override
  String get assetsEditHint => 'Promenite vrednosti ili povezani kredit';

  @override
  String get assetsDeleteHint => 'Uklonite je iz tabele imovine';
}
