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

## 2026.13.0 — projection from actuals
- New checkbox **Settings!E5** (`Settings_ProjectionRebase`, off by default),
  label "Projection from actuals" in D5. With it on, Plan Projected Value (I)
  of a year starts from the previous year's Actual Portfolio Value (N) when
  that is a number, otherwise from the previous projected value. With it off
  the formula behaves as before.
- The app fills the blank Actual cells (K–N) of ended plan years from the
  closed December Net Worth row and the Contributions ledger.
- In-place upgrade (minTemplateVersion 2026.13.0): after a backup, the name,
  the checkbox and the new formulas are added. Repeatable; an existing
  checkbox value is kept.

## 2026.12.0 — assets table
- New sheet **Assets** (before Loans), `Assets_Table`: Name, Paid, Value now,
  Purchase costs, Selling cost %, Linked loan (inputs), Loan outstanding,
  Potential and Profit / loss (formulas). Potential = Value now − linked
  loan's outstanding principal − selling costs.
- The open month's Assets in Net Worth is now a formula: the sum of Value now
  minus the sum of Loan outstanding. Loans (I) still stands beside net worth.
  The month close freezes the netted value. The Monthly update page no longer
  edits Assets.
- In-place upgrade (minTemplateVersion 2026.12.0): after a backup, the Assets
  sheet is added, the open month's old Assets value becomes a row named
  "Assets" (Paid = Value now, so net worth is unchanged) and the Net Worth
  cell becomes the formula. Closed months keep their values. Repeatable.

## 2026.11.0 — incomes table
- New sheet **Incomes** (after Budget), `Incomes_Table`: Date (empty =
  recurring source, a date = one-off), Source, Amount, Type (formula).
- The open month's income in Net Worth is now a formula: recurring sources
  plus that month's one-offs. `Settings_MonthlyIncome` (Settings E3) is
  removed. The month close keeps recurring rows and clears the closed
  month's one-offs.
- In-place upgrade (minTemplateVersion 2026.11.0): after a backup, the
  Incomes sheet is added, the old monthly income becomes a recurring row
  "Income", any difference to the open month's income a dated "Adjustment"
  row, the open month's income becomes the formula, and the Settings cell
  and its named range are removed (in one request, last). Repeatable.

## 2026.10.0 — loans: start date
- Loans: new optional input column **Start date** (M). It feeds no formula:
  the app uses it to estimate Principal paid (F) and Interest paid (J) from
  the installments since that month; both stay editable. `Loans_Table` now
  spans A:M.
- In-place upgrade (minTemplateVersion 2026.10.0): the M header and date
  format, the widened named range (and grid, if narrower). Repeatable.

## 2026.9.0 — loans: term in months
- Loans: new optional input column **Term (months)** (L). A loan is given
  either by the bank's offer (**Installment** C + **Term (months)** L; the
  installment stays as entered) or by a **Target Payoff Date** (D; the
  monthly payment is calculated). Never both.
- Months Left (E) uses `NPER` at the Interest rate % (K) when set, else at
  the rate implied by C, L and Principal (`RATE(L,-C,B)`). The month close
  splits the installment into interest (J) and principal (F) with the same
  rate. `Loans_Table` now spans A:L.
- In-place upgrade (minTemplateVersion 2026.9.0): the L header and format,
  the widened named range and the Months Left formula are written; the
  steps are repeatable and the earlier ones run first.

