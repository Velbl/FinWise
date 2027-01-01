# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

FinWise is a personal finance app built with Flutter that uses a **Google Sheets spreadsheet as its database**. The user signs in with Google; the app finds (or generates) a spreadsheet named "FinWise" in their Drive and reads/writes all financial data there. Only UI preferences (currency, language, hide-values, fixed-expenses last-modified date) are stored locally, in `shared_preferences`; personal data for tax returns is in `flutter_secure_storage`.

**Strategic direction:** the spreadsheet is a polished standalone product (free template, paid app) and the app is a thin UI layer over it. The v2026.3 redesign (Phases 0–5) is implemented and the app reads/writes **only the v2026.3 schema**. Later work (contributions ledger, sheet Dashboard redesign, emergency fund, onboarding, EN/SR localization, live open month with atomic month close, categories, IBKR import and tax return) builds on it without changing the schema version. Remaining: operational (publish the public template, store listing) and polish.

Three independent version numbers — don't confuse them:

| What | Where | Current |
|---|---|---|
| Schema contract (app ↔ sheet) | `SheetSchema.version` | `2026.3` |
| Published template | `TemplateService.templateVersion` | `2026.13.0` |
| App package | `pubspec.yaml` | `1.0.0+3` (bump the build number after `+` on every install) |

Releases are quarterly: tag `vYYYY.Q` (`v2026.4` = Q4 2026, the last of that year) on the last master commit of the quarter: changes made after a quarter's tag but before the quarter ends still belong to it, so the tag is moved forward (delete and re-push it). There are no `vX.Y.Z` tags. The app version follows the tags: each year is one major version, closed by its Q4 release (`v2026.4` = `1.0.0`, `v2027.4` = `2.0.0`); Q1–Q3 releases raise the minor (`v2027.1` = `1.1.0`, `v2027.2` = `1.2.0`, `v2027.3` = `1.3.0`); small changes between releases raise the patch (`1.1.1`, `1.1.2`, …).

Docs:

- `docs/v2026.3-sheet-schema.md` — sheet schema (human-readable rendering of `sheet_schema.dart`)
- `docs/template-changelog.md` / `docs/template-publishing.md` — template version history + publishing runbook
- `docs/v2026.3-redesign-plan.md` — audit, architecture, phased plan (historical; some status notes are outdated)
- `docs/v2026.2-excel-template-spec.md` — legacy layout, migration reference only
- `DESIGN_SYSTEM.md` — colors/typography
- `WEB_AUTH_SETUP.md` — OAuth setup for web; `EXPORT_TROUBLESHOOTING.md` — Drive exports (loans, tax) and required scopes

## Development Commands

```bash
flutter pub get              # dependencies (also regenerates l10n)
flutter run                  # run on default device
flutter test                 # run all tests
flutter test test/services/sheet_schema_test.dart                   # one file
flutter test --plain-name "asDate converts Sheets serial numbers"   # one test
flutter analyze              # static analysis: add no new issues (see below)
flutter gen-l10n             # regenerate lib/l10n/app_localizations*.dart from .arb
dart format lib/ test/       # format code
flutter build apk            # Android build (also: appbundle, ios, web, ...)
powershell -ExecutionPolicy Bypass -File tool\deploy.ps1   # release build + install on the phone over Wi-Fi ("OTA"); never uninstalls
```

- **CI** (`.github/workflows/ci.yml`, Flutter pinned to 3.47.1) runs on every PR and push to master: committed l10n, `dart format --set-exit-if-changed`, `flutter analyze --no-fatal-infos`, `flutter test`, web and debug APK builds, and a gitleaks secret scan. Run the same checks locally before pushing; keep the pinned version in step with local Flutter.
- **Analyzer baseline is not clean:** 124 issues (all info) on Flutter 3.47.1. Most `avoid_print` hits are in the legacy `google_sheets_service.dart`. Platform folders are excluded.
- **Tests are offline only** (184, all passing): model parsers, schema integrity and classification, value conversion, migration transforms, sheet upgrade plan (incl. the 2026.7.0 loans step), month close, categories, spending log, ledger FIFO, tax (CSV, rates, gains, dividends, XML), and widget tests for the upgrade screen, sign-out, onboarding and the emergency fund card. Only pure logic is covered; nothing exercises the Sheets API calls; changes there need a manual run against a real sheet.
- **Android toolchain:** Gradle 8.14.3, AGP 8.13.2, Kotlin 2.4.0 (`android/`). `applicationId` is still `com.example.fin_wise`. Release builds use the key described in the gitignored `android/key.properties` (`storeFile`, `storePassword`, `keyAlias`, `keyPassword`) and fall back to the debug key without it. Local emulator: `flutter emulators --launch finwise_test`. Google Sign-In on a new dev machine requires registering that machine's debug SHA-1 in the Google Cloud project.
- Generated plugin registrants are gitignored; don't commit them.

