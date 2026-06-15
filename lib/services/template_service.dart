import 'package:googleapis/sheets/v4.dart' as sheets;
import 'package:intl/intl.dart';

import 'google_auth_service.dart';
import 'sheet_schema.dart';
import 'sheets_client.dart';

/// Generates a complete v2026.3 FinWise spreadsheet from [SheetSchema]:
/// 13 sheets, named ranges, seeded formulas, data validation, conditional
/// formatting, warning-only protection, and the Dashboard / Start Here /
/// Settings / _App content.
///
/// The legacy v2026.2 generator (`excel_template_service.dart`) stays in
/// place until Phase 4; this service is reachable only through the
/// debug-mode trigger until migration (Phase 3) flips the app over.
class TemplateService {
  static final TemplateService _instance = TemplateService._internal();
  factory TemplateService() => _instance;
  TemplateService._internal();

  final GoogleAuthService _authService = GoogleAuthService();

  /// Seeded data-row counts per table (rows pre-filled with guarded
  /// formulas so the sheet works standalone). Named ranges span exactly
  /// header + these rows.
  static const int netWorthRows = 100;
  static const int budgetRows = 100;
  static const int fixedExpenseRows = 28;
  static const int spendingLogRows = 500;
  static const int goalRows = 30;
  static const int loanRows = 20;
  static const int portfolioRows = 40;
  static const int contributionRows = 300;
  static const int performanceRows = 100;
  static const int projectionRows = 50;

  /// Published template version (semver-ish). Bump on any user-visible
  /// template change and add a `docs/template-changelog.md` entry. Stored in
  /// `_App!TemplateVersion` and shown on the Start Here tab. Distinct from
  /// [SheetSchema.version], which is the app↔sheet schema contract.
  static const String templateVersion = '2026.5.0';

  /// Currencies offered in Settings — must stay in sync with the app's
  /// `Currency` enum in app_settings_service.dart.
  static const List<String> currencyCodes = ['EUR', 'USD', 'RSD'];

  static const List<String> defaultSpendingCategories = [
    'Groceries',
    'Dining out',
    'Transport',
    'Entertainment',
    'Shopping',
    'Health',
    'Travel',
    'Subscriptions',
    'Education',
    'Gifts',
    'Family',
    'Pets',
    'Hobbies',
    'Personal care',
    'Fees',
    'Other',
  ];

  static const List<String> defaultFixedCategories = [
    'Rent / Mortgage',
    'Utilities',
    'Insurance',
    'Phone',
    'Internet',
    'Transport pass',
    'Subscriptions',
  ];

  // --- Palette (light theme, mint accents per DESIGN_SYSTEM.md) ---
  static final _mint = _hex('4ECDC4');
  static final _mintDark = _hex('2BA39B');
  static final _mintFill = _hex('E8F8F6'); // formula cells
  static final _greyFill = _hex('F0F0F0'); // app-managed cells
  static final _white = _hex('FFFFFF');
  static final _red = _hex('CC4125');
  static final _green = _hex('38761D');
  static final _ink = _hex('1F2933');

  static sheets.Color _hex(String h) => sheets.Color(
        red: int.parse(h.substring(0, 2), radix: 16) / 255,
        green: int.parse(h.substring(2, 4), radix: 16) / 255,
        blue: int.parse(h.substring(4, 6), radix: 16) / 255,
      );

  static String _col(int index) {
    // 0-based column index -> letter(s)
    var i = index;
    var name = '';
    while (i >= 0) {
      name = String.fromCharCode(65 + (i % 26)) + name;
      i = i ~/ 26 - 1;
    }
    return name;
  }

  /// Wrap a body in the standard empty-row guard on column A so seeded
  /// formula rows render blank until the row is used.
  static String _guarded(int row, String body) => '=IF(\$A$row="","",$body)';

  static String? _pattern(CellFormat f) {
    switch (f) {
      case CellFormat.currency:
        return '#,##0.00" €"';
      case CellFormat.percent:
        // Percent values are whole numbers (40 = 40%) throughout FinWise,
        // so use a literal % suffix instead of the multiplying 0.0% format.
        return '0.0"%"';
      case CellFormat.date:
        return 'dd/mm/yyyy';
      case CellFormat.integer:
        return '0';
      case CellFormat.number:
        return '#,##0.00';
      case CellFormat.text:
        return null;
    }
  }

  // =====================================================================
  // Public API
  // =====================================================================

  /// Create a complete v2026.3 spreadsheet and return its ID.
  /// [title] defaults to a preview name so the legacy discovery
  /// (oldest file matching "FinWise") keeps selecting the user's
  /// current sheet until migration.
  Future<String> generateTemplate({
    String title = 'FinWise (v2026.3 preview)',
  }) async {
    final client = await _authService.getAuthenticatedClient();
    if (client == null) {
      throw Exception('Not authenticated. Please sign in again.');
    }
    final api = sheets.SheetsApi(client);

    final created = await api.spreadsheets.create(_spreadsheetShell(title));
    final spreadsheetId = created.spreadsheetId;
    if (spreadsheetId == null) {
      throw Exception('Spreadsheet creation returned no ID');
    }

    final sheetIds = <String, int>{
      for (final s in created.sheets ?? <sheets.Sheet>[])
        if (s.properties?.title != null && s.properties?.sheetId != null)
          s.properties!.title!: s.properties!.sheetId!,
    };

    await api.spreadsheets.values.batchUpdate(
      sheets.BatchUpdateValuesRequest(
        valueInputOption: 'USER_ENTERED',
        data: _allValues(),
      ),
      spreadsheetId,
    );

    await api.spreadsheets.batchUpdate(
      sheets.BatchUpdateSpreadsheetRequest(requests: _allRequests(sheetIds)),
      spreadsheetId,
    );

    return spreadsheetId;
  }

  /// New-user onboarding: return the existing FinWise spreadsheet if the user
  /// already has one, otherwise generate a fresh v2026.3 template named
  /// "FinWise". Replaces the legacy `excel_template_service` path so new
  /// users start on the v2026.3 schema directly.
  Future<String> ensureFinWiseSpreadsheetExistsOrThrow() async {
    final existing = await SheetsClient().activeSpreadsheetId();
    if (existing != null) return existing;

    final id = await generateTemplate(title: 'FinWise');
    // Discovery cached a null result for the brand-new user; clear it so the
    // freshly created sheet is picked up.
    SheetsClient().invalidate();
    return id;
  }

  // =====================================================================
  // Spreadsheet shell (sheets, tab colors, grid sizes)
  // =====================================================================

  sheets.Spreadsheet _spreadsheetShell(String title) {
    sheets.Sheet sheet(
      String name,
      int index, {
      sheets.Color? tab,
      int rows = 200,
      int cols = 12,
      bool hidden = false,
    }) {
      return sheets.Sheet(
        properties: sheets.SheetProperties(
          title: name,
          index: index,
          hidden: hidden,
          tabColor: tab,
          gridProperties: sheets.GridProperties(
            rowCount: rows,
            columnCount: cols,
          ),
        ),
      );
    }

    final blue = _hex('4A9FFF');
    final orange = _hex('FF8C42');
    final purple = _hex('B084CC');
    final green = _hex('2ECC71');
    final grey = _hex('9CA3AF');

    return sheets.Spreadsheet(
      properties: sheets.SpreadsheetProperties(title: title),
      sheets: [
        sheet(SheetSchema.dashboard, 0, tab: _mint, rows: 40, cols: 6),
        sheet(SheetSchema.startHere, 1, tab: _mint, rows: 60, cols: 4),
        sheet(SheetSchema.settings, 2, tab: grey, rows: 40, cols: 5),
        sheet(SheetSchema.netWorth, 3,
            tab: blue, rows: netWorthRows + 10, cols: 10),
        sheet(SheetSchema.budget, 4,
            tab: blue, rows: budgetRows + 10, cols: 12),
        sheet(SheetSchema.fixedExpenses, 5,
            tab: orange, rows: fixedExpenseRows + 12, cols: 6),
        sheet(SheetSchema.spendingLog, 6,
            tab: orange, rows: spendingLogRows + 10, cols: 10),
        sheet(SheetSchema.goals, 7, tab: purple, rows: goalRows + 10, cols: 10),
        sheet(SheetSchema.loans, 8, tab: purple, rows: loanRows + 10, cols: 11),
        sheet(SheetSchema.portfolio, 9,
            tab: green, rows: portfolioRows + 10, cols: 14),
        sheet(SheetSchema.contributions, 10,
            tab: green, rows: contributionRows + 10, cols: 6),
        sheet(SheetSchema.performance, 11,
            tab: blue, rows: performanceRows + 10, cols: 18),
        sheet(SheetSchema.projection, 12,
            tab: green, rows: projectionRows + 10, cols: 18),
        sheet(SheetSchema.appMeta, 13, rows: 20, cols: 4, hidden: true),
      ],
    );
  }

  // =====================================================================
  // Cell values (headers, static content, seeded formulas)
  // =====================================================================

  List<sheets.ValueRange> _allValues() {
    return [
      ..._headerValues(),
      ..._netWorthValues(),
      ..._budgetValues(),
      ..._fixedExpensesValues(),
      ..._spendingLogValues(),
      ..._spendingBreakdownValues(),
      ..._goalsValues(),
      ..._loansValues(),
      ..._portfolioValues(),
      ..._performanceValues(),
      ..._projectionValues(),
      ..._settingsValues(),
      ..._dashboardValues(),
      ..._startHereValues(),
      ..._appMetaValues(),
    ];
  }

