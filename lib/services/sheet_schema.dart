/// FinWise spreadsheet schema — the single source of truth for sheet names,
/// named ranges, and column layouts.
///
/// Three consumers (introduced across the v2026.3 phases, see
/// `docs/v2026.3-redesign-plan.md`):
///   1. The template generator builds new spreadsheets from these specs.
///   2. The domain services address data exclusively through the named
///      ranges defined here — never through literal A1 anchors.
///   3. The migration service maps [LegacySchema] (v2026.2) onto [SheetSchema].
///
/// `docs/v2026.3-sheet-schema.md` is the human-readable rendering of this
/// file; when one changes, the other must be updated in the same commit.
library sheet_schema;

/// Who is allowed to write a cell, and what the app may overwrite.
enum CellRole {
  /// User-entered value (via sheet or app). Two-way sync.
  input,

  /// Sheet formula. The app reads computed values and must never overwrite.
  formula,

  /// Written by the app only (sync metadata, schema version).
  appManaged,
}

/// Number-format hint applied by the template generator.
enum CellFormat { text, currency, percent, date, month, integer, number }

class ColumnSpec {
  /// Zero-based column offset within the table (not within the sheet).
  final int index;
  final String header;
  final CellRole role;
  final CellFormat format;

  /// Formula template for [CellRole.formula] columns. `{row}` is replaced
  /// with the 1-based sheet row when the generator/app materialises a row.
  final String? formulaTemplate;

  const ColumnSpec(
    this.index,
    this.header,
    this.role,
    this.format, {
    this.formulaTemplate,
  });
}

class TableSpec {
  /// Named range covering the whole table including its header row.
  final String namedRange;

  /// 1-based sheet row of the header.
  final int headerRow;

  /// 1-based sheet column where the table starts (A = 1).
  final int startColumn;
  final List<ColumnSpec> columns;

  const TableSpec({
    required this.namedRange,
    required this.headerRow,
    required this.startColumn,
    required this.columns,
  });

  List<String> get headers => columns.map((c) => c.header).toList();

  /// First 1-based sheet row containing data.
  int get firstDataRow => headerRow + 1;
}

class SheetSpec {
  final String title;

  /// Whether the sheet is hidden from the user (app metadata).
  final bool hidden;
  final List<TableSpec> tables;

  const SheetSpec({
    required this.title,
    this.hidden = false,
    this.tables = const [],
  });
}

/// What the app can do with a discovered spreadsheet.
enum SheetCompatibility {
  /// Matches [SheetSchema.version]; the app can use it.
  current,

  /// Current schema, but from a template older than
  /// [SheetSchema.minTemplateVersion]; must be upgraded in place first.
  outdated,

  /// v2026.2 layout; must be migrated first.
  legacy,

  /// Neither: a different schema version or not a FinWise sheet at all.
  unrecognized,
}

/// v2026.3 schema. One concern per sheet; every app-facing region has a
/// named range.
class SheetSchema {
  SheetSchema._();

  /// Classify a spreadsheet from its metadata. [schemaVersion] is the
  /// `App_SchemaVersion` value, or null when that named range is missing.
  /// Legacy is recognised by its own sheet titles, so a missing version
  /// alone never triggers a migration. [templateVersion] is the `_App`
  /// `TemplateVersion` value.
  static SheetCompatibility classify({
    required String? schemaVersion,
    required Iterable<String> sheetTitles,
    String? templateVersion,
  }) {
    if (schemaVersion != null) {
      if (schemaVersion.trim() != version) {
        return SheetCompatibility.unrecognized;
      }
      return isTemplateCurrent(templateVersion)
          ? SheetCompatibility.current
          : SheetCompatibility.outdated;
    }
    final titles = sheetTitles.map((t) => t.trim().toLowerCase()).toSet();
    final isLegacy =
        titles.contains(LegacySchema.sheetFinances.toLowerCase()) &&
            titles.contains(LegacySchema.sheetPlan.toLowerCase());
    return isLegacy
        ? SheetCompatibility.legacy
        : SheetCompatibility.unrecognized;
  }

