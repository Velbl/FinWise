import 'package:googleapis/sheets/v4.dart' as sheets;
import 'package:googleapis/drive/v3.dart' as drive;
import 'google_auth_service.dart';
import '../models/networth_data.dart';
import '../models/portfolio_data.dart';
import '../models/goal.dart';

class GoogleSheetsService {
  static final GoogleSheetsService _instance = GoogleSheetsService._internal();
  factory GoogleSheetsService() => _instance;
  GoogleSheetsService._internal();

  final GoogleAuthService _authService = GoogleAuthService();

  /// Find a spreadsheet by name in Google Drive
  Future<drive.File?> findSpreadsheetByName(String name) async {
    try {
      final client = await _authService.getAuthenticatedClient();

      if (client == null) {
        print('Not authenticated. Please sign in first.');
        return null;
      }

      final driveApi = drive.DriveApi(client);

      // Search for spreadsheets with the given name
      final fileList = await driveApi.files.list(
        q: "name contains '$name' and mimeType='application/vnd.google-apps.spreadsheet' and trashed=false",
        spaces: 'drive',
        $fields: 'files(id, name, createdTime, modifiedTime)',
      );

      if (fileList.files != null && fileList.files!.isNotEmpty) {
        return fileList.files!.first;
      }

      return null;
    } catch (error) {
      print('Error finding spreadsheet: $error');
      return null;
    }
  }

  /// List all spreadsheets accessible to the user
  Future<List<drive.File>?> listSpreadsheets() async {
    try {
      final client = await _authService.getAuthenticatedClient();

      if (client == null) {
        print('Not authenticated. Please sign in first.');
        return null;
      }

      final driveApi = drive.DriveApi(client);

      final fileList = await driveApi.files.list(
        q: "mimeType='application/vnd.google-apps.spreadsheet' and trashed=false",
        spaces: 'drive',
        orderBy: 'modifiedTime desc',
        pageSize: 20,
        $fields: 'files(id, name, createdTime, modifiedTime)',
      );

      return fileList.files;
    } catch (error) {
      print('Error listing spreadsheets: $error');
      return null;
    }
  }

  /// Fetch data from a specific sheet
  ///
  /// [spreadsheetId] - The ID of the spreadsheet (from the URL)
  /// [range] - The range to fetch (e.g., 'Sheet1!A1:Z100')
  ///
  /// Returns a list of rows, where each row is a list of values
  Future<List<List<dynamic>>?> fetchSheetData({
    required String spreadsheetId,
    required String range,
  }) async {
    try {
      final client = await _authService.getAuthenticatedClient();

      if (client == null) {
        print('Not authenticated. Please sign in first.');
        return null;
      }

      final sheetsApi = sheets.SheetsApi(client);
      final response = await sheetsApi.spreadsheets.values.get(
        spreadsheetId,
        range,
      );

      return response.values;
    } catch (error) {
      print('Error fetching sheet data: $error');
      return null;
    }
  }

  /// Fetch multiple ranges from a spreadsheet
  Future<Map<String, List<List<dynamic>>>?> fetchMultipleRanges({
    required String spreadsheetId,
    required List<String> ranges,
  }) async {
    try {
      final client = await _authService.getAuthenticatedClient();

      if (client == null) {
        print('Not authenticated. Please sign in first.');
        return null;
      }

      final sheetsApi = sheets.SheetsApi(client);
      final response = await sheetsApi.spreadsheets.values.batchGet(
        spreadsheetId,
        ranges: ranges,
      );

      final Map<String, List<List<dynamic>>> result = {};

      if (response.valueRanges != null) {
        for (var i = 0; i < response.valueRanges!.length; i++) {
          final valueRange = response.valueRanges![i];
          result[ranges[i]] = valueRange.values ?? [];
        }
      }

      return result;
    } catch (error) {
      print('Error fetching multiple ranges: $error');
      return null;
    }
  }

  /// Get spreadsheet metadata (sheet names, etc.)
  Future<sheets.Spreadsheet?> getSpreadsheetMetadata({
    required String spreadsheetId,
  }) async {
    try {
      final client = await _authService.getAuthenticatedClient();

      if (client == null) {
        print('Not authenticated. Please sign in first.');
        return null;
      }

      final sheetsApi = sheets.SheetsApi(client);
      return await sheetsApi.spreadsheets.get(spreadsheetId);
    } catch (error) {
      print('Error fetching spreadsheet metadata: $error');
      return null;
    }
  }

  /// Update a cell value in a spreadsheet
  Future<bool> updateCellValue({
    required String spreadsheetId,
    required String range,
    required dynamic value,
  }) async {
    try {
      final client = await _authService.getAuthenticatedClient();

      if (client == null) {
        print('Not authenticated. Please sign in first.');
        return false;
      }

      final sheetsApi = sheets.SheetsApi(client);
      final valueRange = sheets.ValueRange(
        values: [[value]],
      );

      await sheetsApi.spreadsheets.values.update(
        valueRange,
        spreadsheetId,
        range,
        valueInputOption: 'USER_ENTERED',
      );

      return true;
    } catch (error) {
      print('Error updating cell: $error');
      return false;
    }
  }

