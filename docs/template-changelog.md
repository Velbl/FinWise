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
