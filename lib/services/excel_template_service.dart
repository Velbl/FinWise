import 'package:googleapis/sheets/v4.dart' as sheets;
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:intl/intl.dart';
import 'google_auth_service.dart';

/// Service for generating new FinWise Excel/Google Sheets templates for new users.
/// This creates a clean, optimized template with all required sheets, headers,
/// and formulas that the app needs to function.
class ExcelTemplateService {
  static final ExcelTemplateService _instance = ExcelTemplateService._internal();
  factory ExcelTemplateService() => _instance;
  ExcelTemplateService._internal();

  final GoogleAuthService _authService = GoogleAuthService();

  // Sheet names - must match exactly what the app expects
  static const String sheetFinances = 'Finances';
  static const String sheetPlan = 'Plan';
  static const String sheetPerformance = 'Performance';
  static const String sheetCompoundingPlan = 'Compounding Plan';
  static const String sheetCompoundingPerformance = 'Compounding Performance';

  // Colors for formatting
  static final _headerBgColor = sheets.Color(
    red: 0.94,
    green: 0.94,
    blue: 0.94,
  );

  /// Check if user already has a FinWise spreadsheet in their Drive
  Future<String?> findExistingFinWiseSpreadsheet() async {
    try {
      final client = await _authService.getAuthenticatedClient();
      if (client == null) {
        print('Not authenticated');
        return null;
      }

      final driveApi = drive.DriveApi(client);
      final response = await driveApi.files.list(
        q: "name contains 'FinWise' and mimeType = 'application/vnd.google-apps.spreadsheet' and trashed = false",
        corpora: 'user',
        includeItemsFromAllDrives: true,
        supportsAllDrives: true,
        orderBy: 'createdTime asc',
        $fields: 'files(id, name, createdTime)',
      );

      if (response.files != null && response.files!.isNotEmpty) {
        print('Found existing FinWise spreadsheet: ${response.files!.first.id} (${response.files!.first.name})');
        return response.files!.first.id;
      }

      print('No existing FinWise spreadsheet found');
      return null;
    } catch (e) {
      print('Error checking for existing spreadsheet: $e');
      return null;
    }
  }

  /// Generate a new FinWise spreadsheet template for a new user
  /// Returns the spreadsheet ID if successful, null otherwise
  Future<String?> generateNewTemplate() async {
    try {
      final client = await _authService.getAuthenticatedClient();
      if (client == null) {
        print('Not authenticated');
        return null;
      }

      final sheetsApi = sheets.SheetsApi(client);

      // Step 1: Create the spreadsheet with all sheets
      print('Creating new FinWise spreadsheet...');
      final spreadsheet = await _createSpreadsheet(sheetsApi);
      if (spreadsheet.spreadsheetId == null) {
        print('Failed to create spreadsheet');
        return null;
      }

      final spreadsheetId = spreadsheet.spreadsheetId!;
      print('Created spreadsheet with ID: $spreadsheetId');

      // Step 2: Populate each sheet with structure
      print('Populating Finances sheet...');
      await _populateFinancesSheet(sheetsApi, spreadsheetId);

      print('Populating Plan sheet...');
      await _populatePlanSheet(sheetsApi, spreadsheetId);

      print('Populating Performance sheet...');
      await _populatePerformanceSheet(sheetsApi, spreadsheetId);

      print('Populating Compounding Plan sheet...');
      await _populateCompoundingPlanSheet(sheetsApi, spreadsheetId);

      print('Populating Compounding Performance sheet...');
      await _populateCompoundingPerformanceSheet(sheetsApi, spreadsheetId);

      // Step 3: Apply formatting
      print('Applying formatting...');
      await _applyFormatting(sheetsApi, spreadsheetId, spreadsheet);

      print('Template generation complete!');
      return spreadsheetId;
    } catch (e) {
      print('Error generating template: $e');
      return null;
    }
  }

  /// Create the spreadsheet with all required sheets
  Future<sheets.Spreadsheet> _createSpreadsheet(sheets.SheetsApi api) async {
    final spreadsheet = sheets.Spreadsheet(
      properties: sheets.SpreadsheetProperties(
        title: 'FinWise',
      ),
      sheets: [
        sheets.Sheet(
          properties: sheets.SheetProperties(
            title: sheetFinances,
            index: 0,
          ),
        ),
        sheets.Sheet(
          properties: sheets.SheetProperties(
            title: sheetPlan,
            index: 1,
          ),
        ),
        sheets.Sheet(
          properties: sheets.SheetProperties(
            title: sheetPerformance,
            index: 2,
          ),
        ),
        sheets.Sheet(
          properties: sheets.SheetProperties(
            title: sheetCompoundingPlan,
            index: 3,
          ),
        ),
        sheets.Sheet(
          properties: sheets.SheetProperties(
            title: sheetCompoundingPerformance,
            index: 4,
          ),
        ),
      ],
    );

    return await api.spreadsheets.create(spreadsheet);
  }