  /// Header rows for every schema table.
  List<sheets.ValueRange> _headerValues() {
    final ranges = <sheets.ValueRange>[];
    for (final spec in SheetSchema.sheets.values) {
      for (final table in spec.tables) {
        ranges.add(sheets.ValueRange(
          range: "'${spec.title}'!A${table.headerRow}",
          values: [table.headers],
        ));
      }
    }
    return ranges;
  }

  /// One ValueRange holding a single formula column over the seeded rows.
  sheets.ValueRange _formulaColumn(
    String sheetTitle,
    int columnIndex,
    int rowCount,
    String Function(int row) formulaFor,
  ) {
    final letter = _col(columnIndex);
    return sheets.ValueRange(
      range: "'$sheetTitle'!$letter" '2:$letter${rowCount + 1}',
      values: [
        for (var row = 2; row <= rowCount + 1; row++) [formulaFor(row)],
      ],
    );
  }

  List<sheets.ValueRange> _netWorthValues() {
    // Net worth = Savings + Portfolio + Assets − Loans outstanding.
    const loansOut = "SUM('${SheetSchema.loans}'!\$G\$2:\$G\$${loanRows + 1})";
    return [
      _formulaColumn(SheetSchema.netWorth, 7, netWorthRows,
          (r) => _guarded(r, 'C$r+D$r+E$r-$loansOut')),
    ];
  }

  List<sheets.ValueRange> _budgetValues() {
    return [
      _formulaColumn(
          SheetSchema.budget, 3, budgetRows, (r) => _guarded(r, 'B$r*C$r/100')),
      _formulaColumn(
          SheetSchema.budget, 5, budgetRows, (r) => _guarded(r, 'B$r*E$r/100')),
      _formulaColumn(
          SheetSchema.budget, 7, budgetRows, (r) => _guarded(r, 'B$r*G$r/100')),
      _formulaColumn(SheetSchema.budget, 8, budgetRows,
          (r) => _guarded(r, '100-C$r-E$r-G$r')),
      _formulaColumn(
          SheetSchema.budget, 9, budgetRows, (r) => _guarded(r, 'B$r*I$r/100')),
    ];
  }

  List<sheets.ValueRange> _fixedExpensesValues() {
    const sheet = SheetSchema.fixedExpenses;
    return [
      sheets.ValueRange(
        range: "'$sheet'!A2",
        values: [
          for (final cat in defaultFixedCategories) [cat, 0],
          // Cross-sheet rows replace the legacy app-side loan/goal sync.
          [
            'Loan payments (auto)',
            "=SUM('${SheetSchema.loans}'!H2:H${loanRows + 1})",
          ],
          [
            'Goal contributions (auto)',
            "=SUM('${SheetSchema.goals}'!E2:E${goalRows + 1})",
          ],
        ],
      ),
      sheets.ValueRange(
        range: "'$sheet'!D1:D2",
        values: [
          ['Total'],
          ['=SUM(B2:B${fixedExpenseRows + 1})'],
        ],
      ),
    ];
  }

  List<sheets.ValueRange> _spendingLogValues() {
    const sheet = SheetSchema.spendingLog;
    const last = spendingLogRows + 1;
    return [
      sheets.ValueRange(
        range: "'$sheet'!F1:F2",
        values: [
          ['This Month'],
          [
            '=SUMIFS(D2:D$last,A2:A$last,">="&EOMONTH(TODAY(),-1)+1,'
                'A2:A$last,"<="&EOMONTH(TODAY(),0))'
          ],
        ],
      ),
    ];
  }

  List<sheets.ValueRange> _goalsValues() {
    String monthsLeft(int r) =>
        _guarded(r, 'IF(C$r="","",MAX(0,DATEDIF(TODAY(),C$r,"M")))');
    return [
      _formulaColumn(SheetSchema.goals, 3, goalRows, monthsLeft),
      _formulaColumn(SheetSchema.goals, 4, goalRows,
          (r) => _guarded(r, 'IF(D$r>0,(B$r-F$r)/D$r,0)')),
      _formulaColumn(
          SheetSchema.goals, 6, goalRows, (r) => _guarded(r, 'B$r-F$r')),
      _formulaColumn(SheetSchema.goals, 7, goalRows,
          (r) => _guarded(r, 'IF(B$r>0,F$r/B$r*100,0)')),
    ];
  }

  List<sheets.ValueRange> _loansValues() {
    String monthsLeft(int r) =>
        _guarded(r, 'IF(D$r="","",MAX(0,DATEDIF(TODAY(),D$r,"M")))');
    return [
      _formulaColumn(SheetSchema.loans, 4, loanRows, monthsLeft),
      _formulaColumn(
          SheetSchema.loans, 6, loanRows, (r) => _guarded(r, 'B$r-F$r')),
      _formulaColumn(SheetSchema.loans, 7, loanRows,
          (r) => _guarded(r, 'IF(E$r>0,G$r/E$r,0)')),
      _formulaColumn(SheetSchema.loans, 8, loanRows,
          (r) => _guarded(r, 'IF(B$r>0,F$r/B$r*100,0)')),
    ];
  }

  List<sheets.ValueRange> _portfolioValues() {
    const sheet = SheetSchema.portfolio;
    const last = portfolioRows + 1;
    const c = SheetSchema.contributions;
    return [
      // Units & Invested derive from the Contributions ledger (SUMIF by the
      // holding's Name), so the app only ever appends ledger rows.
      _formulaColumn(sheet, 2, portfolioRows,
          (r) => _guarded(r, "SUMIF('$c'!\$B:\$B,A$r,'$c'!\$D:\$D)")),
      _formulaColumn(sheet, 5, portfolioRows,
          (r) => _guarded(r, "SUMIF('$c'!\$B:\$B,A$r,'$c'!\$C:\$C)")),
      _formulaColumn(sheet, 3, portfolioRows,
          (r) => _guarded(r, 'IF(B$r="","",GOOGLEFINANCE(B$r,"price"))')),
      // Balance defaults to Units*Price for ticker rows; users overwrite
      // it with a manual value for assets without a ticker (input role).
      _formulaColumn(sheet, 4, portfolioRows,
          (r) => _guarded(r, 'IF(OR(B$r="",C$r=""),"",C$r*D$r)')),
      _formulaColumn(
          sheet, 6, portfolioRows, (r) => _guarded(r, 'IF(E$r="","",E$r-F$r)')),
      _formulaColumn(sheet, 7, portfolioRows,
          (r) => _guarded(r, 'IF(F$r>0,(E$r-F$r)/F$r*100,0)')),
      sheets.ValueRange(
        range: "'$sheet'!J1:L2",
        values: [
          ['Total Balance', 'Total Invested', 'Total Profit'],
          ['=SUM(E2:E$last)', '=SUM(F2:F$last)', '=J2-K2'],
        ],
      ),
    ];
  }

  List<sheets.ValueRange> _performanceValues() {
    const nw = SheetSchema.netWorth;
    const budget = SheetSchema.budget;
    const budgetLast = budgetRows + 1;

    String plan(int r, String col) => _guarded(
        r,
        "IFERROR(INDEX('$budget'!\$$col\$2:\$$col\$$budgetLast,"
        "MATCH(\$A$r,'$budget'!\$A\$2:\$A\$$budgetLast,0)),\"\")");
    // Savings/portfolio are balances in Net Worth, so the monthly actual
    // is the month-over-month delta (first data row: the balance itself).
    String delta(int r, String col) => r == 2
        ? _guarded(r, "'$nw'!$col$r")
        : _guarded(r, "'$nw'!$col$r-'$nw'!$col${r - 1}");
    String diff(int r, String actual, String planCol) =>
        _guarded(r, 'IFERROR($actual$r-$planCol$r,"")');

    return [
      _formulaColumn(SheetSchema.performance, 0, performanceRows,
          (r) => "=IF('$nw'!A$r=\"\",\"\",'$nw'!A$r)"),
      // Income
      _formulaColumn(
          SheetSchema.performance, 1, performanceRows, (r) => plan(r, 'B')),
      _formulaColumn(SheetSchema.performance, 2, performanceRows,
          (r) => _guarded(r, "'$nw'!B$r")),
      _formulaColumn(SheetSchema.performance, 3, performanceRows,
          (r) => diff(r, 'C', 'B')),
      // Savings (delta of balance)
      _formulaColumn(
          SheetSchema.performance, 4, performanceRows, (r) => plan(r, 'D')),
      _formulaColumn(
          SheetSchema.performance, 5, performanceRows, (r) => delta(r, 'C')),
      _formulaColumn(SheetSchema.performance, 6, performanceRows,
          (r) => diff(r, 'F', 'E')),
      // Investments (delta of portfolio balance)
      _formulaColumn(
          SheetSchema.performance, 7, performanceRows, (r) => plan(r, 'F')),
      _formulaColumn(
          SheetSchema.performance, 8, performanceRows, (r) => delta(r, 'D')),
      _formulaColumn(SheetSchema.performance, 9, performanceRows,
          (r) => diff(r, 'I', 'H')),
      // Fixed expenses
      _formulaColumn(
          SheetSchema.performance, 10, performanceRows, (r) => plan(r, 'H')),
      _formulaColumn(SheetSchema.performance, 11, performanceRows,
          (r) => _guarded(r, "'$nw'!F$r")),
      _formulaColumn(SheetSchema.performance, 12, performanceRows,
          (r) => diff(r, 'L', 'K')),
      // Variable
      _formulaColumn(
          SheetSchema.performance, 13, performanceRows, (r) => plan(r, 'J')),
      _formulaColumn(SheetSchema.performance, 14, performanceRows,
          (r) => _guarded(r, "'$nw'!G$r")),
      _formulaColumn(SheetSchema.performance, 15, performanceRows,
          (r) => diff(r, 'O', 'N')),
    ];
  }