  /// Stored in `_App!App_SchemaVersion`; bump on any breaking layout change.
  static const String version = '2026.3';

  /// Oldest template layout the app can use without an in-place upgrade.
  static const String minTemplateVersion = '2026.13.0';

  /// First template with the live open month (the large in-place upgrade).
  static const String liveMonthTemplateVersion = '2026.6.0';

  static bool isTemplateCurrent(String? templateVersion) =>
      templateAtLeast(templateVersion, minTemplateVersion);

  /// Whether [templateVersion] (MAJOR.MINOR.PATCH) is [minimum] or newer.
  /// A missing or malformed version is never new enough.
  static bool templateAtLeast(String? templateVersion, String minimum) {
    List<int>? parts(String? v) {
      final numbers = (v ?? '').trim().split('.').map(int.tryParse).toList();
      if (numbers.length != 3 || numbers.contains(null)) return null;
      return numbers.cast<int>();
    }

    final actual = parts(templateVersion);
    if (actual == null) return false;
    final min = parts(minimum)!;
    for (var i = 0; i < 3; i++) {
      if (actual[i] != min[i]) return actual[i] > min[i];
    }
    return true;
  }

  // ---------------------------------------------------------------------
  // Sheet titles
  // ---------------------------------------------------------------------
  static const String dashboard = 'Dashboard';
  static const String startHere = 'Start Here';
  static const String settings = 'Settings';
  static const String netWorth = 'Net Worth';
  static const String budget = 'Budget';
  static const String fixedExpenses = 'Fixed Expenses';
  static const String spendingLog = 'Spending Log';
  static const String incomes = 'Incomes';
  static const String goals = 'Goals';
  static const String assets = 'Assets';
  static const String loans = 'Loans';
  static const String portfolio = 'Portfolio';
  static const String contributions = 'Contributions';
  static const String performance = 'Performance';
  static const String projection = 'Projection';
  static const String appMeta = '_App';

  /// Sheet order as shown in the tab bar.
  static const List<String> sheetOrder = [
    dashboard,
    startHere,
    settings,
    netWorth,
    budget,
    incomes,
    fixedExpenses,
    spendingLog,
    goals,
    assets,
    loans,
    portfolio,
    contributions,
    performance,
    projection,
    appMeta,
  ];

  // ---------------------------------------------------------------------
  // Named ranges (the only addresses the app may use)
  // ---------------------------------------------------------------------
  static const String rangeNetWorthTable = 'NetWorth_Table';
  static const String rangeBudgetTable = 'Budget_Table';
  static const String rangeFixedExpensesTable = 'FixedExpenses_Table';
  static const String rangeFixedExpensesTotal = 'FixedExpenses_Total';
  static const String rangeIncomesTable = 'Incomes_Table';
  static const String rangeSpendingLogTable = 'SpendingLog_Table';
  static const String rangeSpendingLogMonthTotal = 'SpendingLog_MonthTotal';
  static const String rangeGoalsTable = 'Goals_Table';
  static const String rangeAssetsTable = 'Assets_Table';
  static const String rangeLoansTable = 'Loans_Table';
  static const String rangePortfolioTable = 'Portfolio_Table';
  static const String rangePortfolioTotals = 'Portfolio_Totals';
  static const String rangeContributionsTable = 'Contributions_Table';
  static const String rangePerformanceTable = 'Performance_Table';
  static const String rangeProjectionTable = 'Projection_Table';
  static const String rangeSettingsCurrency = 'Settings_Currency';
  static const String rangeSettingsFirstMonth = 'Settings_FirstMonth';
  static const String rangeSettingsExpenseCategories =
      'Settings_ExpenseCategories';
  static const String rangeSettingsFixedCategories = 'Settings_FixedCategories';