## 2026.8.0 — loans: principal and interest
- Loans: **Total Paid** (F) is now **Principal paid** (glavnica);
  Outstanding (G) = Principal − Principal paid, as before. New optional
  input columns **Interest paid** (J, kamata) and **Interest rate %** (K,
  annual nominal; with an Installment, Months Left (E) uses NPER and the
  app's month close adds the interest to J and installment − interest to F)
  only touch Months Left; Net Worth, Budget and the
  Dashboard are unchanged. `Loans_Table` now spans A:K.
- In-place upgrade (minTemplateVersion 2026.8.0): after a backup, the F
  header is renamed (the existing values stay: the old Total Paid becomes
  Principal paid), J/K headers are added and formatted, and the
  `Loans_Table` named range is widened to A:K. Repeatable. Sheets older
  than 2026.7.0 run the earlier steps first, in the same pass.
- The Fixed segment of the app lists each loan with its monthly payment as
  read-only lines; they are not added to the total, which already includes
  the "Loan payments (auto)" row.

## 2026.7.0 — loan installment, fixed locale
- Loans: column C is the **Installment** (a fixed monthly payment, currency)
  instead of Interest Rate %. With an installment, Months Left (E) =
  outstanding ÷ installment, rounded up, and Monthly Payment (H) = the
  installment (at most what is still owed); without one both follow the
  Target Payoff Date (D) as before. H no longer errors when D is empty.
- New sheets are created with the **en_GB** locale. The app writes formulas
  in English syntax, which a decimal-comma locale (e.g. Serbian) can't
  parse: every formula of such a sheet was `#ERROR!`. A sheet created that
  way can't be repaired in place; delete (or rename to "… archive") it in
  Drive and sign in again to get a new one.
- In-place upgrade (minTemplateVersion 2026.7.0): sheets from 2026.6.x get
  a backup, then C1 header, C cleared (the old interest rates would read as
  installments), C formatted as currency and E/H rewritten. Older sheets
  run the 2026.6 upgrade first, in the same pass.

## 2026.6.1 — net worth without loans, fixed budget, red sales
- Net Worth (H) = Savings + Portfolio + Assets. Loans (I) stay beside it
  but are no longer subtracted: monthly loan payments already reduce
  Savings through the "Loan payments (auto)" Fixed Expenses row. New
  sheets only; existing sheets keep their formula (change it by hand).
- Budget: Fixed Expenses (H) is no longer planned. It is the month's
  Fixed from Net Worth (the Fixed Expenses total for the open month) and
  Fixed % (G) is computed from it; the month close no longer writes G.
- Contributions: the Type cell of a sale (SELL) is red. The app adds the
  rule to existing sheets when the Contributions page opens or before
  trades are written; their TemplateVersion stays 2026.6.0.
- The app restores the Contributions table (rows, named range, Type
  formulas, formats) when its rows were deleted in Google Sheets.

## 2026.6.0 — live open month
- The last Net Worth row is the **open month** and holds live formulas
  (Savings, Portfolio, Fixed, Variable, Loans). Monthly update freezes it to
  values and starts the next month.
- New Net Worth column **Loans** (I): debt per month, so closed months no
  longer change when a loan is repaid. Existing closed months are frozen at
  the debt on the day of the upgrade; earlier balances were never stored.
- Settings gains **Monthly income**, **Opening savings** and **Fixed
  categories** (D:E); spending categories grow to 30 slots.
- Contributions gains **Type**, **Realized Profit**, **Currency**, **Original
  Price**, **Original Commission** and **Trade ID**.
- Periods in Net Worth and Budget are real dates (1st of the month). The
  Dashboard's year-to-date table matches on the date's year.
- Performance: Investments Actual is the month's net contributions (was the
  portfolio balance change, which included price moves).
- The Spending Log ranks categories in K:L for the Dashboard chart; its
  this-month totals use open-ended ranges.
- Existing sheets are upgraded in place from the app, after a backup
  (`SheetUpgradeService`).

## 2026.5.1 — Dashboard redesign (zones A–E)
- The Dashboard cover is rebuilt to the
  `finwise_sheets_redesign_blueprint.html` layout, top-to-bottom:
  - **Zone A** — net-worth hero + month-over-month delta, a *This month*
    card (spend vs variable budget, % used, days left via `EOMONTH`/`TODAY`)
    and a *Monthly income* card (income, savings amount + rate).
  - **Zone B** — a *Key metrics* table comparing **this month / last month /
    same month last year** (Portfolio value, Savings rate, Total spending,
    Loan outstanding, Net worth) with ▲/▼ deltas, plus the loan-health alert.
    Comparisons use positional `INDEX` (latest row, −1, −12); a missing month
    shows "—". Loan outstanding has no monthly history, so it shows the
    current figure only.
  - **Zone C** — six `SPARKLINE` trends over the last 6 Net Worth rows
    (Net Worth, Portfolio, Savings, Assets, Spending, Income) with up/down
    status text, above a 3-chart band (net-worth line, composition line,
    spend-vs-budget columns).
  - **Zone D** — this-month spending-by-category chart (left) + top-3 goal
    progress bars (`REPT`) and a YTD-vs-last-year table (income, spending,
    net saved, savings rate; matched by the Period year suffix).
  - **Zone E** — projection plan-vs-actual chart + an `FV`-based scenario
    table (Conservative / Current pace / Optimistic at +10 / +25 years),
    sourced from the current portfolio value and the Projection sheet's
    monthly contribution / expected-return assumptions.
- The Dashboard grid grows to 70 rows; `addDashboardChartsToActiveSheet`
  rebuilds the redesign on existing sheets (grows the grid first).
- No schema-contract change (named ranges and data columns are untouched), so
  no migration is needed — this is template-only polish.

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