  /// Update the latest Incomes value in Networth table
  Future<bool> updateLatestIncome(double newValue) async {
    try {
      // Find the FinWise spreadsheet
      final spreadsheet = await findSpreadsheetByName('FinWise');

      if (spreadsheet == null) {
        print('FinWise spreadsheet not found');
        return false;
      }

      // Get spreadsheet metadata to find the Finances sheet
      final metadata = await getSpreadsheetMetadata(
        spreadsheetId: spreadsheet.id!,
      );

      if (metadata == null || metadata.sheets == null) {
        print('Unable to get spreadsheet metadata');
        return false;
      }

      // Find the Finances sheet
      final financesSheet = metadata.sheets!.firstWhere(
        (sheet) => sheet.properties?.title?.toLowerCase() == 'finances',
        orElse: () => metadata.sheets!.first,
      );

      final sheetName = financesSheet.properties?.title ?? 'Finances';

      // Fetch the data to find the Networth table and latest row
      final data = await fetchSheetData(
        spreadsheetId: spreadsheet.id!,
        range: '$sheetName!A:H',
      );

      if (data == null || data.isEmpty) {
        print('No data found in Finances sheet');
        return false;
      }

      // Find the Networth table by looking for "Period" header
      int networthStartIndex = -1;
      for (int i = 0; i < data.length; i++) {
        if (data[i].isNotEmpty &&
            data[i][0].toString().toLowerCase().contains('period')) {
          networthStartIndex = i;
          break;
        }
      }

      if (networthStartIndex == -1) {
        print('Networth table not found in Finances sheet');
        return false;
      }

      // Find the last row with data
      int lastDataRow = networthStartIndex + 1;
      for (int i = networthStartIndex + 1; i < data.length; i++) {
        if (data[i].isEmpty || data[i][0].toString().trim().isEmpty) {
          break;
        }
        lastDataRow = i;
      }

      // Update the Incomes column (column B, index 1) in the last data row
      // Row number in Sheets is 1-indexed, so add 1
      final range = '$sheetName!B${lastDataRow + 1}';
      return await updateCellValue(
        spreadsheetId: spreadsheet.id!,
        range: range,
        value: newValue,
      );
    } catch (error) {
      print('Error updating latest income: $error');
      return false;
    }
  }

  /// Update the Total in Life Expenses table (cell L2 in Finances sheet)
  Future<bool> updateLifeExpensesTotal(double newValue) async {
    try {
      // Find the FinWise spreadsheet
      final spreadsheet = await findSpreadsheetByName('FinWise');

      if (spreadsheet == null) {
        print('FinWise spreadsheet not found');
        return false;
      }

      // Get spreadsheet metadata to find the Finances sheet
      final metadata = await getSpreadsheetMetadata(
        spreadsheetId: spreadsheet.id!,
      );

      if (metadata == null || metadata.sheets == null) {
        print('Unable to get spreadsheet metadata');
        return false;
      }

      // Find the Finances sheet
      final financesSheet = metadata.sheets!.firstWhere(
        (sheet) => sheet.properties?.title?.toLowerCase() == 'finances',
        orElse: () => metadata.sheets!.first,
      );

      final sheetName = financesSheet.properties?.title ?? 'Finances';

      // Update cell L2 directly (Life Expenses Total)
      final range = '$sheetName!L2';

      return await updateCellValue(
        spreadsheetId: spreadsheet.id!,
        range: range,
        value: newValue,
      );
    } catch (error) {
      print('Error updating life expenses total: $error');
      return false;
    }
  }

  /// Fetch the latest month's Savings plan from the Plan sheet
  Future<double?> fetchLatestPlanSavings() async {
    try {
      // Find the FinWise spreadsheet
      final spreadsheet = await findSpreadsheetByName('FinWise');

      if (spreadsheet == null) {
        print('FinWise spreadsheet not found');
        return null;
      }

      // Get spreadsheet metadata to find the Plan sheet
      final metadata = await getSpreadsheetMetadata(
        spreadsheetId: spreadsheet.id!,
      );

      if (metadata == null || metadata.sheets == null) {
        print('Unable to get spreadsheet metadata');
        return null;
      }

      // Find the Plan sheet
      final planSheet = metadata.sheets!.firstWhere(
        (sheet) => sheet.properties?.title?.toLowerCase() == 'plan',
        orElse: () => metadata.sheets!.first,
      );

      final sheetName = planSheet.properties?.title ?? 'Plan';

      // Fetch the Plan table data
      final data = await fetchSheetData(
        spreadsheetId: spreadsheet.id!,
        range: '$sheetName!A:Z',
      );

      if (data == null || data.isEmpty) {
        print('No data found in Plan sheet');
        return null;
      }

      // Find the Plan table by looking for "Savings" row
      int savingsRowIndex = -1;
      for (int i = 0; i < data.length; i++) {
        if (data[i].isNotEmpty &&
            data[i][0].toString().toLowerCase() == 'savings') {
          savingsRowIndex = i;
          break;
        }
      }

      if (savingsRowIndex == -1) {
        print('Savings row not found in Plan table');
        return null;
      }

      // Find the last column with data in the Savings row (latest month)
      int lastColumnIndex = -1;
      for (int j = data[savingsRowIndex].length - 1; j >= 0; j--) {
        if (data[savingsRowIndex][j].toString().trim().isNotEmpty &&
            data[savingsRowIndex][j].toString().toLowerCase() != 'savings') {
          lastColumnIndex = j;
          break;
        }
      }

      if (lastColumnIndex == -1) {
        print('No savings plan data found');
        return null;
      }

      // Parse and return the savings plan value
      final savingsValue = data[savingsRowIndex][lastColumnIndex].toString();
      return double.tryParse(savingsValue.replaceAll(',', ''));
    } catch (error) {
      print('Error fetching plan savings: $error');
      return null;
    }
  }