  /// Legacy (before template 2026.11.0): the monthly income cell, replaced by
  /// the Incomes table. Only the in-place upgrade still reads it.
  static const String rangeSettingsMonthlyIncome = 'Settings_MonthlyIncome';
  static const String rangeSettingsOpeningSavings = 'Settings_OpeningSavings';

  /// Checkbox (Settings E5, template 2026.13.0): when on, a plan year starts
  /// from the previous year's Actual portfolio value if it is filled.
  static const String rangeSettingsProjectionRebase =
      'Settings_ProjectionRebase';
  static const String rangeAppSchemaVersion = 'App_SchemaVersion';
  static const String rangeAppSyncState = 'App_SyncState';

  // ---------------------------------------------------------------------
  // Tables
  // ---------------------------------------------------------------------

  /// Net Worth: one row per month. The last row is the open month and holds
  /// live formulas (see `LiveMonth`); closing a month freezes it to values.
  /// Net worth = savings + portfolio + assets; assets are netted with their
  /// linked loans (the open month's Assets cell is a formula over [assetsTable]).
  static const TableSpec netWorthTable = TableSpec(
    namedRange: rangeNetWorthTable,
    headerRow: 1,
    startColumn: 1,
    columns: [
      ColumnSpec(0, 'Period', CellRole.input, CellFormat.month),
      ColumnSpec(1, 'Income', CellRole.input, CellFormat.currency),
      ColumnSpec(2, 'Savings', CellRole.input, CellFormat.currency),
      ColumnSpec(3, 'Portfolio', CellRole.input, CellFormat.currency),
      ColumnSpec(4, 'Assets', CellRole.input, CellFormat.currency),
      ColumnSpec(5, 'Fixed Expenses', CellRole.input, CellFormat.currency),
      ColumnSpec(6, 'Variable Expenses', CellRole.input, CellFormat.currency),
      ColumnSpec(7, 'Net Worth', CellRole.formula, CellFormat.currency,
          formulaTemplate: '=C{row}+D{row}+E{row}'),
      // Debt at the end of the month; live for the open month.
      ColumnSpec(8, 'Loans', CellRole.input, CellFormat.currency),
    ],
  );

  /// Budget: one row per month. Percentages allocate the month's income;
  /// Variable % absorbs whatever the other allocations leave over.
  static const TableSpec budgetTable = TableSpec(
    namedRange: rangeBudgetTable,
    headerRow: 1,
    startColumn: 1,
    columns: [
      ColumnSpec(0, 'Period', CellRole.input, CellFormat.month),
      ColumnSpec(1, 'Income', CellRole.input, CellFormat.currency),
      ColumnSpec(2, 'Savings %', CellRole.input, CellFormat.percent),
      ColumnSpec(3, 'Savings', CellRole.formula, CellFormat.currency,
          formulaTemplate: '=B{row}*C{row}/100'),
      ColumnSpec(4, 'Investments %', CellRole.input, CellFormat.percent),
      ColumnSpec(5, 'Investments', CellRole.formula, CellFormat.currency,
          formulaTemplate: '=B{row}*E{row}/100'),
      // Fixed expenses aren't planned; they follow the Fixed Expenses sheet.
      ColumnSpec(6, 'Fixed Expenses %', CellRole.formula, CellFormat.percent,
          formulaTemplate: '=IF(B{row}>0,H{row}/B{row}*100,0)'),
      ColumnSpec(7, 'Fixed Expenses', CellRole.formula, CellFormat.currency,
          formulaTemplate:
              "=IFERROR(INDEX('Net Worth'!F:F,MATCH(A{row},'Net Worth'!A:A,0)),"
              "'Fixed Expenses'!D2)"),
      ColumnSpec(8, 'Variable %', CellRole.formula, CellFormat.percent,
          formulaTemplate: '=100-C{row}-E{row}-G{row}'),
      ColumnSpec(9, 'Variable', CellRole.formula, CellFormat.currency,
          formulaTemplate: '=B{row}*I{row}/100'),
    ],
  );