  List<sheets.ValueRange> _projectionValues() {
    return [
      _formulaColumn(SheetSchema.projection, 4, projectionRows,
          (r) => _guarded(r, 'D$r*12')),
      _formulaColumn(SheetSchema.projection, 7, projectionRows,
          (r) => r == 2 ? _guarded(r, 'E$r') : _guarded(r, 'H${r - 1}+E$r')),
      // Monthly-contribution FV (see the schema comment on this column).
      _formulaColumn(
          SheetSchema.projection,
          8,
          projectionRows,
          (r) => r == 2
              ? _guarded(r, 'FV(POWER(1+F$r/100,1/12)-1,12,-D$r,0,0)')
              : _guarded(
                  r, 'FV(POWER(1+F$r/100,1/12)-1,12,-D$r,-I${r - 1},0)')),
      _formulaColumn(SheetSchema.projection, 9, projectionRows,
          (r) => _guarded(r, 'I$r-H$r')),
      _formulaColumn(SheetSchema.projection, 14, projectionRows,
          (r) => _guarded(r, 'IF(N$r="","",N$r-M$r)')),
      _formulaColumn(SheetSchema.projection, 15, projectionRows,
          (r) => _guarded(r, 'IF(M$r>0,O$r/M$r*100,0)')),
    ];
  }

  List<sheets.ValueRange> _settingsValues() {
    const sheet = SheetSchema.settings;
    final firstMonth = DateFormat('MMM yyyy').format(DateTime.now());
    return [
      sheets.ValueRange(
        range: "'$sheet'!A1",
        values: [
          ['Settings'],
        ],
      ),
      sheets.ValueRange(
        range: "'$sheet'!A3:C4",
        values: [
          ['Currency', 'EUR', 'Used by the FinWise app to format amounts.'],
          ['First month', firstMonth, 'The month your tracking starts.'],
        ],
      ),
      sheets.ValueRange(
        range: "'$sheet'!A6",
        values: [
          ['Spending categories'],
          for (final cat in defaultSpendingCategories) [cat],
        ],
      ),
    ];
  }

  /// A one-cell "control room" status line for the Dashboard: budget,
  /// savings-rate and portfolio signals with 🟢/🟡/🔴 lights, computed live
  /// from the sheet. No conditional formatting needed, so it survives the
  /// .xlsx download too.
  String _dashboardStatusFormula() {
    const budget = SheetSchema.budget;
    const sp = SheetSchema.spendingLog;
    const pf = SheetSchema.portfolio;
    const budgetLast = budgetRows + 1;
    // Latest entry = last row of the first contiguous block of Periods,
    // matching how the app reads the sheet (it stops at the first blank
    // Period). Immune to gaps/stray rows, unlike LOOKUP(2,1/…).
    const bdgCount =
        "IFERROR(MATCH(\"\",'$budget'!\$A\$2:\$A\$$budgetLast&\"\",0)-1,"
        "COUNTA('$budget'!\$A\$2:\$A\$$budgetLast))";
    String bLatest(String col) =>
        "IFERROR(INDEX('$budget'!\$$col\$2:\$$col\$$budgetLast,$bdgCount),0)";
    final sr = "(${bLatest('C')}+${bLatest('E')})"; // savings% + investments%
    const spend = "'$sp'!F2";
    final bvar = bLatest('J'); // variable budget
    return '=IF($bvar=0,"⚪ No budget",'
        'IF($spend>$bvar,"🔴 Over budget","🟢 On budget"))'
        '&"    "&'
        'IF($sr>=20,"🟢 Saving "&ROUND($sr)&"%",'
        'IF($sr>=10,"🟡 Saving "&ROUND($sr)&"%","🔴 Low "&ROUND($sr)&"%"))'
        '&"    "&'
        'IF(\'$pf\'!K2=0,"",IF(\'$pf\'!L2>=0,"🟢 Portfolio up","🔴 Portfolio down"))';
  }

  // Dashboard layout (adapts finwise_dashboard_redesign.html to Sheets):
  // brand (1) + status pills (2), full-width Net Worth hero (4-7), a 3-KPI
  // row (9-11), a conditional debt-alert banner (13), then 4 charts (15+).
  // Rows are referenced by _dashboardCardFormats and
  // _dashboardConditionalFormats — keep all three in sync.
  static const int _dashChartRow = 15; // 1-based row where charts begin

  List<sheets.ValueRange> _dashboardValues() {
    const nw = SheetSchema.netWorth;
    const budget = SheetSchema.budget;
    const pf = SheetSchema.portfolio;
    const loans = SheetSchema.loans;
    const nwLast = netWorthRows + 1;
    const budgetLast = budgetRows + 1;
    const loanLast = loanRows + 1;

    // Row index of the latest entry = last row of the first contiguous block
    // of Periods, exactly how the app reads the sheet (it iterates rows and
    // stops at the first blank Period). The old LOOKUP(2,1/…) idiom scanned
    // the whole column and, when the Period column had a gap or stray rows
    // below the data, its binary search returned the wrong row (e.g. the
    // first month instead of the latest). INDEX on this count is gap-proof
    // and always agrees with the app.
    const nwCount = "IFERROR(MATCH(\"\",'$nw'!\$A\$2:\$A\$$nwLast&\"\",0)-1,"
        "COUNTA('$nw'!\$A\$2:\$A\$$nwLast))";
    const bdgCount =
        "IFERROR(MATCH(\"\",'$budget'!\$A\$2:\$A\$$budgetLast&\"\",0)-1,"
        "COUNTA('$budget'!\$A\$2:\$A\$$budgetLast))";

    String nL(String col) =>
        "IFERROR(INDEX('$nw'!\$$col\$2:\$$col\$$nwLast,$nwCount),0)";
    String bL(String col) =>
        "IFERROR(INDEX('$budget'!\$$col\$2:\$$col\$$budgetLast,$bdgCount),0)";

    const loansOut = "SUM('$loans'!\$G\$2:\$G\$$loanLast)";
    const loansPay = "SUM('$loans'!\$H\$2:\$H\$$loanLast)";

    // Hero net worth = the Net Worth sheet's H column, which already nets out
    // loans (= Savings + Portfolio + Assets − Loans), so it matches the app.
    final hero = "=${nL('H')}";

    // Month-over-month delta of the Net Worth column (H), anchored on the
    // same latest-row count as the hero (gap-proof).
    const lastH = "INDEX('$nw'!\$H\$2:\$H\$$nwLast,$nwCount)";
    const prevH = "INDEX('$nw'!\$H\$2:\$H\$$nwLast,$nwCount-1)";
    const delta = "($lastH-$prevH)";
    const deltaLine = '=IFERROR(IF($delta>=0,"▲ ","▼ ")'
        '&TEXT($delta,"+#,##0;-#,##0")&" this month · "'
        '&TEXT($delta/$prevH,"+0.0%;-0.0%"),"")';

    final savingsRate = "=ROUND(${bL('C')}+${bL('E')})";
    const repaid = "=IFERROR(ROUND(AVERAGE('$loans'!I2:I$loanLast)),0)";
    const alert = '=IF($loansOut<=0,"",'
        'IF($loansPay<=0,'
        '"⚠ Loan health: add a monthly payment to project payoff.",'
        '"⚠ Loan health: at current pace, full repayment is ~"'
        '&TEXT(IFERROR($loansOut/($loansPay*12),0),"0.0")'
        '&" years away — consider paying more each month."))';

    // A1:F13 grid. Empty strings leave cells blank.
    final grid = <List<Object>>[
      ['FinWise', '', '', '', '', ''], // 1 brand
      [_dashboardStatusFormula(), '', '', '', '', ''], // 2 status pills
      ['', '', '', '', '', ''], // 3 spacer
      ['NET WORTH', '', '', '', '', ''], // 4 hero label
      [hero, '', '', '', '', ''], // 5 hero value
      [deltaLine, '', '', '', '', ''], // 6 hero delta
      ['Savings + Portfolio + Assets − Loans', '', '', '', '', ''], // 7 sub
      ['', '', '', '', '', ''], // 8 spacer
      ['PORTFOLIO', '', 'SAVINGS RATE', '', 'LOANS OUTSTANDING', ''], // 9
      [
        "='$pf'!J2", '', savingsRate, '', "=$loansOut", '', // 10 values
      ],
      [
        "='$pf'!L2", '', 'of income', '', repaid, '', // 11 subs
      ],
      ['', '', '', '', '', ''], // 12 spacer
      [alert, '', '', '', '', ''], // 13 debt-alert banner
    ];

    return [
      sheets.ValueRange(
        range: "'${SheetSchema.dashboard}'!A1:F13",
        values: grid,
      ),
    ];
  }