  /// Fetch the latest planned Life expenses from the Plan sheet
  /// Reads from the Life column in the Plan table (columnar structure)
  Future<double?> fetchLatestPlanLife() async {
    try {
      // Find the FinWise spreadsheet
      final spreadsheet = await findSpreadsheetByName('FinWise');

      if (spreadsheet == null) {
        print('FinWise spreadsheet not found');
        return null;
      }

      // Get spreadsheet metadata to find the Plan sheet
      final metadata = await getSpreadsheetMetadata(
        spreadsheetId: spreadsheet.id!,
      );

      if (metadata == null || metadata.sheets == null) {
        print('Unable to get spreadsheet metadata');
        return null;
      }

      // Find the Plan sheet
      final planSheet = metadata.sheets!.firstWhere(
        (sheet) => sheet.properties?.title?.toLowerCase() == 'plan',
        orElse: () => metadata.sheets!.first,
      );

      final sheetName = planSheet.properties?.title ?? 'Plan';

      // Fetch the Plan table data (fetch more columns to include Life)
      final data = await fetchSheetData(
        spreadsheetId: spreadsheet.id!,
        range: '$sheetName!A:Z',
      );

      if (data == null || data.isEmpty) {
        print('No data found in Plan sheet');
        return null;
      }

      // Find the Plan table header row (looking for "Period" in column A)
      int headerRowIndex = -1;
      for (int i = 0; i < data.length; i++) {
        if (data[i].isNotEmpty &&
            data[i][0].toString().toLowerCase().contains('period')) {
          headerRowIndex = i;
          break;
        }
      }

      if (headerRowIndex == -1) {
        print('Plan table header not found (no Period column)');
        return null;
      }

      // Find the "Life" column index in the header row
      // Note: There might be "Life%" column, so we need exact match for "Life" only
      int lifeColumnIndex = -1;
      for (int j = 0; j < data[headerRowIndex].length; j++) {
        final headerValue = data[headerRowIndex][j].toString().trim().toLowerCase();
        // Match "Life" or "Life:" (case-insensitive), but not "Life%" or other variants
        if (headerValue == 'life' || headerValue == 'life:') {
          lifeColumnIndex = j;
          break;
        }
      }

      if (lifeColumnIndex == -1) {
        print('Life column not found in Plan table header. Header: ${data[headerRowIndex]}');
        return null;
      }

      print('Found Life column at index $lifeColumnIndex');

      // Find the last row with data (latest period)
      int lastRowIndex = -1;
      for (int i = data.length - 1; i > headerRowIndex; i--) {
        if (i < data.length &&
            data[i].isNotEmpty &&
            data[i][0].toString().trim().isNotEmpty) {
          lastRowIndex = i;
          break;
        }
      }

      if (lastRowIndex == -1) {
        print('No data rows found in Plan table');
        return null;
      }

      print('Found last row at index $lastRowIndex');

      // Get the Life value from the last row
      if (lifeColumnIndex >= data[lastRowIndex].length) {
        print('Life column index $lifeColumnIndex is out of bounds for row $lastRowIndex');
        return null;
      }

      final lifeValue = data[lastRowIndex][lifeColumnIndex].toString();
      print('Life value from Plan sheet: $lifeValue');

      // Remove €, €, commas, and any whitespace before parsing
      final cleanValue = lifeValue.replaceAll('€', '').replaceAll('€', '').replaceAll(',', '').trim();
      print('Cleaned Life value: $cleanValue');
      return double.tryParse(cleanValue);
    } catch (error) {
      print('Error fetching plan life: $error');
      return null;
    }
  }

  /// Fetch the actual Life expenses total from the Life Expenses table in Finances sheet
  /// Reads from the "Total" column in the Life Expenses table
  Future<double?> fetchActualLifeExpenses() async {
    try {
      // Find the FinWise spreadsheet
      final spreadsheet = await findSpreadsheetByName('FinWise');

      if (spreadsheet == null) {
        print('FinWise spreadsheet not found');
        return null;
      }

      // Get spreadsheet metadata to find the Finances sheet
      final metadata = await getSpreadsheetMetadata(
        spreadsheetId: spreadsheet.id!,
      );

      if (metadata == null || metadata.sheets == null) {
        print('Unable to get spreadsheet metadata');
        return null;
      }

      // Find the Finances sheet
      final financesSheet = metadata.sheets!.firstWhere(
        (sheet) => sheet.properties?.title?.toLowerCase() == 'finances',
        orElse: () => metadata.sheets!.first,
      );

      final sheetName = financesSheet.properties?.title ?? 'Finances';

      // Fetch data from Finances sheet
      final data = await fetchSheetData(
        spreadsheetId: spreadsheet.id!,
        range: '$sheetName!A:Z',
      );

      if (data == null || data.isEmpty) {
        print('No data found in Finances sheet');
        return null;
      }

      // Find the Life Expenses table header row
      // Looking for a row that contains "Life Expenses" or similar
      int lifeExpensesHeaderIndex = -1;
      for (int i = 0; i < data.length; i++) {
        if (data[i].isNotEmpty) {
          final firstCell = data[i][0].toString().toLowerCase().trim();
          // Look for header row of Life Expenses table (might have category names)
          // We'll look for the "Total" column header in the same or next row
          for (int j = 0; j < data[i].length; j++) {
            final cellValue = data[i][j].toString().toLowerCase().trim();
            if (cellValue == 'total' || cellValue == 'total:') {
              // Check if this is part of Life Expenses table
              // by checking previous rows for "Life Expenses" or similar
              bool isLifeExpensesTable = false;
              for (int k = (i - 5 < 0 ? 0 : i - 5); k < i; k++) {
                final rowText = data[k].join(' ').toLowerCase();
                if (rowText.contains('life') && rowText.contains('expense')) {
                  isLifeExpensesTable = true;
                  break;
                }
              }

              if (isLifeExpensesTable || i < 10) { // Assume it's near the top
                lifeExpensesHeaderIndex = i;
                break;
              }
            }
          }
          if (lifeExpensesHeaderIndex != -1) break;
        }
      }

      if (lifeExpensesHeaderIndex == -1) {
        print('Life Expenses table Total column not found');
        return null;
      }

      // Find the "Total" column index
      int totalColumnIndex = -1;
      for (int j = 0; j < data[lifeExpensesHeaderIndex].length; j++) {
        final cellValue = data[lifeExpensesHeaderIndex][j].toString().toLowerCase().trim();
        if (cellValue == 'total' || cellValue == 'total:') {
          totalColumnIndex = j;
          break;
        }
      }

      if (totalColumnIndex == -1) {
        print('Total column not found in Life Expenses table');
        return null;
      }

      print('Found Total column at index $totalColumnIndex in row $lifeExpensesHeaderIndex');

      // Get the value from the row right after the header (should be the total)
      // Typically Life Expenses table has: Header row, then Total row
      int totalRowIndex = lifeExpensesHeaderIndex + 1;

      if (totalRowIndex >= data.length || totalColumnIndex >= data[totalRowIndex].length) {
        print('Total value row out of bounds');
        return null;
      }

      final totalValue = data[totalRowIndex][totalColumnIndex].toString();
      print('Actual Life expenses total: $totalValue');

      // Remove €, €, commas, and any whitespace before parsing
      final cleanValue = totalValue.replaceAll('€', '').replaceAll('€', '').replaceAll(',', '').trim();
      print('Cleaned actual Life value: $cleanValue');
      return double.tryParse(cleanValue);
    } catch (error) {
      print('Error fetching actual life expenses: $error');
      return null;
    }
  }

