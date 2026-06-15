# FinWise Template — Changelog

The public Google Sheets template is versioned independently of the app.
The version is the `TemplateService.templateVersion` constant, written to
`_App!TemplateVersion` and shown on the **Start Here** tab. Bump it on any
user-visible template change and add an entry here.

Versioning: `MAJOR.MINOR.PATCH`
- **MAJOR/MINOR** track the schema generation (mirrors `SheetSchema.version`,
  e.g. `2026.3`). A change here usually needs a migration.
- **PATCH** is template-only polish that doesn't change the schema contract
  (copy, formatting, conditional rules, Dashboard charts, validation lists).

## 2026.5.0 — tax-grade trade blotter
- Contributions ledger gains **Price** and **Commission** columns
  (Date·Holding·Amount·Units·Price·Commission). Amount now includes
  commission, so `Portfolio.Invested` equals a broker's cost basis. The app's
  Buy/Sell and Add-Investment flows capture date, units, and either
  price/unit or total, plus commission — enough for tax/IBKR reconciliation
  (price/unit recoverable as (Amount−Commission)÷Units).
- New holdings record the existing position precisely (units + price or total,
  commission, as-of date) for ticker assets, or current value + cost basis for
  manual assets. The in-place upgrade widens an existing Contributions sheet
  from A:D to A:F.

## 2026.4.0 — contributions ledger + fixed-expense notes
- New **Contributions** sheet (append-only ledger: Date · Holding · Amount ·
  Units). Portfolio **Units** and **Invested** are now `SUMIF` over this ledger
  (previously typed inputs), so monthly investing is idempotent and auditable;
  the app records contributions/sales as ledger rows and reads "invested this
  month" from it. Contributions to a ticker holding add units at the live
  GOOGLEFINANCE price.
- **Fixed Expenses** gains a **Description** column (C); Total stays at D.
- Dashboard "Savings · Portfolio · Assets" chart switched from stacked area to
  an un-stacked line chart (each series shows its own trend); per-category
  colors on the spending bar chart matching the app palette.
- 14 sheets now (Contributions added). Migration apportions the legacy
  portfolio's total invested by balance and seeds it across prior months.

## 2026.3.0 — initial v2026.3 public template
- 13 sheets: Dashboard, Start Here, Settings, Net Worth, Budget, Fixed
  Expenses, Spending Log, Goals, Loans, Portfolio, Performance, Projection,
  hidden `_App`.
- Named ranges as the app↔sheet contract; all arithmetic in sheet formulas;
  months-as-rows everywhere.
- Data validation (category dropdowns, dates, number ranges), conditional
  formatting (status colors), warning-only protection on formula cells,
  real currency/percent/date number formats.
- Dashboard: headline figures, sparklines, and 4 embedded charts (net-worth
  trend, composition stacked area, this-month spending pie, projection plan
  vs actual).
- Projection "Plan: Projected Value" uses monthly-contribution FV
  compounding (`FV(POWER(1+r,1/12)-1, 12, -monthly, -prev)`).
- Start Here onboarding: quick start, cell legend, tab guide, FAQ, app promo.