  /// Dashboard styling for the reference layout: brand + status, full-width
  /// Net Worth hero, 3 KPI cards, and number formats. Cells match
  /// [_dashboardValues]. No merges (keeps the rebuild idempotent).
  List<sheets.Request> _dashboardCardFormats(int dashboardId) {
    final currency = _pattern(CellFormat.currency)!;
    final cardFill = _hex('F1F5F9');
    final label = _hex('64748B');
    sheets.GridRange r(int r1, int r2, int c1, int c2) =>
        _range(dashboardId, r1: r1, r2: r2, c1: c1, c2: c2);

    final reqs = <sheets.Request>[
      // Brand + status strip.
      _cellFormat(r(1, 1, 0, 5), fg: _ink, bold: true, fontSize: 20),
      _cellFormat(r(2, 2, 0, 5), fontSize: 12),
      // Hero card (A4:F7).
      _cellFormat(r(4, 7, 0, 5), bg: cardFill),
      _cellFormat(r(4, 4, 0, 0), fg: label, bold: true, fontSize: 11),
      _cellFormat(r(5, 5, 0, 0),
          fg: _ink, bold: true, fontSize: 32, numberPattern: currency),
      _cellFormat(r(6, 6, 0, 0), fg: _green, fontSize: 13),
      _cellFormat(r(7, 7, 0, 0), fg: label, fontSize: 11),
    ];

    // KPI cards: Portfolio (A:B), Savings rate (C:D), Loans (E:F).
    const cardCols = [
      [0, 1],
      [2, 3],
      [4, 5],
    ];
    for (final c in cardCols) {
      reqs.add(_cellFormat(r(9, 11, c[0], c[1]), bg: cardFill));
      reqs.add(_cellFormat(r(9, 9, c[0], c[0]),
          fg: label, bold: true, fontSize: 10));
      reqs.add(_cellFormat(r(10, 10, c[0], c[0]),
          fg: _ink, bold: true, fontSize: 18));
      reqs.add(_cellFormat(r(11, 11, c[0], c[0]), fg: label, fontSize: 10));
    }

    sheets.Request num(int row, int col, String pattern, {sheets.Color? fg}) =>
        _cellFormat(r(row, row, col, col), numberPattern: pattern, fg: fg);
    reqs.addAll([
      num(10, 0, currency), // portfolio balance
      num(10, 2, '0"%"'), // savings rate
      num(10, 4, currency, fg: _red), // loans outstanding (red, per reference)
      num(11, 0, '+#,##0" unrealised";-#,##0" unrealised"'), // profit sub
      num(11, 4, '0"% repaid"'), // loans repaid sub
    ]);

    // Equal column widths so the hero + 3 cards align.
    for (var col = 0; col < 6; col++) {
      reqs.add(sheets.Request(
        updateDimensionProperties: sheets.UpdateDimensionPropertiesRequest(
          range: sheets.DimensionRange(
            sheetId: dashboardId,
            dimension: 'COLUMNS',
            startIndex: col,
            endIndex: col + 1,
          ),
          properties: sheets.DimensionProperties(pixelSize: 128),
          fields: 'pixelSize',
        ),
      ));
    }
    return reqs;
  }

  List<sheets.ValueRange> _startHereValues() {
    final rows = <List<Object>>[
      ['Welcome to FinWise 👋'],
      [''],
      [
        'FinWise is a complete personal finance tracker: budget, spending, '
            'goals, loans, investments and net worth — all in this one '
            'spreadsheet. No add-ons, no scripts.'
      ],
      [''],
      ['QUICK START'],
      ['1. Open Settings and pick your currency and starting month.'],
      [
        '2. In Budget, enter this month\'s income and how you want to split '
            'it (savings / investments / fixed expenses %).'
      ],
      [
        '3. Log day-to-day spending in Spending Log — pick a category from '
            'the dropdown.'
      ],
      [
        '4. Once a month, add a row in Net Worth with your account balances. '
            'The Dashboard updates by itself.'
      ],
      [''],
      ['HOW TO READ THE CELLS'],
      ['White cells — yours to edit.'],
      [
        'Mint cells — calculated automatically. You\'ll get a warning if you '
            'try to edit one (you can always undo).'
      ],
      [
        'Grey cells / the hidden _App tab — used by the FinWise mobile app. '
            'Leave them be.'
      ],
      [''],
      ['THE TABS'],
      ['Dashboard — your numbers at a glance. Nothing to fill in here.'],
      ['Settings — currency, starting month, spending categories.'],
      ['Net Worth — monthly snapshot of balances; net worth is computed.'],
      ['Budget — plan each month\'s income split.'],
      [
        'Fixed Expenses — recurring monthly costs (rent, phone…). Loan '
            'payments and goal savings are pulled in automatically.'
      ],
      ['Spending Log — every variable expense, one row each.'],
      [
        'Goals — what you\'re saving for; required monthly saving is '
            'computed.'
      ],
      ['Loans — what you\'re paying off; outstanding amount is computed.'],
      [
        'Portfolio — investments. Add a ticker (e.g. NASDAQ:VOO) and the '
            'price updates live via GOOGLEFINANCE.'
      ],
      [
        'Performance — your plan vs. what actually happened, per month. '
            'Fully automatic.'
      ],
      [
        'Projection — long-term wealth projection, plan vs. actual per '
            'year.'
      ],
      [''],
      ['FAQ'],
      [
        'Can I add rows? Yes — tables have room pre-formatted. If you ever '
            'run out, copy the last empty row down so formulas come along.'
      ],
      [
        'Can I rename tabs or headers? Better not — the FinWise app finds '
            'your data by these names.'
      ],
      [
        'Does this work in Excel? Mostly — best kept in Google Sheets. When '
            'downloaded as .xlsx, live stock prices (GOOGLEFINANCE) freeze to '
            "their last value, and the Dashboard's status colors and in-cell "
            "mini-charts (SPARKLINE) don't carry over. Your data and the "
            'embedded charts are fine.'
      ],
      [''],
      ['GET THE APP 📱'],
      [
        'This sheet pairs with the FinWise mobile app: log spending in two '
            'taps, monthly update wizard, charts and insights — synced with '
            'this spreadsheet.'
      ],
      [''],
      ['Template version $templateVersion'],
    ];
    return [
      sheets.ValueRange(
        range: "'${SheetSchema.startHere}'!A1",
        values: rows,
      ),
    ];
  }

  List<sheets.ValueRange> _appMetaValues() {
    return [
      sheets.ValueRange(
        range: "'${SheetSchema.appMeta}'!A1:B5",
        values: [
          ['Key', 'Value'],
          ['SchemaVersion', SheetSchema.version],
          ['TemplateVersion', templateVersion],
          ['CreatedAt', DateTime.now().toIso8601String()],
          ['MigratedFrom', ''],
        ],
      ),
    ];
  }

  // =====================================================================
  // Structural requests (named ranges, formats, validation, protection)
  // =====================================================================

  List<sheets.Request> _allRequests(Map<String, int> ids) {
    return [
      ..._namedRangeRequests(ids),
      ..._formatRequests(ids),
      ..._validationRequests(ids),
      ..._conditionalFormatRequests(ids),
      ..._dashboardConditionalFormats(ids),
      ..._protectionRequests(ids),
      ..._layoutRequests(ids),
      ..._chartRequests(ids),
    ];
  }

  /// Status-color signals on the Dashboard KPI cells (the "control room"
  /// feel). Conditional formatting is Sheets-only — it does not survive the
  /// .xlsx download (documented for users). Cell rows match [_dashboardValues].
  List<sheets.Request> _dashboardConditionalFormats(Map<String, int> ids) {
    final d = ids[SheetSchema.dashboard]!;
    final redBg = _hex('F9DEDC');
    final greenBg = _hex('E6F4EA');

    sheets.Request boolRule(sheets.GridRange r, String type, List<String> vals,
            {sheets.Color? bg, sheets.Color? fg}) =>
        sheets.Request(
          addConditionalFormatRule: sheets.AddConditionalFormatRuleRequest(
            index: 0,
            rule: sheets.ConditionalFormatRule(
              ranges: [r],
              booleanRule: sheets.BooleanRule(
                condition: sheets.BooleanCondition(
                  type: type,
                  values: vals.isEmpty
                      ? null
                      : [
                          for (final v in vals)
                            sheets.ConditionValue(userEnteredValue: v),
                        ],
                ),
                format: sheets.CellFormat(
                  backgroundColor: bg,
                  textFormat: fg != null
                      ? sheets.TextFormat(foregroundColor: fg)
                      : null,
                ),
              ),
            ),
          ),
        );

    // Cells (see _dashboardValues): savings rate C10, portfolio profit A11,
    // debt-alert banner A13:F13.
    return [
      // Savings rate: green if >=20%, amber below.
      boolRule(_range(d, r1: 10, r2: 10, c1: 2, c2: 2),
          'NUMBER_GREATER_THAN_EQ', const ['20'],
          bg: greenBg),
      boolRule(
          _range(d, r1: 10, r2: 10, c1: 2, c2: 2), 'NUMBER_LESS', const ['20'],
          bg: _hex('FFF3D6')),
      // Portfolio unrealised profit sub: red if negative, green if positive.
      boolRule(
          _range(d, r1: 11, r2: 11, c1: 0, c2: 0), 'NUMBER_LESS', const ['0'],
          fg: _red),
      boolRule(_range(d, r1: 11, r2: 11, c1: 0, c2: 0), 'NUMBER_GREATER',
          const ['0'],
          fg: _green),
      // Debt-alert banner lights up red only when there's a warning.
      boolRule(_range(d, r1: 13, r2: 13, c1: 0, c2: 5), 'NOT_BLANK', const [],
          bg: redBg, fg: _red),
    ];
  }

  // =====================================================================
  // Dashboard charts
  // =====================================================================

