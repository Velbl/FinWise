import 'package:flutter/foundation.dart';
import 'package:googleapis/sheets/v4.dart' as sheets;
import 'package:intl/intl.dart';

import 'domain/live_month.dart';
import 'domain/sheet_values.dart' show dateOut;
import 'domain/upgrade_plan.dart';
import 'google_auth_service.dart';
import 'google_drive_service.dart';
import 'sheet_schema.dart';
import 'sheets_client.dart';

/// Generates a complete v2026.3 FinWise spreadsheet from [SheetSchema]:
/// 14 sheets, named ranges, seeded formulas, data validation, conditional
/// formatting, warning-only protection, and the Dashboard / Start Here /
/// Settings / _App content.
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
  static const int incomeRows = 100;
  static const int fixedExpenseRows = 28;
  static const int spendingLogRows = 500;
  static const int goalRows = 30;
  static const int assetRows = 40;
  static const int loanRows = 20;
  static const int portfolioRows = 40;
  static const int contributionRows = 300;
  static const int performanceRows = 100;
  static const int projectionRows = 50;

  /// Slots for spending and for fixed-expense categories on Settings.
  static const int categoryRows = 30;

  /// Published template version (semver-ish). Bump on any user-visible
  /// template change and add a `docs/template-changelog.md` entry. Stored in
  /// `_App!TemplateVersion` and shown on the Start Here tab. Distinct from
  /// [SheetSchema.version], which is the app↔sheet schema contract.
  static const String templateVersion = '2026.13.0';

  /// Currencies offered in Settings — must stay in sync with the app's
  /// `Currency` enum in app_settings_service.dart.
  static const List<String> currencyCodes = ['EUR', 'USD', 'RSD'];

  /// Locale of every generated sheet. The formulas the app writes use
  /// English syntax, which a locale with a decimal comma can't parse.
  static const String sheetLocale = 'en_GB';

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
      case CellFormat.month:
        return 'mmm yyyy';
      case CellFormat.integer:
        return '0';
      case CellFormat.number:
        return '#,##0.00';
      case CellFormat.text:
        return null;
    }
  }

  static String _numberType(CellFormat f) =>
      f == CellFormat.date || f == CellFormat.month ? 'DATE' : 'NUMBER';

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

  /// New-user onboarding: reuse the existing FinWise spreadsheet if the user
  /// already has one, otherwise generate a fresh v2026.3 template named
  /// "FinWise".
  ///
  /// Returns `true` when a brand-new spreadsheet was created (a first-time
  /// user), so the caller can show the onboarding flow; `false` when an
  /// existing sheet was found. A failed Drive search throws: treating it as
  /// "no sheet" would create a duplicate for an existing user.
  Future<bool> ensureFinWiseSpreadsheetExistsOrThrow() async {
    final existing = await SheetsClient().discoverSpreadsheetOrThrow();
    if (existing != null) return false;

    final id = await generateTemplate(title: 'FinWise');
    // Keep the user's Drive tidy; a failed move leaves the sheet in the root.
    await GoogleDriveService().moveIntoFolder(id, GoogleDriveService.appFolder);
    // Discovery cached a null result for the brand-new user; clear it so the
    // freshly created sheet is picked up.
    SheetsClient().invalidate();
    return true;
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
      // Formulas are written in English syntax (`,` between arguments). A
      // locale with a decimal comma (e.g. Serbian, German) expects `;`, so
      // without a fixed locale every formula of a new sheet is #ERROR!.
      // en_GB: decimal point, `,` separators, dd/mm dates typed by hand.
      properties: sheets.SpreadsheetProperties(
        title: title,
        locale: sheetLocale,
      ),
      sheets: [
        sheet(SheetSchema.dashboard, 0, tab: _mint, rows: 70, cols: 6),
        sheet(SheetSchema.startHere, 1, tab: _mint, rows: 60, cols: 4),
        sheet(SheetSchema.settings, 2, tab: grey, rows: 45, cols: 5),
        sheet(SheetSchema.netWorth, 3,
            tab: blue, rows: netWorthRows + 10, cols: 10),
        sheet(SheetSchema.budget, 4,
            tab: blue, rows: budgetRows + 10, cols: 12),
        sheet(SheetSchema.incomes, 5,
            tab: blue, rows: incomeRows + 10, cols: 6),
        sheet(SheetSchema.fixedExpenses, 6,
            tab: orange, rows: fixedExpenseRows + 12, cols: 6),
        sheet(SheetSchema.spendingLog, 7,
            tab: orange, rows: spendingLogRows + 10, cols: 12),
        sheet(SheetSchema.goals, 8, tab: purple, rows: goalRows + 10, cols: 10),
        sheet(SheetSchema.assets, 9,
            tab: purple, rows: assetRows + 10, cols: 10),
        sheet(SheetSchema.loans, 10,
            tab: purple, rows: loanRows + 10, cols: 11),
        sheet(SheetSchema.portfolio, 11,
            tab: green, rows: portfolioRows + 10, cols: 14),
        sheet(SheetSchema.contributions, 12,
            tab: green, rows: contributionRows + 10, cols: 14),
        sheet(SheetSchema.performance, 13,
            tab: blue, rows: performanceRows + 10, cols: 18),
        sheet(SheetSchema.projection, 14,
            tab: green, rows: projectionRows + 10, cols: 18),
        sheet(SheetSchema.appMeta, 15, rows: 20, cols: 4, hidden: true),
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
      ..._firstMonthValues(),
      ..._budgetValues(),
      ..._incomesValues(),
      ..._assetsValues(),
      ..._fixedExpensesValues(),
      ..._spendingLogValues(),
      ..._spendingBreakdownValues(),
      ..._goalsValues(),
      ..._loansValues(),
      ..._portfolioValues(),
      ..._contributionsValues(),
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
    return [
      // Net worth = Savings + Portfolio + Assets; Loans (I) stand beside it.
      _formulaColumn(SheetSchema.netWorth, 7, netWorthRows, LiveMonth.netWorth),
    ];
  }

  /// The first open month, so a new sheet works right away.
  List<sheets.ValueRange> _firstMonthValues() {
    final now = DateTime.now();
    final month = dateOut(DateTime(now.year, now.month));
    return [
      sheets.ValueRange(range: "'${SheetSchema.netWorth}'!A2:G2", values: [
        [month, ...LiveMonth.inputs(2)],
      ]),
      sheets.ValueRange(range: "'${SheetSchema.netWorth}'!I2", values: const [
        [LiveMonth.loans],
      ]),
      sheets.ValueRange(range: "'${SheetSchema.budget}'!A2:C2", values: [
        [month, 0, 0],
      ]),
      sheets.ValueRange(range: "'${SheetSchema.budget}'!E2", values: const [
        [0],
      ]),
      sheets.ValueRange(range: "'${SheetSchema.budget}'!G2", values: const [
        [0],
      ]),
    ];
  }

  List<sheets.ValueRange> _contributionsValues() => [
        _formulaColumn(SheetSchema.contributions, 6, contributionRows,
            (r) => _guarded(r, 'IF(C$r<0,"SELL","BUY")')),
      ];

  List<sheets.ValueRange> _budgetValues() {
    return [
      _formulaColumn(
          SheetSchema.budget, 3, budgetRows, (r) => _guarded(r, 'B$r*C$r/100')),
      _formulaColumn(
          SheetSchema.budget, 5, budgetRows, (r) => _guarded(r, 'B$r*E$r/100')),
      // Fixed expenses aren't planned: they are the month's Fixed from Net
      // Worth (live for the open month), and the percent follows from them.
      _formulaColumn(SheetSchema.budget, 6, budgetRows,
          (r) => _guarded(r, 'IF(B$r>0,H$r/B$r*100,0)')),
      _formulaColumn(SheetSchema.budget, 7, budgetRows,
          (r) => _guarded(r, LiveMonth.budgetFixed(r))),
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
            LiveMonth.goalContributionsRow,
            "=SUM('${SheetSchema.goals}'!E2:E${goalRows + 1})",
          ],
        ],
      ),
      _fixedTotalValues(),
    ];
  }

  static String _incomeType(int r) =>
      '=IF(C$r="","",IF(A$r="","Recurring","One-off"))';

  List<sheets.ValueRange> _incomesValues() => [
        _formulaColumn(SheetSchema.incomes, 3, incomeRows, _incomeType),
      ];

  // =====================================================================
  // Template 2026.11.0: Incomes table
  // =====================================================================

  /// The Incomes sheet to add to an existing spreadsheet, next to Budget.
  sheets.Request addIncomesSheetRequest() => sheets.Request(
        addSheet: sheets.AddSheetRequest(
          properties: sheets.SheetProperties(
            title: SheetSchema.incomes,
            index: 5,
            tabColor: _hex('4A9FFF'),
            gridProperties: sheets.GridProperties(
              rowCount: incomeRows + 10,
              columnCount: 6,
            ),
          ),
        ),
      );

  /// Named range, formats, frozen header and widths of the Incomes sheet.
  /// Repeatable. Settings_MonthlyIncome is deleted in
  /// [incomesHandOverRequests], once its value is in the table.
  List<sheets.Request> incomesRequests(sheets.Spreadsheet meta) {
    final id = (meta.sheets ?? <sheets.Sheet>[])
        .firstWhere((s) => s.properties?.title == SheetSchema.incomes)
        .properties!
        .sheetId!;
    final existing = (meta.namedRanges ?? <sheets.NamedRange>[]).firstWhere(
      (nr) => nr.name == SheetSchema.rangeIncomesTable,
      orElse: sheets.NamedRange.new,
    );
    final range = _range(id,
        r1: 1,
        r2: 1 + incomeRows,
        c1: 0,
        c2: SheetSchema.incomesTable.columns.length - 1);
    return [
      sheets.Request(
        addNamedRange: existing.namedRangeId == null
            ? sheets.AddNamedRangeRequest(
                namedRange: sheets.NamedRange(
                  name: SheetSchema.rangeIncomesTable,
                  range: range,
                ),
              )
            : null,
        updateNamedRange: existing.namedRangeId != null
            ? sheets.UpdateNamedRangeRequest(
                namedRange: sheets.NamedRange(
                  namedRangeId: existing.namedRangeId,
                  name: SheetSchema.rangeIncomesTable,
                  range: range,
                ),
                fields: 'range',
              )
            : null,
      ),
      for (var col = 0; col < SheetSchema.incomesTable.columns.length; col++)
        ..._columnFormats(
            id, SheetSchema.incomes, SheetSchema.incomesTable, col),
      sheets.Request(
        updateSheetProperties: sheets.UpdateSheetPropertiesRequest(
          properties: sheets.SheetProperties(
            sheetId: id,
            gridProperties: sheets.GridProperties(frozenRowCount: 1),
          ),
          fields: 'gridProperties.frozenRowCount',
        ),
      ),
      sheets.Request(
        updateDimensionProperties: sheets.UpdateDimensionPropertiesRequest(
          range: sheets.DimensionRange(
            sheetId: id,
            dimension: 'COLUMNS',
            startIndex: 0,
            endIndex: 4,
          ),
          properties: sheets.DimensionProperties(pixelSize: 130),
          fields: 'pixelSize',
        ),
      ),
    ];
  }

  /// Header, Type formulas, the old monthly income as a recurring source and
  /// the open month's income as a formula. [monthlyIncome] is the old
  /// Settings value, [openIncome] the open month's income as it was; the
  /// difference (a one-off adjustment) stays as a dated row. Idempotent.
  List<sheets.ValueRange> incomesValues({
    required double monthlyIncome,
    required double openIncome,
    required DateTime openMonth,
    required int openRow,
  }) {
    final difference = openIncome - monthlyIncome;
    final rows = <List<Object>>[
      if (monthlyIncome > 0.005) ['', 'Income', monthlyIncome],
      if (difference.abs() > 0.005)
        [dateOut(openMonth), 'Adjustment', difference],
    ];
    return [
      sheets.ValueRange(
        range: "'${SheetSchema.incomes}'!A1",
        values: [SheetSchema.incomesTable.headers],
      ),
      ..._incomesValues(),
      if (rows.isNotEmpty)
        sheets.ValueRange(
          range: "'${SheetSchema.incomes}'!A2:C${1 + rows.length}",
          values: rows,
        ),
      sheets.ValueRange(
        range: "'${SheetSchema.netWorth}'!B$openRow",
        values: [
          [LiveMonth.income(openRow)],
        ],
      ),
    ];
  }

  /// Retires the Settings income cell: its label, value and named range, in
  /// one request. [namedRangeId] is null when the name is already gone.
  List<sheets.Request> incomesHandOverRequests(
      sheets.Spreadsheet meta, String? namedRangeId) {
    final settingsId = (meta.sheets ?? <sheets.Sheet>[])
        .firstWhere((s) => s.properties?.title == SheetSchema.settings)
        .properties!
        .sheetId!;
    return [
      if (namedRangeId != null)
        sheets.Request(
          deleteNamedRange: sheets.DeleteNamedRangeRequest(
            namedRangeId: namedRangeId,
          ),
        ),
      sheets.Request(
        repeatCell: sheets.RepeatCellRequest(
          range: _range(settingsId, r1: 3, r2: 3, c1: 3, c2: 4),
          cell: sheets.CellData(),
          fields: 'userEnteredValue',
        ),
      ),
    ];
  }

  // =====================================================================
  // Template 2026.12.0: Assets table
  // =====================================================================

  static String _assetFormula(int col, int r) =>
      SheetSchema.assetsTable.columns[col].formulaTemplate!
          .replaceAll('{row}', '$r');

  List<sheets.ValueRange> _assetsValues() => [
        for (final col in const [6, 7, 8])
          _formulaColumn(
              SheetSchema.assets, col, assetRows, (r) => _assetFormula(col, r)),
      ];

  /// The Assets sheet to add to an existing spreadsheet, before Loans.
  sheets.Request addAssetsSheetRequest() => sheets.Request(
        addSheet: sheets.AddSheetRequest(
          properties: sheets.SheetProperties(
            title: SheetSchema.assets,
            index: 9,
            tabColor: _hex('B084CC'),
            gridProperties: sheets.GridProperties(
              rowCount: assetRows + 10,
              columnCount: 10,
            ),
          ),
        ),
      );

  /// Named range, formats, frozen header and widths of the Assets sheet.
  /// Repeatable.
  List<sheets.Request> assetsRequests(sheets.Spreadsheet meta) {
    final id = (meta.sheets ?? <sheets.Sheet>[])
        .firstWhere((s) => s.properties?.title == SheetSchema.assets)
        .properties!
        .sheetId!;
    final existing = (meta.namedRanges ?? <sheets.NamedRange>[]).firstWhere(
      (nr) => nr.name == SheetSchema.rangeAssetsTable,
      orElse: sheets.NamedRange.new,
    );
    final range = _range(id,
        r1: 1,
        r2: 1 + assetRows,
        c1: 0,
        c2: SheetSchema.assetsTable.columns.length - 1);
    return [
      sheets.Request(
        addNamedRange: existing.namedRangeId == null
            ? sheets.AddNamedRangeRequest(
                namedRange: sheets.NamedRange(
                  name: SheetSchema.rangeAssetsTable,
                  range: range,
                ),
              )
            : null,
        updateNamedRange: existing.namedRangeId != null
            ? sheets.UpdateNamedRangeRequest(
                namedRange: sheets.NamedRange(
                  namedRangeId: existing.namedRangeId,
                  name: SheetSchema.rangeAssetsTable,
                  range: range,
                ),
                fields: 'range',
              )
            : null,
      ),
      for (var col = 0; col < SheetSchema.assetsTable.columns.length; col++)
        ..._columnFormats(id, SheetSchema.assets, SheetSchema.assetsTable, col),
      sheets.Request(
        updateSheetProperties: sheets.UpdateSheetPropertiesRequest(
          properties: sheets.SheetProperties(
            sheetId: id,
            gridProperties: sheets.GridProperties(frozenRowCount: 1),
          ),
          fields: 'gridProperties.frozenRowCount',
        ),
      ),
      sheets.Request(
        updateDimensionProperties: sheets.UpdateDimensionPropertiesRequest(
          range: sheets.DimensionRange(
            sheetId: id,
            dimension: 'COLUMNS',
            startIndex: 0,
            endIndex: 9,
          ),
          properties: sheets.DimensionProperties(pixelSize: 130),
          fields: 'pixelSize',
        ),
      ),
    ];
  }

  /// Header and formulas of the Assets sheet. The open month's manual Assets
  /// value ([openAssets], 0 when there was none) becomes a row named
  /// "Assets", so net worth stays the same. Net Worth's open cell turns into
  /// the formula. Idempotent.
  List<sheets.ValueRange> assetsValues({
    required double openAssets,
    required int openRow,
  }) =>
      [
        sheets.ValueRange(
          range: "'${SheetSchema.assets}'!A1",
          values: [SheetSchema.assetsTable.headers],
        ),
        ..._assetsValues(),
        if (openAssets.abs() > 0.005)
          sheets.ValueRange(
            range: "'${SheetSchema.assets}'!A2:C2",
            values: [
              ['Assets', openAssets, openAssets],
            ],
          ),
        sheets.ValueRange(
          range: "'${SheetSchema.netWorth}'!E$openRow",
          values: const [
            [LiveMonth.assets],
          ],
        ),
      ];

  List<sheets.ValueRange> _spendingLogValues() {
    const sheet = SheetSchema.spendingLog;
    return [
      sheets.ValueRange(
        range: "'$sheet'!F1:F2",
        values: [
          ['This Month'],
          [
            '=SUMIFS(D2:D,A2:A,">="&EOMONTH(TODAY(),-1)+1,'
                'A2:A,"<="&EOMONTH(TODAY(),0))'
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

  /// Months Left (E): from the Installment (C) when set, else from the
  /// Target Payoff Date (D).
  static String _loanMonthsLeft(int r) => _guarded(
      r,
      'IF(C$r>0,IF(G$r<=0,0,IFERROR(ROUNDUP(NPER(IF(N(K$r)>0,K$r/1200,'
      'IF(N(L$r)>0,IFERROR(RATE(L$r,-C$r,B$r),0),0)),-C$r,G$r),0),"")),'
      'IF(D$r="","",MAX(0,DATEDIF(TODAY(),D$r,"M"))))');

  /// Monthly Payment (H): the Installment (C), at most what is still owed;
  /// without one, the outstanding amount spread over the months left.
  static String _loanPayment(int r) =>
      _guarded(r, 'IF(C$r>0,MIN(C$r,MAX(0,G$r)),IF(N(E$r)>0,G$r/E$r,0))');

  List<sheets.ValueRange> _loansValues() {
    return [
      _formulaColumn(SheetSchema.loans, 4, loanRows, _loanMonthsLeft),
      _formulaColumn(
          SheetSchema.loans, 6, loanRows, (r) => _guarded(r, 'B$r-F$r')),
      _formulaColumn(SheetSchema.loans, 7, loanRows, _loanPayment),
      _formulaColumn(SheetSchema.loans, 8, loanRows,
          (r) => _guarded(r, 'IF(B$r>0,F$r/B$r*100,0)')),
    ];
  }

  // =====================================================================
  // Template 2026.7.0: loan installment instead of interest rate
  // =====================================================================

  /// Formats the Loans Installment column (C) as currency; it held a
  /// percent before.
  List<sheets.Request> loanInstallmentRequests(sheets.Spreadsheet meta) {
    final loansId = (meta.sheets ?? <sheets.Sheet>[])
        .firstWhere((s) => s.properties?.title == SheetSchema.loans)
        .properties!
        .sheetId!;
    return [
      _cellFormat(
        _range(loansId, r1: 2, r2: loanRows + 1, c1: 2, c2: 2),
        numberPattern: _pattern(CellFormat.currency),
      ),
    ];
  }

  /// Header and formulas of the Loans installment columns. Clears the old
  /// interest rates in C, which would otherwise be read as installments.
  /// Repeatable: everything is rewritten each time.
  List<sheets.ValueRange> loanInstallmentValues() => [
        sheets.ValueRange(
          range: "'${SheetSchema.loans}'!C1:C${loanRows + 1}",
          values: [
            [SheetSchema.loansTable.columns[2].header],
            for (var r = 0; r < loanRows; r++) [''],
          ],
        ),
        _formulaColumn(SheetSchema.loans, 4, loanRows, _loanMonthsLeft),
        _formulaColumn(SheetSchema.loans, 7, loanRows, _loanPayment),
      ];

  // =====================================================================
  // Template 2026.8.0: loans with principal and interest
  // =====================================================================

  /// Formats the new Interest paid (J) and Interest rate % (K) columns and
  /// widens `Loans_Table` to A:K. Repeatable.
  List<sheets.Request> loanInterestRequests(sheets.Spreadsheet meta) {
    final loansProps = (meta.sheets ?? <sheets.Sheet>[])
        .firstWhere((s) => s.properties?.title == SheetSchema.loans)
        .properties!;
    final loansId = loansProps.sheetId!;
    final missingCols = 13 - (loansProps.gridProperties?.columnCount ?? 0);
    final named = (meta.namedRanges ?? <sheets.NamedRange>[]).firstWhere(
      (nr) => nr.name == SheetSchema.rangeLoansTable,
      orElse: sheets.NamedRange.new,
    );
    return [
      // Older sheets have a narrower grid (e.g. 11 columns): formatting L
      // would exceed the grid limits.
      if (missingCols > 0)
        sheets.Request(
          appendDimension: sheets.AppendDimensionRequest(
            sheetId: loansId,
            dimension: 'COLUMNS',
            length: missingCols,
          ),
        ),
      _cellFormat(
        _range(loansId, r1: 2, r2: loanRows + 1, c1: 9, c2: 9),
        numberPattern: _pattern(CellFormat.currency),
      ),
      _cellFormat(
        _range(loansId, r1: 2, r2: loanRows + 1, c1: 10, c2: 10),
        numberPattern: _pattern(CellFormat.percent),
      ),
      _cellFormat(
        _range(loansId, r1: 2, r2: loanRows + 1, c1: 11, c2: 11),
        numberPattern: _pattern(CellFormat.integer),
      ),
      _cellFormat(
        _range(loansId, r1: 2, r2: loanRows + 1, c1: 12, c2: 12),
        numberPattern: _pattern(CellFormat.date),
      ),
      if (named.namedRangeId != null &&
          named.range != null &&
          (named.range!.endColumnIndex ?? 0) < 13)
        sheets.Request(
          updateNamedRange: sheets.UpdateNamedRangeRequest(
            namedRange: sheets.NamedRange(
              namedRangeId: named.namedRangeId,
              name: SheetSchema.rangeLoansTable,
              range: sheets.GridRange(
                sheetId: named.range!.sheetId,
                startRowIndex: named.range!.startRowIndex,
                endRowIndex: named.range!.endRowIndex,
                startColumnIndex: 0,
                endColumnIndex: 13,
              ),
            ),
            fields: 'range',
          ),
        ),
    ];
  }

  /// Renames F (Total Paid → Principal paid; its values stay), adds the
  /// J/K/L headers. (Months Left (E), which uses the term in L, is rewritten
  /// by the 2026.7.0 step that runs before.)
  List<sheets.ValueRange> loanInterestValues() => [
        sheets.ValueRange(
          range: "'${SheetSchema.loans}'!L1:M1",
          values: [
            [
              SheetSchema.loansTable.columns[11].header,
              SheetSchema.loansTable.columns[12].header,
            ],
          ],
        ),
        sheets.ValueRange(
          range: "'${SheetSchema.loans}'!F1",
          values: [
            [SheetSchema.loansTable.columns[5].header],
          ],
        ),
        sheets.ValueRange(
          range: "'${SheetSchema.loans}'!J1:K1",
          values: [
            [
              SheetSchema.loansTable.columns[9].header,
              SheetSchema.loansTable.columns[10].header,
            ],
          ],
        ),
      ];

  List<sheets.ValueRange> _portfolioValues() {
    const sheet = SheetSchema.portfolio;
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
      _portfolioTotalsValues(),
    ];
  }

  sheets.ValueRange _portfolioTotalsValues() => sheets.ValueRange(
        range: "'${SheetSchema.portfolio}'!J1:L2",
        values: const [
          ['Total Balance', 'Total Invested', 'Total Profit'],
          [
            '=SUM(E2:E${portfolioRows + 1})',
            '=SUM(F2:F${portfolioRows + 1})',
            '=J2-K2',
          ],
        ],
      );

  sheets.ValueRange _fixedTotalValues() => sheets.ValueRange(
        range: "'${SheetSchema.fixedExpenses}'!D1:D2",
        values: const [
          ['Total'],
          ['=SUM(B2:B${fixedExpenseRows + 1})'],
        ],
      );

  List<sheets.ValueRange> _performanceValues() {
    const nw = SheetSchema.netWorth;
    const budget = SheetSchema.budget;
    const budgetLast = budgetRows + 1;

    String plan(int r, String col) => _guarded(
        r,
        "IFERROR(INDEX('$budget'!\$$col\$2:\$$col\$$budgetLast,"
        "MATCH(\$A$r,'$budget'!\$A\$2:\$A\$$budgetLast,0)),\"\")");
    // Savings is a balance in Net Worth, so the monthly actual is the
    // month-over-month delta.
    String savingsDelta(int r) => r == 2
        ? _guarded(r, "'$nw'!C$r-${LiveMonth.openingSavings}")
        : _guarded(r, "'$nw'!C$r-'$nw'!C${r - 1}");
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
      _formulaColumn(SheetSchema.performance, 5, performanceRows, savingsDelta),
      _formulaColumn(SheetSchema.performance, 6, performanceRows,
          (r) => diff(r, 'F', 'E')),
      // Investments (net contributions, so price moves don't count)
      _formulaColumn(
          SheetSchema.performance, 7, performanceRows, (r) => plan(r, 'F')),
      _formulaColumn(SheetSchema.performance, 8, performanceRows,
          (r) => _guarded(r, LiveMonth.contributionsInMonth(r))),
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

  /// Projected Value of a plan year (column I). With the rebase checkbox on,
  /// a year starts from the previous year's Actual value when it is filled.
  String _projectedValue(int r) {
    const rate = 'POWER(1+F{r}/100,1/12)-1';
    final thisRate = rate.replaceAll('{r}', '$r');
    if (r == 2) return _guarded(r, 'FV($thisRate,12,-D$r,0,0)');
    final p = r - 1;
    return _guarded(
        r,
        'FV($thisRate,12,-D$r,'
        '-IF(AND(${SheetSchema.rangeSettingsProjectionRebase}=TRUE,'
        'ISNUMBER(N$p)),N$p,I$p),0)');
  }

  // =====================================================================
  // Template 2026.13.0: projection rebase
  // =====================================================================

  /// Adds (or repoints) `Settings_ProjectionRebase` (Settings E5) with a
  /// checkbox. Repeatable.
  List<sheets.Request> projectionRebaseRequests(sheets.Spreadsheet meta) {
    final settingsId = (meta.sheets ?? <sheets.Sheet>[])
        .firstWhere((s) => s.properties?.title == SheetSchema.settings)
        .properties!
        .sheetId!;
    final existing = (meta.namedRanges ?? <sheets.NamedRange>[]).firstWhere(
      (nr) => nr.name == SheetSchema.rangeSettingsProjectionRebase,
      orElse: sheets.NamedRange.new,
    );
    final range = _range(settingsId, r1: 5, r2: 5, c1: 4, c2: 4);
    return [
      sheets.Request(
        addNamedRange: existing.namedRangeId == null
            ? sheets.AddNamedRangeRequest(
                namedRange: sheets.NamedRange(
                  name: SheetSchema.rangeSettingsProjectionRebase,
                  range: range,
                ),
              )
            : null,
        updateNamedRange: existing.namedRangeId != null
            ? sheets.UpdateNamedRangeRequest(
                namedRange: sheets.NamedRange(
                  namedRangeId: existing.namedRangeId,
                  name: SheetSchema.rangeSettingsProjectionRebase,
                  range: range,
                ),
                fields: 'range',
              )
            : null,
      ),
      _projectionRebaseCheckbox(settingsId),
    ];
  }

  sheets.Request _projectionRebaseCheckbox(int settingsId) => sheets.Request(
        setDataValidation: sheets.SetDataValidationRequest(
          range: _range(settingsId, r1: 5, r2: 5, c1: 4, c2: 4),
          rule: sheets.DataValidationRule(
            condition: sheets.BooleanCondition(type: 'BOOLEAN'),
          ),
        ),
      );

  /// The label and the checkbox value (off). Written only when the name
  /// didn't exist yet, so a repeated upgrade keeps the user's choice.
  List<sheets.ValueRange> projectionRebaseSettingValues() => [
        sheets.ValueRange(
          range: "'${SheetSchema.settings}'!D5:E5",
          values: const [
            ['Projection from actuals', false],
          ],
        ),
      ];

  /// The Projected Value column with the rebase formula. Repeatable.
  List<sheets.ValueRange> projectionRebaseValues() => [
        _formulaColumn(
            SheetSchema.projection, 8, projectionRows, _projectedValue),
      ];

  List<sheets.ValueRange> _projectionValues() {
    return [
      _formulaColumn(SheetSchema.projection, 4, projectionRows,
          (r) => _guarded(r, 'D$r*12')),
      _formulaColumn(SheetSchema.projection, 7, projectionRows,
          (r) => r == 2 ? _guarded(r, 'E$r') : _guarded(r, 'H${r - 1}+E$r')),
      // Monthly-contribution FV (see the schema comment on this column).
      _formulaColumn(
          SheetSchema.projection, 8, projectionRows, _projectedValue),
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
      sheets.ValueRange(range: "'$sheet'!D4:E4", values: const [
        ['Opening savings', 0],
      ]),
      ...projectionRebaseSettingValues(),
      sheets.ValueRange(range: "'$sheet'!D6", values: [
        ['Fixed categories'],
        for (final cat in defaultFixedCategories) [cat],
      ]),
    ];
  }

  /// Only for the in-place upgrade of older sheets, which hand the income
  /// over to the Incomes table through this cell (template 2026.11.0).
  List<sheets.ValueRange> _legacyIncomeLabels() => [
        sheets.ValueRange(
          range: "'${SheetSchema.settings}'!D3:D4",
          values: const [
            ['Monthly income'],
            ['Opening savings'],
          ],
        ),
      ];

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

  // Dashboard layout (adapts finwise_sheets_redesign_blueprint.html to Sheets,
  // zones A–E). All values are formulas; the sheet is protected and view-only.
  // 1-based row anchors shared by _dashboardValues, _dashboardCardFormats,
  // _dashboardConditionalFormats and _chartRequests — keep all four in sync.
  //
  //  Zone A · net worth hero + this-month / income cards   rows 4–7
  //  Zone B · key metrics MoM/YoY table + loan alert        rows 9–16
  //  Zone C · 6 sparklines + a 3-chart trend band           rows 18–32
  //  Zone D · spending category chart + goals + YTD          rows 33–43
  //  Zone E · projection chart + FV scenario table           rows 45–51
  static const int _dashCardLabelRow = 4; // card labels
  static const int _dashCardValueRow = 5; // card big values
  static const int _dashKpiHeaderRow = 10; // metric comparison header
  static const int _dashKpiFirstRow = 11; // Portfolio value
  static const int _dashKpiLastRow = 15; // Net worth
  static const int _dashAlertRow = 16; // loan-health banner
  static const int _dashSparkLabelRow = 19;
  static const int _dashSparkStatusRow = 21;
  static const int _dashTrendChartRow = 24; // 3-chart band anchor (0-based -1)
  static const int _dashGoalsFirstRow = 35;
  static const int _dashSpendChartRow = 34; // category chart anchor
  static const int _dashYtdHeaderRow = 38;
  static const int _dashYtdFirstRow = 39;
  static const int _dashYtdLastRow = 42;
  static const int _dashScenHeaderRow = 46;
  static const int _dashProjChartRow = 46; // projection chart anchor
  static const int _dashScenFirstRow = 47;
  static const int _dashScenLastRow = 49;
  static const int _dashNoteRow = 50;

  List<sheets.ValueRange> _dashboardValues() {
    const nw = SheetSchema.netWorth;
    const budget = SheetSchema.budget;
    const pf = SheetSchema.portfolio;
    const loans = SheetSchema.loans;
    const goals = SheetSchema.goals;
    const proj = SheetSchema.projection;
    const sp = SheetSchema.spendingLog;
    const nwLast = netWorthRows + 1;
    const budgetLast = budgetRows + 1;
    const loanLast = loanRows + 1;
    const goalLast = goalRows + 1;

    // Latest-entry row index = last row of the first contiguous block of
    // Periods, exactly how the app reads the sheet (it stops at the first
    // blank Period). INDEX on this count is gap-proof and always agrees with
    // the app — unlike the old LOOKUP(2,1/…) binary search.
    const nwCount = "IFERROR(MATCH(\"\",'$nw'!\$A\$2:\$A\$$nwLast&\"\",0)-1,"
        "COUNTA('$nw'!\$A\$2:\$A\$$nwLast))";
    const bdgCount =
        "IFERROR(MATCH(\"\",'$budget'!\$A\$2:\$A\$$budgetLast&\"\",0)-1,"
        "COUNTA('$budget'!\$A\$2:\$A\$$budgetLast))";

    // INDEX into a sheet column at an absolute row count (caller supplies the
    // offset, e.g. "$nwCount-12" for the same-month-last-year cell).
    String at(String sheet, String col, int last, String count) =>
        "INDEX('$sheet'!\$$col\$2:\$$col\$$last,$count)";
    // Net Worth / Budget columns at the latest month.
    String nL(String col) => at(nw, col, nwLast, nwCount);
    String bL(String col) => at(budget, col, budgetLast, bdgCount);

    const loansOut = "SUM('$loans'!\$G\$2:\$G\$$loanLast)";
    const loansPay = "SUM('$loans'!\$H\$2:\$H\$$loanLast)";

    // ---- Zone A: hero + this-month + income cards ----
    final hero = "=IFERROR(${nL('H')},0)";
    const lastH = "INDEX('$nw'!\$H\$2:\$H\$$nwLast,$nwCount)";
    const prevH = "INDEX('$nw'!\$H\$2:\$H\$$nwLast,$nwCount-1)";
    const delta = "($lastH-$prevH)";
    const deltaLine = '=IFERROR(IF($delta>=0,"▲ ","▼ ")'
        '&TEXT($delta,"+#,##0 €;-#,##0 €")&" this month · "'
        '&TEXT($delta/$prevH,"+0.0%;-0.0%"),"new")';

    final varBudget = "IFERROR(${bL('J')},0)"; // variable budget this month
    const spent = "'$sp'!\$F\$2"; // variable spend so far this month
    final thisMonthOf = '="of "&TEXT($varBudget,"#,##0 €")&" budget"';
    final thisMonthUse = '=IFERROR(TEXT($spent/($varBudget),"0%"),"0%")'
        '&" used · "&TEXT(EOMONTH(TODAY(),0)-TODAY(),"0")&" days left"';
    final income = "IFERROR(${bL('B')},0)";
    final savAmt = "(IFERROR(${bL('D')},0)+IFERROR(${bL('F')},0))";
    final incomeSaveLine = '="Saving "&TEXT($savAmt,"#,##0 €")&" ("'
        '&IFERROR(TEXT($savAmt/($income),"0%"),"0%")&")"';

    // ---- Zone B: metric comparison (this / last month / same month last yr).
    // The muted last-month & last-year cells combine the value with a Δ arrow.
    // pct metrics show a pp delta; currency metrics a % delta. A blank/missing
    // comparison (fewer than N months of history) renders as "—".
    String combo(String other, String now, {bool pct = false}) {
      final valTxt = pct ? 'TEXT($other,"0.0")&"%"' : 'TEXT($other,"#,##0 €")';
      final deltaTxt = pct
          ? 'TEXT($now-$other,"+0.0;-0.0")&"pp"'
          : 'TEXT(($now-$other)/$other,"+0.0%;-0.0%")';
      return '=IFERROR(IF(N($other)=0,"—",$valTxt&"   "'
          '&IF($now>=$other,"▲","▼")&" "&$deltaTxt),"—")';
    }

    List<Object> kpiRow(String label, String now,
        {String? last, String? lastYr, bool pct = false}) {
      return [
        label,
        '',
        "=IFERROR($now,0)",
        last == null ? '="—"' : combo(last, now, pct: pct),
        lastYr == null ? '="—"' : combo(lastYr, now, pct: pct),
        '',
      ];
    }

    // Savings rate = Savings% + Investments% from Budget (whole numbers).
    String srate(String count) =>
        "(${at(budget, 'C', budgetLast, count)}+${at(budget, 'E', budgetLast, count)})";
    // Total spending = Fixed + Variable from Net Worth.
    String spendTot(String count) =>
        "(${at(nw, 'F', nwLast, count)}+${at(nw, 'G', nwLast, count)})";

    final kpiPortfolio = kpiRow('Portfolio value', nL('D'),
        last: at(nw, 'D', nwLast, '$nwCount-1'),
        lastYr: at(nw, 'D', nwLast, '$nwCount-12'));
    final kpiSavings = kpiRow('Savings rate', srate(bdgCount),
        last: srate('$bdgCount-1'), lastYr: srate('$bdgCount-12'), pct: true);
    final kpiSpend = kpiRow('Total spending', spendTot(nwCount),
        last: spendTot('$nwCount-1'), lastYr: spendTot('$nwCount-12'));
    // Loan outstanding has no monthly history in the schema → current only.
    final kpiLoan = kpiRow('Loan outstanding', loansOut);
    final kpiNet = kpiRow('Net worth', nL('H'),
        last: at(nw, 'H', nwLast, '$nwCount-1'),
        lastYr: at(nw, 'H', nwLast, '$nwCount-12'));

    const alert = '=IF($loansOut<=0,"",'
        'IF($loansPay<=0,'
        '"⚠ Loan health: add a monthly payment to project payoff.",'
        '"⚠ Loan health: at current pace, full repayment is ~"'
        '&TEXT(IFERROR($loansOut/($loansPay*12),0),"0.0")'
        '&" years away — consider paying more each month."))';

    // ---- Zone C: 6 single-column sparklines over the last 6 Net Worth rows.
    String win(String col, int n) =>
        "OFFSET('$nw'!\$$col\$1,MAX(1,$nwCount-${n - 1}),0,MIN($n,$nwCount),1)";
    String sparkF(String col, String hex) => '=SPARKLINE(${win(col, 6)},'
        '{"charttype","line";"linewidth",2;"color","#$hex"})';
    String trend(String col, {bool lowerBetter = false}) {
      final latest = at(nw, col, nwLast, nwCount);
      final avg = 'AVERAGE(${win(col, 3)})';
      final up = lowerBetter ? '"▲ up"' : '"▲ rising"';
      final down = lowerBetter ? '"▼ down ✓"' : '"▼ falling"';
      return '=IFERROR(IF($latest>$avg*1.02,$up,'
          'IF($latest<$avg*0.98,$down,"→ stable")),"")';
    }

    // ---- Zone D: goals (top 3) + YTD summary.
    String gi(String col, int i) =>
        "INDEX('$goals'!\$$col\$2:\$$col\$$goalLast,$i)";
    List<Object> goalRow(int i) {
      final name = gi('A', i);
      final prog = "MIN(100,IFERROR(${gi('H', i)},0))"; // progress %
      final filled = 'ROUND($prog/100*10,0)';
      return [
        '',
        '',
        '',
        '=IFERROR($name,"")',
        '=IF(IFERROR($name,"")="","",REPT("█",$filled)&REPT("░",10-$filled))',
        '=IF(IFERROR($name,"")="","",TEXT($prog/100,"0%")&"  "'
            '&TEXT(IFERROR(${gi('F', i)},0),"#,##0 €")&" / "'
            '&TEXT(IFERROR(${gi('B', i)},0),"#,##0 €"))',
      ];
    }

    // YTD over Net Worth flows, matched by the year of the Period date.
    String mask(String yr) =>
        "(TEXT('$nw'!\$A\$2:\$A\$$nwLast,\"yyyy\")=TEXT($yr,\"0\"))";
    String ytd(String colExpr, String yr) =>
        "SUMPRODUCT(${mask(yr)}*($colExpr))";
    const incCol = "'$nw'!\$B\$2:\$B\$$nwLast";
    const spendCol = "('$nw'!\$F\$2:\$F\$$nwLast+'$nw'!\$G\$2:\$G\$$nwLast)";
    const saveCol =
        "('$nw'!\$B\$2:\$B\$$nwLast-'$nw'!\$F\$2:\$F\$$nwLast-'$nw'!\$G\$2:\$G\$$nwLast)";
    String rate(String yr) =>
        "IFERROR(${ytd(saveCol, yr)}/${ytd(incCol, yr)}*100,0)";
    const yThis = "YEAR(TODAY())";
    const yLast = "YEAR(TODAY())-1";
    List<Object> ytdRow(String label, String colExpr, {bool pct = false}) {
      final now = pct ? rate(yThis) : ytd(colExpr, yThis);
      final prev = pct ? rate(yLast) : ytd(colExpr, yLast);
      return [
        '',
        '',
        '',
        label,
        "=IFERROR($now,0)",
        combo(prev, now, pct: pct)
      ];
    }

    // ---- Zone E: FV scenarios from current portfolio + Projection plan.
    const pv = "'$pf'!\$J\$2"; // current portfolio value (present value)
    final pmt = "MAX(IFERROR(${bL('F')},0),'$proj'!\$D\$2)"; // monthly invest
    const baseRate = "IF('$proj'!\$F\$2>0,'$proj'!\$F\$2,7)"; // annual return %
    String scn(num adj, int years) =>
        "=FV(($baseRate+($adj))/100,$years,-($pmt)*12,-($pv))";
    final assume = '="Assumptions: "&TEXT($pmt,"#,##0 €")&"/mo · "'
        '&TEXT($baseRate,"0.0")&"% return · start "'
        '&TEXT($pv,"#,##0 €")&"   (edit in the Projection sheet)"';

    // A1:F51 grid. Empty strings leave cells blank; rows reserved for the
    // overlay charts (24–32 trends, 34–43 spending, 46–55 projection) stay
    // blank under those columns.
    final blank = ['', '', '', '', '', ''];
    List<Object> r6(
            [Object a = '',
            Object b = '',
            Object c = '',
            Object d = '',
            Object e = '',
            Object f = '']) =>
        [a, b, c, d, e, f];

    final grid = <List<Object>>[
      // Zone A
      r6('FinWise', '', '', '', '', '="Updated "&TEXT(TODAY(),"d mmm yyyy")'),
      r6(_dashboardStatusFormula()),
      List.of(blank),
      r6('NET WORTH', '', 'THIS MONTH', '', 'MONTHLY INCOME'),
      r6(hero, '', "=$spent", '', "=$income"),
      r6(deltaLine, '', thisMonthOf, '', 'After tax · base'),
      r6('Savings + Portfolio + Assets', '', thisMonthUse, '', incomeSaveLine),
      List.of(blank),
      // Zone B
      r6('KEY METRICS — THIS MONTH · LAST MONTH · SAME MONTH LAST YEAR'),
      r6('Metric', '', 'This month', 'Last month', 'Same month last year'),
      kpiPortfolio,
      kpiSavings,
      kpiSpend,
      kpiLoan,
      kpiNet,
      r6(alert),
      List.of(blank),
      // Zone C
      r6('TRENDS — LAST 6 MONTHS'),
      r6('Net Worth', 'Portfolio', 'Savings', 'Assets', 'Spending', 'Income'),
      r6(sparkF('H', '38761D'), sparkF('D', '4ECDC4'), sparkF('C', '4A9FFF'),
          sparkF('E', 'FF8C42'), sparkF('G', 'CC4125'), sparkF('B', '2ECC71')),
      r6(trend('H'), trend('D'), trend('C'), trend('E'),
          trend('G', lowerBetter: true), trend('B')),
      List.of(blank),
      r6('12-MONTH CHARTS — NET WORTH · COMPOSITION · SPEND vs BUDGET'),
      // 24–32 reserved for the 3-chart band.
      for (var i = 0; i < 9; i++) List.of(blank),
      // Zone D
      r6('SPENDING & GOALS'),
      r6('', '', '', 'GOALS'),
      goalRow(1),
      goalRow(2),
      goalRow(3),
      r6('', '', '', 'YEAR TO DATE', '=TEXT(YEAR(TODAY()),"0")',
          '="vs "&TEXT(YEAR(TODAY())-1,"0")'),
      ytdRow('Income', incCol),
      ytdRow('Spending', spendCol),
      ytdRow('Net saved', saveCol),
      ytdRow('Savings rate', '', pct: true),
      List.of(blank), // 43
      List.of(blank), // 44
      // Zone E
      r6('LONG-TERM PROJECTION — PLAN vs ACTUAL'),
      r6('', '', '', 'Scenario', '="In "&TEXT(YEAR(TODAY())+10,"0")',
          '="In "&TEXT(YEAR(TODAY())+25,"0")'),
      r6('', '', '', 'Conservative', scn(-2, 10), scn(-2, 25)),
      r6('', '', '', 'Current pace', scn(0, 10), scn(0, 25)),
      r6('', '', '', 'Optimistic', scn(3, 10), scn(3, 25)),
      r6('', '', '', assume),
    ];

    return [
      sheets.ValueRange(
        range: "'${SheetSchema.dashboard}'!A1:F${grid.length}",
        values: grid,
      ),
    ];
  }

  /// Dashboard styling for the blueprint layout (zones A–E). Cells match
  /// [_dashboardValues]. No merges (keeps the rebuild idempotent — overflow
  /// from a populated cell into its empty neighbour fakes the wide spans).
  List<sheets.Request> _dashboardCardFormats(int dashboardId) {
    const curr = '#,##0" €"'; // compact, no decimals on the cover
    final pct = _pattern(CellFormat.percent)!;
    final cardFill = _hex('F1F5F9');
    final secFill = _hex('E8F0EE');
    final label = _hex('64748B');
    final teal = _hex('0F9D58');
    sheets.GridRange r(int r1, int r2, int c1, int c2) =>
        _range(dashboardId, r1: r1, r2: r2, c1: c1, c2: c2);

    // Section-label rows get a muted band; keep them in sync with the grid.
    final sectionRows = [9, 18, 23, 33, 45];

    final reqs = <sheets.Request>[
      // Zone A — brand, status, 3 cards.
      _cellFormat(r(1, 1, 0, 5), fg: _ink, bold: true, fontSize: 22),
      _cellFormat(r(1, 1, 5, 5), fg: label, fontSize: 10, align: 'RIGHT'),
      _cellFormat(r(2, 2, 0, 5), fontSize: 12),
      _cellFormat(r(_dashCardLabelRow, _dashCardLabelRow + 3, 0, 5),
          bg: cardFill),
      // Card labels (row 4) and big values (row 5).
      _cellFormat(r(_dashCardLabelRow, _dashCardLabelRow, 0, 5),
          fg: label, bold: true, fontSize: 10),
      _cellFormat(r(_dashCardValueRow, _dashCardValueRow, 0, 0),
          fg: _ink, bold: true, fontSize: 26, numberPattern: curr),
      _cellFormat(r(_dashCardValueRow, _dashCardValueRow, 2, 2),
          fg: _ink, bold: true, fontSize: 18, numberPattern: curr),
      _cellFormat(r(_dashCardValueRow, _dashCardValueRow, 4, 4),
          fg: _ink, bold: true, fontSize: 18, numberPattern: curr),
      _cellFormat(r(6, 6, 0, 0), fg: teal, fontSize: 12),
      _cellFormat(r(6, 7, 2, 2), fg: label, fontSize: 11),
      _cellFormat(r(6, 6, 4, 4), fg: label, fontSize: 11),
      _cellFormat(r(7, 7, 0, 0), fg: label, fontSize: 10),
      _cellFormat(r(7, 7, 4, 4), fg: teal, fontSize: 11),

      // Zone B — comparison table.
      _cellFormat(r(_dashKpiHeaderRow, _dashKpiHeaderRow, 0, 5),
          bg: cardFill, fg: _ink, bold: true, fontSize: 10),
      _cellFormat(r(_dashKpiHeaderRow, _dashKpiHeaderRow, 2, 5),
          align: 'RIGHT'),
      _cellFormat(r(_dashKpiFirstRow, _dashKpiLastRow, 0, 0),
          fg: _ink, fontSize: 11),
      // "This month" column: bold numbers, right-aligned.
      _cellFormat(r(_dashKpiFirstRow, _dashKpiLastRow, 2, 2),
          fg: _ink, bold: true, align: 'RIGHT', numberPattern: curr),
      _cellFormat(r(_dashKpiFirstRow + 1, _dashKpiFirstRow + 1, 2, 2),
          numberPattern: pct), // savings rate row is a %
      _cellFormat(r(_dashKpiFirstRow, _dashKpiLastRow, 3, 4),
          fg: label, fontSize: 11, align: 'RIGHT'),
      _bordersAll(r(_dashKpiHeaderRow, _dashKpiLastRow, 0, 5)),
      // Loan-health alert banner (coloured by _dashboardConditionalFormats).
      _cellFormat(r(_dashAlertRow, _dashAlertRow, 0, 5), fontSize: 11),

      // Zone C — sparklines.
      _cellFormat(r(_dashSparkLabelRow, _dashSparkLabelRow, 0, 5),
          fg: label, bold: true, fontSize: 10),
      _cellFormat(r(_dashSparkStatusRow, _dashSparkStatusRow, 0, 5),
          fg: label, fontSize: 10),

      // Zone D — goals + YTD (right half, cols D–F).
      _cellFormat(r(_dashSpendChartRow, _dashSpendChartRow, 3, 3),
          fg: _ink, bold: true, fontSize: 11),
      _cellFormat(r(_dashGoalsFirstRow, _dashGoalsFirstRow + 2, 3, 3),
          fg: _ink, fontSize: 11),
      _cellFormat(r(_dashGoalsFirstRow, _dashGoalsFirstRow + 2, 4, 4),
          fg: teal, fontSize: 11),
      _cellFormat(r(_dashGoalsFirstRow, _dashGoalsFirstRow + 2, 5, 5),
          fg: label, fontSize: 10),
      _cellFormat(r(_dashYtdHeaderRow, _dashYtdHeaderRow, 3, 5),
          fg: _ink, bold: true, fontSize: 10),
      _cellFormat(r(_dashYtdHeaderRow, _dashYtdLastRow, 4, 5), align: 'RIGHT'),
      _cellFormat(r(_dashYtdFirstRow, _dashYtdLastRow, 3, 3), fontSize: 11),
      _cellFormat(r(_dashYtdFirstRow, _dashYtdLastRow, 4, 4),
          fg: _ink, bold: true, numberPattern: curr),
      _cellFormat(r(_dashYtdLastRow, _dashYtdLastRow, 4, 4),
          numberPattern: pct),
      _cellFormat(r(_dashYtdFirstRow, _dashYtdLastRow, 5, 5), fg: label),
      _bordersAll(r(_dashYtdHeaderRow, _dashYtdLastRow, 3, 5)),

      // Zone E — scenarios (right half, cols D–F).
      _cellFormat(r(_dashScenHeaderRow, _dashScenHeaderRow, 3, 5),
          bg: cardFill, fg: _ink, bold: true, fontSize: 10),
      _cellFormat(r(_dashScenHeaderRow, _dashScenLastRow, 4, 5),
          align: 'RIGHT'),
      _cellFormat(r(_dashScenFirstRow, _dashScenLastRow, 3, 3), fontSize: 11),
      _cellFormat(r(_dashScenFirstRow, _dashScenLastRow, 4, 5),
          numberPattern: curr),
      _cellFormat(r(_dashScenFirstRow + 1, _dashScenFirstRow + 1, 3, 5),
          fg: _ink, bold: true), // bold the "Current pace" row
      _cellFormat(r(_dashNoteRow, _dashNoteRow, 3, 5), fg: label, fontSize: 10),
      _bordersAll(r(_dashScenHeaderRow, _dashScenLastRow, 3, 5)),
    ];

    // Section-label bands.
    for (final row in sectionRows) {
      reqs.add(_cellFormat(r(row, row, 0, 5),
          bg: secFill, fg: _mintDark, bold: true, fontSize: 10));
    }

    // Column widths: a slightly wider label column, then even cards.
    void width(int col, int px) => reqs.add(sheets.Request(
          updateDimensionProperties: sheets.UpdateDimensionPropertiesRequest(
            range: sheets.DimensionRange(
              sheetId: dashboardId,
              dimension: 'COLUMNS',
              startIndex: col,
              endIndex: col + 1,
            ),
            properties: sheets.DimensionProperties(pixelSize: px),
            fields: 'pixelSize',
          ),
        ));
    width(0, 150);
    for (var c = 1; c < 6; c++) {
      width(c, 124);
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
        '2. In Incomes, list your income sources, then in Budget choose how to '
            'split it (savings / investments %).'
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
        'Incomes — your income sources. A row without a date repeats every '
            'month; a dated row counts once, in its month.'
      ],
      [
        'Fixed Expenses — recurring monthly costs (rent, phone…). Loan '
            'payments and goal savings are pulled in automatically.'
      ],
      ['Spending Log — every variable expense, one row each.'],
      [
        'Goals — what you\'re saving for; required monthly saving is '
            'computed.'
      ],
      [
        'Assets — what you own (a flat, a car); link a loan and net worth '
            'counts only the part you have paid off.'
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

    // Cells (see _dashboardValues): savings-rate "this month" is the 2nd KPI
    // row, col C; loan outstanding is the 4th row, col C; loan-health banner
    // spans the alert row.
    const srRow = _dashKpiFirstRow + 1; // Savings rate
    const loanRow = _dashKpiFirstRow + 3; // Loan outstanding
    return [
      // Savings rate: green if >=20%, amber below.
      boolRule(_range(d, r1: srRow, r2: srRow, c1: 2, c2: 2),
          'NUMBER_GREATER_THAN_EQ', const ['20'],
          bg: greenBg, fg: _green),
      boolRule(_range(d, r1: srRow, r2: srRow, c1: 2, c2: 2), 'NUMBER_LESS',
          const ['20'],
          bg: _hex('FFF3D6')),
      // Loan outstanding "this month": red text when there's any debt.
      boolRule(_range(d, r1: loanRow, r2: loanRow, c1: 2, c2: 2),
          'NUMBER_GREATER', const ['0'],
          fg: _red),
      // Debt-alert banner lights up red only when there's a warning.
      boolRule(_range(d, r1: _dashAlertRow, r2: _dashAlertRow, c1: 0, c2: 5),
          'NOT_BLANK', const [],
          bg: redBg, fg: _red),
    ];
  }

  // =====================================================================
  // Dashboard charts
  // =====================================================================

  /// One-off: rebuild the redesigned Dashboard (zones A–E: hero, KPI
  /// comparison, sparklines, goals/YTD, projection scenarios) plus its
  /// embedded charts and the spending-breakdown helper block on the ACTIVE
  /// spreadsheet — for sheets generated or migrated before the redesign.
  /// Idempotent for charts (it deletes existing ones first); the value/format
  /// writes overwrite in place.
  Future<bool> addDashboardChartsToActiveSheet() async {
    final client = await _authService.getAuthenticatedClient();
    if (client == null) return false;
    final spreadsheetId = await SheetsClient().activeSpreadsheetId();
    if (spreadsheetId == null) return false;
    final api = sheets.SheetsApi(client);

    final meta = await api.spreadsheets.get(
      spreadsheetId,
      $fields: 'sheets(properties(sheetId,title,'
          'gridProperties(rowCount,columnCount)),charts(chartId))',
    );
    final ids = <String, int>{
      for (final s in meta.sheets ?? <sheets.Sheet>[])
        if (s.properties?.title != null && s.properties?.sheetId != null)
          s.properties!.title!: s.properties!.sheetId!,
    };
    const needed = [
      SheetSchema.dashboard,
      SheetSchema.netWorth,
      SheetSchema.budget,
      SheetSchema.spendingLog,
      SheetSchema.goals,
      SheetSchema.portfolio,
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

    // Grow the grid where older sheets are too small for the redesign:
    // the Spending Log helper block needs columns H/I, and the taller
    // Dashboard layout needs ~70 rows.
    final growth = <sheets.Request>[];
    final logSheet = (meta.sheets ?? <sheets.Sheet>[])
        .firstWhere((s) => s.properties?.title == SheetSchema.spendingLog);
    final logCols = logSheet.properties?.gridProperties?.columnCount ?? 0;
    if (logCols < 9) {
      growth.add(sheets.Request(
        appendDimension: sheets.AppendDimensionRequest(
          sheetId: ids[SheetSchema.spendingLog],
          dimension: 'COLUMNS',
          length: 9 - logCols,
        ),
      ));
    }
    const dashRowsNeeded = 70;
    final dashRows = dashSheet.properties?.gridProperties?.rowCount ?? 0;
    if (dashRows < dashRowsNeeded) {
      growth.add(sheets.Request(
        appendDimension: sheets.AppendDimensionRequest(
          sheetId: ids[SheetSchema.dashboard],
          dimension: 'ROWS',
          length: dashRowsNeeded - dashRows,
        ),
      ));
    }
    if (growth.isNotEmpty) {
      await api.spreadsheets.batchUpdate(
        sheets.BatchUpdateSpreadsheetRequest(requests: growth),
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

  /// In-place upgrade of an ALREADY-v2026.3 sheet to the contributions model
  /// (template 2026.4.0): adds the Contributions ledger sheet + named range,
  /// widens Fixed Expenses to include the Description column, and switches
  /// Portfolio Units/Invested to SUMIF-over-the-ledger formulas. Seeds the
  /// ledger from the sheet's existing per-holding Units/Invested (spread over
  /// prior months) so nothing zeroes out. Idempotent: if Contributions already
  /// exists it re-asserts the formulas/header without re-seeding. Seeded
  /// entries are dated before [seedBefore] (default: the current month), so
  /// estimates never count as money invested in the open month.
  Future<bool> upgradeActiveSheetToContributions({DateTime? seedBefore}) async {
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

      final now = seedBefore ?? DateTime.now();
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
    const c = SheetSchema.contributions;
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

  // =====================================================================
  // In-place upgrade to template 2026.6 (see SheetUpgradeService)
  // =====================================================================

  /// Grid growth, named ranges, formats and validation. Existing data cells
  /// are not touched.
  List<sheets.Request> upgradeRequests(sheets.Spreadsheet meta) {
    final props = <String, sheets.SheetProperties>{
      for (final s in meta.sheets ?? <sheets.Sheet>[])
        if (s.properties?.title != null) s.properties!.title!: s.properties!,
    };
    final ids = {for (final e in props.entries) e.key: e.value.sheetId!};
    final existing = {
      for (final nr in meta.namedRanges ?? <sheets.NamedRange>[])
        if (nr.name != null) nr.name!: nr,
    };
    final requests = <sheets.Request>[];

    void grow(String title, {int rows = 0, int cols = 0}) {
      final grid = props[title]!.gridProperties;
      void append(String dimension, int missing) {
        if (missing <= 0) return;
        requests.add(sheets.Request(
          appendDimension: sheets.AppendDimensionRequest(
            sheetId: ids[title],
            dimension: dimension,
            length: missing,
          ),
        ));
      }

      append('ROWS', rows - (grid?.rowCount ?? 0));
      append('COLUMNS', cols - (grid?.columnCount ?? 0));
    }

    grow(SheetSchema.netWorth, rows: netWorthRows + 10, cols: 10);
    grow(SheetSchema.settings, rows: 45, cols: 5);
    grow(SheetSchema.spendingLog, rows: spendingLogRows + 10, cols: 12);
    grow(SheetSchema.contributions, rows: contributionRows + 10, cols: 14);
    grow(SheetSchema.portfolio, rows: portfolioRows + 10, cols: 14);

    void name(String name, sheets.GridRange range) {
      final id = existing[name]?.namedRangeId;
      requests.add(id == null
          ? sheets.Request(
              addNamedRange: sheets.AddNamedRangeRequest(
                namedRange: sheets.NamedRange(name: name, range: range),
              ),
            )
          : sheets.Request(
              updateNamedRange: sheets.UpdateNamedRangeRequest(
                namedRange: sheets.NamedRange(
                    namedRangeId: id, name: name, range: range),
                fields: 'range',
              ),
            ));
    }

    void table(String title, TableSpec spec) => name(
          spec.namedRange,
          _range(ids[title]!,
              r1: 1,
              r2: 1 + _seedRows(title),
              c1: 0,
              c2: spec.columns.length - 1),
        );

    table(SheetSchema.netWorth, SheetSchema.netWorthTable);
    table(SheetSchema.spendingLog, SheetSchema.spendingLogTable);
    table(SheetSchema.contributions, SheetSchema.contributionsTable);
    final settingsId = ids[SheetSchema.settings]!;
    name(SheetSchema.rangeSettingsExpenseCategories,
        _range(settingsId, r1: 7, r2: 6 + categoryRows, c1: 0, c2: 0));
    name(SheetSchema.rangeSettingsFixedCategories,
        _range(settingsId, r1: 7, r2: 6 + categoryRows, c1: 3, c2: 3));
    name(SheetSchema.rangeSettingsMonthlyIncome,
        _range(settingsId, r1: 3, r2: 3, c1: 4, c2: 4));
    name(SheetSchema.rangeSettingsOpeningSavings,
        _range(settingsId, r1: 4, r2: 4, c1: 4, c2: 4));
    name(SheetSchema.rangeSettingsProjectionRebase,
        _range(settingsId, r1: 5, r2: 5, c1: 4, c2: 4));
    // Both can be lost when row 2 of their sheet is deleted.
    name(SheetSchema.rangeSpendingLogMonthTotal,
        _range(ids[SheetSchema.spendingLog]!, r1: 2, r2: 2, c1: 5, c2: 5));
    name(SheetSchema.rangePortfolioTotals,
        _range(ids[SheetSchema.portfolio]!, r1: 1, r2: 2, c1: 9, c2: 11));
    name(SheetSchema.rangeFixedExpensesTotal,
        _range(ids[SheetSchema.fixedExpenses]!, r1: 2, r2: 2, c1: 3, c2: 3));

    void format(String title, TableSpec spec, int col) =>
        requests.addAll(_columnFormats(ids[title]!, title, spec, col));

    format(SheetSchema.netWorth, SheetSchema.netWorthTable, 0);
    format(SheetSchema.netWorth, SheetSchema.netWorthTable, 8);
    format(SheetSchema.budget, SheetSchema.budgetTable, 0);
    format(SheetSchema.performance, SheetSchema.performanceTable, 0);
    for (final col in const [0, 5, 6, 7, 8, 9, 10, 11]) {
      format(SheetSchema.contributions, SheetSchema.contributionsTable, col);
    }
    requests.add(_cellFormat(_range(settingsId, r1: 3, r2: 4, c1: 4, c2: 4),
        numberPattern: _pattern(CellFormat.currency)));
    requests.add(_spendingCategoryValidation(ids[SheetSchema.spendingLog]!));
    return requests;
  }

  /// Header and data-row formats of one table column.
  List<sheets.Request> _columnFormats(
      int sheetId, String title, TableSpec spec, int col) {
    final column = spec.columns[col];
    final isFormula = column.role == CellRole.formula;
    final pattern = _pattern(column.format);
    return [
      _cellFormat(
        _range(sheetId, r1: 1, r2: 1, c1: col, c2: col),
        bg: _mint,
        fg: _white,
        bold: true,
      ),
      if (pattern != null || isFormula)
        _cellFormat(
          _range(sheetId, r1: 2, r2: 1 + _seedRows(title), c1: col, c2: col),
          bg: isFormula ? _mintFill : null,
          numberPattern: pattern,
          numberType: _numberType(column.format),
        ),
    ];
  }

  /// Red Type cells for sales in the Contributions ledger.
  sheets.Request _sellHighlight(int sheetId) => sheets.Request(
        addConditionalFormatRule: sheets.AddConditionalFormatRuleRequest(
          index: 0,
          rule: sheets.ConditionalFormatRule(
            ranges: [
              _range(sheetId, r1: 2, r2: contributionRows + 1, c1: 6, c2: 6),
            ],
            booleanRule: sheets.BooleanRule(
              condition: sheets.BooleanCondition(
                type: 'TEXT_EQ',
                values: [sheets.ConditionValue(userEnteredValue: 'SELL')],
              ),
              format: sheets.CellFormat(
                backgroundColor: _hex('F9DEDC'),
                textFormat:
                    sheets.TextFormat(foregroundColor: _red, bold: true),
              ),
            ),
          ),
        ),
      );

  static bool _isSellHighlight(sheets.ConditionalFormatRule rule) {
    final condition = rule.booleanRule?.condition;
    return condition?.type == 'TEXT_EQ' &&
        (condition?.values ?? const [])
            .any((v) => v.userEnteredValue == 'SELL');
  }

  /// Keeps the Contributions table whole. Restores it after rows were deleted
  /// in Google Sheets, which shrinks its named range (grid rows, the range,
  /// Type formulas and formats), and adds the red SELL highlight to sheets
  /// made before it existed. Values are not touched. True when the table is
  /// whole or was repaired.
  Future<bool> repairContributionsTable() async {
    repairError = null;
    SheetsClient().lastError = null;
    final ok = await _repairContributionsTable();
    if (!ok) repairError ??= SheetsClient().lastError ?? 'Unknown error';
    return ok;
  }

  /// Why the last [repairContributionsTable] failed; null when it didn't.
  String? repairError;

  Future<bool> _repairContributionsTable() async {
    const title = SheetSchema.contributions;
    const spec = SheetSchema.contributionsTable;
    final client = SheetsClient();
    final loc = await client.namedRange(spec.namedRange);
    if (loc == null) return false;

    final auth = await _authService.getAuthenticatedClient();
    final spreadsheetId = await client.activeSpreadsheetId();
    if (auth == null || spreadsheetId == null) return false;
    try {
      final meta = await sheets.SheetsApi(auth).spreadsheets.get(
            spreadsheetId,
            $fields: 'sheets(properties(sheetId,gridProperties(rowCount)),'
                'conditionalFormats(booleanRule(condition))),'
                'namedRanges(namedRangeId,name)',
          );
      final sheet = (meta.sheets ?? <sheets.Sheet>[])
          .firstWhere((s) => s.properties?.sheetId == loc.sheetId);
      final highlighted =
          (sheet.conditionalFormats ?? const []).any(_isSellHighlight);
      final whole = loc.dataRowCount >= contributionRows;
      final typeFormulas = _contributionsValues().single;
      if (whole) {
        // Clearing rows in Sheets also clears their Type formulas.
        final current = await sheets.SheetsApi(auth).spreadsheets.values.get(
            spreadsheetId, typeFormulas.range!,
            valueRenderOption: 'FORMULA');
        final rows = current.values ?? const [];
        final expected = typeFormulas.values!;
        var intact = rows.length == expected.length;
        for (var i = 0; intact && i < rows.length; i++) {
          intact = rows[i].isNotEmpty && rows[i][0] == expected[i][0];
        }
        if (intact && highlighted) return true;
        // Cleared rows lose their colors and number formats with the
        // formulas, so both come back together.
        final ok = await client.batchUpdate([
          if (!highlighted) _sellHighlight(loc.sheetId),
          if (!intact)
            for (var col = 0; col < spec.columns.length; col++)
              ..._columnFormats(loc.sheetId, title, spec, col),
        ]);
        if (!ok || intact) return ok;
        return await client.writeBatch({typeFormulas.range!: expected});
      }

      final rowCount = sheet.properties?.gridProperties?.rowCount ?? 0;
      final rangeId = (meta.namedRanges ?? <sheets.NamedRange>[])
          .firstWhere((nr) => nr.name == spec.namedRange)
          .namedRangeId;
      final missing = contributionRows + 10 - rowCount;
      final ok = await client.batchUpdate([
        if (!highlighted) _sellHighlight(loc.sheetId),
        if (missing > 0)
          sheets.Request(
            appendDimension: sheets.AppendDimensionRequest(
              sheetId: loc.sheetId,
              dimension: 'ROWS',
              length: missing,
            ),
          ),
        sheets.Request(
          updateNamedRange: sheets.UpdateNamedRangeRequest(
            namedRange: sheets.NamedRange(
              namedRangeId: rangeId,
              name: spec.namedRange,
              range: _range(loc.sheetId,
                  r1: 1,
                  r2: contributionRows + 1,
                  c1: 0,
                  c2: spec.columns.length - 1),
            ),
            fields: 'range',
          ),
        ),
        for (var col = 0; col < spec.columns.length; col++)
          ..._columnFormats(loc.sheetId, title, spec, col),
      ]);
      if (!ok) return false;
      return await client.writeBatch({
        for (final values in _contributionsValues())
          values.range!: values.values!,
      });
    } catch (e) {
      repairError = '$e';
      debugPrint('TemplateService: Contributions repair failed: $e');
      return false;
    }
  }

  sheets.Request _spendingCategoryValidation(int sheetId) => sheets.Request(
        setDataValidation: sheets.SetDataValidationRequest(
          range: _range(sheetId, r1: 2, r2: spendingLogRows + 1, c1: 1, c2: 1),
          rule: sheets.DataValidationRule(
            condition: sheets.BooleanCondition(
              type: 'ONE_OF_RANGE',
              values: [
                sheets.ConditionValue(
                  userEnteredValue: "='${SheetSchema.settings}'"
                      '!\$A\$7:\$A\$${6 + categoryRows}',
                ),
              ],
            ),
            strict: false,
            showCustomUi: true,
          ),
        ),
      );

  /// Cell values of the upgrade, as planned by [buildUpgradePlan].
  List<sheets.ValueRange> upgradeValues(UpgradePlan plan) {
    const nw = SheetSchema.netWorth;
    const budget = SheetSchema.budget;
    final open = plan.openRow;

    sheets.ValueRange column(String title, int index, List<Object?> cells) =>
        sheets.ValueRange(
          range: "'$title'!${_col(index)}2",
          values: [
            for (final cell in cells) [cell],
          ],
        );

    final newBudget = plan.newBudgetPercents;
    final budgetRow = plan.budgetPeriods.length + 2;
    return [
      sheets.ValueRange(range: "'$nw'!A1", values: [
        SheetSchema.netWorthTable.headers,
      ]),
      column(nw, 0, [for (final p in plan.netWorthPeriods) dateOut(p)]),
      ..._netWorthValues(),
      if (plan.closedLoans.isNotEmpty) column(nw, 8, plan.closedLoans),
      sheets.ValueRange(range: "'$nw'!B$open:G$open", values: [
        // The Incomes table doesn't exist yet; its upgrade step turns this
        // value into the live formula.
        [
          plan.income,
          ...LiveMonth.inputs(open,
                  assets: plan.assets,
                  savingsCorrection: plan.savingsCorrection)
              .skip(1),
        ],
      ]),
      sheets.ValueRange(range: "'$nw'!I$open", values: const [
        [LiveMonth.loans],
      ]),
      if (plan.budgetPeriods.isNotEmpty)
        column(budget, 0, [for (final p in plan.budgetPeriods) dateOut(p)]),
      if (newBudget != null) ...[
        sheets.ValueRange(range: "'$budget'!A$budgetRow:C$budgetRow", values: [
          [dateOut(plan.openMonth), plan.income, newBudget[0]],
        ]),
        sheets.ValueRange(range: "'$budget'!E$budgetRow", values: [
          [newBudget[1]],
        ]),
        sheets.ValueRange(range: "'$budget'!G$budgetRow", values: [
          [newBudget[2]],
        ]),
      ],
      ..._legacyIncomeLabels(),
      sheets.ValueRange(range: "'${SheetSchema.settings}'!E3:E4", values: [
        [plan.income],
        [plan.openingSavings],
      ]),
      sheets.ValueRange(range: "'${SheetSchema.settings}'!D6", values: const [
        ['Fixed categories'],
      ]),
      if (plan.fixedCategories.isNotEmpty)
        sheets.ValueRange(range: "'${SheetSchema.settings}'!D7", values: [
          for (final name in plan.fixedCategories) [name],
        ]),
      sheets.ValueRange(range: "'${SheetSchema.contributions}'!A1", values: [
        SheetSchema.contributionsTable.headers,
      ]),
      ..._contributionsValues(),
      ..._spendingLogValues(),
      ..._spendingBreakdownValues(),
      ..._performanceValues(),
      _portfolioTotalsValues(),
      _fixedTotalValues(),
    ];
  }

  /// Written last, once the upgrade is verified.
  List<sheets.ValueRange> versionValues() => [
        sheets.ValueRange(
            range: "'${SheetSchema.appMeta}'!A3:B3",
            values: const [
              ['TemplateVersion', templateVersion],
            ]),
      ];

  /// Bars the dashboard's category chart has room for.
  static const int chartCategories = 16;

  /// Spending-by-category helper blocks on the Spending Log: H:I mirrors the
  /// Settings list, K:L ranks it for the dashboard chart.
  List<sheets.ValueRange> _spendingBreakdownValues() {
    const sheet = SheetSchema.spendingLog;
    const lastCategory = categoryRows + 1;
    const ranked = 'SORT(FILTER(\$H\$2:\$I\$$lastCategory,'
        '\$H\$2:\$H\$$lastCategory<>""),2,FALSE)';
    final rows = <List<Object?>>[
      ['Category', 'This Month'],
      for (var row = 2; row <= lastCategory; row++)
        [
          '=IFERROR(INDEX('
              '${SheetSchema.rangeSettingsExpenseCategories},${row - 1})&"","")',
          '=IF(H$row="","",'
              'SUMIFS(\$D\$2:\$D,\$B\$2:\$B,H$row,'
              '\$A\$2:\$A,">="&EOMONTH(TODAY(),-1)+1,'
              '\$A\$2:\$A,"<="&EOMONTH(TODAY(),0)))',
        ],
    ];
    final top = <List<Object?>>[
      ['Top category', 'This Month'],
      for (var i = 1; i <= chartCategories; i++)
        [
          '=IFERROR(INDEX($ranked,$i,1),"")',
          '=IFERROR(INDEX($ranked,$i,2),"")',
        ],
    ];
    return [
      sheets.ValueRange(range: "'$sheet'!H1:I${rows.length}", values: rows),
      sheets.ValueRange(range: "'$sheet'!K1:L${top.length}", values: top),
    ];
  }

  /// Four embedded charts on the Dashboard (2x2 grid below the number
  /// blocks): net worth trend, composition, this month's spending pie, and
  /// projection plan-vs-actual.
  List<sheets.Request> _chartRequests(Map<String, int> ids) {
    final dashboardId = ids[SheetSchema.dashboard]!;
    final nwId = ids[SheetSchema.netWorth]!;
    final budgetId = ids[SheetSchema.budget]!;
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

    // Overlay a chart anchored at a 1-based [row], offset horizontally so the
    // zone bands hold several charts side by side.
    sheets.Request chartAt(sheets.ChartSpec spec,
            {required int row, int xOff = 0, int w = 248, int h = 150}) =>
        sheets.Request(
          addChart: sheets.AddChartRequest(
            chart: sheets.EmbeddedChart(
              spec: spec,
              position: sheets.EmbeddedObjectPosition(
                overlayPosition: sheets.OverlayPosition(
                  anchorCell: sheets.GridCoordinate(
                    sheetId: dashboardId,
                    rowIndex: row - 1,
                    columnIndex: 0,
                  ),
                  offsetXPixels: xOff,
                  offsetYPixels: 0,
                  widthPixels: w,
                  heightPixels: h,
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
    const budgetLast = budgetRows + 1;
    const projLast = projectionRows + 1;
    const categoriesLast = chartCategories + 1;
    const categoryCount = chartCategories;

    // Reference palette.
    final green = _hex('1D9E75');
    final orange = _hex('E8593C');
    final grey = _hex('9CA3AF');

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
      // Zone C — 3 trend charts across the band below the sparklines.
      chartAt(
        basic('Net worth over time', column(nwId, 0, nwLast),
            [series(column(nwId, 7, nwLast), color: green)]),
        row: _dashTrendChartRow,
        xOff: 0,
      ),
      chartAt(
        basic(
          'Savings · Portfolio · Assets',
          column(nwId, 0, nwLast),
          [
            series(column(nwId, 2, nwLast), color: savingsBlue), // Savings
            series(column(nwId, 3, nwLast),
                color: portfolioPurple), // Portfolio
            series(column(nwId, 4, nwLast), color: assetsOrange), // Assets
          ],
          // LINE (un-stacked) so each series shows its own trend.
          type: 'LINE',
        ),
        row: _dashTrendChartRow,
        xOff: 250,
      ),
      // Monthly variable spend vs the variable budget (grouped columns).
      chartAt(
        basic(
          'Spending vs budget',
          column(nwId, 0, nwLast),
          [
            series(column(nwId, 6, nwLast), color: orange), // actual variable
            series(column(budgetId, 9, budgetLast), color: grey), // var budget
          ],
          type: 'COLUMN',
        ),
        row: _dashTrendChartRow,
        xOff: 500,
      ),
      // Zone D — this month's spending by category (left half).
      chartAt(
        basic(
          "This month's spending by category",
          column(logId, 10, categoriesLast),
          // Horizontal BAR: the value series targets the BOTTOM axis. One
          // series can't take a column of colors, so each category bar gets a
          // per-point styleOverride cycling the app's category palette.
          [
            sheets.BasicChartSeries(
              series: data(column(logId, 11, categoriesLast)),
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
        row: _dashSpendChartRow,
        xOff: 0,
        w: 372,
        h: 180,
      ),
      // Zone E — long-term projection plan vs actual (left half).
      chartAt(
        basic('Projection: plan vs actual', column(projectionId, 0, projLast), [
          series(column(projectionId, 8, projLast), color: green),
          series(column(projectionId, 13, projLast), color: orange),
        ]),
        row: _dashProjChartRow,
        xOff: 0,
        w: 372,
        h: 180,
      ),
      // Helper-block formatting (feeds the category chart).
      _cellFormat(_range(logId, r1: 1, r2: 1, c1: 7, c2: 11),
          bold: true, fg: _ink),
      _cellFormat(_range(logId, r1: 2, r2: categoryRows + 1, c1: 8, c2: 8),
          numberPattern: _pattern(CellFormat.currency)),
      _cellFormat(_range(logId, r1: 2, r2: categoriesLast, c1: 11, c2: 11),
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
      case SheetSchema.incomes:
        return incomeRows;
      case SheetSchema.fixedExpenses:
        return fixedExpenseRows;
      case SheetSchema.spendingLog:
        return spendingLogRows;
      case SheetSchema.goals:
        return goalRows;
      case SheetSchema.assets:
        return assetRows;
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
    add(SheetSchema.rangeSettingsExpenseCategories,
        _range(settingsId, r1: 7, r2: 6 + categoryRows, c1: 0, c2: 0));
    add(SheetSchema.rangeSettingsFixedCategories,
        _range(settingsId, r1: 7, r2: 6 + categoryRows, c1: 3, c2: 3));
    add(SheetSchema.rangeSettingsOpeningSavings,
        _range(settingsId, r1: 4, r2: 4, c1: 4, c2: 4));
    add(SheetSchema.rangeSettingsProjectionRebase,
        _range(settingsId, r1: 5, r2: 5, c1: 4, c2: 4));
    requests.add(_projectionRebaseCheckbox(settingsId));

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
    String? align, // horizontalAlignment: LEFT / CENTER / RIGHT
  }) {
    final fields = <String>[
      if (bg != null) 'userEnteredFormat.backgroundColor',
      if (fg != null || bold != null || fontSize != null)
        'userEnteredFormat.textFormat',
      if (numberPattern != null) 'userEnteredFormat.numberFormat',
      if (wrap != null) 'userEnteredFormat.wrapStrategy',
      if (align != null) 'userEnteredFormat.horizontalAlignment',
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
            horizontalAlignment: align,
          ),
        ),
        fields: fields.join(','),
      ),
    );
  }

  /// A thin solid border on all four sides of [range] (used for the
  /// Dashboard's KPI / YTD / scenario tables). Sheets-only styling.
  sheets.Request _bordersAll(sheets.GridRange range, {sheets.Color? color}) {
    sheets.Border side() => sheets.Border(
        style: 'SOLID',
        colorStyle: sheets.ColorStyle(rgbColor: color ?? _hex('D5DCE4')));
    return sheets.Request(
      updateBorders: sheets.UpdateBordersRequest(
        range: range,
        top: side(),
        bottom: side(),
        left: side(),
        right: side(),
        innerHorizontal: side(),
        innerVertical: side(),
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
            numberType: _numberType(col.format),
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
      _cellFormat(
          _range(ids[SheetSchema.settings]!, r1: 3, r2: 4, c1: 4, c2: 4),
          numberPattern: currency),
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
    const categoriesRef =
        "='${SheetSchema.settings}'!\$A\$7:\$A\$${6 + categoryRows}";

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
      _sellHighlight(ids[SheetSchema.contributions]!),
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
      SheetSchema.incomes,
      SheetSchema.fixedExpenses,
      SheetSchema.spendingLog,
      SheetSchema.goals,
      SheetSchema.assets,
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
    columnWidth(SheetSchema.settings, 3, 3, 180);

    return requests;
  }
}