  /// Populate the Finances sheet with Networth, Life Expenses, and Portfolio tables
  /// Creates headers and initial row with current month
  Future<void> _populateFinancesSheet(
    sheets.SheetsApi api,
    String spreadsheetId,
  ) async {
    // Get current month in "MMM YYYY" format (e.g., "Jan 2026")
    final currentMonth = DateFormat('MMM yyyy').format(DateTime.now());

    final List<List<Object>> data = [];

    // Section A: Networth Table - Headers (Row 1) + Initial row (Row 2)
    data.add([
      'Period',
      'Incomes',
      'Savings',
      'Portfolio',
      'Assets',
      'Expenses',
      'Life',
      'Networth',
    ]);
    // Initial row with current month and zeros, with Networth formula
    data.add([
      currentMonth, // Period
      0, // Incomes
      0, // Savings
      0, // Portfolio
      0, // Assets
      0, // Expenses
      0, // Life
      '=C2+D2+E2', // Networth formula
    ]);

    // Write networth headers and initial row
    await api.spreadsheets.values.update(
      sheets.ValueRange(values: data),
      spreadsheetId,
      '$sheetFinances!A1',
      valueInputOption: 'USER_ENTERED',
    );

    // Section B: Life Expenses header at column J row 1
    final lifeExpensesData = <List<Object>>[
      ['Life Expenses', '', '0'], // J1, K1, L1 (Total in L1)
    ];

    await api.spreadsheets.values.update(
      sheets.ValueRange(values: lifeExpensesData),
      spreadsheetId,
      '$sheetFinances!J1',
      valueInputOption: 'USER_ENTERED',
    );

    // Section C: Portfolio Investments - Headers only (Columns T-X, Row 1)
    final portfolioData = <List<Object>>[
      ['Name', 'Balance', 'Total Invested', 'Total Balance', 'Profit'],
    ];

    await api.spreadsheets.values.update(
      sheets.ValueRange(values: portfolioData),
      spreadsheetId,
      '$sheetFinances!T1',
      valueInputOption: 'USER_ENTERED',
    );
  }

  /// Populate the Plan sheet with Budget, Fixed Expenses, Goals, and Loans tables
  /// Creates headers and initial row with current month
  Future<void> _populatePlanSheet(
    sheets.SheetsApi api,
    String spreadsheetId,
  ) async {
    // Get current month in "MMM YYYY" format (e.g., "Jan 2026")
    final currentMonth = DateFormat('MMM yyyy').format(DateTime.now());

    // Section A: Budget Table - Headers (Row 1) + Initial row (Row 2)
    final budgetData = <List<Object>>[
      [
        'Period',
        'Incomes %',
        'Incomes',
        'Savings %',
        'Savings',
        'Investments %',
        'Investments',
        'Expenses %',
        'Expenses',
        'Life %',
        'Life',
      ],
      // Initial row with current month and zeros, with formulas
      [
        currentMonth, // Period
        100, // Incomes % (default 100%)
        0, // Incomes
        0, // Savings %
        '=C2*D2/100', // Savings (formula)
        0, // Investments %
        '=C2*F2/100', // Investments (formula)
        0, // Expenses %
        '=C2*H2/100', // Expenses (formula)
        '=100-D2-F2-H2', // Life % (formula)
        '=C2*J2/100', // Life (formula)
      ],
    ];

    await api.spreadsheets.values.update(
      sheets.ValueRange(values: budgetData),
      spreadsheetId,
      '$sheetPlan!A1',
      valueInputOption: 'USER_ENTERED',
    );

    // Section B: Fixed Expenses (Row 55+) - Keep default categories for user convenience
    final expensesData = <List<Object>>[
      ['Expenses', ''], // Section header
      ['Rent', '0'],
      ['Utilities', '0'],
      ['Insurance', '0'],
      ['Transport', '0'],
      ['Subscriptions', '0'],
      ['Phone', '0'],
      ['Internet', '0'],
      ['Groceries', '0'],
      ['Healthcare', '0'],
      ['Other', '0'],
    ];

    await api.spreadsheets.values.update(
      sheets.ValueRange(values: expensesData),
      spreadsheetId,
      '$sheetPlan!A55',
      valueInputOption: 'USER_ENTERED',
    );

    // Section C: Goals Table (Row 85+) - Headers only
    final goalsData = <List<Object>>[
      ['Goals', '', '', '', '', '', '', ''], // Section header
      [
        'Name',
        'Target price',
        'Target date',
        'Number of months left',
        'Monthly savings',
        'Amount saved',
        'Remaining',
        'Completed %',
      ],
    ];

    await api.spreadsheets.values.update(
      sheets.ValueRange(values: goalsData),
      spreadsheetId,
      '$sheetPlan!A85',
      valueInputOption: 'USER_ENTERED',
    );

    // Section D: Loans Table (Row 125+) - Headers only
    final loansData = <List<Object>>[
      ['Loans', '', '', '', '', '', '', '', ''], // Section header
      [
        'Name',
        'Principal amount',
        'Target date',
        'Number of months left',
        'Monthly payment',
        'Interest rate',
        'Outstanding',
        'Total paid',
        'Completed %',
      ],
    ];

    await api.spreadsheets.values.update(
      sheets.ValueRange(values: loansData),
      spreadsheetId,
      '$sheetPlan!A125',
      valueInputOption: 'USER_ENTERED',
    );
  }