## Architecture

### Data flow

```
pages / widgets ── FinanceDataProvider (cache) ──┐
        └──────────────(writes, some reads)──────┴─► FinanceRepository
                                                        └─► services/domain/* (one per sheet domain)
                                                              └─► SheetsClient ─► Google Sheets / Drive API
```

- `FinanceDataProvider` caches each domain for 5 minutes; `load*()` methods take `forceRefresh`, and `invalidate*()` methods drop a cache. After writing through the repository, a page must invalidate/reload the affected provider domains. Most `invalidate*()` methods also re-read Net Worth, because the open month depends on every domain.
- `SheetsClient` caches the spreadsheet ID and named ranges for the process lifetime. Call `invalidate()` whenever the active sheet can change; `batchUpdate()` already drops cached named ranges.
- `SheetsClient` calls catch API errors and return `null`/`false` (logged with `debugPrint`). Callers must check results — failures don't throw. The exceptions are `discoverSpreadsheetOrThrow()` and `compatibility()`, used at login where a network error must not look like "no sheet" or "legacy sheet".
- **Sign-out** goes through `FinanceRepository.signOut()`: it clears caches and bumps `GoogleAuthService.sessionEpoch`, which re-keys the app root (fresh provider and navigation stack). New per-account state must be cleared there too.
- **Discovery:** Drive files whose name contains "FinWise", excluding names containing `archive`, `preview` or `migrat`; an exact "FinWise" wins, else the oldest match. Titles are therefore load-bearing. The only Drive scope is `drive.file`, so discovery sees only files the app created; a new user's sheet is moved into a `FinWise` folder.
- **Web distribution:** `.github/workflows/pages.yml` deploys the web build to GitHub Pages (`/FinWise/` base href) on push to master; testers need no allow-list because the scopes are non-sensitive. Don't add sensitive/restricted scopes (`spreadsheets`, `drive`, `drive.readonly`): they would require Google verification. Setup in `WEB_AUTH_SETUP.md`.

**Data-access rule:** UI code (pages, provider) reads and writes financial data only through `FinanceRepository`. Domain services address the sheet exclusively through named ranges (`SheetsClient.namedRange`, then `NamedRangeLocation.a1` for sub-ranges) and write only INPUT-role columns — never literal A1 anchors, never FORMULA columns. Exceptions: `LiveMonth` formulas (some cells are addressed directly), the ticker probe in `Contributions!N1`, and the app-managed Realized Profit column.

### App shell

`main.dart` → `LoginPage` (silent sign-in; `TemplateService.ensureFinWiseSpreadsheetExistsOrThrow()` creates the sheet for new users; existing sheets are classified by `SheetSchema.classify` and anything but `current` goes to `SheetUpgradePage`, which runs the migration for v2026.2 sheets and `SheetUpgradeService` for sheets older than `minTemplateVersion`) → `MainNavigation` (plus the skippable `OnboardingPage` for new users). Five tabs in an `IndexedStack`:

| Tab | Content |
|---|---|
| Home | `DashboardHomePage` (control-room tiles that tap through to domain pages) |
| Spending | `LifeExpensesPage` (Spending Log) \| `FixedExpensesConfigPage` |
| Budget | `BudgetConfigPage` (Plan) \| `StatisticsPage` (Trends) |
| Goals | `GoalsPage` \| `LoansPage` |
| Invest | `PortfolioPage` \| `CompoundingPage` (Projection) |