  /// One-off: add the dashboard charts (and the spending-breakdown helper
  /// block that feeds the pie) to the ACTIVE spreadsheet — for sheets
  /// generated or migrated before charts existed. Running it twice
  /// duplicates the charts.
  Future<bool> addDashboardChartsToActiveSheet() async {
    final client = await _authService.getAuthenticatedClient();
    if (client == null) return false;
    final spreadsheetId = await SheetsClient().activeSpreadsheetId();
    if (spreadsheetId == null) return false;
    final api = sheets.SheetsApi(client);

    final meta = await api.spreadsheets.get(
      spreadsheetId,
      $fields: 'sheets(properties(sheetId,title,gridProperties.columnCount),'
          'charts(chartId))',
    );
    final ids = <String, int>{
      for (final s in meta.sheets ?? <sheets.Sheet>[])
        if (s.properties?.title != null && s.properties?.sheetId != null)
          s.properties!.title!: s.properties!.sheetId!,
    };
    const needed = [
      SheetSchema.dashboard,
      SheetSchema.netWorth,
      SheetSchema.spendingLog,
      SheetSchema.projection,
    ];
    if (needed.any((title) => !ids.containsKey(title))) return false;

    // Idempotent: remove any charts already on the Dashboard so re-running
    // doesn't pile up duplicates that overlap (the cause of charts appearing
    // to show the wrong/identical data).
    final dashSheet = (meta.sheets ?? <sheets.Sheet>[])
        .firstWhere((s) => s.properties?.title == SheetSchema.dashboard);
    final existingChartIds = [
      for (final c in dashSheet.charts ?? <sheets.EmbeddedChart>[])
        if (c.chartId != null) c.chartId!,
    ];
    if (existingChartIds.isNotEmpty) {
      await api.spreadsheets.batchUpdate(
        sheets.BatchUpdateSpreadsheetRequest(
          requests: [
            for (final id in existingChartIds)
              sheets.Request(
                deleteEmbeddedObject:
                    sheets.DeleteEmbeddedObjectRequest(objectId: id),
              ),
          ],
        ),
        spreadsheetId,
      );
    }

    // Sheets created before the charts existed have an 8-column Spending
    // Log grid; the helper block needs columns H and I.
    final logSheet = (meta.sheets ?? <sheets.Sheet>[])
        .firstWhere((s) => s.properties?.title == SheetSchema.spendingLog);
    final logCols = logSheet.properties?.gridProperties?.columnCount ?? 0;
    if (logCols < 9) {
      await api.spreadsheets.batchUpdate(
        sheets.BatchUpdateSpreadsheetRequest(requests: [
          sheets.Request(
            appendDimension: sheets.AppendDimensionRequest(
              sheetId: ids[SheetSchema.spendingLog],
              dimension: 'COLUMNS',
              length: 9 - logCols,
            ),
          ),
        ]),
        spreadsheetId,
      );
    }

    await api.spreadsheets.values.batchUpdate(
      sheets.BatchUpdateValuesRequest(
        valueInputOption: 'USER_ENTERED',
        data: [
          // Rebuild the whole Dashboard card grid (status strip included).
          ..._dashboardValues(),
          ..._spendingBreakdownValues(),
        ],
      ),
      spreadsheetId,
    );
    await api.spreadsheets.batchUpdate(
      sheets.BatchUpdateSpreadsheetRequest(requests: [
        ..._dashboardCardFormats(ids[SheetSchema.dashboard]!),
        ..._chartRequests(ids),
        ..._dashboardConditionalFormats(ids),
      ]),
      spreadsheetId,
    );
    return true;
  }

  /// One-off: rewrite the Net Worth sheet's H (Net Worth) column on the
  /// ACTIVE spreadsheet with the current schema formula
  /// (`=C+D+E-SUM('Loans'!G2:G21)`), so an existing sheet generated before
  /// the loans-subtraction change matches the app and the Dashboard hero
  /// (which both read column H). Only the FORMULA column is touched — INPUT
  /// columns are left untouched. Safe to run repeatedly (idempotent).
  Future<bool> rewriteNetWorthFormulaOnActiveSheet() async {
    final client = await _authService.getAuthenticatedClient();
    if (client == null) return false;
    final spreadsheetId = await SheetsClient().activeSpreadsheetId();
    if (spreadsheetId == null) return false;
    final api = sheets.SheetsApi(client);

    await api.spreadsheets.values.batchUpdate(
      sheets.BatchUpdateValuesRequest(
        valueInputOption: 'USER_ENTERED',
        data: _netWorthValues(),
      ),
      spreadsheetId,
    );
    return true;
  }

  /// In-place upgrade of an ALREADY-v2026.3 sheet to the contributions model
  /// (template 2026.4.0): adds the Contributions ledger sheet + named range,
  /// widens Fixed Expenses to include the Description column, and switches
  /// Portfolio Units/Invested to SUMIF-over-the-ledger formulas. Seeds the
  /// ledger from the sheet's existing per-holding Units/Invested (spread over
  /// prior months) so nothing zeroes out. Idempotent: if Contributions already
  /// exists it re-asserts the formulas/header without re-seeding.
  Future<bool> upgradeActiveSheetToContributions() async {
    final client = await _authService.getAuthenticatedClient();
    if (client == null) return false;
    final spreadsheetId = await SheetsClient().activeSpreadsheetId();
    if (spreadsheetId == null) return false;
    final api = sheets.SheetsApi(client);

    final meta = await api.spreadsheets.get(
      spreadsheetId,
      $fields: 'sheets(properties(sheetId,title)),'
          'namedRanges(namedRangeId,name,range)',
    );
    final sheetsList = meta.sheets ?? <sheets.Sheet>[];
    final ids = <String, int>{
      for (final s in sheetsList)
        if (s.properties?.title != null && s.properties?.sheetId != null)
          s.properties!.title!: s.properties!.sheetId!,
    };
    // Must look like a v2026.3 sheet.
    if (!ids.containsKey(SheetSchema.portfolio) ||
        !ids.containsKey(SheetSchema.fixedExpenses)) {
      return false;
    }
    final contributionsExists = ids.containsKey(SheetSchema.contributions);

    // Read existing per-holding Units (C) / Invested (F) before they become
    // formulas, to seed the ledger (only when creating the sheet fresh).
    final seedRows = <List<Object?>>[];
    if (!contributionsExists) {
      final pf = await api.spreadsheets.values.get(
        spreadsheetId,
        SheetSchema.rangePortfolioTable,
        valueRenderOption: 'UNFORMATTED_VALUE',
      );
      double cell(List<dynamic> row, int i) {
        if (i >= row.length) return 0.0;
        final v = row[i];
        if (v is num) return v.toDouble();
        return double.tryParse(v.toString().replaceAll(',', '.')) ?? 0.0;
      }

      // Spread over the number of tracked Net Worth months (bounded).
      var months = 12;
      final nw = await api.spreadsheets.values.get(
        spreadsheetId,
        SheetSchema.rangeNetWorthTable,
        valueRenderOption: 'UNFORMATTED_VALUE',
      );
      final nwCount = (nw.values ?? [])
          .skip(1)
          .where((r) => r.isNotEmpty && r[0].toString().trim().isNotEmpty)
          .length;
      if (nwCount >= 1) months = nwCount;
      if (months > 24) months = 24;

      final now = DateTime.now();
      String two(int n) => n.toString().padLeft(2, '0');
      for (final row in (pf.values ?? []).skip(1)) {
        if (row.isEmpty || row[0].toString().trim().isEmpty) continue;
        final name = row[0].toString().trim();
        final units = cell(row, 2);
        final invested = cell(row, 5);
        if (invested <= 0 && units <= 0) continue;
        // Average price per unit (cost basis already excludes commission here).
        final avgPrice = units > 0 ? invested / units : 0.0;
        for (var k = 0; k < months; k++) {
          final d = DateTime(now.year, now.month - 1 - k, 1);
          seedRows.add([
            '${d.year}-${two(d.month)}-${two(d.day)}',
            name,
            invested / months,
            units / months,
            avgPrice,
            0,
          ]);
        }
      }
    }

    // ---- Structural changes (add sheet, named ranges). ----
    final structural = <sheets.Request>[];
    if (!contributionsExists) {
      final newSheetId = (ids.values.isEmpty
              ? 0
              : ids.values.reduce((a, b) => a > b ? a : b)) +
          1;
      structural.add(sheets.Request(
        addSheet: sheets.AddSheetRequest(
          properties: sheets.SheetProperties(
            sheetId: newSheetId,
            title: SheetSchema.contributions,
            tabColor: _hex('2ECC71'),
            gridProperties: sheets.GridProperties(
                rowCount: contributionRows + 10, columnCount: 6),
          ),
        ),
      ));
      structural.add(sheets.Request(
        addNamedRange: sheets.AddNamedRangeRequest(
          namedRange: sheets.NamedRange(
            name: SheetSchema.rangeContributionsTable,
            range: _range(newSheetId,
                r1: 1, r2: contributionRows + 1, c1: 0, c2: 5),
          ),
        ),
      ));
    } else {
      // Already upgraded to the A:D ledger — widen it to A:F (Price,
      // Commission) so the new blotter columns are covered.
      final cNamed = (meta.namedRanges ?? <sheets.NamedRange>[]).firstWhere(
        (nr) => nr.name == SheetSchema.rangeContributionsTable,
        orElse: sheets.NamedRange.new,
      );
      if (cNamed.namedRangeId != null &&
          (cNamed.range?.endColumnIndex ?? 0) < 6) {
        structural.add(sheets.Request(
          updateNamedRange: sheets.UpdateNamedRangeRequest(
            namedRange: sheets.NamedRange(
              namedRangeId: cNamed.namedRangeId,
              name: SheetSchema.rangeContributionsTable,
              range: sheets.GridRange(
                sheetId: cNamed.range!.sheetId,
                startRowIndex: cNamed.range!.startRowIndex,
                endRowIndex: cNamed.range!.endRowIndex,
                startColumnIndex: 0,
                endColumnIndex: 6,
              ),
            ),
            fields: 'range',
          ),
        ));
      }
    }
    // Widen FixedExpenses_Table to include the Description column (A:C).
    final feNamed = (meta.namedRanges ?? <sheets.NamedRange>[]).firstWhere(
      (nr) => nr.name == SheetSchema.rangeFixedExpensesTable,
      orElse: sheets.NamedRange.new,
    );
    if (feNamed.namedRangeId != null &&
        (feNamed.range?.endColumnIndex ?? 0) < 3) {
      structural.add(sheets.Request(
        updateNamedRange: sheets.UpdateNamedRangeRequest(
          namedRange: sheets.NamedRange(
            namedRangeId: feNamed.namedRangeId,
            name: SheetSchema.rangeFixedExpensesTable,
            range: sheets.GridRange(
              sheetId: feNamed.range!.sheetId,
              startRowIndex: feNamed.range!.startRowIndex,
              endRowIndex: feNamed.range!.endRowIndex,
              startColumnIndex: 0,
              endColumnIndex: 3,
            ),
          ),
          fields: 'range',
        ),
      ));
    }
    if (structural.isNotEmpty) {
      await api.spreadsheets.batchUpdate(
        sheets.BatchUpdateSpreadsheetRequest(requests: structural),
        spreadsheetId,
      );
    }

    // ---- Value writes (formulas, headers, ledger seed). ----
    final c = SheetSchema.contributions;
    final values = <sheets.ValueRange>[
      // Portfolio Units (C) & Invested (F) → ledger SUMIF (leave D/E/G/H).
      _formulaColumn(SheetSchema.portfolio, 2, portfolioRows,
          (r) => _guarded(r, "SUMIF('$c'!\$B:\$B,A$r,'$c'!\$D:\$D)")),
      _formulaColumn(SheetSchema.portfolio, 5, portfolioRows,
          (r) => _guarded(r, "SUMIF('$c'!\$B:\$B,A$r,'$c'!\$C:\$C)")),
      // Fixed Expenses Description header.
      sheets.ValueRange(
          range: "'${SheetSchema.fixedExpenses}'!C1",
          values: const [
            ['Description']
          ]),
      // Ledger header (incl. the Price/Commission blotter columns).
      sheets.ValueRange(range: "'$c'!A1", values: const [
        ['Date', 'Holding', 'Amount', 'Units', 'Price', 'Commission']
      ]),
    ];
    if (seedRows.isNotEmpty) {
      values.add(sheets.ValueRange(range: "'$c'!A2", values: seedRows));
    }
    await api.spreadsheets.values.batchUpdate(
      sheets.BatchUpdateValuesRequest(
          valueInputOption: 'USER_ENTERED', data: values),
      spreadsheetId,
    );
    return true;
  }