  /// Incomes: recurring sources (empty Date) and one-off entries (dated).
  /// The open month's income is the recurring sum plus that month's one-offs;
  /// closing the month clears its one-offs and keeps the recurring rows.
  static const TableSpec incomesTable = TableSpec(
    namedRange: rangeIncomesTable,
    headerRow: 1,
    startColumn: 1,
    columns: [
      // Empty = recurring every month; a date = one-off in that month.
      ColumnSpec(0, 'Date', CellRole.input, CellFormat.date),
      ColumnSpec(1, 'Source', CellRole.input, CellFormat.text),
      ColumnSpec(2, 'Amount', CellRole.input, CellFormat.currency),
      ColumnSpec(3, 'Type', CellRole.formula, CellFormat.text,
          formulaTemplate:
              '=IF(C{row}="","",IF(A{row}="","Recurring","One-off"))'),
    ],
  );

  /// Fixed Expenses: recurring monthly costs. Loan payments and goal
  /// contributions appear as formula rows referencing the Loans/Goals
  /// sheets (replacing the v2026.2 app-side sync writes).
  static const TableSpec fixedExpensesTable = TableSpec(
    namedRange: rangeFixedExpensesTable,
    headerRow: 1,
    startColumn: 1,
    columns: [
      ColumnSpec(0, 'Category', CellRole.input, CellFormat.text),
      ColumnSpec(1, 'Monthly Amount', CellRole.input, CellFormat.currency),
      ColumnSpec(2, 'Description', CellRole.input, CellFormat.text),
    ],
  );

  /// Spending Log: variable ("life") expenses as dated entries. Replaces
  /// the v2026.2 name/amount pairs and their hidden timestamp columns.
  static const TableSpec spendingLogTable = TableSpec(
    namedRange: rangeSpendingLogTable,
    headerRow: 1,
    startColumn: 1,
    columns: [
      ColumnSpec(0, 'Date', CellRole.input, CellFormat.date),
      ColumnSpec(1, 'Category', CellRole.input, CellFormat.text),
      ColumnSpec(2, 'Description', CellRole.input, CellFormat.text),
      ColumnSpec(3, 'Amount', CellRole.input, CellFormat.currency),
    ],
  );

  static const TableSpec goalsTable = TableSpec(
    namedRange: rangeGoalsTable,
    headerRow: 1,
    startColumn: 1,
    columns: [
      ColumnSpec(0, 'Name', CellRole.input, CellFormat.text),
      ColumnSpec(1, 'Target Amount', CellRole.input, CellFormat.currency),
      ColumnSpec(2, 'Target Date', CellRole.input, CellFormat.date),
      ColumnSpec(3, 'Months Left', CellRole.formula, CellFormat.integer,
          formulaTemplate:
              '=IF(C{row}="","",MAX(0,DATEDIF(TODAY(),C{row},"M")))'),
      ColumnSpec(
          4, 'Monthly Saving Needed', CellRole.formula, CellFormat.currency,
          formulaTemplate: '=IF(D{row}>0,(B{row}-F{row})/D{row},0)'),
      ColumnSpec(5, 'Saved So Far', CellRole.input, CellFormat.currency),
      ColumnSpec(6, 'Remaining', CellRole.formula, CellFormat.currency,
          formulaTemplate: '=B{row}-F{row}'),
      ColumnSpec(7, 'Progress %', CellRole.formula, CellFormat.percent,
          formulaTemplate: '=IF(B{row}>0,F{row}/B{row}*100,0)'),
    ],
  );