  /// Populate the Performance sheet with category rows
  Future<void> _populatePerformanceSheet(
    sheets.SheetsApi api,
    String spreadsheetId,
  ) async {
    final data = <List<Object>>[
      ['Category'], // Header row - months will be added as columns
      ['Incomes Plan'],
      ['Incomes Actual'],
      ['Savings Plan'],
      ['Savings Actual'],
      ['Investments Plan'],
      ['Investments Actual'],
      ['Expenses Plan'],
      ['Expenses Actual'],
      ['Life Plan'],
      ['Life Actual'],
    ];

    await api.spreadsheets.values.update(
      sheets.ValueRange(values: data),
      spreadsheetId,
      '$sheetPerformance!A1',
      valueInputOption: 'USER_ENTERED',
    );
  }

  /// Populate the Compounding Plan sheet
  /// Only creates headers - data rows are added by the app when user adds entries
  Future<void> _populateCompoundingPlanSheet(
    sheets.SheetsApi api,
    String spreadsheetId,
  ) async {
    final List<List<Object>> data = [];

    // Headers only - no data rows with formulas
    // Formulas will be added by the app when user creates new entries
    data.add([
      'Calendar Year',
      'Job Description',
      'Age',
      'Forecasted Annual Gross Salary',
      'Monthly Investment',
      'Annual Investment',
      'Inflation Rate',
      'Annual Interest Rate',
      'Annual ROI',
      'Invested',
      'Principal Amount',
      'Forecasted Interest',
    ]);

    await api.spreadsheets.values.update(
      sheets.ValueRange(values: data),
      spreadsheetId,
      '$sheetCompoundingPlan!A1',
      valueInputOption: 'USER_ENTERED',
    );
  }

  /// Populate the Compounding Performance sheet
  /// Only creates headers - data rows are added by the app when user adds entries
  Future<void> _populateCompoundingPerformanceSheet(
    sheets.SheetsApi api,
    String spreadsheetId,
  ) async {
    final List<List<Object>> data = [];

    // Headers only - no data rows with formulas
    // Formulas will be added by the app when user creates new entries
    data.add([
      'Calendar Year',
      'Job Description',
      'Age',
      'Annual Gross Salary',
      'Annual Investment',
      'Annual Inflation Rate',
      'Annual Interest Rate (Nominal)',
      'Annual ROI (Real)',
      'Annual Interest - nominal',
      'Annual Interest (real)',
      'Total Invested',
      'Total Principal Amount',
      'Total Interest - nominal',
      'Total Interest (real)',
      'Total ROI',
    ]);

    await api.spreadsheets.values.update(
      sheets.ValueRange(values: data),
      spreadsheetId,
      '$sheetCompoundingPerformance!A1',
      valueInputOption: 'USER_ENTERED',
    );
  }