  /// Spending-by-category helper block (Spending Log H:I) feeding the
  /// dashboard pie chart. Categories mirror the Settings list, so user
  /// edits there flow through automatically.
  List<sheets.ValueRange> _spendingBreakdownValues() {
    const sheet = SheetSchema.spendingLog;
    const last = spendingLogRows + 1;
    final rows = <List<Object?>>[
      ['Category', 'This Month'],
      for (var i = 0; i < defaultSpendingCategories.length; i++)
        [
          '=IFERROR(INDEX('
              '${SheetSchema.rangeSettingsExpenseCategories},${i + 1}),"")',
          '=IF(H${i + 2}="","",'
              'SUMIFS(\$D\$2:\$D\$$last,\$B\$2:\$B\$$last,H${i + 2},'
              '\$A\$2:\$A\$$last,">="&EOMONTH(TODAY(),-1)+1,'
              '\$A\$2:\$A\$$last,"<="&EOMONTH(TODAY(),0)))',
        ],
    ];
    return [
      sheets.ValueRange(range: "'$sheet'!H1:I${rows.length}", values: rows),
    ];
  }

  /// Four embedded charts on the Dashboard (2x2 grid below the number
  /// blocks): net worth trend, composition, this month's spending pie, and
  /// projection plan-vs-actual.
  List<sheets.Request> _chartRequests(Map<String, int> ids) {
    final dashboardId = ids[SheetSchema.dashboard]!;
    final nwId = ids[SheetSchema.netWorth]!;
    final logId = ids[SheetSchema.spendingLog]!;
    final projectionId = ids[SheetSchema.projection]!;

    sheets.GridRange column(int sheetId, int col, int lastRow1,
            {int firstRow1 = 1}) =>
        sheets.GridRange(
          sheetId: sheetId,
          startRowIndex: firstRow1 - 1,
          endRowIndex: lastRow1,
          startColumnIndex: col,
          endColumnIndex: col + 1,
        );

    sheets.ChartData data(sheets.GridRange range) => sheets.ChartData(
        sourceRange: sheets.ChartSourceRange(sources: [range]));

    sheets.Request chart(sheets.ChartSpec spec, {required int slot}) =>
        sheets.Request(
          addChart: sheets.AddChartRequest(
            chart: sheets.EmbeddedChart(
              spec: spec,
              position: sheets.EmbeddedObjectPosition(
                overlayPosition: sheets.OverlayPosition(
                  anchorCell: sheets.GridCoordinate(
                    sheetId: dashboardId,
                    rowIndex: _dashChartRow - 1, // below the card grid
                    columnIndex: 0,
                  ),
                  offsetXPixels: (slot % 2) * 480,
                  offsetYPixels: (slot ~/ 2) * 310,
                  widthPixels: 460,
                  heightPixels: 290,
                ),
              ),
            ),
          ),
        );

    sheets.BasicChartSeries series(sheets.GridRange range,
            {sheets.Color? color, String axis = 'LEFT_AXIS'}) =>
        sheets.BasicChartSeries(
          series: data(range),
          targetAxis: axis,
          colorStyle: color == null ? null : sheets.ColorStyle(rgbColor: color),
        );

    sheets.ChartSpec basic(
      String title,
      sheets.GridRange domain,
      List<sheets.BasicChartSeries> seriesList, {
      String type = 'LINE',
      String? stacked,
    }) =>
        sheets.ChartSpec(
          title: title,
          basicChart: sheets.BasicChartSpec(
            chartType: type,
            stackedType: stacked,
            headerCount: 1,
            legendPosition: 'BOTTOM_LEGEND',
            domains: [sheets.BasicChartDomain(domain: data(domain))],
            series: seriesList,
          ),
        );

    const nwLast = netWorthRows + 1;
    const projLast = projectionRows + 1;
    const categoriesLast = 17; // defaultSpendingCategories.length + 1
    const categoryCount = categoriesLast - 1; // data points (rows 2..17)

    // Reference palette.
    final green = _hex('1D9E75');
    final orange = _hex('E8593C');

    // App palette (matches the mobile app so the sheet and app read alike).
    final savingsBlue = _hex('4A9FFF');
    final portfolioPurple = _hex('B084CC');
    final assetsOrange = _hex('FF8C42');
    // Category palette mirrors CategoryBarChart in the app.
    final categoryPalette = [
      _hex('4ECDC4'), // mint
      _hex('4A9FFF'), // blue
      _hex('B084CC'), // purple
      _hex('FF8C42'), // orange
      _hex('FFD93D'), // yellow
      _hex('FF6B6B'), // red
      _hex('6BCB77'), // green
    ];

    return [
      chart(
        basic('Net worth over time', column(nwId, 0, nwLast),
            [series(column(nwId, 7, nwLast), color: green)]),
        slot: 0,
      ),
      chart(
        basic(
          'Savings · Portfolio · Assets',
          column(nwId, 0, nwLast),
          [
            series(column(nwId, 2, nwLast), color: savingsBlue), // Savings
            series(column(nwId, 3, nwLast),
                color: portfolioPurple), // Portfolio
            series(column(nwId, 4, nwLast), color: assetsOrange), // Assets
          ],
          // LINE (un-stacked) so each series shows its own trend; a STACKED
          // area makes Portfolio/Assets cumulative and they appear to track
          // Savings even when their real values differ.
          type: 'LINE',
        ),
        slot: 1,
      ),
      // This month's spending — horizontal bars by category (per reference).
      chart(
        basic(
          "This month's spending",
          column(logId, 7, categoriesLast),
          // Horizontal BAR: the value series targets the BOTTOM axis. One
          // series can't take a column of colors, so each category bar gets a
          // per-point styleOverride cycling the app's category palette.
          [
            sheets.BasicChartSeries(
              series: data(column(logId, 8, categoriesLast)),
              targetAxis: 'BOTTOM_AXIS',
              colorStyle: sheets.ColorStyle(rgbColor: categoryPalette.first),
              styleOverrides: [
                for (var i = 0; i < categoryCount; i++)
                  sheets.BasicSeriesDataPointStyleOverride(
                    index: i,
                    colorStyle: sheets.ColorStyle(
                        rgbColor: categoryPalette[i % categoryPalette.length]),
                  ),
              ],
            ),
          ],
          type: 'BAR',
        ),
        slot: 2,
      ),
      chart(
        basic('Projection: plan vs actual', column(projectionId, 0, projLast), [
          series(column(projectionId, 8, projLast), color: green),
          series(column(projectionId, 13, projLast), color: orange),
        ]),
        slot: 3,
      ),
      // Helper-block formatting.
      _cellFormat(_range(logId, r1: 1, r2: 1, c1: 7, c2: 8),
          bold: true, fg: _ink),
      _cellFormat(_range(logId, r1: 2, r2: categoriesLast, c1: 8, c2: 8),
          numberPattern: _pattern(CellFormat.currency)),
    ];
  }