  /// Fetch Networth data from the Finances sheet
  Future<List<NetworthData>?> fetchNetworthData() async {
    try {
      // Find the FinWise spreadsheet
      final spreadsheet = await findSpreadsheetByName('FinWise');

      if (spreadsheet == null) {
        print('FinWise spreadsheet not found');
        return null;
      }

      // Get spreadsheet metadata to find the Finances sheet
      final metadata = await getSpreadsheetMetadata(
        spreadsheetId: spreadsheet.id!,
      );

      if (metadata == null || metadata.sheets == null) {
        print('Unable to get spreadsheet metadata');
        return null;
      }

      // Find the Finances sheet
      final financesSheet = metadata.sheets!.firstWhere(
        (sheet) => sheet.properties?.title?.toLowerCase() == 'finances',
        orElse: () => metadata.sheets!.first,
      );

      final sheetName = financesSheet.properties?.title ?? 'Finances';

      // Fetch the Networth table data
      // Assuming Networth table starts at row with headers
      final data = await fetchSheetData(
        spreadsheetId: spreadsheet.id!,
        range: '$sheetName!A:H', // Adjust range if needed
      );

      if (data == null || data.isEmpty) {
        print('No data found in Finances sheet');
        return null;
      }

      // Find the Networth table by looking for "Period" header
      int networthStartIndex = -1;
      for (int i = 0; i < data.length; i++) {
        if (data[i].isNotEmpty &&
            data[i][0].toString().toLowerCase().contains('period')) {
          networthStartIndex = i;
          break;
        }
      }

      if (networthStartIndex == -1) {
        print('Networth table not found in Finances sheet');
        return null;
      }

      // Parse data starting from the row after the header
      final networthDataList = <NetworthData>[];
      for (int i = networthStartIndex + 1; i < data.length; i++) {
        final row = data[i];

        // Stop if we hit an empty row or another table
        if (row.isEmpty || row[0].toString().trim().isEmpty) {
          break;
        }

        try {
          final networthData = NetworthData.fromRow(row);
          networthDataList.add(networthData);
        } catch (e) {
          print('Error parsing row $i: $e');
        }
      }

      return networthDataList;
    } catch (error) {
      print('Error fetching networth data: $error');
      return null;
    }
  }

  /// Fetch Portfolio data from the Finances sheet
  /// Portfolio table should have columns: Ticker, Company Name, Exchange, Balance
  Future<List<PortfolioStock>?> fetchPortfolioData() async {
    try {
      // Find the FinWise spreadsheet
      final spreadsheet = await findSpreadsheetByName('FinWise');

      if (spreadsheet == null) {
        print('FinWise spreadsheet not found');
        return null;
      }

      // Get spreadsheet metadata to find the Finances sheet
      final metadata = await getSpreadsheetMetadata(
        spreadsheetId: spreadsheet.id!,
      );

      if (metadata == null || metadata.sheets == null) {
        print('Unable to get spreadsheet metadata');
        return null;
      }

      // Find the Finances sheet
      final financesSheet = metadata.sheets!.firstWhere(
        (sheet) => sheet.properties?.title?.toLowerCase() == 'finances',
        orElse: () => metadata.sheets!.first,
      );

      final sheetName = financesSheet.properties?.title ?? 'Finances';

      // Fetch the Portfolio table data
      // We need to find the Portfolio table within the Finances sheet
      final data = await fetchSheetData(
        spreadsheetId: spreadsheet.id!,
        range: '$sheetName!A:Z', // Fetch broader range to find Portfolio table
      );

      if (data == null || data.isEmpty) {
        print('No data found in Finances sheet');
        return null;
      }

      // Find the Portfolio table by looking for a header row with "Ticker" or "Portfolio"
      int portfolioStartIndex = -1;
      for (int i = 0; i < data.length; i++) {
        if (data[i].isNotEmpty) {
          final rowText = data[i].join(' ').toLowerCase();
          // Look for "Portfolio" section marker or "Ticker" column header
          if (rowText.contains('portfolio')) {
            // Check next few rows for actual data header
            for (int j = i; j < (i + 5 < data.length ? i + 5 : data.length); j++) {
              if (data[j].isNotEmpty &&
                  data[j][0].toString().toLowerCase().contains('ticker')) {
                portfolioStartIndex = j;
                break;
              }
            }
            if (portfolioStartIndex != -1) break;
          }
          // Also directly check for "Ticker" as first column
          if (data[i][0].toString().toLowerCase().contains('ticker')) {
            portfolioStartIndex = i;
            break;
          }
        }
      }

      if (portfolioStartIndex == -1) {
        print('Portfolio table not found in Finances sheet');
        return null;
      }

      print('Found Portfolio table starting at row $portfolioStartIndex');

      // Parse data starting from the row after the header
      final portfolioDataList = <PortfolioStock>[];
      for (int i = portfolioStartIndex + 1; i < data.length; i++) {
        final row = data[i];

        // Stop if we hit an empty row or another table
        if (row.isEmpty || row[0].toString().trim().isEmpty) {
          break;
        }

        try {
          final stock = PortfolioStock.fromRow(row);
          portfolioDataList.add(stock);
          print('Parsed stock: ${stock.ticker} - ${stock.balance}');
        } catch (e) {
          print('Error parsing portfolio row $i: $e');
        }
      }

      return portfolioDataList;
    } catch (error) {
      print('Error fetching portfolio data: $error');
      return null;
    }
  }

