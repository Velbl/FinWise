import 'package:googleapis/sheets/v4.dart' as sheets;
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:intl/intl.dart';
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

  /// Fetch all Life Expenses from the Life Expenses table in Finances sheet
  /// Returns a list of maps with 'name' and 'amount' keys
  Future<List<Map<String, dynamic>>?> fetchLifeExpensesTable() async {
    try {
      // Get authenticated client
      final client = await GoogleAuthService().getAuthenticatedClient();
      if (client == null) {
        print('Not authenticated');
        return null;
      }

      final sheetsApi = sheets.SheetsApi(client);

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

      // Fetch Life Expenses table data (columns J=Name, K=Amount, L2=Total)
      // We'll fetch a reasonable range to get all expenses
      final range = '$sheetName!J2:K100'; // Exclude Total column, fetch rows 2-100

      final response = await sheetsApi.spreadsheets.values.get(
        spreadsheet.id!,
        range,
        valueRenderOption: 'UNFORMATTED_VALUE',
      );

      if (response.values == null || response.values!.isEmpty) {
        print('No life expenses data found');
        return [];
      }

      final List<Map<String, dynamic>> expenses = [];

      for (final row in response.values!) {
        if (row.isEmpty || row.length < 2) continue;

        final name = row[0]?.toString().trim();
        final amountValue = row[1];

        // Skip empty rows or header rows
        if (name == null || name.isEmpty || name.toLowerCase() == 'total:') continue;

        // Parse amount
        final amount = amountValue is num
            ? amountValue.toDouble()
            : (double.tryParse(amountValue.toString()) ?? 0.0);

        expenses.add({
          'name': name,
          'amount': amount,
        });
      }

      print('Fetched ${expenses.length} life expenses');
      return expenses;
    } catch (error) {
      print('Error fetching life expenses table: $error');
      return null;
    }
  }

  /// Add a new Life Expense to the Life Expenses table
  Future<bool> addLifeExpense(String name, double amount) async {
    try {
      // Get authenticated client
      final client = await GoogleAuthService().getAuthenticatedClient();
      if (client == null) {
        print('Not authenticated');
        return false;
      }

      final sheetsApi = sheets.SheetsApi(client);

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

      // Find the last row with data in Life Expenses table
      final checkRange = '$sheetName!J2:K100';
      final checkResponse = await sheetsApi.spreadsheets.values.get(
        spreadsheet.id!,
        checkRange,
        valueRenderOption: 'UNFORMATTED_VALUE',
      );

      int lastRow = 1; // Start from row 2 (index 1)
      if (checkResponse.values != null && checkResponse.values!.isNotEmpty) {
        // Find the last non-empty row
        for (int i = 0; i < checkResponse.values!.length; i++) {
          final row = checkResponse.values![i];
          if (row.isNotEmpty && row[0] != null && row[0].toString().trim().isNotEmpty) {
            lastRow = i + 2; // +2 because we start from row 2
          }
        }
      }

      // Insert new row at lastRow + 1
      final newRow = lastRow + 1;
      final range = '$sheetName!J$newRow:K$newRow';

      final valueRange = sheets.ValueRange(
        range: range,
        values: [[name, amount]],
      );

      await sheetsApi.spreadsheets.values.update(
        valueRange,
        spreadsheet.id!,
        range,
        valueInputOption: 'USER_ENTERED',
      );

      // Update timestamp in M2
      await _updateLifeExpensesTimestamp(spreadsheet.id!, sheetName, sheetsApi);

      print('Added life expense: $name = $amount at row $newRow');
      return true;
    } catch (error) {
      print('Error adding life expense: $error');
      return false;
    }
  }

  /// Update all Life Expenses in a single batch operation (OPTIMIZED)
  /// Replaces clear + multiple adds with ONE API call
  Future<bool> updateLifeExpensesTableBatch(Map<String, double> expenses) async {
    try {
      // Get authenticated client
      final client = await GoogleAuthService().getAuthenticatedClient();
      if (client == null) {
        print('Not authenticated');
        return false;
      }

      final sheetsApi = sheets.SheetsApi(client);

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

      // Build the data rows (all expenses at once)
      final List<List<Object?>> rows = [];
      for (final entry in expenses.entries) {
        rows.add([entry.key, entry.value]);
      }

      // Use batchUpdate for atomic operation: clear + write in one call
      final batchUpdateRequest = sheets.BatchUpdateValuesRequest(
        valueInputOption: 'USER_ENTERED',
        data: [
          // First clear the existing data
          sheets.ValueRange.fromJson({
            'range': '$sheetName!J2:K100',
            'values': [], // Empty = clear
          }),
          // Then write all new data
          sheets.ValueRange.fromJson({
            'range': '$sheetName!J2:K${1 + rows.length}',
            'values': rows,
          }),
        ],
      );

      await sheetsApi.spreadsheets.values.batchUpdate(
        batchUpdateRequest,
        spreadsheet.id!,
      );

      // Update timestamp
      await _updateLifeExpensesTimestamp(spreadsheet.id!, sheetName, sheetsApi);

      print('Batch updated ${expenses.length} life expenses in ONE API call');
      return true;
    } catch (error) {
      print('Error batch updating life expenses: $error');
      return false;
    }
  }

  /// Clear all Life Expenses from the Life Expenses table (keep only headers)
  Future<bool> clearLifeExpensesTable() async {
    try {
      // Get authenticated client
      final client = await GoogleAuthService().getAuthenticatedClient();
      if (client == null) {
        print('Not authenticated');
        return false;
      }

      final sheetsApi = sheets.SheetsApi(client);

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

      // Clear data rows (from row 2 onwards, columns J and K)
      final range = '$sheetName!J2:K100';

      await sheetsApi.spreadsheets.values.clear(
        sheets.ClearValuesRequest(),
        spreadsheet.id!,
        range,
      );

      // Update timestamp in M2
      await _updateLifeExpensesTimestamp(spreadsheet.id!, sheetName, sheetsApi);

      print('Cleared all life expenses from table');
      return true;
    } catch (error) {
      print('Error clearing life expenses table: $error');
      return false;
    }
  }

  /// Fetch the last Life Expenses modification timestamp from M2
  Future<String?> fetchLifeExpensesTimestamp() async {
    try {
      final client = await GoogleAuthService().getAuthenticatedClient();
      if (client == null) {
        print('Not authenticated');
        return null;
      }

      final sheetsApi = sheets.SheetsApi(client);

      final spreadsheet = await findSpreadsheetByName('FinWise');
      if (spreadsheet == null) {
        print('FinWise spreadsheet not found');
        return null;
      }

      const sheetName = 'Finances';
      final timestampRange = '$sheetName!M2';

      final response = await sheetsApi.spreadsheets.values.get(
        spreadsheet.id!,
        timestampRange,
        valueRenderOption: 'FORMATTED_VALUE',
      );

      if (response.values != null &&
          response.values!.isNotEmpty &&
          response.values![0].isNotEmpty) {
        final timestamp = response.values![0][0]?.toString();
        print('Fetched Life Expenses timestamp from M2: $timestamp');
        return timestamp;
      }

      return null;
    } catch (error) {
      print('Error fetching Life Expenses timestamp: $error');
      return null;
    }
  }

  /// Update the timestamp in M2 with current date and time
  Future<void> _updateLifeExpensesTimestamp(
    String spreadsheetId,
    String sheetName,
    sheets.SheetsApi sheetsApi,
  ) async {
    try {
      final now = DateTime.now();
      final timestamp = DateFormat('MMM d, yyyy \'at\' HH:mm').format(now);

      final timestampRange = '$sheetName!M2';
      final timestampValueRange = sheets.ValueRange(
        range: timestampRange,
        values: [[timestamp]],
      );

      await sheetsApi.spreadsheets.values.update(
        timestampValueRange,
        spreadsheetId,
        timestampRange,
        valueInputOption: 'USER_ENTERED',
      );

      print('Updated Life Expenses timestamp in M2: $timestamp');
    } catch (error) {
      print('Error updating Life Expenses timestamp: $error');
    }
  }

  /// Fetch Fixed Expenses from the Fixed Expenses table in Finances sheet
  /// Returns a map of expense name to amount
  Future<Map<String, double>?> fetchFixedExpensesFromFinances() async {
    try {
      // Get authenticated client
      final client = await GoogleAuthService().getAuthenticatedClient();
      if (client == null) {
        print('Not authenticated');
        return null;
      }

      final sheetsApi = sheets.SheetsApi(client);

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

      // Fetch Fixed Expenses table data (columns O=Name, P=Amount, Q2=Total)
      // Pre-configured expenses in O2:P10, user-added from O11 onwards
      final range = '$sheetName!O2:P100'; // Fetch rows 2-100 (both pre-configured and user-added)

      final response = await sheetsApi.spreadsheets.values.get(
        spreadsheet.id!,
        range,
        valueRenderOption: 'UNFORMATTED_VALUE',
      );

      if (response.values == null || response.values!.isEmpty) {
        print('No fixed expenses data found in Finances sheet');
        return {};
      }

      final Map<String, double> expenses = {};

      for (final row in response.values!) {
        if (row.isEmpty || row.length < 2) continue;

        final name = row[0]?.toString().trim();
        final amountValue = row[1];

        // Skip empty rows or header rows or Total row
        if (name == null || name.isEmpty || name.toLowerCase() == 'total:' || name.toLowerCase() == 'name:') continue;

        // Parse amount
        final amount = amountValue is num
            ? amountValue.toDouble()
            : (double.tryParse(amountValue.toString()) ?? 0.0);

        // Skip if amount is null, zero, or invalid
        if (amountValue == null || amount == 0.0) continue;

        expenses[name] = amount;
      }

      print('Fetched ${expenses.length} fixed expenses from Finances sheet');
      return expenses;
    } catch (error) {
      print('Error fetching fixed expenses from Finances sheet: $error');
      return null;
    }
  }

  /// Update Fixed Expenses in the Fixed Expenses table in Finances sheet
  /// Takes a map of expense name to amount
  Future<bool> updateFixedExpensesInFinances(Map<String, double> expenses) async {
    try {
      // Get authenticated client
      final client = await GoogleAuthService().getAuthenticatedClient();
      if (client == null) {
        print('Not authenticated');
        return false;
      }

      final sheetsApi = sheets.SheetsApi(client);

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

      // Prepare data rows
      final List<List<dynamic>> rows = [];
      for (final entry in expenses.entries) {
        rows.add([entry.key, entry.value]);
      }

      final lastRow = rows.isEmpty ? 1 : rows.length + 1;
      final sumFormula = '=SUM(P2:P$lastRow)';

      // OPTIMIZED: Use batchUpdate for all operations in ONE API call
      // Clear + Write data + Update formula = 1 API call instead of 3
      final batchUpdateRequest = sheets.BatchUpdateValuesRequest(
        valueInputOption: 'USER_ENTERED',
        data: [
          // Clear existing data (empty values = clear)
          sheets.ValueRange.fromJson({
            'range': '$sheetName!O2:P100',
            'values': [],
          }),
          // Write new data (if any)
          if (rows.isNotEmpty)
            sheets.ValueRange.fromJson({
              'range': '$sheetName!O2:P${rows.length + 1}',
              'values': rows,
            }),
          // Update SUM formula
          sheets.ValueRange.fromJson({
            'range': '$sheetName!Q2',
            'values': [[sumFormula]],
          }),
        ],
      );

      await sheetsApi.spreadsheets.values.batchUpdate(
        batchUpdateRequest,
        spreadsheet.id!,
      );

      print('Batch updated ${expenses.length} fixed expenses + formula in ONE API call');
      return true;
    } catch (error) {
      print('Error updating fixed expenses in Finances sheet: $error');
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

      // Prepare goals data
      final values = goals.map((goal) {
        return [
          goal.name,
          goal.targetAmount,
          goal.currentAmount,
          goal.monthlyAmount,
          goal.deadline?.toIso8601String() ?? '',
        ];
      }).toList();

      // OPTIMIZED: Use batchUpdate to clear + write in ONE API call
      final batchUpdateRequest = sheets.BatchUpdateValuesRequest(
        valueInputOption: 'USER_ENTERED',
        data: [
          // Clear existing data (rows that need to be cleared)
          sheets.ValueRange.fromJson({
            'range': '$sheetName!A${goalsHeaderRow + 2}:E${goalsEndRow}',
            'values': [],
          }),
          // Write new data (if any)
          if (values.isNotEmpty)
            sheets.ValueRange.fromJson({
              'range': '$sheetName!A${goalsHeaderRow + 2}:E${goalsHeaderRow + 1 + goals.length}',
              'values': values,
            }),
        ],
      );

      await sheetsApi.spreadsheets.values.batchUpdate(
        batchUpdateRequest,
        spreadsheet.id!,
      );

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

  /// Fetch current month's data from Networth table
  /// Returns a map with current month's values and metadata
  Future<Map<String, dynamic>?> fetchCurrentMonthNetworth() async {
    try {
      // Reuse the existing fetchNetworthData() method which already works
      final networthDataList = await fetchNetworthData();

      if (networthDataList == null || networthDataList.isEmpty) {
        print('No networth data found');
        return null;
      }

      // Get the last (current) month's data
      final currentMonthData = networthDataList.last;

      print('Current month networth data: $currentMonthData');

      // Get metadata for sheet info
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

      final financesSheet = metadata.sheets!.firstWhere(
        (sheet) => sheet.properties?.title?.toLowerCase() == 'finances',
        orElse: () => metadata.sheets!.first,
      );

      final sheetName = financesSheet.properties?.title ?? 'Finances';
      final sheetId = financesSheet.properties?.sheetId;

      // Fetch the raw data to get row indices
      final data = await fetchSheetData(
        spreadsheetId: spreadsheet.id!,
        range: '$sheetName!A:H',
      );

      if (data == null || data.isEmpty) {
        print('No data found in Finances sheet');
        return null;
      }

      // Find the Networth table header
      int networthStartIndex = -1;
      for (int i = 0; i < data.length; i++) {
        if (data[i].isNotEmpty &&
            data[i][0].toString().toLowerCase().contains('period')) {
          networthStartIndex = i;
          break;
        }
      }

      if (networthStartIndex == -1) {
        print('Networth table not found');
        return null;
      }

      // The current month row is the last row with data
      int currentMonthRow = networthStartIndex + networthDataList.length;

      // Build column map based on the known structure from NetworthData model
      // Order: Period, Incomes, Savings, Portfolio, Assets, Expenses, Life, Networth
      final columnMap = {
        'period': 0,
        'incomes': 1,
        'savings': 2,
        'portfolio': 3,
        'assets': 4,
        'expenses': 5,
        'life': 6,
        'networth': 7,
      };

      final networthData = {
        'period': currentMonthData.period,
        'incomes': currentMonthData.incomes,
        'savings': currentMonthData.savings,
        'portfolio': currentMonthData.portfolio,
        'assets': currentMonthData.assets,
        'expenses': currentMonthData.expenses,
        'life': currentMonthData.life,
        'networth': currentMonthData.networth,
        'rowIndex': currentMonthRow,
        'headerRowIndex': networthStartIndex,
        'spreadsheetId': spreadsheet.id!,
        'sheetName': sheetName,
        'sheetId': sheetId,
        'columnMap': columnMap,
      };

      print('Final current month networth data: $networthData');
      return networthData;
    } catch (error) {
      print('Error fetching current month networth: $error');
      return null;
    }
  }

  /// Calculate differences between current and new values
  /// Returns a map with differences and original values (does NOT update the sheet)
  Future<Map<String, Map<String, double>>?> calculateNetworthDifferences({
    required double savings,
    required double assets,
    required double portfolio,
    required double lifeExpenses,
    required double fixedExpenses,
  }) async {
    try {
      final currentNetworth = await fetchCurrentMonthNetworth();
      if (currentNetworth == null) {
        print('Could not fetch current networth data');
        return null;
      }

      final spreadsheetId = currentNetworth['spreadsheetId'] as String;
      final sheetName = currentNetworth['sheetName'] as String;
      final rowIndex = currentNetworth['rowIndex'] as int;
      final columnMap = currentNetworth['columnMap'] as Map<String, int>;

      final client = await _authService.getAuthenticatedClient();
      if (client == null) {
        print('Not authenticated');
        return null;
      }

      final sheetsApi = sheets.SheetsApi(client);

      // Get current calculated values
      final rowRange = '$sheetName!A${rowIndex + 1}:H${rowIndex + 1}';
      final currentValues = await sheetsApi.spreadsheets.values.get(
        spreadsheetId,
        rowRange,
        valueRenderOption: 'UNFORMATTED_VALUE',
      );

      if (currentValues.values == null || currentValues.values!.isEmpty) {
        print('No data found in current row');
        return null;
      }

      final values = currentValues.values!.first;
      final Map<String, Map<String, double>> result = {};

      // Helper to calculate difference and store both original and difference
      void calculateDifference(String columnKey, double newValue) {
        final colIndex = columnMap[columnKey];
        if (colIndex == null || colIndex >= values.length) {
          print('Column $columnKey: index out of bounds or null (colIndex=$colIndex, values.length=${values.length})');
          return;
        }

        // Read the raw value from spreadsheet
        final rawValue = values[colIndex];
        print('Column $columnKey (index $colIndex): raw value from spreadsheet = $rawValue (type: ${rawValue.runtimeType})');

        final oldValue = double.tryParse(rawValue.toString()) ?? 0.0;
        final difference = newValue - oldValue;

        result[columnKey] = {
          'original': oldValue,
          'difference': difference,
          'new': newValue,
        };

        print('Column $columnKey: original=$oldValue, new=$newValue, diff=$difference');
      }

      // Calculate differences for all columns
      calculateDifference('savings', savings);
      calculateDifference('assets', assets);
      calculateDifference('portfolio', portfolio);
      calculateDifference('life', lifeExpenses);
      calculateDifference('expenses', fixedExpenses);

      return result;
    } catch (error) {
      print('Error calculating networth differences: $error');
      return null;
    }
  }

  /// Clear references (convert to values) in previous month's Networth row
  /// This is called AFTER adding new row, to freeze the previous month's data
  /// For edited columns: shows =original+difference (e.g., =5000+300)
  /// For non-edited columns: shows just the value (e.g., 5000)
  Future<bool> clearNetworthReferences(Map<String, Map<String, double>>? differences) async {
    try {
      final spreadsheet = await findSpreadsheetByName('FinWise');
      if (spreadsheet == null) {
        print('FinWise spreadsheet not found');
        return false;
      }

      final metadata = await getSpreadsheetMetadata(
        spreadsheetId: spreadsheet.id!,
      );

      if (metadata == null || metadata.sheets == null) {
        print('Unable to get spreadsheet metadata');
        return false;
      }

      final financesSheet = metadata.sheets!.firstWhere(
        (sheet) => sheet.properties?.title?.toLowerCase() == 'finances',
        orElse: () => metadata.sheets!.first,
      );

      final sheetName = financesSheet.properties?.title ?? 'Finances';

      // Fetch all networth data to find the previous month row
      final networthDataList = await fetchNetworthData();
      if (networthDataList == null || networthDataList.length < 2) {
        print('Not enough data to freeze previous month');
        return true; // Not critical if there's only one month
      }

      // Get data to find row indices
      final data = await fetchSheetData(
        spreadsheetId: spreadsheet.id!,
        range: '$sheetName!A:H',
      );

      if (data == null || data.isEmpty) {
        print('No data found in Finances sheet');
        return false;
      }

      // Find the Networth table header
      int networthStartIndex = -1;
      for (int i = 0; i < data.length; i++) {
        if (data[i].isNotEmpty &&
            data[i][0].toString().toLowerCase().contains('period')) {
          networthStartIndex = i;
          break;
        }
      }

      if (networthStartIndex == -1) {
        print('Networth table not found');
        return false;
      }

      // The previous month row is the second-to-last row
      // Current month is at: networthStartIndex + networthDataList.length
      // Previous month is at: networthStartIndex + networthDataList.length - 1
      final previousMonthRowIndex = networthStartIndex + networthDataList.length - 1;

      final client = await _authService.getAuthenticatedClient();
      if (client == null) {
        print('Not authenticated');
        return false;
      }

      final sheetsApi = sheets.SheetsApi(client);

      // IMPORTANT: Fetch previous month row's formulas and calculated values AFTER new row insertion
      // This ensures we get the RECALCULATED Savings value (which depends on other modified values)
      final rowRange = '$sheetName!A${previousMonthRowIndex + 1}:H${previousMonthRowIndex + 1}';

      // Get CURRENT calculated values (after formulas have recalculated)
      final currentValues = await sheetsApi.spreadsheets.values.get(
        spreadsheet.id!,
        rowRange,
        valueRenderOption: 'UNFORMATTED_VALUE',
      );

      // Get formulas to know which cells to replace
      final currentFormulas = await sheetsApi.spreadsheets.values.get(
        spreadsheet.id!,
        rowRange,
        valueRenderOption: 'FORMULA',
      );

      if (currentValues.values == null || currentValues.values!.isEmpty ||
          currentFormulas.values == null || currentFormulas.values!.isEmpty) {
        print('No values found in previous month row');
        return false;
      }

      // These are the RECALCULATED values (including Savings which depends on other columns)
      final values = currentValues.values!.first;
      final formulas = currentFormulas.values!.first;

      print('Freezing previous month row ${previousMonthRowIndex + 1} with recalculated values');
      print('Previous month row values: $values');
      print('Previous month row formulas: $formulas');

      // Build column name to index map for differences lookup
      final columnMap = {
        'period': 0,
        'incomes': 1,
        'savings': 2,
        'portfolio': 3,
        'assets': 4,
        'expenses': 5,
        'life': 6,
        'networth': 7,
      };

      // Prepare updates to replace formulas with values or value+difference
      final List<sheets.ValueRange> updates = [];

      // Replace all formulas with their calculated values (with manual adjustments if any)
      for (int i = 0; i < formulas.length; i++) {
        final formula = formulas[i].toString();
        if (formula.startsWith('=')) {
          // It's a formula - replace with value or value+difference
          final value = i < values.length ? values[i] : '';
          final colLetter = String.fromCharCode(65 + i);

          // Find column name for this index
          String? columnName;
          for (var entry in columnMap.entries) {
            if (entry.value == i) {
              columnName = entry.key;
              break;
            }
          }

          // Check if this column has a manual adjustment
          dynamic newValue;

          // Special handling for Savings: Keep formula, move difference to Life Expenses
          if (columnName == 'savings') {
            // Always keep the original formula for Savings (difference goes to Life)
            newValue = formula;
            print('Column $columnName: kept original formula (difference will be added to Life) -> $newValue');
          } else if (columnName == 'networth') {
            // Networth: Keep the original formula, add difference if user modified
            if (differences != null && differences.containsKey(columnName)) {
              final diff = differences[columnName]!;
              final difference = diff['difference']!;

              if (difference != 0) {
                // Keep formula and add difference
                final diffInt = difference.toInt();
                if (difference > 0) {
                  newValue = '$formula+$diffInt';
                } else {
                  newValue = '$formula$diffInt'; // negative difference
                }
                print('Column $columnName: kept formula with adjustment -> $newValue');
              } else {
                // No adjustment - keep original formula
                newValue = formula;
                print('Column $columnName: kept original formula -> $newValue');
              }
            } else {
              // No difference info - keep original formula
              newValue = formula;
              print('Column $columnName: kept original formula (no diff info) -> $newValue');
            }
          } else if (columnName == 'life') {
            // Life Expenses: Add Savings difference here instead of in Savings column
            // When Savings decreases (negative diff), Life Expenses increases (so we SUBTRACT the savings diff)
            final savingsDiff = (differences != null && differences.containsKey('savings'))
                ? differences['savings']!['difference']!
                : 0.0;
            final lifeDiff = (differences != null && differences.containsKey('life'))
                ? differences['life']!['difference']!
                : 0.0;

            // Total difference for Life = its own difference - Savings difference (opposite sign)
            final totalDifference = lifeDiff - savingsDiff;

            if (totalDifference != 0) {
              final origInt = (differences != null && differences.containsKey('life'))
                  ? differences['life']!['original']!.toInt()
                  : (double.tryParse(value.toString())?.toInt() ?? 0);
              final diffInt = totalDifference.toInt();

              if (totalDifference > 0) {
                newValue = '=$origInt+$diffInt';
              } else {
                newValue = '=$origInt$diffInt';
              }
              print('Column $columnName: value with Life diff ($lifeDiff) + Savings diff ($savingsDiff) = $totalDifference -> $newValue');
            } else {
              final valueInt = double.tryParse(value.toString())?.toInt() ?? value;
              newValue = valueInt;
              print('Column $columnName: no adjustment -> $newValue');
            }
          } else {
            // Other columns: Convert to value + difference
            if (columnName != null && differences != null && differences.containsKey(columnName)) {
              final diff = differences[columnName]!;
              final difference = diff['difference']!;
              final originalValue = diff['original']!;

              // Convert to int for comparison (check if difference is significant after rounding)
              final diffInt = difference.toInt();

              if (diffInt != 0) {
                // Has significant manual adjustment - show as formula: =original+difference
                final origInt = originalValue.toInt();
                if (diffInt > 0) {
                  newValue = '=$origInt+$diffInt';
                } else {
                  newValue = '=$origInt$diffInt'; // diffInt is negative, includes the minus sign
                }
                print('Column $columnName: formula with adjustment -> $newValue');
              } else {
                // No significant adjustment (rounds to 0) - just use the calculated value as integer
                final valueInt = double.tryParse(value.toString())?.toInt() ?? value;
                newValue = valueInt;
                print('Column $columnName: no adjustment -> $newValue');
              }
            } else {
              // No difference info - just use the calculated value
              newValue = value;
              print('Column at index $i: no difference info -> $newValue');
            }
          }

          updates.add(sheets.ValueRange(
            range: '$sheetName!$colLetter${previousMonthRowIndex + 1}',
            values: [[newValue]],
          ));
        }
      }

      if (updates.isEmpty) {
        print('No formulas to replace with values');
        return true;
      }

      // Execute batch update with USER_ENTERED to interpret formulas for adjusted values
      final batchUpdate = sheets.BatchUpdateValuesRequest(
        valueInputOption: 'USER_ENTERED',
        data: updates,
      );

      await sheetsApi.spreadsheets.values.batchUpdate(
        batchUpdate,
        spreadsheet.id!,
      );

      print('Successfully replaced ${updates.length} formulas with values in previous month (row ${previousMonthRowIndex + 1})');
      return true;
    } catch (error) {
      print('Error clearing networth references: $error');
      return false;
    }
  }

  /// Add new row to Networth table (Finance table) for new month
  /// Uses insertDimension to properly insert row within the table (like "Insert row below" in Excel)
  Future<bool> addNewMonthColumn(String newMonthPeriod) async {
    try {
      final spreadsheet = await findSpreadsheetByName('FinWise');
      if (spreadsheet == null) {
        print('FinWise spreadsheet not found');
        return false;
      }

      final metadata = await getSpreadsheetMetadata(
        spreadsheetId: spreadsheet.id!,
      );

      if (metadata == null || metadata.sheets == null) {
        print('Unable to get spreadsheet metadata');
        return false;
      }

      final client = await _authService.getAuthenticatedClient();
      if (client == null) {
        print('Not authenticated');
        return false;
      }

      final sheetsApi = sheets.SheetsApi(client);

      // Get Finances sheet
      final financesSheet = metadata.sheets!.firstWhere(
        (sheet) => sheet.properties?.title?.toLowerCase() == 'finances',
        orElse: () => metadata.sheets!.first,
      );
      final financesSheetName = financesSheet.properties?.title ?? 'Finances';
      final financesSheetId = financesSheet.properties?.sheetId;

      if (financesSheetId == null) {
        print('Finances sheet ID not found');
        return false;
      }

      final networthData = await fetchCurrentMonthNetworth();
      if (networthData != null) {
        final rowIndex = networthData['rowIndex'] as int;
        final newRowIndex = rowIndex + 1; // Row to insert after current month

        // Get formulas from current row BEFORE insertion
        final currentRowRange = '$financesSheetName!A${rowIndex + 1}:H${rowIndex + 1}';
        final currentFormulas = await sheetsApi.spreadsheets.values.get(
          spreadsheet.id!,
          currentRowRange,
          valueRenderOption: 'FORMULA',
        );

        if (currentFormulas.values == null || currentFormulas.values!.isEmpty) {
          print('No formulas found in current row');
          return false;
        }

        final formulas = currentFormulas.values!.first;

        // Step 1: Insert a new row using insertDimension (like "Insert row below" in Excel)
        // Insert at index newRowIndex (which is rowIndex + 1), so row 28 stays at row 28
        await sheetsApi.spreadsheets.batchUpdate(
          sheets.BatchUpdateSpreadsheetRequest(
            requests: [
              sheets.Request(
                insertDimension: sheets.InsertDimensionRequest(
                  range: sheets.DimensionRange(
                    sheetId: financesSheetId,
                    dimension: 'ROWS',
                    startIndex: newRowIndex, // Insert AFTER current row
                    endIndex: newRowIndex + 1,
                  ),
                  inheritFromBefore: true, // Copy formatting from row above
                ),
              ),
            ],
          ),
          spreadsheet.id!,
        );

        print('Inserted new row at index $newRowIndex (row ${newRowIndex + 1})');

        // Step 2: Prepare new row data by copying formulas and adjusting row references
        final newRowData = <dynamic>[];
        for (int i = 0; i < formulas.length && i < 8; i++) {
          // Copy formula or value from current row
          final formula = formulas[i].toString();
          if (formula.startsWith('=')) {
            // It's a formula - increment row references
            final incrementedFormula = _incrementFormulaReferences(formula, 1);
            newRowData.add(incrementedFormula);
          } else if (formula.isNotEmpty) {
            // It's a value - copy it (for Incomes and other non-formula columns)
            newRowData.add(formula);
          } else {
            // Empty cell
            newRowData.add('');
          }
        }

        // Ensure we have all 8 columns (A-H)
        while (newRowData.length < 8) {
          newRowData.add('');
        }

        // Step 3: Write the data to the inserted row (WITHOUT period first)
        final range = '$financesSheetName!B${newRowIndex + 1}:H${newRowIndex + 1}'; // Columns B-H
        await sheetsApi.spreadsheets.values.update(
          sheets.ValueRange(values: [newRowData.sublist(1)]), // Skip period column
          spreadsheet.id!,
          range,
          valueInputOption: 'USER_ENTERED',
        );

        // Step 4: Write the period separately to ensure it's set correctly
        print('Setting period for new row ${newRowIndex + 1} to: $newMonthPeriod');
        await updateCellValue(
          spreadsheetId: spreadsheet.id!,
          range: '$financesSheetName!A${newRowIndex + 1}',
          value: newMonthPeriod,
        );

        print('Successfully added new month row ${newRowIndex + 1} with period: $newMonthPeriod');

        // Verify the period was set correctly
        final verifyPeriod = await sheetsApi.spreadsheets.values.get(
          spreadsheet.id!,
          '$financesSheetName!A${newRowIndex + 1}',
        );
        print('Verified period value in cell A${newRowIndex + 1}: ${verifyPeriod.values?.first.first}');
        print('Copied formulas: $newRowData');

        // Step 4: Set Life Expenses in new row to reference $L$2
        await updateCellValue(
          spreadsheetId: spreadsheet.id!,
          range: '$financesSheetName!G${newRowIndex + 1}', // Column G is Life
          value: '=\$L\$2',
        );
        print('Set Life Expenses to reference =\$L\$2');
      }

      // Add row to Plan table using insertDimension
      final planSheet = metadata.sheets!.firstWhere(
        (sheet) => sheet.properties?.title?.toLowerCase() == 'plan',
        orElse: () => metadata.sheets!.first,
      );
      final planSheetName = planSheet.properties?.title ?? 'Plan';
      final planSheetId = planSheet.properties?.sheetId;

      final planData = await fetchCurrentMonthPlan();
      if (planData != null && planSheetId != null) {
        final rowIndex = planData['rowIndex'] as int;
        final newPlanRowIndex = rowIndex + 1;

        // Get formulas from current Plan row BEFORE insertion
        final currentPlanRowRange = '$planSheetName!A${rowIndex + 1}:Z${rowIndex + 1}';
        final currentPlanFormulas = await sheetsApi.spreadsheets.values.get(
          spreadsheet.id!,
          currentPlanRowRange,
          valueRenderOption: 'FORMULA',
        );

        if (currentPlanFormulas.values != null && currentPlanFormulas.values!.isNotEmpty) {
          final planFormulas = currentPlanFormulas.values!.first;

          // Insert new row in Plan table
          await sheetsApi.spreadsheets.batchUpdate(
            sheets.BatchUpdateSpreadsheetRequest(
              requests: [
                sheets.Request(
                  insertDimension: sheets.InsertDimensionRequest(
                    range: sheets.DimensionRange(
                      sheetId: planSheetId,
                      dimension: 'ROWS',
                      startIndex: newPlanRowIndex, // Insert AFTER current row
                      endIndex: newPlanRowIndex + 1,
                    ),
                    inheritFromBefore: true,
                  ),
                ),
              ],
            ),
            spreadsheet.id!,
          );

          print('Inserted new row in Plan table at index $newPlanRowIndex (row ${newPlanRowIndex + 1})');

          // Prepare new row data
          final newPlanRowData = <dynamic>[];
          for (int i = 0; i < planFormulas.length; i++) {
            if (i == 0) {
              newPlanRowData.add(newMonthPeriod);
            } else {
              final formula = planFormulas[i].toString();
              if (formula.startsWith('=')) {
                final incrementedFormula = _incrementFormulaReferences(formula, 1);
                newPlanRowData.add(incrementedFormula);
              } else if (formula.isNotEmpty) {
                newPlanRowData.add(formula);
              } else {
                newPlanRowData.add('');
              }
            }
          }

          // Write data to inserted row
          final planRange = '$planSheetName!A${newPlanRowIndex + 1}:${String.fromCharCode(65 + newPlanRowData.length - 1)}${newPlanRowIndex + 1}';
          await sheetsApi.spreadsheets.values.update(
            sheets.ValueRange(values: [newPlanRowData]),
            spreadsheet.id!,
            planRange,
            valueInputOption: 'USER_ENTERED',
          );

          print('Successfully added new Plan row ${newPlanRowIndex + 1} with formulas');

          // Apply number formatting
          await _formatPlanRow(spreadsheet.id!, planSheetName, newPlanRowIndex, planData);
        }
      }

      // Reset L2 (Life expenses total) to 0
      await updateCellValue(
        spreadsheetId: spreadsheet.id!,
        range: 'Finances!L2',
        value: 0,
      );
      print('Reset L2 (Life expenses) to 0');

      print('Successfully added new month row: $newMonthPeriod');
      return true;
    } catch (error) {
      print('Error adding new month row: $error');
      return false;
    }
  }

  /// Helper method to increment row references in formulas
  /// Increments only relative references (without $)
  /// Example: =C26+B28 becomes =C27+B29 (increment by 1)
  /// Example: =$C$26+B28 becomes =$C$26+B29 (only increment relative B28)
  String _incrementFormulaReferences(String formula, int increment) {
    // Regular expression to find cell references (e.g., A1, $A$1, A$1, $A1)
    final cellReferencePattern = RegExp(r'(\$?)([A-Z]+)(\$?)(\d+)');

    return formula.replaceAllMapped(cellReferencePattern, (match) {
      final colAbsolute = match.group(1); // $ before column or empty
      final column = match.group(2)!; // Column letter(s)
      final rowAbsolute = match.group(3); // $ before row or empty
      final row = int.parse(match.group(4)!); // Row number

      // Only increment if row is not absolute (no $ before row number)
      final newRow = rowAbsolute == '\$' ? row : row + increment;

      return '$colAbsolute$column$rowAbsolute$newRow';
    });
  }

  /// Format Plan table row with number formatting and percentages
  Future<void> _formatPlanRow(
    String spreadsheetId,
    String sheetName,
    int rowIndex,
    Map<String, dynamic> planData,
  ) async {
    try {
      final client = await _authService.getAuthenticatedClient();
      if (client == null) return;

      final sheetsApi = sheets.SheetsApi(client);
      final columnMap = planData['columnMap'] as Map<String, int>?;
      if (columnMap == null) return;

      // Get the sheet ID
      final metadata = await getSpreadsheetMetadata(spreadsheetId: spreadsheetId);
      if (metadata == null || metadata.sheets == null) return;

      final sheet = metadata.sheets!.firstWhere(
        (s) => s.properties?.title?.toLowerCase() == sheetName.toLowerCase(),
        orElse: () => metadata.sheets!.first,
      );
      final sheetId = sheet.properties?.sheetId;
      if (sheetId == null) return;

      // Build format requests
      final List<sheets.Request> requests = [];

      // Format all columns with numbers (no decimals)
      for (var entry in columnMap.entries) {
        final colIndex = entry.value;
        final colName = entry.key.toLowerCase();

        // Skip period column
        if (colName.contains('period')) continue;

        // Check if it's a percentage column
        if (colName.contains('%')) {
          // Percentage format: 0%
          requests.add(sheets.Request(
            repeatCell: sheets.RepeatCellRequest(
              range: sheets.GridRange(
                sheetId: sheetId,
                startRowIndex: rowIndex + 1,
                endRowIndex: rowIndex + 2,
                startColumnIndex: colIndex,
                endColumnIndex: colIndex + 1,
              ),
              cell: sheets.CellData(
                userEnteredFormat: sheets.CellFormat(
                  numberFormat: sheets.NumberFormat(
                    type: 'PERCENT',
                    pattern: '0%',
                  ),
                ),
              ),
              fields: 'userEnteredFormat.numberFormat',
            ),
          ));
        } else {
          // Number format: no decimals
          requests.add(sheets.Request(
            repeatCell: sheets.RepeatCellRequest(
              range: sheets.GridRange(
                sheetId: sheetId,
                startRowIndex: rowIndex + 1,
                endRowIndex: rowIndex + 2,
                startColumnIndex: colIndex,
                endColumnIndex: colIndex + 1,
              ),
              cell: sheets.CellData(
                userEnteredFormat: sheets.CellFormat(
                  numberFormat: sheets.NumberFormat(
                    type: 'NUMBER',
                    pattern: '#,##0',
                  ),
                ),
              ),
              fields: 'userEnteredFormat.numberFormat',
            ),
          ));
        }
      }

      if (requests.isNotEmpty) {
        await sheetsApi.spreadsheets.batchUpdate(
          sheets.BatchUpdateSpreadsheetRequest(requests: requests),
          spreadsheetId,
        );
        print('Applied formatting to Plan row ${rowIndex + 1}');
      }
    } catch (error) {
      print('Error formatting Plan row: $error');
    }
  }

  /// Format Performance table row with percentages for % columns
  Future<void> _formatPerformanceRow(
    String spreadsheetId,
    String sheetName,
    int rowIndex,
    int headerRowIndex,
    List<List<dynamic>> data,
  ) async {
    try {
      final client = await _authService.getAuthenticatedClient();
      if (client == null) return;

      final sheetsApi = sheets.SheetsApi(client);

      // Get the sheet ID
      final metadata = await getSpreadsheetMetadata(spreadsheetId: spreadsheetId);
      if (metadata == null || metadata.sheets == null) return;

      final sheet = metadata.sheets!.firstWhere(
        (s) => s.properties?.title?.toLowerCase() == sheetName.toLowerCase(),
        orElse: () => metadata.sheets!.first,
      );
      final sheetId = sheet.properties?.sheetId;
      if (sheetId == null) return;

      // Get header row to identify % columns
      if (headerRowIndex >= data.length) return;
      final headerRow = data[headerRowIndex];

      // Build format requests
      final List<sheets.Request> requests = [];

      for (int i = 0; i < headerRow.length; i++) {
        final header = headerRow[i].toString().toLowerCase();

        // Skip period column
        if (i == 0) continue;

        // Check if it's a percentage column
        if (header.contains('%')) {
          // Percentage format: 0%
          requests.add(sheets.Request(
            repeatCell: sheets.RepeatCellRequest(
              range: sheets.GridRange(
                sheetId: sheetId,
                startRowIndex: rowIndex + 1,
                endRowIndex: rowIndex + 2,
                startColumnIndex: i,
                endColumnIndex: i + 1,
              ),
              cell: sheets.CellData(
                userEnteredFormat: sheets.CellFormat(
                  numberFormat: sheets.NumberFormat(
                    type: 'PERCENT',
                    pattern: '0%',
                  ),
                ),
              ),
              fields: 'userEnteredFormat.numberFormat',
            ),
          ));
        } else {
          // Number format: no decimals
          requests.add(sheets.Request(
            repeatCell: sheets.RepeatCellRequest(
              range: sheets.GridRange(
                sheetId: sheetId,
                startRowIndex: rowIndex + 1,
                endRowIndex: rowIndex + 2,
                startColumnIndex: i,
                endColumnIndex: i + 1,
              ),
              cell: sheets.CellData(
                userEnteredFormat: sheets.CellFormat(
                  numberFormat: sheets.NumberFormat(
                    type: 'NUMBER',
                    pattern: '#,##0',
                  ),
                ),
              ),
              fields: 'userEnteredFormat.numberFormat',
            ),
          ));
        }
      }

      if (requests.isNotEmpty) {
        await sheetsApi.spreadsheets.batchUpdate(
          sheets.BatchUpdateSpreadsheetRequest(requests: requests),
          spreadsheetId,
        );
        print('Applied formatting to Performance row ${rowIndex + 1}');
      }
    } catch (error) {
      print('Error formatting Performance row: $error');
    }
  }

  /// Update Performance table by adding a new row with formulas
  /// Performance table is in the "Performance" sheet (not Finances sheet)
  Future<bool> updatePerformanceTable([String? newPeriod]) async {
    try {
      final spreadsheet = await findSpreadsheetByName('FinWise');
      if (spreadsheet == null) {
        print('FinWise spreadsheet not found');
        return false;
      }

      final metadata = await getSpreadsheetMetadata(
        spreadsheetId: spreadsheet.id!,
      );

      if (metadata == null || metadata.sheets == null) {
        print('Unable to get spreadsheet metadata');
        return false;
      }

      final client = await _authService.getAuthenticatedClient();
      if (client == null) {
        print('Not authenticated');
        return false;
      }

      final sheetsApi = sheets.SheetsApi(client);

      // Find the Performance sheet (it's a separate sheet, like Plan sheet)
      final performanceSheet = metadata.sheets!.firstWhere(
        (sheet) => sheet.properties?.title?.toLowerCase() == 'performance',
        orElse: () => metadata.sheets!.first,
      );
      final performanceSheetName = performanceSheet.properties?.title ?? 'Performance';
      final performanceSheetId = performanceSheet.properties?.sheetId;

      if (performanceSheetId == null) {
        print('Performance sheet ID not found');
        return false;
      }

      // Fetch data to find Performance table
      final data = await fetchSheetData(
        spreadsheetId: spreadsheet.id!,
        range: '$performanceSheetName!A:Z',
      );

      if (data == null || data.isEmpty) {
        print('No data found in Performance sheet');
        return false;
      }

      // Find the Performance table header (look for "Period" or first non-empty row)
      int performanceHeaderIndex = -1;
      for (int i = 0; i < data.length; i++) {
        if (data[i].isNotEmpty && data[i][0].toString().toLowerCase().trim().contains('period')) {
          performanceHeaderIndex = i;
          break;
        }
      }

      if (performanceHeaderIndex == -1) {
        print('Performance table header not found');
        return false;
      }

      // Find the current last row in Performance table
      int lastPerformanceRow = performanceHeaderIndex;
      for (int i = performanceHeaderIndex + 1; i < data.length; i++) {
        if (data[i].isEmpty || data[i][0].toString().trim().isEmpty) {
          break;
        }
        lastPerformanceRow = i;
      }

      final newRowIndex = lastPerformanceRow + 1;

      // Get formulas from the last Performance row BEFORE insertion
      final lastRowRange = '$performanceSheetName!A${lastPerformanceRow + 1}:Z${lastPerformanceRow + 1}';
      final lastRowFormulas = await sheetsApi.spreadsheets.values.get(
        spreadsheet.id!,
        lastRowRange,
        valueRenderOption: 'FORMULA',
      );

      if (lastRowFormulas.values != null && lastRowFormulas.values!.isNotEmpty) {
        final formulas = lastRowFormulas.values!.first;

        // Insert new row in Performance table
        await sheetsApi.spreadsheets.batchUpdate(
          sheets.BatchUpdateSpreadsheetRequest(
            requests: [
              sheets.Request(
                insertDimension: sheets.InsertDimensionRequest(
                  range: sheets.DimensionRange(
                    sheetId: performanceSheetId,
                    dimension: 'ROWS',
                    startIndex: newRowIndex, // Insert AFTER current row
                    endIndex: newRowIndex + 1,
                  ),
                  inheritFromBefore: true,
                ),
              ),
            ],
          ),
          spreadsheet.id!,
        );

        print('Inserted new row in Performance sheet at index $newRowIndex (row ${newRowIndex + 1})');

        // Use the passed period parameter (the correctly calculated next month)
        final currentPeriod = newPeriod ?? '';

        // Prepare new row data
        final newPerformanceRowData = <dynamic>[];
        for (int i = 0; i < formulas.length; i++) {
          if (i == 0) {
            newPerformanceRowData.add(currentPeriod);
          } else {
            final formula = formulas[i].toString();
            if (formula.startsWith('=')) {
              final incrementedFormula = _incrementFormulaReferences(formula, 1);
              newPerformanceRowData.add(incrementedFormula);
            } else if (formula.isNotEmpty) {
              newPerformanceRowData.add(formula);
            } else {
              newPerformanceRowData.add('');
            }
          }
        }

        // Write data to inserted row
        final performanceRange = '$performanceSheetName!A${newRowIndex + 1}:${String.fromCharCode(65 + newPerformanceRowData.length - 1)}${newRowIndex + 1}';
        await sheetsApi.spreadsheets.values.update(
          sheets.ValueRange(values: [newPerformanceRowData]),
          spreadsheet.id!,
          performanceRange,
          valueInputOption: 'USER_ENTERED',
        );

        print('Successfully added new Performance row ${newRowIndex + 1} with formulas');

        // Apply formatting
        await _formatPerformanceRow(spreadsheet.id!, performanceSheetName, newRowIndex, performanceHeaderIndex, data);
      }

      return true;
    } catch (error) {
      print('Error updating performance table: $error');
      return false;
    }
  }
}