  /// Assets: things owned (a flat, a car). Net worth counts Value now minus
  /// the outstanding principal of the linked loan, so a financed asset only
  /// adds the part that is paid off. Unlinked assets count in full.
  static const TableSpec assetsTable = TableSpec(
    namedRange: rangeAssetsTable,
    headerRow: 1,
    startColumn: 1,
    columns: [
      ColumnSpec(0, 'Name', CellRole.input, CellFormat.text),
      // What the asset cost (the price, without purchase costs).
      ColumnSpec(1, 'Paid', CellRole.input, CellFormat.currency),
      ColumnSpec(2, 'Value now', CellRole.input, CellFormat.currency),
      // Optional: taxes, fees and so on paid when buying.
      ColumnSpec(3, 'Purchase costs', CellRole.input, CellFormat.currency),
      // Whole number: 3 = 3% of Value now is lost when selling.
      ColumnSpec(4, 'Selling cost %', CellRole.input, CellFormat.percent),
      // Optional: the Name of a loan in the Loans table.
      ColumnSpec(5, 'Linked loan', CellRole.input, CellFormat.text),
      ColumnSpec(6, 'Loan outstanding', CellRole.formula, CellFormat.currency,
          formulaTemplate: '=IF(OR(A{row}="",F{row}=""),"",'
              "SUMIF('Loans'!\$A\$2:\$A\$21,F{row},'Loans'!\$G\$2:\$G\$21))"),
      // Value now - loan outstanding - selling costs.
      ColumnSpec(7, 'Potential', CellRole.formula, CellFormat.currency,
          formulaTemplate: '=IF(A{row}="","",C{row}-N(G{row})'
              '-C{row}*N(E{row})/100)'),
      // Value now - Paid - purchase costs - interest paid on the linked loan
      // (the loan's Interest paid, blank = not counted).
      ColumnSpec(8, 'Profit / loss', CellRole.formula, CellFormat.currency,
          formulaTemplate: '=IF(A{row}="","",C{row}-B{row}-N(D{row})'
              '-IF(F{row}="",0,SUMIF(\'Loans\'!\$A\$2:\$A\$21,F{row},'
              "'Loans'!\$J\$2:\$J\$21)))"),
    ],
  );

  static const TableSpec loansTable = TableSpec(
    namedRange: rangeLoansTable,
    headerRow: 1,
    startColumn: 1,
    columns: [
      ColumnSpec(0, 'Name', CellRole.input, CellFormat.text),
      ColumnSpec(1, 'Principal', CellRole.input, CellFormat.currency),
      // Optional fixed monthly installment. When set it drives Months Left
      // and Monthly Payment; otherwise they follow the Target Payoff Date.
      // Template 2026.7.0; older sheets had Interest Rate % here.
      ColumnSpec(2, 'Installment', CellRole.input, CellFormat.currency),
      ColumnSpec(3, 'Target Payoff Date', CellRole.input, CellFormat.date),
      ColumnSpec(4, 'Months Left', CellRole.formula, CellFormat.integer,
          formulaTemplate: '=IF(C{row}>0,IF(G{row}<=0,0,'
              'IFERROR(ROUNDUP(NPER(IF(N(K{row})>0,K{row}/1200,'
              'IF(N(L{row})>0,IFERROR(RATE(L{row},-C{row},B{row}),0),0)),'
              '-C{row},G{row}),0),"")),IF(D{row}="","",'
              'MAX(0,DATEDIF(TODAY(),D{row},"M"))))'),
      // Principal paid (glavnica); renamed from Total Paid in template 2026.8.0.
      ColumnSpec(5, 'Principal paid', CellRole.input, CellFormat.currency),
      ColumnSpec(6, 'Outstanding', CellRole.formula, CellFormat.currency,
          formulaTemplate: '=B{row}-F{row}'),
      ColumnSpec(7, 'Monthly Payment', CellRole.formula, CellFormat.currency,
          formulaTemplate: '=IF(C{row}>0,MIN(C{row},MAX(0,G{row})),'
              'IF(N(E{row})>0,G{row}/E{row},0))'),
      ColumnSpec(8, 'Progress %', CellRole.formula, CellFormat.percent,
          formulaTemplate: '=IF(B{row}>0,F{row}/B{row}*100,0)'),
      // Optional (template 2026.8.0). Interest paid is reference only; the
      // annual nominal rate refines Months Left and the app's month close.
      ColumnSpec(9, 'Interest paid', CellRole.input, CellFormat.currency),
      ColumnSpec(10, 'Interest rate %', CellRole.input, CellFormat.percent),
      // Number of installments of the bank's offer, with the Installment
      // (template 2026.9.0). Empty when the term is a Target Payoff Date.
      ColumnSpec(11, 'Term (months)', CellRole.input, CellFormat.integer),
      // Optional first month of the loan (template 2026.10.0); the app only
      // uses it to estimate Principal paid and Interest paid.
      ColumnSpec(12, 'Start date', CellRole.input, CellFormat.date),
    ],
  );