Segmented tabs use `SegmentedDomainPage`: children render in `embedded` mode (own Scaffold, no AppBar). Static header actions come from the child's State implementing `SegmentActionHost`, resolved through a `GlobalKey`; reactive controls such as Save go in the body (`UnsavedChangesBanner`). Pushed sub-pages: goal/loan detail, loan calculator, category entries, categories, incomes, monthly update, net worth breakdown, contributions (→ IBKR import, tax report → dividends).

### Project structure

```
lib/
├── main.dart
├── l10n/                 # app_en.arb (template), app_sr.arb; generated Dart is committed
├── models/               # data classes + fromRow parsers
│   └── loan_data.dart    #   LoanCalculator amortization engine (app-side)
├── pages/                # screens (see App shell); compounding, loan_calculator and
│                         #   portfolio pages are 2,000+ lines each
├── providers/finance_data_provider.dart
├── services/
│   ├── finance_repository.dart    # THE data seam (facade over domain/)
│   ├── sheets_client.dart         # discovery, named ranges, generic read/write/batch
│   ├── sheet_schema.dart          # schema single source of truth + LegacySchema
│   ├── template_service.dart      # 16-sheet generator + in-place upgrades of existing sheets
│   ├── migration_service.dart     # verified v2026.2 → v2026.3 migrator
│   ├── sheet_upgrade_service.dart # in-place template upgrade (copies the sheet first)
│   ├── domain/                    # net_worth, budget, spending, fixed_expenses, goals,
│   │                              #   loans, portfolio, projection, categories, month close;
│   │                              #   live_month = open-month formulas, ledger = FIFO,
│   │                              #   sheet_values = parsing
│   ├── tax/                       # IBKR CSV import, NBS rates, capital gains, dividends,
│   │                              #   PPDG-3R and PP OPO XML
│   ├── app_settings_service.dart  # currency, language, hide-values (ChangeNotifier)
│   ├── google_auth_service.dart   # OAuth (email, drive.file only: no verification needed)
│   ├── google_drive_service.dart  # Drive uploads (loan export, tax documents)
│   ├── loan_export_service.dart   # loan calculator Excel export
│   └── google_sheets_service.dart # legacy v2026.2 reader; migration ONLY
├── utils/                         # month_date (goals/loans), amount_input (parseAmount),
│                                  #   csv_files (file picker types)
└── widgets/                       # charts (fl_chart), summary/action bars, cards, settings,
                                   #   tax profile dialog
test/
├── pages/                         # widget tests (upgrade screen, sign-out)
├── models/                        # fixture-based parser tests
└── services/                      # sheet, domain and tax logic
```

## Sheet Semantics (v2026.3)

Sheets: Dashboard, Start Here, Settings, Net Worth, Budget, Incomes, Fixed Expenses, Spending Log, Goals, Assets, Loans, Portfolio, Contributions, Performance, Projection, hidden `_App`. Non-obvious rules:

- **Net Worth** = Savings + Portfolio + Assets (the open month's Assets is a formula over the Assets table: value minus the linked loan's outstanding principal, template 2026.12.0; closed months store the netted figure); Loans (column I) are listed beside it, not subtracted (template 2026.6.1; older sheets subtract them). One row per month; `Period` is a real date (first of the month) — compare with `parsePeriod`, display with `periodLabel`.
- **Open month** = the last Net Worth row. Its cells are live formulas (`LiveMonth`); closed months are plain values, including Loans. Savings = previous + Income − (Fixed − goal contributions) − Variable − net Contributions; the first row starts from `Settings_OpeningSavings`. Don't write Savings, Fixed, Variable or Portfolio of the open month directly.
- **Month close** (`month_close.dart`, `MonthCloseService`) is the only way to add a month: one atomic `batchUpdate` freezes the row, adds the Net Worth and Budget rows and deletes only that month's Spending Log entries by date.
- **Incomes** (template 2026.11.0): the Incomes table holds recurring sources (no date) and dated one-offs. The open month's Net Worth income is a formula over it (`LiveMonth.income`), replacing `Settings_MonthlyIncome`; every write through `FinanceRepository` also syncs the open Budget row's income. The month close keeps recurring rows and clears the closed month's one-offs; the next month's income is the recurring sum plus its one-offs.
- **Assets** (template 2026.12.0): `Assets_Table` holds Name, Paid, Value now, optional Purchase costs, Selling cost %, optional Linked loan (a Loans name). Loan outstanding, Potential (value − loan − selling costs) and Profit / loss are formulas. The Assets tab (`AssetsPage`) shares `HoldingCard` and the actions sheet with Portfolio. The Monthly update page doesn't edit Assets.
- **Categories** live in Settings (30 slots each). Deleting log entries clears cells; never delete sheet rows.
- **Budget:** Savings % and Investments % are inputs, amounts are formulas; Variable % is the remainder. Fixed Expenses (H) is not planned: it is the same month's Net Worth Fixed (live for the open month) and Fixed % (G) follows from it (template 2026.6.1; older sheets have G as an input).
- **Loans:** the term is either the Installment (C, a fixed monthly payment) or the Target Payoff Date (D); the app writes one and leaves the other empty (`LoanTermFields`). Months Left (E) and Monthly Payment (H) follow whichever is set (template 2026.7.0; C was Interest Rate % before). Optional columns: Interest paid (J), Interest rate % (K), Term (months) (L, with the installment) and Start date (M, template 2026.10.0): the start date only fills the estimated Principal paid and Interest paid, which stay editable.
- **Locale:** generated sheets use `TemplateService.sheetLocale` (en_GB). Formulas are written in English syntax, which a decimal-comma locale can't parse (`#ERROR!` everywhere).
- **Percent values are whole numbers** (40 = 40%) everywhere.
- **Spending Log** is dated entries. Editing a category total appends a delta adjustment row; the month close removes entries.
- **Fixed Expenses:** the "Loan payments (auto)" and "Goal contributions (auto)" rows are formulas; updates must preserve them.
- **Portfolio:** Units and Invested are `SUMIF`s over the append-only **Contributions** ledger. Signed: negative amount/units = sale; Amount includes commission. Type is a formula; Realized Profit (FIFO, EUR) is recomputed by the app on every write; columns I–L keep the original currency, price, commission and Trade ID, and rows without them are not taxable. `TemplateService.repairContributionsTable()` runs before ledger writes and when the Contributions page opens: it restores deleted rows (a shrunken named range), cleared Type formulas, formats and the red SELL rule. The IBKR import takes several CSV files and merges them by Trade ID; every import rewrites the ledger sorted by date, and opening the Contributions page sorts it when it isn't (`sortLedger`) and shows the error when the repair fails. Holdings with a ticker have a formula (GOOGLEFINANCE) Balance — write Balance only for manual holdings.
- **Projection:** the app fills the blank Actual cells (K–N) of ended plan years (`computeActualBackfill`: closed December Net Worth portfolio + Contributions ledger) after a month close and when the Projection page opens; it never replaces non-blank cells. `Settings_ProjectionRebase` (E5, template 2026.13.0) makes a plan year start from the previous Actual value when filled.
- **Performance** is fully formula-driven; the app writes nothing.
- **Emergency fund** is a goal with the reserved name `kEmergencyFundName` (`goal.dart`), hidden from the ordinary goals list. Don't localize that name.
- Seeded row counts per table are fixed (`TemplateService.*Rows`) and bound the named ranges; some formulas hardcode them (e.g. Net Worth's `Loans!G2:G21`).
- Reads use `unformatted: true` (raw numbers, date serials); parse with helpers in `sheet_values.dart`.

## Conventions & Constraints

- **Schema changes:** update `sheet_schema.dart` and `docs/v2026.3-sheet-schema.md` in the same commit; `sheet_schema_test.dart` guards integrity.
- **Template changes:** bump `templateVersion`, add a `docs/template-changelog.md` entry, and consider sheets already in use — they need an in-place upgrade: raise `SheetSchema.minTemplateVersion` and extend `SheetUpgradeService` / `buildUpgradePlan` (validate first, back up, write `TemplateVersion` last; keep it repeatable).
- **Dialogs:** a dialog's `builder` context is gone once it closes. Return a value from `showDialog` and do the async work (sheet writes, provider, ScaffoldMessenger) with the page's context; don't name the builder parameter `context` when its body awaits.
- **Dev actions** (generate template, rebuild Dashboard) are in the settings menu (`settings_button.dart`), `kDebugMode` only.
- **Currency:** values are EUR in the sheet, models and provider. Convert only at the UI edge: `formatCurrency()` already converts from EUR (passing it a converted value double-converts), and `convertToEur()` applies to user input. EUR/USD/RSD with hardcoded rates; use `formatCurrency` so hide-values works. `Currency` must match `TemplateService.currencyCodes`.
- **Localization:** new UI strings go in **both** `.arb` files, then `flutter gen-l10n`; use `AppLocalizations.of(context)`. All pages and widgets are localized except the `kDebugMode` dev actions in `settings_button.dart`, brand names and raw exception text. Dates use the app locale (`DateFormat.yMMMd(Localizations.localeOf(context).toString())`), never hardcoded month names.
- Services are singletons (factory constructor). Use `debugPrint`, never `print`. Parse typed amounts with `parseAmount` (accepts comma and dot).
- Lints in `analysis_options.yaml`: const constructors/literals, final fields, `avoid_print`. Use `withValues(alpha:)`, not `withOpacity`.
- Dark UI per `DESIGN_SYSTEM.md`. `lib/theme/fw_theme.dart` holds the semantic colors (`FwColors`: one meaning per color: mint action/good, blue savings, purple investments, red expense/debt/error, amber warning), radii and the dark `ThemeData`. Older pages still set colors explicitly; new code uses `FwColors` and the theme. SnackBars are for errors and undo only, not for success or progress.
- Home tiles switch tabs with `AppNav.goTo(tab, segment)` (`lib/utils/app_nav.dart`); push a page only for details.
- SDK `>=2.19.4 <4.0.0`; package name `fin_wise`.

## Legacy Layout (v2026.2 — migration only)

Read by `google_sheets_service.dart` on behalf of `migration_service`, which is the only code allowed to import it. Row/column positions are load-bearing.

| Sheet | Contents |
|---|---|
| `Finances` | Three side-by-side tables: Networth (A:H), Life Expenses (J:N, app-managed total in L2, timestamps in M/N), Portfolio (T:X) |
| `Plan` | Four stacked tables: Budget (row 1), Fixed Expenses (55), Goals (85), Loans (125) |
| `Performance` | Transposed: categories in rows, months in columns |
| `Compounding Plan` / `Compounding Performance` | Projection plan / actuals |

Migration copies into a fresh template, verifies counts and totals, then renames. The old file's contents are never modified (only its title changes, to "FinWise (archive v2026.2)"); rollback before the renames = delete the new file. It refuses to run when several files are named exactly "FinWise", and restores the old name if promoting the new file fails.

## Known Limitations

- No offline mode; only the in-memory provider cache.
- `drive.file` can't see sheets the app didn't create: a hand-made copy of the public template, or a v2026.2 sheet from outside the app (its migration can't find it).
- Web sign-in uses google_sign_in 6; a page reload may require signing in again.
- Tax: no options, short sales, splits, carried losses or interest income. Dividends (PP OPO) are read from the CSV each time and never stored; interest of late returns stays 0, and a currency without an NBS rate uses the statement's rate. The PPDG-3R XML follows ibkr-porez (see `THIRD_PARTY_NOTICES.md`) except that 10-year-exempt entries are left out of the totals, and late returns get `VrstaPrijave` 3. Document numbers name the IBKR statement of each trade (`<account>_<year>_IBKR_H<half>`, account from the tax profile); part 8 lists them as placeholders, and the PDFs must be uploaded on ePorezi by hand.
- Personal tax data lives only in `flutter_secure_storage` (`TaxProfileStore`), never in the sheet.
- The template's currency number formats are hardcoded to €.
- The in-place upgrade of a sheet without Contributions isn't repeatable if it is interrupted right after that sheet is added; restore the backup.
- While a past month is still open, purchases of the new month raise Portfolio before they lower Savings.
- Error handling is basic; raw error strings can surface in snackbars.