  /// Fetch current month's Plan data from Plan table
  /// Returns a map with all plan values for the current month
  Future<Map<String, dynamic>?> fetchCurrentMonthPlan() async {
    try {
      final spreadsheet = await findSpreadsheetByName('FinWise');
      if (spreadsheet == null) {
        print('FinWise spreadsheet not found');
        return null;
      }

      final metadata = await getSpreadsheetMetadata(
        spreadsheetId: spreadsheet.id!,
      );

      if (metadata == null || metadata.sheets == null) {
        print('Unable to get spreadsheet metadata');
        return null;
      }

      // Find the Plan sheet
      final planSheet = metadata.sheets!.firstWhere(
        (sheet) => sheet.properties?.title?.toLowerCase() == 'plan',
        orElse: () => metadata.sheets!.first,
      );

      final sheetName = planSheet.properties?.title ?? 'Plan';

      // Fetch the Plan table data
      final data = await fetchSheetData(
        spreadsheetId: spreadsheet.id!,
        range: '$sheetName!A:Z',
      );

      if (data == null || data.isEmpty) {
        print('No data found in Plan sheet');
        return null;
      }

      // Find the header row (looking for "Period")
      int headerRowIndex = -1;
      for (int i = 0; i < data.length; i++) {
        if (data[i].isNotEmpty &&
            data[i][0].toString().toLowerCase().contains('period')) {
          headerRowIndex = i;
          break;
        }
      }

      if (headerRowIndex == -1) {
        print('Plan table header not found');
        return null;
      }

      // Find the current month row (last non-empty row)
      int currentMonthRow = -1;
      for (int i = data.length - 1; i > headerRowIndex; i--) {
        if (data[i].isNotEmpty && data[i][0].toString().trim().isNotEmpty) {
          currentMonthRow = i;
          break;
        }
      }

      if (currentMonthRow == -1) {
        print('No data rows found in Plan table');
        return null;
      }

      // Build column index map
      final Map<String, int> columnMap = {};
      for (int j = 0; j < data[headerRowIndex].length; j++) {
        final header = data[headerRowIndex][j].toString().trim().toLowerCase();
        columnMap[header] = j;
      }

      print('Plan table column map: $columnMap');
      print('Current month row index: $currentMonthRow');
      if (currentMonthRow < data.length) {
        print('Current month row data: ${data[currentMonthRow]}');
      }

      // Helper function to get value from row
      double? getValue(List<String> columnKeys) {
        for (final columnKey in columnKeys) {
          final index = columnMap[columnKey];
          if (index == null) continue;
          if (currentMonthRow >= data.length) continue;
          if (index >= data[currentMonthRow].length) continue;

          final value = data[currentMonthRow][index].toString().trim();
          if (value.isEmpty) continue;

          // Remove currency symbols, percentage signs, and parse
          final cleanValue = value.replaceAll(RegExp(r'[€$,%\s]'), '');
          final parsed = double.tryParse(cleanValue);
          if (parsed != null) {
            print('Found value for $columnKey at index $index: $value -> $parsed');
            return parsed;
          }
        }
        return null;
      }

      final planData = {
        'period': data[currentMonthRow][0].toString(),
        'incomesPercent': getValue(['incomes %', 'incomes%']),
        'incomes': getValue(['incomes:', 'incomes']),
        'savingsPercent': getValue(['savings %', 'savings%']),
        'savings': getValue(['savings:', 'savings']),
        'investmentsPercent': getValue(['investments %', 'investments%']),
        'investments': getValue(['investments:', 'investments']),
        'expensesPercent': getValue(['expenses %', 'expenses%']),
        'expenses': getValue(['expenses:', 'expenses']),
        'lifePercent': getValue(['life%', 'life %']),
        'life': getValue(['life:', 'life']),
        'rowIndex': currentMonthRow,
        'spreadsheetId': spreadsheet.id!,
        'sheetName': sheetName,
        'columnMap': columnMap,
      };

      print('Parsed plan data: $planData');
      return planData;
    } catch (error) {
      print('Error fetching current month plan: $error');
      return null;
    }
  }

  /// Update Plan table values for current month
  /// Updates Savings%, Savings, Investments%, Investments and recalculates Life%, Life
  Future<bool> updateCurrentMonthPlan({
    required double savingsPercent,
    required double savings,
    required double investmentsPercent,
    required double investments,
  }) async {
    try {
      // First, fetch current plan to get structure info
      final currentPlan = await fetchCurrentMonthPlan();
      if (currentPlan == null) {
        print('Could not fetch current plan data');
        return false;
      }

      final spreadsheetId = currentPlan['spreadsheetId'] as String;
      final sheetName = currentPlan['sheetName'] as String;
      final rowIndex = currentPlan['rowIndex'] as int;
      final columnMap = currentPlan['columnMap'] as Map<String, int>;

      // Get Incomes and Expenses from current plan
      final incomes = currentPlan['incomes'] as double? ?? 0.0;
      final expenses = currentPlan['expenses'] as double? ?? 0.0;

      // Calculate Life
      final life = incomes - (savings + investments + expenses);
      final lifePercent = incomes > 0 ? (life / incomes) * 100 : 0.0;

      // Prepare batch update
      final List<sheets.ValueRange> updates = [];

      // Helper to add update
      void addUpdate(String columnKey, dynamic value) {
        final colIndex = columnMap[columnKey];
        if (colIndex != null) {
          // Convert column index to letter (0=A, 1=B, etc.)
          final colLetter = String.fromCharCode(65 + colIndex);
          final range = '$sheetName!$colLetter${rowIndex + 1}';
          updates.add(sheets.ValueRange(
            range: range,
            values: [[value]],
          ));
        }
      }

      // Add updates for each field
      // Format percentages as "XX%" for Excel
      addUpdate('savings %', '${savingsPercent.toStringAsFixed(0)}%');
      addUpdate('savings%', '${savingsPercent.toStringAsFixed(0)}%');
      addUpdate('savings', savings);
      addUpdate('savings:', savings);
      addUpdate('investments %', '${investmentsPercent.toStringAsFixed(0)}%');
      addUpdate('investments%', '${investmentsPercent.toStringAsFixed(0)}%');
      addUpdate('investments', investments);
      addUpdate('investments:', investments);
      addUpdate('life%', '${lifePercent.toStringAsFixed(0)}%');
      addUpdate('life %', '${lifePercent.toStringAsFixed(0)}%');
      addUpdate('life', life);
      addUpdate('life:', life);

      if (updates.isEmpty) {
        print('No columns found to update');
        return false;
      }

      // Execute batch update
      final client = await _authService.getAuthenticatedClient();
      if (client == null) {
        print('Not authenticated');
        return false;
      }

      final sheetsApi = sheets.SheetsApi(client);
      final batchUpdate = sheets.BatchUpdateValuesRequest(
        valueInputOption: 'USER_ENTERED',
        data: updates,
      );

      await sheetsApi.spreadsheets.values.batchUpdate(
        batchUpdate,
        spreadsheetId,
      );

      print('Successfully updated Plan table');
      return true;
    } catch (error) {
      print('Error updating plan: $error');
      return false;
    }
  }