  /// Portfolio: investments with optional live pricing. When Ticker is set,
  /// Live Price and Balance are formulas (GOOGLEFINANCE); without a ticker
  /// the user types Balance directly — so Balance is declared [CellRole.input]
  /// and the generator only installs the formula variant for ticker rows.
  static const TableSpec portfolioTable = TableSpec(
    namedRange: rangePortfolioTable,
    headerRow: 1,
    startColumn: 1,
    columns: [
      ColumnSpec(0, 'Name', CellRole.input, CellFormat.text),
      ColumnSpec(1, 'Ticker', CellRole.input, CellFormat.text),
      // Units & Invested are derived from the append-only Contributions
      // ledger (SUMIF by holding name) — the app never writes them directly,
      // which is what makes contributions idempotent.
      ColumnSpec(2, 'Units', CellRole.formula, CellFormat.number,
          formulaTemplate:
              "=IF(A{row}=\"\",\"\",SUMIF('Contributions'!\$B:\$B,A{row},'Contributions'!\$D:\$D))"),
      ColumnSpec(3, 'Live Price', CellRole.formula, CellFormat.currency,
          formulaTemplate: '=IF(B{row}="","",GOOGLEFINANCE(B{row},"price"))'),
      ColumnSpec(4, 'Balance', CellRole.input, CellFormat.currency),
      ColumnSpec(5, 'Invested', CellRole.formula, CellFormat.currency,
          formulaTemplate:
              "=IF(A{row}=\"\",\"\",SUMIF('Contributions'!\$B:\$B,A{row},'Contributions'!\$C:\$C))"),
      ColumnSpec(6, 'Profit', CellRole.formula, CellFormat.currency,
          formulaTemplate: '=E{row}-F{row}'),
      ColumnSpec(7, 'Profit %', CellRole.formula, CellFormat.percent,
          formulaTemplate: '=IF(F{row}>0,(E{row}-F{row})/F{row}*100,0)'),
    ],
  );

  /// Contributions: append-only ledger of money put into (or taken out of)
  /// each holding. Drives Portfolio Units/Invested via SUMIF, so contributions
  /// are auditable and idempotent. Units are signed (negative = a sale).
  static const TableSpec contributionsTable = TableSpec(
    namedRange: rangeContributionsTable,
    headerRow: 1,
    startColumn: 1,
    columns: [
      ColumnSpec(0, 'Date', CellRole.input, CellFormat.date),
      ColumnSpec(1, 'Holding', CellRole.input, CellFormat.text),
      // Amount = total cash flow incl. commission (signed; negative = sale),
      // so Portfolio.Invested = SUMIF(Amount) matches a broker's cost basis.
      ColumnSpec(2, 'Amount', CellRole.input, CellFormat.currency),
      ColumnSpec(3, 'Units', CellRole.input, CellFormat.number),
      ColumnSpec(4, 'Price', CellRole.input, CellFormat.currency),
      ColumnSpec(5, 'Commission', CellRole.input, CellFormat.currency),
      ColumnSpec(6, 'Type', CellRole.formula, CellFormat.text,
          formulaTemplate: '=IF(C{row}<0,"SELL","BUY")'),
      // FIFO profit of a sale in EUR, after commissions. FIFO is not practical
      // as a formula, so the app writes it.
      ColumnSpec(
          7, 'Realized Profit', CellRole.appManaged, CellFormat.currency),
      // The trade as executed, for tax reports (columns C-F are in EUR).
      ColumnSpec(8, 'Currency', CellRole.input, CellFormat.text),
      ColumnSpec(9, 'Original Price', CellRole.input, CellFormat.number),
      ColumnSpec(10, 'Original Commission', CellRole.input, CellFormat.number),
      ColumnSpec(11, 'Trade ID', CellRole.input, CellFormat.text),
    ],
  );