  sheets.GridRange _range(
    int sheetId, {
    required int r1, // 1-based first row
    required int r2, // 1-based last row (inclusive)
    required int c1, // 0-based first column
    required int c2, // 0-based last column (inclusive)
  }) {
    return sheets.GridRange(
      sheetId: sheetId,
      startRowIndex: r1 - 1,
      endRowIndex: r2,
      startColumnIndex: c1,
      endColumnIndex: c2 + 1,
    );
  }

  int _seedRows(String sheetTitle) {
    switch (sheetTitle) {
      case SheetSchema.netWorth:
        return netWorthRows;
      case SheetSchema.budget:
        return budgetRows;
      case SheetSchema.fixedExpenses:
        return fixedExpenseRows;
      case SheetSchema.spendingLog:
        return spendingLogRows;
      case SheetSchema.goals:
        return goalRows;
      case SheetSchema.loans:
        return loanRows;
      case SheetSchema.portfolio:
        return portfolioRows;
      case SheetSchema.contributions:
        return contributionRows;
      case SheetSchema.performance:
        return performanceRows;
      case SheetSchema.projection:
        return projectionRows;
      default:
        return 10;
    }
  }

  List<sheets.Request> _namedRangeRequests(Map<String, int> ids) {
    final requests = <sheets.Request>[];

    void add(String name, sheets.GridRange range) {
      requests.add(sheets.Request(
        addNamedRange: sheets.AddNamedRangeRequest(
          namedRange: sheets.NamedRange(name: name, range: range),
        ),
      ));
    }

    // Table ranges straight from the schema.
    for (final spec in SheetSchema.sheets.values) {
      for (final table in spec.tables) {
        final sheetId = ids[spec.title]!;
        add(
          table.namedRange,
          _range(
            sheetId,
            r1: table.headerRow,
            r2: table.headerRow + _seedRows(spec.title),
            c1: 0,
            c2: table.columns.length - 1,
          ),
        );
      }
    }

    final settingsId = ids[SheetSchema.settings]!;
    add(SheetSchema.rangeSettingsCurrency,
        _range(settingsId, r1: 3, r2: 3, c1: 1, c2: 1));
    add(SheetSchema.rangeSettingsFirstMonth,
        _range(settingsId, r1: 4, r2: 4, c1: 1, c2: 1));
    add(
        SheetSchema.rangeSettingsExpenseCategories,
        _range(settingsId,
            r1: 7, r2: 6 + defaultSpendingCategories.length, c1: 0, c2: 0));

    add(SheetSchema.rangeFixedExpensesTotal,
        _range(ids[SheetSchema.fixedExpenses]!, r1: 2, r2: 2, c1: 3, c2: 3));
    add(SheetSchema.rangeSpendingLogMonthTotal,
        _range(ids[SheetSchema.spendingLog]!, r1: 2, r2: 2, c1: 5, c2: 5));
    add(SheetSchema.rangePortfolioTotals,
        _range(ids[SheetSchema.portfolio]!, r1: 1, r2: 2, c1: 9, c2: 11));
    add(SheetSchema.rangeAppSchemaVersion,
        _range(ids[SheetSchema.appMeta]!, r1: 2, r2: 2, c1: 1, c2: 1));

    return requests;
  }

  sheets.Request _cellFormat(
    sheets.GridRange range, {
    sheets.Color? bg,
    sheets.Color? fg,
    bool? bold,
    int? fontSize,
    String? numberPattern,
    String numberType = 'NUMBER',
    String? wrap,
  }) {
    final fields = <String>[
      if (bg != null) 'userEnteredFormat.backgroundColor',
      if (fg != null || bold != null || fontSize != null)
        'userEnteredFormat.textFormat',
      if (numberPattern != null) 'userEnteredFormat.numberFormat',
      if (wrap != null) 'userEnteredFormat.wrapStrategy',
    ];
    return sheets.Request(
      repeatCell: sheets.RepeatCellRequest(
        range: range,
        cell: sheets.CellData(
          userEnteredFormat: sheets.CellFormat(
            backgroundColor: bg,
            textFormat: (fg != null || bold != null || fontSize != null)
                ? sheets.TextFormat(
                    foregroundColor: fg, bold: bold, fontSize: fontSize)
                : null,
            numberFormat: numberPattern != null
                ? sheets.NumberFormat(type: numberType, pattern: numberPattern)
                : null,
            wrapStrategy: wrap,
          ),
        ),
        fields: fields.join(','),
      ),
    );
  }

  List<sheets.Request> _formatRequests(Map<String, int> ids) {
    final requests = <sheets.Request>[];

    for (final spec in SheetSchema.sheets.values) {
      final sheetId = ids[spec.title]!;
      for (final table in spec.tables) {
        final rows = _seedRows(spec.title);

        // Header: mint background, white bold text.
        requests.add(_cellFormat(
          _range(sheetId,
              r1: table.headerRow,
              r2: table.headerRow,
              c1: 0,
              c2: table.columns.length - 1),
          bg: spec.hidden ? _greyFill : _mint,
          fg: spec.hidden ? _ink : _white,
          bold: true,
        ));

        // Per-column number formats + mint fill on formula columns.
        for (final col in table.columns) {
          final pattern = _pattern(col.format);
          final isFormula = col.role == CellRole.formula;
          if (pattern == null && !isFormula) continue;
          requests.add(_cellFormat(
            _range(sheetId,
                r1: table.firstDataRow,
                r2: table.headerRow + rows,
                c1: col.index,
                c2: col.index),
            bg: isFormula ? _mintFill : null,
            numberPattern: pattern,
            numberType: col.format == CellFormat.date ? 'DATE' : 'NUMBER',
          ));
        }
      }
    }

    final dashboardId = ids[SheetSchema.dashboard]!;
    final currency = _pattern(CellFormat.currency);
    requests.addAll([
      // Dashboard card-grid styling.
      ..._dashboardCardFormats(dashboardId),
      // Start Here: title + wrapped body text.
      _cellFormat(
          _range(ids[SheetSchema.startHere]!, r1: 1, r2: 1, c1: 0, c2: 0),
          fg: _mintDark,
          bold: true,
          fontSize: 18),
      _cellFormat(
          _range(ids[SheetSchema.startHere]!, r1: 2, r2: 60, c1: 0, c2: 0),
          wrap: 'WRAP'),
      // Start Here legend swatches (rows 12-14).
      _cellFormat(
          _range(ids[SheetSchema.startHere]!, r1: 12, r2: 12, c1: 0, c2: 0),
          bg: _white,
          wrap: 'WRAP'),
      _cellFormat(
          _range(ids[SheetSchema.startHere]!, r1: 13, r2: 13, c1: 0, c2: 0),
          bg: _mintFill,
          wrap: 'WRAP'),
      _cellFormat(
          _range(ids[SheetSchema.startHere]!, r1: 14, r2: 14, c1: 0, c2: 0),
          bg: _greyFill,
          wrap: 'WRAP'),
      // Settings title.
      _cellFormat(
          _range(ids[SheetSchema.settings]!, r1: 1, r2: 1, c1: 0, c2: 0),
          fg: _mintDark,
          bold: true,
          fontSize: 18),
      // Auxiliary computed blocks.
      _cellFormat(
          _range(ids[SheetSchema.fixedExpenses]!, r1: 2, r2: 2, c1: 3, c2: 3),
          bg: _mintFill,
          bold: true,
          numberPattern: currency),
      _cellFormat(
          _range(ids[SheetSchema.spendingLog]!, r1: 2, r2: 2, c1: 5, c2: 5),
          bg: _mintFill,
          bold: true,
          numberPattern: currency),
      _cellFormat(
          _range(ids[SheetSchema.portfolio]!, r1: 2, r2: 2, c1: 9, c2: 11),
          bg: _mintFill,
          bold: true,
          numberPattern: currency),
      _cellFormat(
          _range(ids[SheetSchema.portfolio]!, r1: 1, r2: 1, c1: 9, c2: 11),
          bg: _mint,
          fg: _white,
          bold: true),
      _cellFormat(
          _range(ids[SheetSchema.fixedExpenses]!, r1: 1, r2: 1, c1: 3, c2: 3),
          bg: _mint,
          fg: _white,
          bold: true),
      _cellFormat(
          _range(ids[SheetSchema.spendingLog]!, r1: 1, r2: 1, c1: 5, c2: 5),
          bg: _mint,
          fg: _white,
          bold: true),
      // Fixed Expenses auto rows (loan/goal cross-sheet formulas).
      _cellFormat(
          _range(ids[SheetSchema.fixedExpenses]!,
              r1: 2 + defaultFixedCategories.length,
              r2: 3 + defaultFixedCategories.length,
              c1: 1,
              c2: 1),
          bg: _mintFill,
          numberPattern: currency),
    ]);

    return requests;
  }