  /// Apply formatting to all sheets (headers bold, freeze rows, column widths)
  Future<void> _applyFormatting(
    sheets.SheetsApi api,
    String spreadsheetId,
    sheets.Spreadsheet spreadsheet,
  ) async {
    final requests = <sheets.Request>[];

    for (final sheet in spreadsheet.sheets ?? []) {
      final sheetId = sheet.properties?.sheetId;
      if (sheetId == null) continue;

      // Freeze first row
      requests.add(sheets.Request(
        updateSheetProperties: sheets.UpdateSheetPropertiesRequest(
          properties: sheets.SheetProperties(
            sheetId: sheetId,
            gridProperties: sheets.GridProperties(
              frozenRowCount: 1,
            ),
          ),
          fields: 'gridProperties.frozenRowCount',
        ),
      ));

      // Bold header row
      requests.add(sheets.Request(
        repeatCell: sheets.RepeatCellRequest(
          range: sheets.GridRange(
            sheetId: sheetId,
            startRowIndex: 0,
            endRowIndex: 1,
            startColumnIndex: 0,
            endColumnIndex: 26, // Up to column Z
          ),
          cell: sheets.CellData(
            userEnteredFormat: sheets.CellFormat(
              textFormat: sheets.TextFormat(
                bold: true,
              ),
              backgroundColor: _headerBgColor,
            ),
          ),
          fields: 'userEnteredFormat(textFormat,backgroundColor)',
        ),
      ));

      // Set default column width
      requests.add(sheets.Request(
        updateDimensionProperties: sheets.UpdateDimensionPropertiesRequest(
          range: sheets.DimensionRange(
            sheetId: sheetId,
            dimension: 'COLUMNS',
            startIndex: 0,
            endIndex: 26,
          ),
          properties: sheets.DimensionProperties(
            pixelSize: 120,
          ),
          fields: 'pixelSize',
        ),
      ));
    }

    if (requests.isNotEmpty) {
      await api.spreadsheets.batchUpdate(
        sheets.BatchUpdateSpreadsheetRequest(requests: requests),
        spreadsheetId,
      );
    }
  }

  /// Check if user has FinWise spreadsheet, create one if not
  /// Returns the spreadsheet ID
  Future<String?> ensureFinWiseSpreadsheetExists() async {
    // First check if one already exists
    String? spreadsheetId = await findExistingFinWiseSpreadsheet();

    if (spreadsheetId != null) {
      print('Using existing FinWise spreadsheet');
      return spreadsheetId;
    }

    // Create new template
    print('Creating new FinWise spreadsheet for user...');
    spreadsheetId = await generateNewTemplate();

    if (spreadsheetId != null) {
      print('Successfully created new FinWise spreadsheet');
    }

    return spreadsheetId;
  }

  /// Check if user has FinWise spreadsheet, create one if not
  /// Returns the spreadsheet ID or throws an exception with details
  Future<String> ensureFinWiseSpreadsheetExistsOrThrow() async {
    try {
      final client = await _authService.getAuthenticatedClient();
      if (client == null) {
        throw Exception('Not authenticated. Please sign in again.');
      }

      // First check if one already exists
      final driveApi = drive.DriveApi(client);
      print('Searching for existing FinWise spreadsheet...');

      final response = await driveApi.files.list(
        q: "name contains 'FinWise' and mimeType = 'application/vnd.google-apps.spreadsheet' and trashed = false",
        corpora: 'user',
        includeItemsFromAllDrives: true,
        supportsAllDrives: true,
        orderBy: 'createdTime asc',
        $fields: 'files(id, name, createdTime)',
      );

      if (response.files != null && response.files!.isNotEmpty) {
        final existingId = response.files!.first.id!;
        print('Found existing FinWise spreadsheet: $existingId (${response.files!.first.name})');
        return existingId;
      }

      print('No existing spreadsheet found, creating new one...');

      // Create new template
      final sheetsApi = sheets.SheetsApi(client);

      final spreadsheet = await _createSpreadsheet(sheetsApi);
      if (spreadsheet.spreadsheetId == null) {
        throw Exception('Failed to create spreadsheet - no ID returned');
      }

      final spreadsheetId = spreadsheet.spreadsheetId!;
      print('Created spreadsheet with ID: $spreadsheetId');

      // Populate sheets
      print('Populating Finances sheet...');
      await _populateFinancesSheet(sheetsApi, spreadsheetId);

      print('Populating Plan sheet...');
      await _populatePlanSheet(sheetsApi, spreadsheetId);

      print('Populating Performance sheet...');
      await _populatePerformanceSheet(sheetsApi, spreadsheetId);

      print('Populating Compounding Plan sheet...');
      await _populateCompoundingPlanSheet(sheetsApi, spreadsheetId);

      print('Populating Compounding Performance sheet...');
      await _populateCompoundingPerformanceSheet(sheetsApi, spreadsheetId);

      print('Applying formatting...');
      await _applyFormatting(sheetsApi, spreadsheetId, spreadsheet);

      print('Template generation complete!');
      return spreadsheetId;
    } catch (e) {
      print('Error in ensureFinWiseSpreadsheetExistsOrThrow: $e');
      rethrow;
    }
  }
}