  /// Performance: months as rows (consistent with every other time series;
  /// v2026.2 had months as columns). Plan values come from Budget, actuals
  /// from Net Worth / Spending Log via cross-sheet formulas.
  static const List<String> performanceCategories = [
    'Income',
    'Savings',
    'Investments',
    'Fixed Expenses',
    'Variable',
  ];

  static const TableSpec performanceTable = TableSpec(
    namedRange: rangePerformanceTable,
    headerRow: 1,
    startColumn: 1,
    columns: [
      ColumnSpec(0, 'Period', CellRole.input, CellFormat.month),
      // Per category: Plan, Actual, Δ. Headers generated as
      // '<Category> Plan' / '<Category> Actual' / '<Category> Δ'.
      ColumnSpec(1, 'Income Plan', CellRole.formula, CellFormat.currency),
      ColumnSpec(2, 'Income Actual', CellRole.formula, CellFormat.currency),
      ColumnSpec(3, 'Income Δ', CellRole.formula, CellFormat.currency),
      ColumnSpec(4, 'Savings Plan', CellRole.formula, CellFormat.currency),
      ColumnSpec(5, 'Savings Actual', CellRole.formula, CellFormat.currency),
      ColumnSpec(6, 'Savings Δ', CellRole.formula, CellFormat.currency),
      ColumnSpec(7, 'Investments Plan', CellRole.formula, CellFormat.currency),
      ColumnSpec(
          8, 'Investments Actual', CellRole.formula, CellFormat.currency),
      ColumnSpec(9, 'Investments Δ', CellRole.formula, CellFormat.currency),
      ColumnSpec(
          10, 'Fixed Expenses Plan', CellRole.formula, CellFormat.currency),
      ColumnSpec(
          11, 'Fixed Expenses Actual', CellRole.formula, CellFormat.currency),
      ColumnSpec(12, 'Fixed Expenses Δ', CellRole.formula, CellFormat.currency),
      ColumnSpec(13, 'Variable Plan', CellRole.formula, CellFormat.currency),
      ColumnSpec(14, 'Variable Actual', CellRole.formula, CellFormat.currency),
      ColumnSpec(15, 'Variable Δ', CellRole.formula, CellFormat.currency),
    ],
  );