  List<sheets.Request> _validationRequests(Map<String, int> ids) {
    sheets.Request validation(
      sheets.GridRange range,
      String type,
      List<String> values, {
      bool strict = true,
      bool showCustomUi = false,
      String? help,
    }) {
      return sheets.Request(
        setDataValidation: sheets.SetDataValidationRequest(
          range: range,
          rule: sheets.DataValidationRule(
            condition: sheets.BooleanCondition(
              type: type,
              values: values.isEmpty
                  ? null
                  : [
                      for (final v in values)
                        sheets.ConditionValue(userEnteredValue: v),
                    ],
            ),
            strict: strict,
            showCustomUi: showCustomUi,
            inputMessage: help,
          ),
        ),
      );
    }

    final spendingId = ids[SheetSchema.spendingLog]!;
    final budgetId = ids[SheetSchema.budget]!;
    final goalsId = ids[SheetSchema.goals]!;
    final loansId = ids[SheetSchema.loans]!;
    final categoriesRef =
        "='${SheetSchema.settings}'!\$A\$7:\$A\$${6 + defaultSpendingCategories.length}";

    return [
      // Settings: currency dropdown.
      validation(
        _range(ids[SheetSchema.settings]!, r1: 3, r2: 3, c1: 1, c2: 1),
        'ONE_OF_LIST',
        currencyCodes,
        showCustomUi: true,
      ),
      // Spending Log: date, category dropdown, amount >= 0.
      validation(
        _range(spendingId, r1: 2, r2: spendingLogRows + 1, c1: 0, c2: 0),
        'DATE_IS_VALID',
        const [],
        help: 'Enter a date, e.g. 15/06/2026',
      ),
      validation(
        _range(spendingId, r1: 2, r2: spendingLogRows + 1, c1: 1, c2: 1),
        'ONE_OF_RANGE',
        [categoriesRef],
        showCustomUi: true,
        strict: false,
      ),
      validation(
        _range(spendingId, r1: 2, r2: spendingLogRows + 1, c1: 3, c2: 3),
        'NUMBER_GREATER_THAN_EQ',
        const ['0'],
        strict: false,
        help: 'Amount spent (a positive number)',
      ),
      // Budget: percent inputs 0-100.
      for (final c in const [2, 4, 6])
        validation(
          _range(budgetId, r1: 2, r2: budgetRows + 1, c1: c, c2: c),
          'NUMBER_BETWEEN',
          const ['0', '100'],
          help: 'Percentage of income (0–100)',
        ),
      // Goal / loan target dates.
      validation(
        _range(goalsId, r1: 2, r2: goalRows + 1, c1: 2, c2: 2),
        'DATE_IS_VALID',
        const [],
      ),
      validation(
        _range(loansId, r1: 2, r2: loanRows + 1, c1: 3, c2: 3),
        'DATE_IS_VALID',
        const [],
      ),
    ];
  }

  List<sheets.Request> _conditionalFormatRequests(Map<String, int> ids) {
    sheets.Request boolRule(
      List<sheets.GridRange> ranges,
      String type,
      List<String> values, {
      sheets.Color? bg,
      sheets.Color? fg,
    }) {
      return sheets.Request(
        addConditionalFormatRule: sheets.AddConditionalFormatRuleRequest(
          index: 0,
          rule: sheets.ConditionalFormatRule(
            ranges: ranges,
            booleanRule: sheets.BooleanRule(
              condition: sheets.BooleanCondition(
                type: type,
                values: [
                  for (final v in values)
                    sheets.ConditionValue(userEnteredValue: v),
                ],
              ),
              format: sheets.CellFormat(
                backgroundColor: bg,
                textFormat:
                    fg != null ? sheets.TextFormat(foregroundColor: fg) : null,
              ),
            ),
          ),
        ),
      );
    }

    sheets.Request progressGradient(sheets.GridRange range) {
      return sheets.Request(
        addConditionalFormatRule: sheets.AddConditionalFormatRuleRequest(
          index: 0,
          rule: sheets.ConditionalFormatRule(
            ranges: [range],
            gradientRule: sheets.GradientRule(
              minpoint: sheets.InterpolationPoint(
                  color: _white, type: 'NUMBER', value: '0'),
              maxpoint: sheets.InterpolationPoint(
                  color: _mint, type: 'NUMBER', value: '100'),
            ),
          ),
        ),
      );
    }

    final budgetId = ids[SheetSchema.budget]!;
    final performanceId = ids[SheetSchema.performance]!;
    final redBg = _hex('F9DEDC');

    return [
      // Budget over-allocation: Variable % < 0.
      boolRule(
        [_range(budgetId, r1: 2, r2: budgetRows + 1, c1: 8, c2: 8)],
        'NUMBER_LESS',
        const ['0'],
        bg: redBg,
        fg: _red,
      ),
      // Goal / loan progress gradients.
      progressGradient(_range(ids[SheetSchema.goals]!,
          r1: 2, r2: goalRows + 1, c1: 7, c2: 7)),
      progressGradient(_range(ids[SheetSchema.loans]!,
          r1: 2, r2: loanRows + 1, c1: 8, c2: 8)),
      // Portfolio profit red/green.
      boolRule(
        [
          _range(ids[SheetSchema.portfolio]!,
              r1: 2, r2: portfolioRows + 1, c1: 6, c2: 7)
        ],
        'NUMBER_LESS',
        const ['0'],
        fg: _red,
      ),
      boolRule(
        [
          _range(ids[SheetSchema.portfolio]!,
              r1: 2, r2: portfolioRows + 1, c1: 6, c2: 7)
        ],
        'NUMBER_GREATER',
        const ['0'],
        fg: _green,
      ),
      // Performance deltas: negative = red.
      boolRule(
        [
          for (final c in const [3, 6, 9, 12, 15])
            _range(performanceId, r1: 2, r2: performanceRows + 1, c1: c, c2: c)
        ],
        'NUMBER_LESS',
        const ['0'],
        fg: _red,
      ),
      // (Dashboard status colors live in _dashboardConditionalFormats.)
    ];
  }

  List<sheets.Request> _protectionRequests(Map<String, int> ids) {
    final requests = <sheets.Request>[];

    void protect(sheets.GridRange range, String description) {
      requests.add(sheets.Request(
        addProtectedRange: sheets.AddProtectedRangeRequest(
          protectedRange: sheets.ProtectedRange(
            range: range,
            warningOnly: true,
            description: description,
          ),
        ),
      ));
    }

    void protectSheet(String title, String description) {
      requests.add(sheets.Request(
        addProtectedRange: sheets.AddProtectedRangeRequest(
          protectedRange: sheets.ProtectedRange(
            range: sheets.GridRange(sheetId: ids[title]!),
            warningOnly: true,
            description: description,
          ),
        ),
      ));
    }

    protectSheet(SheetSchema.dashboard, 'Dashboard is fully automatic');
    protectSheet(SheetSchema.startHere, 'Instructions');
    protectSheet(SheetSchema.performance, 'Performance is fully automatic');
    protectSheet(SheetSchema.appMeta, 'Used by the FinWise app');

    // Formula columns in user-editable sheets.
    for (final spec in SheetSchema.sheets.values) {
      if (spec.title == SheetSchema.performance || spec.hidden) continue;
      final rows = _seedRows(spec.title);
      for (final table in spec.tables) {
        for (final col in table.columns) {
          if (col.role != CellRole.formula) continue;
          // Portfolio Live Price/defaulted Balance stay editable enough via
          // warning-only protection; that is the point of warningOnly.
          protect(
            _range(ids[spec.title]!,
                r1: table.firstDataRow,
                r2: table.headerRow + rows,
                c1: col.index,
                c2: col.index),
            '${table.headers[col.index]} is calculated automatically',
          );
        }
      }
    }

    protect(_range(ids[SheetSchema.fixedExpenses]!, r1: 1, r2: 2, c1: 3, c2: 3),
        'Total is calculated automatically');
    protect(_range(ids[SheetSchema.spendingLog]!, r1: 1, r2: 2, c1: 5, c2: 5),
        'This-month total is calculated automatically');
    protect(_range(ids[SheetSchema.portfolio]!, r1: 1, r2: 2, c1: 9, c2: 11),
        'Totals are calculated automatically');

    return requests;
  }

  List<sheets.Request> _layoutRequests(Map<String, int> ids) {
    final requests = <sheets.Request>[];

    void freezeHeader(String title) {
      requests.add(sheets.Request(
        updateSheetProperties: sheets.UpdateSheetPropertiesRequest(
          properties: sheets.SheetProperties(
            sheetId: ids[title]!,
            gridProperties: sheets.GridProperties(frozenRowCount: 1),
          ),
          fields: 'gridProperties.frozenRowCount',
        ),
      ));
    }

    void hideGridlines(String title) {
      requests.add(sheets.Request(
        updateSheetProperties: sheets.UpdateSheetPropertiesRequest(
          properties: sheets.SheetProperties(
            sheetId: ids[title]!,
            gridProperties: sheets.GridProperties(hideGridlines: true),
          ),
          fields: 'gridProperties.hideGridlines',
        ),
      ));
    }

    void columnWidth(String title, int c1, int c2, int px) {
      requests.add(sheets.Request(
        updateDimensionProperties: sheets.UpdateDimensionPropertiesRequest(
          range: sheets.DimensionRange(
            sheetId: ids[title]!,
            dimension: 'COLUMNS',
            startIndex: c1,
            endIndex: c2 + 1,
          ),
          properties: sheets.DimensionProperties(pixelSize: px),
          fields: 'pixelSize',
        ),
      ));
    }

    for (final title in const [
      SheetSchema.netWorth,
      SheetSchema.budget,
      SheetSchema.fixedExpenses,
      SheetSchema.spendingLog,
      SheetSchema.goals,
      SheetSchema.loans,
      SheetSchema.portfolio,
      SheetSchema.performance,
      SheetSchema.projection,
    ]) {
      freezeHeader(title);
      columnWidth(title, 0, 0, 160); // name/period column
      columnWidth(title, 1, 17, 110);
    }

    hideGridlines(SheetSchema.dashboard);
    hideGridlines(SheetSchema.startHere);
    // Dashboard column widths are owned by _dashboardCardFormats.
    columnWidth(SheetSchema.startHere, 0, 0, 680);
    columnWidth(SheetSchema.settings, 0, 0, 180);
    columnWidth(SheetSchema.settings, 2, 2, 320);

    return requests;
  }
}
