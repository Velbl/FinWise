import 'package:googleapis/sheets/v4.dart' as sheets;
import 'package:googleapis/drive/v3.dart' as drive;
import 'google_auth_service.dart';
import '../models/networth_data.dart';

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
}