  /// Fetch latest Incomes from Networth table
  Future<double?> fetchLatestIncome() async {
    try {
      final networthData = await fetchNetworthData();
      if (networthData == null || networthData.isEmpty) {
        print('No networth data found');
        return null;
      }

      // Get the latest entry's incomes
      final latestIncome = networthData.last.incomes;
      print('Latest income from Networth: $latestIncome');
      return latestIncome;
    } catch (error) {
      print('Error fetching latest income: $error');
      return null;
    }
  }

  /// Fetch fixed expenses from the Plan sheet
  /// Returns a map of category name to amount
  Future<Map<String, double>?> fetchFixedExpenses() async {
    try {
      // Find the FinWise spreadsheet
      final spreadsheet = await findSpreadsheetByName('FinWise');

      if (spreadsheet == null) {
        print('FinWise spreadsheet not found');
        return null;
      }

      // Get spreadsheet metadata to find the Plan sheet
      final metadata = await getSpreadsheetMetadata(
        spreadsheetId: spreadsheet.id!,
      );

      if (metadata == null || metadata.sheets == null || metadata.sheets!.isEmpty) {
        print('No sheets found in spreadsheet');
        return null;
      }

      // Find the Plan sheet
      final planSheet = metadata.sheets!.firstWhere(
        (sheet) => sheet.properties?.title?.toLowerCase() == 'plan',
        orElse: () => metadata.sheets!.first,
      );

      final sheetName = planSheet.properties?.title ?? 'Plan';

      // Fetch the Plan sheet data
      final data = await fetchSheetData(
        spreadsheetId: spreadsheet.id!,
        range: '$sheetName!A:Z',
      );

      if (data == null || data.isEmpty) {
        print('No data found in Plan sheet');
        return null;
      }

      // Find the "Expenses" section header row
      // Looking for a row that has "Expenses" in the first column
      int expensesHeaderRow = -1;
      for (int i = 0; i < data.length; i++) {
        if (data[i].isNotEmpty) {
          final firstCell = data[i][0].toString().toLowerCase().trim();
          if (firstCell == 'expenses') {
            expensesHeaderRow = i;
            break;
          }
        }
      }

      if (expensesHeaderRow == -1) {
        print('Expenses section not found in Plan sheet');
        return {};
      }

      // Read category-value pairs from rows after the Expenses header
      // Stop when we hit an empty row or another section header
      final Map<String, double> expenses = {};

      for (int i = expensesHeaderRow + 1; i < data.length; i++) {
        if (data[i].isEmpty || data[i][0].toString().trim().isEmpty) {
          // Empty row - end of expenses section
          break;
        }

        final category = data[i][0].toString().trim();

        // Check if this is a new section header (typically single words like "Life", "Total", etc.)
        if (category.toLowerCase() == 'life' ||
            category.toLowerCase() == 'total' ||
            category.toLowerCase() == 'period' ||
            category.toLowerCase() == 'incomes' ||
            category.toLowerCase() == 'savings' ||
            category.toLowerCase() == 'investments') {
          // Hit next section
          break;
        }

        // Get the amount from column B (index 1)
        if (data[i].length > 1) {
          final valueStr = data[i][1].toString().trim();

          // Parse the value (remove currency symbols, commas, etc.)
          final cleanedValue = valueStr
              .replaceAll(RegExp(r'[€$,\s]'), '')
              .replaceAll('.', '')  // Remove thousand separators
              .replaceAll(',', '.'); // Replace comma decimal with dot

          final amount = double.tryParse(cleanedValue);

          if (amount != null && amount > 0) {
            expenses[category] = amount;
          }
        }
      }

      print('Fetched ${expenses.length} fixed expenses: $expenses');
      return expenses;
    } catch (error) {
      print('Error fetching fixed expenses: $error');
      return null;
    }
  }

  /// Update fixed expenses in the Plan sheet
  /// Takes a map of category name to amount
  Future<bool> updateFixedExpenses(Map<String, double> expenses) async {
    try {
      // Find the FinWise spreadsheet
      final spreadsheet = await findSpreadsheetByName('FinWise');

      if (spreadsheet == null) {
        print('FinWise spreadsheet not found');
        return false;
      }

      // Get spreadsheet metadata to find the Plan sheet
      final metadata = await getSpreadsheetMetadata(
        spreadsheetId: spreadsheet.id!,
      );

      if (metadata == null || metadata.sheets == null || metadata.sheets!.isEmpty) {
        print('No sheets found in spreadsheet');
        return false;
      }

      // Find the Plan sheet
      final planSheet = metadata.sheets!.firstWhere(
        (sheet) => sheet.properties?.title?.toLowerCase() == 'plan',
        orElse: () => metadata.sheets!.first,
      );

      final sheetName = planSheet.properties?.title ?? 'Plan';

      // Fetch current data
      final data = await fetchSheetData(
        spreadsheetId: spreadsheet.id!,
        range: '$sheetName!A:Z',
      );

      if (data == null || data.isEmpty) {
        print('No data found in Plan sheet');
        return false;
      }

      // Find the "Expenses" section header row
      int expensesHeaderRow = -1;
      for (int i = 0; i < data.length; i++) {
        if (data[i].isNotEmpty) {
          final firstCell = data[i][0].toString().toLowerCase().trim();
          if (firstCell == 'expenses') {
            expensesHeaderRow = i;
            break;
          }
        }
      }

      if (expensesHeaderRow == -1) {
        print('Expenses section not found in Plan sheet');
        return false;
      }

      // Find where the expenses data ends
      int expensesEndRow = expensesHeaderRow + 1;
      for (int i = expensesHeaderRow + 1; i < data.length; i++) {
        if (data[i].isEmpty || data[i][0].toString().trim().isEmpty) {
          expensesEndRow = i;
          break;
        }

        final category = data[i][0].toString().trim().toLowerCase();

        // Check if this is a new section header
        if (category == 'life' || category == 'total' ||
            category == 'period' || category == 'incomes' ||
            category == 'savings' || category == 'investments') {
          expensesEndRow = i;
          break;
        }
      }

      // Calculate how many rows to clear
      final rowsToClear = expensesEndRow - expensesHeaderRow - 1;

      // Get the authenticated client for API calls
      final client = await _authService.getAuthenticatedClient();

      if (client == null) {
        print('Not authenticated. Please sign in first.');
        return false;
      }

      final sheetsApi = sheets.SheetsApi(client);

      // Clear existing expenses data if any
      if (rowsToClear > 0) {
        final clearRange = '$sheetName!A${expensesHeaderRow + 2}:B${expensesEndRow}';

        await sheetsApi.spreadsheets.values.clear(
          sheets.ClearValuesRequest(),
          spreadsheet.id!,
          clearRange,
        );
      }

      // Write new expenses data
      if (expenses.isNotEmpty) {
        final values = expenses.entries.map((entry) {
          return [entry.key, entry.value];
        }).toList();

        final writeRange = '$sheetName!A${expensesHeaderRow + 2}:B${expensesHeaderRow + 1 + expenses.length}';

        await sheetsApi.spreadsheets.values.update(
          sheets.ValueRange(values: values),
          spreadsheet.id!,
          writeRange,
          valueInputOption: 'USER_ENTERED',
        );
      }

      // Recalculate the total expenses in Plan table
      await _recalculateExpensesInPlan(spreadsheet.id!, sheetName);

      print('Fixed expenses updated successfully');
      return true;
    } catch (error) {
      print('Error updating fixed expenses: $error');
      return false;
    }
  }