  /// Projection: merges the v2026.2 'Compounding Plan' and 'Compounding
  /// Performance' sheets — one row per year, Plan and Actual side by side.
  static const TableSpec projectionTable = TableSpec(
    namedRange: rangeProjectionTable,
    headerRow: 1,
    startColumn: 1,
    columns: [
      ColumnSpec(0, 'Year', CellRole.input, CellFormat.integer),
      ColumnSpec(1, 'Age', CellRole.input, CellFormat.integer),
      ColumnSpec(2, 'Note', CellRole.input, CellFormat.text),
      // --- Plan group ---
      ColumnSpec(
          3, 'Plan: Monthly Contribution', CellRole.input, CellFormat.currency),
      ColumnSpec(
          4, 'Plan: Annual Contribution', CellRole.formula, CellFormat.currency,
          formulaTemplate: '=D{row}*12'),
      ColumnSpec(
          5, 'Plan: Expected Return %', CellRole.input, CellFormat.percent),
      ColumnSpec(6, 'Plan: Inflation %', CellRole.input, CellFormat.percent),
      ColumnSpec(
          7, 'Plan: Total Invested', CellRole.formula, CellFormat.currency,
          formulaTemplate:
              '=IF(ROW()={firstDataRow},E{row},H{prevRow}+E{row})'),
      // Monthly-contribution compounding: each deposit grows from the month
      // it lands, at the monthly rate equivalent to the annual return
      // (POWER(1+F,1/12)-1). An annual-lump formula (E*(1+F)) overstates
      // by giving every deposit a full year of growth.
      ColumnSpec(
          8, 'Plan: Projected Value', CellRole.formula, CellFormat.currency,
          formulaTemplate:
              '=IF(ROW()={firstDataRow},FV(POWER(1+F{row}/100,1/12)-1,12,-D{row},0,0),FV(POWER(1+F{row}/100,1/12)-1,12,-D{row},-IF(AND(Settings_ProjectionRebase=TRUE,ISNUMBER(N{prevRow})),N{prevRow},I{prevRow}),0))'),
      ColumnSpec(
          9, 'Plan: Projected Interest', CellRole.formula, CellFormat.currency,
          formulaTemplate: '=I{row}-H{row}'),
      // --- Actual group ---
      ColumnSpec(10, 'Actual: Annual Contribution', CellRole.input,
          CellFormat.currency),
      ColumnSpec(11, 'Actual: Return %', CellRole.input, CellFormat.percent),
      ColumnSpec(
          12, 'Actual: Total Invested', CellRole.input, CellFormat.currency),
      ColumnSpec(
          13, 'Actual: Portfolio Value', CellRole.input, CellFormat.currency),
      ColumnSpec(14, 'Actual: Interest', CellRole.formula, CellFormat.currency,
          formulaTemplate: '=N{row}-M{row}'),
      ColumnSpec(15, 'Actual: ROI %', CellRole.formula, CellFormat.percent,
          formulaTemplate: '=IF(M{row}>0,O{row}/M{row}*100,0)'),
    ],
  );

  /// _App (hidden): key/value pairs, one named range per key.
  static const TableSpec appMetaTable = TableSpec(
    namedRange: rangeAppSyncState,
    headerRow: 1,
    startColumn: 1,
    columns: [
      ColumnSpec(0, 'Key', CellRole.appManaged, CellFormat.text),
      ColumnSpec(1, 'Value', CellRole.appManaged, CellFormat.text),
    ],
  );

  // ---------------------------------------------------------------------
  // Sheets
  // ---------------------------------------------------------------------
  static const Map<String, SheetSpec> sheets = {
    dashboard: SheetSpec(title: dashboard),
    startHere: SheetSpec(title: startHere),
    settings: SheetSpec(title: settings),
    netWorth: SheetSpec(title: netWorth, tables: [netWorthTable]),
    budget: SheetSpec(title: budget, tables: [budgetTable]),
    incomes: SheetSpec(title: incomes, tables: [incomesTable]),
    fixedExpenses:
        SheetSpec(title: fixedExpenses, tables: [fixedExpensesTable]),
    spendingLog: SheetSpec(title: spendingLog, tables: [spendingLogTable]),
    goals: SheetSpec(title: goals, tables: [goalsTable]),
    assets: SheetSpec(title: assets, tables: [assetsTable]),
    loans: SheetSpec(title: loans, tables: [loansTable]),
    portfolio: SheetSpec(title: portfolio, tables: [portfolioTable]),
    contributions:
        SheetSpec(title: contributions, tables: [contributionsTable]),
    performance: SheetSpec(title: performance, tables: [performanceTable]),
    projection: SheetSpec(title: projection, tables: [projectionTable]),
    appMeta: SheetSpec(title: appMeta, hidden: true, tables: [appMetaTable]),
  };
}

/// v2026.2 layout, kept only so the migration service has a documented map
/// of the old spreadsheet. Mirrors the anchors scattered through
/// `google_sheets_service.dart`.
class LegacySchema {
  LegacySchema._();

  static const String sheetFinances = 'Finances';
  static const String sheetPlan = 'Plan';

  /// Plan holds four stacked tables; Fixed Expenses ends the first one.
  static const int planFixedExpensesHeaderRow = 55;
}
