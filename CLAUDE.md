# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

FinWise is a personal finance app built with Flutter that uses a **Google Sheets spreadsheet as its database**. The user signs in with Google; the app finds (or generates) a spreadsheet named "FinWise" in their Drive and reads/writes all financial data there. There is no local persistence.

**Strategic direction (v2026.3, in progress):** the spreadsheet becomes a polished standalone product (free template, paid app) and the app becomes a thin UI layer over it. See:

- `docs/v2026.3-redesign-plan.md` — full audit, architecture, and phased plan
- `docs/v2026.3-sheet-schema.md` — target sheet schema (human-readable)
- `lib/services/sheet_schema.dart` — **single source of truth** for the target schema; never introduce literal A1 anchors elsewhere
- `docs/v2026.2-excel-template-spec.md` — legacy (current production) sheet layout, kept for migration reference

## Development Commands

```bash
flutter run                  # run on default device
flutter test                 # run all tests
flutter analyze              # static analysis (must stay clean)
dart format lib/ test/       # format code
flutter pub get              # dependencies
flutter build apk            # Android build (also: appbundle, ios, web, linux, macos, windows)
```

## Current Spreadsheet Layout (v2026.2 — being replaced)

Five sheets, generated for new users by `excel_template_service.dart`:

| Sheet | Contents |
|---|---|
| `Finances` | THREE side-by-side tables: Networth (A:H, monthly rows, `H=C+D+E`), Life Expenses (J:L + app-managed total in L2 and timestamps in M/N), Portfolio (T:X) |
| `Plan` | FOUR stacked tables at fixed rows: Budget (row 1), Fixed Expenses (row 55), Goals (row 85), Loans (row 125) |
| `Performance` | Plan-vs-actual matrix, **transposed** (categories in rows, months in columns) |
| `Compounding Plan` / `Compounding Performance` | Long-term projection planning / actuals |

The app locates sections by scanning for header text (e.g. the literal "Goals"). These anchors are documented in `LegacySchema` (in `sheet_schema.dart`). Be careful: row/column positions are load-bearing.

## Project Structure

```
lib/
├── main.dart                     # entry point (Google sign-in → MainNavigation)
├── models/                       # data classes; row parsers (fromRow) for sheet data
│   ├── networth_data.dart, portfolio_data.dart, compounding_data.dart
│   ├── goal.dart, loan.dart, fixed_expense.dart, analytics_data.dart
│   └── loan_data.dart            # LoanCalculator amortization engine (app-side)
├── pages/                        # ~18 screens; MainNavigation hosts 5 bottom tabs
│   │                             #   (Incomes, Expenses, Analytics, Goals, Portfolio)
│   └── ...                       # sub-pages: budget/fixed-expenses config, life expenses,
│                                 #   loans (+detail, +calculator), goal detail, statistics,
│                                 #   monthly update, compounding, net worth breakdown
├── providers/
│   └── finance_data_provider.dart  # Provider-based cache/state for all domains
├── services/
│   ├── finance_repository.dart     # THE data seam: UI-facing facade delegating to the
│   │                               #   v2026.3 domain services (v3-only; legacy path retired)
│   ├── sheets_client.dart          # cached spreadsheet discovery, schema detection,
│   │                               #   named-range resolution + generic read/write/batch
│   ├── sheet_schema.dart           # v2026.3 schema contract + LegacySchema constants
│   ├── template_service.dart       # v2026.3 template generator (13 sheets, named ranges)
│   ├── migration_service.dart      # one-off v2026.2→v2026.3 migrator: copy into fresh
│   │                               #   template, verify (counts+totals), then rename only
│   │                               #   (old file is never modified; rollback = delete new)
│   ├── domain/                     # v2026.3 implementations, one service per sheet domain
│   │   ├── sheet_values.dart       #   shared parsing (date serials, currency strings, A1)
│   │   ├── net_worth_service.dart, budget_service.dart, spending_service.dart,
│   │   ├── fixed_expenses_service.dart, goals_service.dart, loans_service.dart,
│   │   └── portfolio_service.dart, projection_service.dart
│   ├── google_auth_service.dart    # OAuth singleton (email, spreadsheets, drive.readonly scopes)
│   ├── google_sheets_service.dart  # ~5.9k-line legacy v2026.2 reader — now used ONLY by
│   │                               #   migration_service; out of the app runtime path
│   ├── excel_template_service.dart # v2026.2 template generator for new users
│   ├── google_drive_service.dart, yahoo_finance_service.dart,
│   └── app_settings_service.dart, loan_export_service.dart
└── widgets/                      # charts (fl_chart), info cards, nav bar, settings button
test/
├── models/                       # fixture-based parser tests (fromRow, calculators)
└── services/                     # sheet_schema_test (schema integrity), sheet_values_test
```

**Data-access rule:** UI code (pages, provider) talks only to `FinanceRepository`. v2026.3 domain services address the sheet exclusively through named ranges (resolved via `SheetsClient.namedRange`) and write only INPUT-role columns — never literal A1 anchors, never FORMULA columns.

## Conventions & Constraints

- **Schema changes:** update `lib/services/sheet_schema.dart` and `docs/v2026.3-sheet-schema.md` in the same commit; `sheet_schema_test.dart` guards integrity.
- **Formulas vs values:** columns marked FORMULA in the schema are computed by the sheet — the app must read them and never overwrite.
- Singleton pattern for services; Provider (`FinanceDataProvider`) caches domain data with `forceRefresh` flags.
- Strict lints (`analysis_options.yaml`): const constructors, final fields, `avoid_print` (legacy services still violate this — don't add new `print` calls).
- Material Design 3, dark theme; colors/typography in `DESIGN_SYSTEM.md` (mint accent `#4ECDC4`, background `#14161F`, cards `#1E2432`).
- Currency display is Euro (€) throughout (configurable currency arrives with v2026.3).
- SDK `>=2.19.4 <4.0.0`; package name `fin_wise`; multi-platform enabled.

## Known Limitations

- No offline mode or local cache beyond the in-memory provider.
- The legacy sheets service re-discovers the spreadsheet by Drive name search on most calls (slow); fixed in Phase 2 of the redesign.
- Error handling is basic; raw error strings can surface in snackbars.