  /// Recalculate the total expenses in the Plan table
  /// This updates the "expenses:" column in the current month row
  Future<void> _recalculateExpensesInPlan(String spreadsheetId, String sheetName) async {
    try {
      // Fetch fixed expenses
      final fixedExpenses = await fetchFixedExpenses();

      if (fixedExpenses == null || fixedExpenses.isEmpty) {
        print('No fixed expenses to calculate');
        return;
      }

      // Calculate total
      final total = fixedExpenses.values.fold(0.0, (sum, amount) => sum + amount);

      // Find the current month row in the Plan table and update the expenses column
      final planData = await fetchCurrentMonthPlan();

      if (planData == null) {
        print('Could not fetch current month plan data');
        return;
      }

      final rowIndex = planData['rowIndex'] as int;
      final columnMap = planData['columnMap'] as Map<String, int>;

      // Find expenses column
      int? expensesColIndex;
      for (final entry in columnMap.entries) {
        final key = entry.key.toLowerCase().trim();
        if (key == 'expenses:' || key == 'expenses') {
          expensesColIndex = entry.value;
          break;
        }
      }

      if (expensesColIndex == null) {
        print('Expenses column not found in Plan table');
        return;
      }

      // Update the expenses value
      final columnLetter = String.fromCharCode(65 + expensesColIndex); // A=65
      final updateRange = '$sheetName!$columnLetter${rowIndex + 1}'; // +1 for 1-based indexing

      await updateCellValue(
        spreadsheetId: spreadsheetId,
        range: updateRange,
        value: total,
      );

      print('Recalculated expenses total: $total');
    } catch (error) {
      print('Error recalculating expenses in Plan: $error');
    }
  }

  /// Fetch all goals from the Plan sheet
  /// Returns a list of Goal objects
  Future<List<Goal>?> fetchGoals() async {
    try {
      // Find the FinWise spreadsheet
      final spreadsheet = await findSpreadsheetByName('FinWise');

      if (spreadsheet == null) {
        print('FinWise spreadsheet not found');
        return null;
      }

      // Get spreadsheet metadata to find the Plan sheet
      final metadata = await getSpreadsheetMetadata(
        spreadsheetId: spreadsheet.id!,
      );

      if (metadata == null || metadata.sheets == null || metadata.sheets!.isEmpty) {
        print('No sheets found in spreadsheet');
        return null;
      }

      // Find the Plan sheet
      final planSheet = metadata.sheets!.firstWhere(
        (sheet) => sheet.properties?.title?.toLowerCase() == 'plan',
        orElse: () => metadata.sheets!.first,
      );

      final sheetName = planSheet.properties?.title ?? 'Plan';

      // Fetch the Plan sheet data
      final data = await fetchSheetData(
        spreadsheetId: spreadsheet.id!,
        range: '$sheetName!A:Z',
      );

      if (data == null || data.isEmpty) {
        print('No data found in Plan sheet');
        return null;
      }

      // Find the "Goals" section header row
      int goalsHeaderRow = -1;
      for (int i = 0; i < data.length; i++) {
        if (data[i].isNotEmpty) {
          final firstCell = data[i][0].toString().toLowerCase().trim();
          if (firstCell == 'goals') {
            goalsHeaderRow = i;
            break;
          }
        }
      }

      if (goalsHeaderRow == -1) {
        print('Goals section not found in Plan sheet');
        return [];
      }

      // Read goal data from rows after the Goals header
      // Expected format: Name | Target Amount | Current Amount | Monthly Amount | Deadline
      final List<Goal> goals = [];

      for (int i = goalsHeaderRow + 1; i < data.length; i++) {
        if (data[i].isEmpty || data[i][0].toString().trim().isEmpty) {
          // Empty row - end of goals section
          break;
        }

        final name = data[i][0].toString().trim();

        // Check if this is a new section header
        if (name.toLowerCase() == 'expenses' ||
            name.toLowerCase() == 'life' ||
            name.toLowerCase() == 'total' ||
            name.toLowerCase() == 'period' ||
            name.toLowerCase() == 'incomes' ||
            name.toLowerCase() == 'savings' ||
            name.toLowerCase() == 'investments') {
          // Hit next section
          break;
        }

        // Parse goal data
        if (data[i].length >= 4) {
          final targetStr = data[i][1].toString().trim();
          final currentStr = data[i][2].toString().trim();
          final monthlyStr = data[i][3].toString().trim();
          final deadlineStr = data[i].length > 4 ? data[i][4].toString().trim() : '';

          // Parse amounts
          final target = double.tryParse(
                targetStr.replaceAll(RegExp(r'[€$,\s]'), '').replaceAll('.', '').replaceAll(',', '.'),
              ) ??
              0.0;

          final current = double.tryParse(
                currentStr.replaceAll(RegExp(r'[€$,\s]'), '').replaceAll('.', '').replaceAll(',', '.'),
              ) ??
              0.0;

          final monthly = double.tryParse(
                monthlyStr.replaceAll(RegExp(r'[€$,\s]'), '').replaceAll('.', '').replaceAll(',', '.'),
              ) ??
              0.0;

          // Parse deadline if present
          DateTime? deadline;
          if (deadlineStr.isNotEmpty) {
            try {
              deadline = DateTime.parse(deadlineStr);
            } catch (e) {
              // Ignore parse errors
            }
          }

          goals.add(Goal(
            id: '${name}_${i}', // Simple ID based on name and row
            name: name,
            targetAmount: target,
            currentAmount: current,
            monthlyAmount: monthly,
            deadline: deadline,
          ));
        }
      }

      print('Fetched ${goals.length} goals: ${goals.map((g) => g.name).toList()}');
      return goals;
    } catch (error) {
      print('Error fetching goals: $error');
      return null;
    }
  }

  /// Update goals in the Plan sheet
  /// Takes a list of Goal objects
  Future<bool> updateGoals(List<Goal> goals) async {
    try {
      // Find the FinWise spreadsheet
      final spreadsheet = await findSpreadsheetByName('FinWise');

      if (spreadsheet == null) {
        print('FinWise spreadsheet not found');
        return false;
      }

      // Get spreadsheet metadata to find the Plan sheet
      final metadata = await getSpreadsheetMetadata(
        spreadsheetId: spreadsheet.id!,
      );

      if (metadata == null || metadata.sheets == null || metadata.sheets!.isEmpty) {
        print('No sheets found in spreadsheet');
        return false;
      }

      // Find the Plan sheet
      final planSheet = metadata.sheets!.firstWhere(
        (sheet) => sheet.properties?.title?.toLowerCase() == 'plan',
        orElse: () => metadata.sheets!.first,
      );

      final sheetName = planSheet.properties?.title ?? 'Plan';

      // Fetch current data
      final data = await fetchSheetData(
        spreadsheetId: spreadsheet.id!,
        range: '$sheetName!A:Z',
      );

      if (data == null || data.isEmpty) {
        print('No data found in Plan sheet');
        return false;
      }

      // Find the "Goals" section header row
      int goalsHeaderRow = -1;
      for (int i = 0; i < data.length; i++) {
        if (data[i].isNotEmpty) {
          final firstCell = data[i][0].toString().toLowerCase().trim();
          if (firstCell == 'goals') {
            goalsHeaderRow = i;
            break;
          }
        }
      }

      if (goalsHeaderRow == -1) {
        print('Goals section not found in Plan sheet');
        return false;
      }

      // Find where the goals data ends
      int goalsEndRow = goalsHeaderRow + 1;
      for (int i = goalsHeaderRow + 1; i < data.length; i++) {
        if (data[i].isEmpty || data[i][0].toString().trim().isEmpty) {
          goalsEndRow = i;
          break;
        }

        final name = data[i][0].toString().trim().toLowerCase();

        // Check if this is a new section header
        if (name == 'expenses' ||
            name == 'life' ||
            name == 'total' ||
            name == 'period' ||
            name == 'incomes' ||
            name == 'savings' ||
            name == 'investments') {
          goalsEndRow = i;
          break;
        }
      }

      // Get the authenticated client for API calls
      final client = await _authService.getAuthenticatedClient();

      if (client == null) {
        print('Not authenticated. Please sign in first.');
        return false;
      }

      final sheetsApi = sheets.SheetsApi(client);

      // Clear existing goals data if any
      final rowsToClear = goalsEndRow - goalsHeaderRow - 1;
      if (rowsToClear > 0) {
        final clearRange = '$sheetName!A${goalsHeaderRow + 2}:E${goalsEndRow}';

        await sheetsApi.spreadsheets.values.clear(
          sheets.ClearValuesRequest(),
          spreadsheet.id!,
          clearRange,
        );
      }

      // Write new goals data
      if (goals.isNotEmpty) {
        final values = goals.map((goal) {
          return [
            goal.name,
            goal.targetAmount,
            goal.currentAmount,
            goal.monthlyAmount,
            goal.deadline?.toIso8601String() ?? '',
          ];
        }).toList();

        final writeRange = '$sheetName!A${goalsHeaderRow + 2}:E${goalsHeaderRow + 1 + goals.length}';

        await sheetsApi.spreadsheets.values.update(
          sheets.ValueRange(values: values),
          spreadsheet.id!,
          writeRange,
          valueInputOption: 'USER_ENTERED',
        );
      }

      // Update fixed expenses to include goal monthly amounts
      await _updateFixedExpensesWithGoals(spreadsheet.id!, goals);

      print('Goals updated successfully');
      return true;
    } catch (error) {
      print('Error updating goals: $error');
      return false;
    }
  }

  /// Update fixed expenses to include monthly amounts from goals
  Future<void> _updateFixedExpensesWithGoals(String spreadsheetId, List<Goal> goals) async {
    try {
      // Fetch current fixed expenses
      final fixedExpenses = await fetchFixedExpenses() ?? {};

      // Remove old goal entries (entries starting with "Goal:")
      fixedExpenses.removeWhere((key, value) => key.startsWith('Goal:'));

      // Add new goal entries
      for (final goal in goals) {
        if (goal.monthlyAmount > 0) {
          fixedExpenses['Goal: ${goal.name}'] = goal.monthlyAmount;
        }
      }

      // Update fixed expenses with the new data
      await updateFixedExpenses(fixedExpenses);

      print('Updated fixed expenses with goals');
    } catch (error) {
      print('Error updating fixed expenses with goals: $error');
    }
  }
}
