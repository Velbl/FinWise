import 'package:flutter/foundation.dart';
import 'package:googleapis/sheets/v4.dart' as sheets;
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:intl/intl.dart';
import 'google_auth_service.dart';
import '../models/networth_data.dart';
import '../models/portfolio_data.dart';
import '../models/goal.dart';
import '../models/loan.dart';
import '../models/compounding_data.dart';

class GoogleSheetsService {
  static final GoogleSheetsService _instance = GoogleSheetsService._internal();
  factory GoogleSheetsService() => _instance;
  GoogleSheetsService._internal();

  final GoogleAuthService _authService = GoogleAuthService();

  /// Increment row references in a formula
  /// E.g., "=B2-F2" with rowOffset=1 becomes "=B3-F3"
  /// Fixed references like "$B$2" or "B$2" stay unchanged
  String _incrementFormulaRowReferences(String formula, int rowOffset) {
    if (!formula.startsWith('=')) return formula;

    // Regex to match cell references like A1, B2, AA99, etc.
    // Captures: optional $, column letters, optional $, row numbers
    final cellRefRegex = RegExp(r'(\$?)([A-Za-z]+)(\$?)(\d+)');

    return formula.replaceAllMapped(cellRefRegex, (match) {
      final colDollar = match.group(1) ?? '';
      final colLetters = match.group(2) ?? '';
      final rowDollar = match.group(3) ?? '';
      final rowNum = int.tryParse(match.group(4) ?? '') ?? 0;

      // If row has $ prefix, don't increment it
      if (rowDollar == '\$') {
        return '$colDollar$colLetters$rowDollar$rowNum';
      }

      // Increment the row number
      final newRowNum = rowNum + rowOffset;
      return '$colDollar$colLetters$rowDollar$newRowNum';
    });
  }

  /// Fetch formulas from a specific row range
  Future<List<String>?> _fetchFormulasFromRow({
    required String spreadsheetId,
    required String range,
  }) async {
    try {
      final client = await _authService.getAuthenticatedClient();
      if (client == null) return null;

      final sheetsApi = sheets.SheetsApi(client);
      final response = await sheetsApi.spreadsheets.values.get(
        spreadsheetId,
        range,
        valueRenderOption: 'FORMULA',
      );

      if (response.values == null || response.values!.isEmpty) {
        return null;
      }

      return response.values!.first.map((e) => e.toString()).toList();
    } catch (e) {
      print('Error fetching formulas: $e');
      return null;
    }
  }

  /// Copy formulas from a source row to destination rows with incremented references
  Future<void> _copyFormulasToNewRows({
    required sheets.SheetsApi sheetsApi,
    required String spreadsheetId,
    required String sheetName,
    required int sourceRowNum,
    required List<int> destRowNums,
    required List<int>
        formulaColumns, // 0-based column indices that contain formulas
  }) async {
    if (destRowNums.isEmpty || formulaColumns.isEmpty) return;

    try {
      // Convert column indices to letters
      String colIndexToLetter(int index) {
        String result = '';
        while (index >= 0) {
          result = String.fromCharCode(65 + (index % 26)) + result;
          index = (index ~/ 26) - 1;
        }
        return result;
      }

      // Fetch formulas from source row
      final startCol = colIndexToLetter(formulaColumns.first);
      final endCol = colIndexToLetter(formulaColumns.last);
      final sourceRange =
          '$sheetName!$startCol$sourceRowNum:$endCol$sourceRowNum';

      final sourceFormulas = await _fetchFormulasFromRow(
        spreadsheetId: spreadsheetId,
        range: sourceRange,
      );

      if (sourceFormulas == null) {
        print('No formulas found in source row $sourceRowNum');
        return;
      }

      // Prepare batch update for all destination rows
      final batchData = <sheets.ValueRange>[];

      for (final destRowNum in destRowNums) {
        final rowOffset = destRowNum - sourceRowNum;

        for (int i = 0; i < formulaColumns.length; i++) {
          final colIndex = formulaColumns[i];
          final colLetter = colIndexToLetter(colIndex);

          // Get the formula for this column (adjust index based on which columns we fetched)
          final formulaIndex = colIndex - formulaColumns.first;
          if (formulaIndex >= 0 && formulaIndex < sourceFormulas.length) {
            final sourceFormula = sourceFormulas[formulaIndex];

            // Only process if it's a formula
            if (sourceFormula.startsWith('=')) {
              final newFormula =
                  _incrementFormulaRowReferences(sourceFormula, rowOffset);

              batchData.add(sheets.ValueRange.fromJson({
                'range': '$sheetName!$colLetter$destRowNum',
                'values': [
                  [newFormula]
                ],
              }));
            }
          }
        }
      }

      if (batchData.isNotEmpty) {
        final batchUpdateRequest = sheets.BatchUpdateValuesRequest(
          valueInputOption: 'USER_ENTERED',
          data: batchData,
        );

        await sheetsApi.spreadsheets.values.batchUpdate(
          batchUpdateRequest,
          spreadsheetId,
        );

        print('Copied formulas to ${destRowNums.length} new rows');
      }
    } catch (e) {
      print('Error copying formulas: $e');
    }
  }

  /// Parse a target date string from Excel in various formats
  /// Supports: "1/2027", "01/2027", "1/1/2027", "2027-01-01", etc.
  DateTime? _parseTargetDate(String dateStr) {
    if (dateStr.isEmpty) return null;

    try {
      // Try ISO format first (2027-01-15)
      return DateTime.parse(dateStr);
    } catch (e) {
      // Not ISO format, continue
    }

    try {
      final parts = dateStr.split(RegExp(r'[/\s.-]'));

      if (parts.isEmpty) return null;

      // Check if we have a 4-digit year in the parts
      int? year;
      int? month;

      for (int i = 0; i < parts.length; i++) {
        final num = int.tryParse(parts[i]);
        if (num == null) continue;

        if (num >= 1900 && num <= 2100) {
          // This is likely the year
          year = num;
        } else if (num >= 1 && num <= 12 && month == null) {
          // This could be a month (take first valid month found)
          month = num;
        }
      }

      // If we found a year but no clear month, check for month/year format
      if (year != null && month == null && parts.length >= 2) {
        // Assume first part is month if it's a small number
        final firstNum = int.tryParse(parts[0]);
        if (firstNum != null && firstNum >= 1 && firstNum <= 12) {
          month = firstNum;
        }
      }

      // Default month to 1 if not found
      month ??= 1;

      // If year still not found, try to extract from last part
      if (year == null && parts.isNotEmpty) {
        final lastNum = int.tryParse(parts.last);
        if (lastNum != null) {
          if (lastNum >= 100) {
            year = lastNum; // e.g., 2027
          } else if (lastNum >= 0 && lastNum <= 99) {
            year = 2000 + lastNum; // e.g., 27 -> 2027
          }
        }
      }

      if (year != null) {
        return DateTime(year, month, 1);
      }
    } catch (e) {
      print('Error parsing date "$dateStr": $e');
    }

    return null;
  }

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
        q: "name = '$name' and mimeType='application/vnd.google-apps.spreadsheet' and trashed=false",
        spaces: 'drive',
        orderBy: 'modifiedTime desc',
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
        values: [
          [value]
        ],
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

      // Fetch Life Expenses table data (J=Name, K=Amount, L2=Total, M2=Global timestamp, N=Per-row timestamp)
      final range = '$sheetName!J2:N100';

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
        if (name == null || name.isEmpty || name.toLowerCase() == 'total:')
          continue;

        // Parse amount
        final amount = amountValue is num
            ? amountValue.toDouble()
            : (double.tryParse(amountValue.toString()) ?? 0.0);

        // Parse per-row timestamp from column N (index 4 in J:N = J,K,L,M,N)
        String? lastUpdated;
        if (row.length > 4) {
          final ts = row[4]?.toString().trim();
          if (ts != null && ts.isNotEmpty) {
            if (DateTime.tryParse(ts) != null) {
              // Already a valid ISO string (written with RAW mode)
              lastUpdated = ts;
            } else {
              // May be a Google Sheets date serial (days since 1899-12-30).
              // Serial 25569 == Unix epoch (Jan 1 1970).
              final serial = double.tryParse(ts);
              if (serial != null && serial > 1000) {
                final ms = ((serial - 25569) * 86400000).round();
                lastUpdated =
                    DateTime.fromMillisecondsSinceEpoch(ms).toIso8601String();
              }
            }
          }
        }

        expenses.add({
          'name': name,
          'amount': amount,
          'lastUpdated': lastUpdated,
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
          if (row.isNotEmpty &&
              row[0] != null &&
              row[0].toString().trim().isNotEmpty) {
            lastRow = i + 2; // +2 because we start from row 2
          }
        }
      }

      // Insert new row at lastRow + 1
      final newRow = lastRow + 1;
      final now = DateTime.now().toIso8601String();

      // Write name + amount (J:K) with USER_ENTERED, timestamp (N) with RAW
      // RAW prevents Google Sheets from converting ISO strings to date serials
      await sheetsApi.spreadsheets.values.batchUpdate(
        sheets.BatchUpdateValuesRequest(
          valueInputOption: 'USER_ENTERED',
          data: [
            sheets.ValueRange.fromJson({
              'range': '$sheetName!J$newRow:K$newRow',
              'values': [
                [name, amount]
              ],
            }),
          ],
        ),
        spreadsheet.id!,
      );
      await sheetsApi.spreadsheets.values.batchUpdate(
        sheets.BatchUpdateValuesRequest(
          valueInputOption: 'RAW',
          data: [
            sheets.ValueRange.fromJson({
              'range': '$sheetName!N$newRow',
              'values': [
                [now]
              ],
            }),
          ],
        ),
        spreadsheet.id!,
      );

      // Update global timestamp in M2
      await _updateLifeExpensesTimestamp(spreadsheet.id!, sheetName, sheetsApi);

      print('Added life expense: $name = $amount at row $newRow');
      return true;
    } catch (error) {
      print('Error adding life expense: $error');
      return false;
    }
  }

  /// Update all Life Expenses in a single batch operation (OPTIMIZED)
  /// Replaces clear + multiple adds with ONE API call.
  /// [timestamps] maps expense name → per-row ISO-8601 timestamp; preserved entries keep
  /// their existing timestamp, new/changed entries should have DateTime.now() set by the caller.
  Future<bool> updateLifeExpensesTableBatch(
    Map<String, double> expenses, {
    Map<String, DateTime?>? timestamps,
  }) async {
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
      final List<List<Object?>> tsRows = [];
      for (final entry in expenses.entries) {
        rows.add([entry.key, entry.value]);
        final ts = timestamps?[entry.key];
        tsRows.add([ts?.toIso8601String() ?? '']);
      }

      // Write J:K data with USER_ENTERED (clears old rows first).
      // Write N timestamps with RAW — prevents Google Sheets from converting
      // ISO 8601 strings to date serial numbers, which would break sorting.
      await sheetsApi.spreadsheets.values.batchUpdate(
        sheets.BatchUpdateValuesRequest(
          valueInputOption: 'USER_ENTERED',
          data: [
            sheets.ValueRange.fromJson({
              'range': '$sheetName!J2:K100',
              'values': [],
            }),
            sheets.ValueRange.fromJson({
              'range': '$sheetName!J2:K${1 + rows.length}',
              'values': rows,
            }),
          ],
        ),
        spreadsheet.id!,
      );
      await sheetsApi.spreadsheets.values.batchUpdate(
        sheets.BatchUpdateValuesRequest(
          valueInputOption: 'RAW',
          data: [
            sheets.ValueRange.fromJson({
              'range': '$sheetName!N2:N100',
              'values': [],
            }),
            if (tsRows.isNotEmpty)
              sheets.ValueRange.fromJson({
                'range': '$sheetName!N2:N${1 + tsRows.length}',
                'values': tsRows,
              }),
          ],
        ),
        spreadsheet.id!,
      );

      // Update global timestamp in M2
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

  /// Delete a single life expense row from the Finances sheet by name (column J).
  Future<bool> deleteLifeExpenseRow(String name) async {
    try {
      final client = await GoogleAuthService().getAuthenticatedClient();
      if (client == null) return false;

      final spreadsheet = await findSpreadsheetByName('FinWise');
      if (spreadsheet == null) return false;

      final metadata =
          await getSpreadsheetMetadata(spreadsheetId: spreadsheet.id!);
      if (metadata == null || metadata.sheets == null) return false;

      final financesSheet = metadata.sheets!.firstWhere(
        (s) => s.properties?.title?.toLowerCase() == 'finances',
        orElse: () => metadata.sheets!.first,
      );
      final sheetName = financesSheet.properties?.title ?? 'Finances';
      final sheetId = financesSheet.properties?.sheetId;

      // Fetch J2:J100 to find the row index by name
      final sheetsApi = sheets.SheetsApi(client);
      final response = await sheetsApi.spreadsheets.values.get(
        spreadsheet.id!,
        '$sheetName!J2:J100',
        valueRenderOption: 'UNFORMATTED_VALUE',
      );

      final rows = response.values;
      if (rows == null) return false;

      int rowIndex = -1; // 0-based sheet row index
      for (int i = 0; i < rows.length; i++) {
        if (rows[i].isNotEmpty && rows[i][0].toString().trim() == name) {
          rowIndex = i +
              1; // +1 because we start fetching from row 2 (index 1 in sheet)
          break;
        }
      }

      if (rowIndex == -1) {
        debugPrint('Life expense "$name" not found in sheet');
        return false;
      }

      await sheetsApi.spreadsheets.batchUpdate(
        sheets.BatchUpdateSpreadsheetRequest(
          requests: [
            sheets.Request(
              deleteDimension: sheets.DeleteDimensionRequest(
                range: sheets.DimensionRange(
                  sheetId: sheetId,
                  dimension: 'ROWS',
                  startIndex: rowIndex,
                  endIndex: rowIndex + 1,
                ),
              ),
            ),
          ],
        ),
        spreadsheet.id!,
      );

      // Re-stamp global table timestamp
      await _updateLifeExpensesTimestamp(spreadsheet.id!, sheetName, sheetsApi);
      debugPrint('Life expense "$name" deleted from sheet');
      return true;
    } catch (e) {
      debugPrint('Error deleting life expense row: $e');
      return false;
    }
  }

  /// Delete a single fixed expense row from the Finances sheet by name (column O).
  /// Refuses to delete pre-configured rows (rows 2–10 in the sheet = indices 1–9 in O2:O100).
  Future<bool> deleteFixedExpenseRow(String name) async {
    try {
      final client = await GoogleAuthService().getAuthenticatedClient();
      if (client == null) return false;

      final spreadsheet = await findSpreadsheetByName('FinWise');
      if (spreadsheet == null) return false;

      final metadata =
          await getSpreadsheetMetadata(spreadsheetId: spreadsheet.id!);
      if (metadata == null || metadata.sheets == null) return false;

      final financesSheet = metadata.sheets!.firstWhere(
        (s) => s.properties?.title?.toLowerCase() == 'finances',
        orElse: () => metadata.sheets!.first,
      );
      final sheetName = financesSheet.properties?.title ?? 'Finances';
      final sheetId = financesSheet.properties?.sheetId;

      final sheetsApi = sheets.SheetsApi(client);
      final response = await sheetsApi.spreadsheets.values.get(
        spreadsheet.id!,
        '$sheetName!O2:O100',
        valueRenderOption: 'UNFORMATTED_VALUE',
      );

      final rows = response.values;
      if (rows == null) return false;

      int rowIndex = -1;
      for (int i = 0; i < rows.length; i++) {
        if (rows[i].isNotEmpty && rows[i][0].toString().trim() == name) {
          // rows[i] corresponds to sheet row i+2 (0-based index i+1)
          if (i < 9) {
            // Pre-configured rows (sheet rows 2–10) cannot be deleted
            debugPrint('Cannot delete pre-configured fixed expense "$name"');
            return false;
          }
          rowIndex = i + 1; // 0-based sheet row index (row 2 → index 1)
          break;
        }
      }

      if (rowIndex == -1) {
        debugPrint('Fixed expense "$name" not found in sheet');
        return false;
      }

      await sheetsApi.spreadsheets.batchUpdate(
        sheets.BatchUpdateSpreadsheetRequest(
          requests: [
            sheets.Request(
              deleteDimension: sheets.DeleteDimensionRequest(
                range: sheets.DimensionRange(
                  sheetId: sheetId,
                  dimension: 'ROWS',
                  startIndex: rowIndex,
                  endIndex: rowIndex + 1,
                ),
              ),
            ),
          ],
        ),
        spreadsheet.id!,
      );

      debugPrint('Fixed expense "$name" deleted from sheet');
      return true;
    } catch (e) {
      debugPrint('Error deleting fixed expense row: $e');
      return false;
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
        values: [
          [timestamp]
        ],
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
      final range =
          '$sheetName!O2:P100'; // Fetch rows 2-100 (both pre-configured and user-added)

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
        if (name == null ||
            name.isEmpty ||
            name.toLowerCase() == 'total:' ||
            name.toLowerCase() == 'name:') continue;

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
  /// Ensure a "Loan: {name}" entry exists in Fixed Expenses with the given monthly payment.
  /// Creates it if absent, updates if the amount changed. Silently skips on failure.
  Future<void> addOrUpdateLoanFixedExpense(
      String loanName, double monthlyPaymentEur) async {
    try {
      final current = await fetchFixedExpensesFromFinances() ?? {};
      final key = 'Loan: $loanName';
      if (current[key] == monthlyPaymentEur) return; // Nothing to do
      current[key] = monthlyPaymentEur;
      await updateFixedExpensesInFinances(current);
    } catch (e) {
      debugPrint('addOrUpdateLoanFixedExpense failed: $e');
    }
  }

  /// Remove the "Loan: {name}" entry from Fixed Expenses if it exists.
  /// Silently skips if not found or on failure.
  Future<void> removeLoanFixedExpense(String loanName) async {
    try {
      final key = 'Loan: $loanName';
      final deleteOk = await deleteFixedExpenseRow(key);
      if (!deleteOk) {
        // Fallback: full rewrite without the entry
        final current = await fetchFixedExpensesFromFinances() ?? {};
        if (current.containsKey(key)) {
          current.remove(key);
          await updateFixedExpensesInFinances(current);
        }
      }
    } catch (e) {
      debugPrint('removeLoanFixedExpense failed: $e');
    }
  }

  Future<bool> updateFixedExpensesInFinances(
      Map<String, double> expenses) async {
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
            'values': [
              [sumFormula]
            ],
          }),
        ],
      );

      await sheetsApi.spreadsheets.values.batchUpdate(
        batchUpdateRequest,
        spreadsheet.id!,
      );

      print(
          'Batch updated ${expenses.length} fixed expenses + formula in ONE API call');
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
        final headerValue =
            data[headerRowIndex][j].toString().trim().toLowerCase();
        // Match "Life" or "Life:" (case-insensitive), but not "Life%" or other variants
        if (headerValue == 'life' || headerValue == 'life:') {
          lifeColumnIndex = j;
          break;
        }
      }

      if (lifeColumnIndex == -1) {
        print(
            'Life column not found in Plan table header. Header: ${data[headerRowIndex]}');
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
        print(
            'Life column index $lifeColumnIndex is out of bounds for row $lastRowIndex');
        return null;
      }

      final lifeValue = data[lastRowIndex][lifeColumnIndex].toString();
      print('Life value from Plan sheet: $lifeValue');

      // Remove €, €, commas, and any whitespace before parsing
      final cleanValue = lifeValue
          .replaceAll('€', '')
          .replaceAll('€', '')
          .replaceAll(',', '')
          .trim();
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

              if (isLifeExpensesTable || i < 10) {
                // Assume it's near the top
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
        final cellValue =
            data[lifeExpensesHeaderIndex][j].toString().toLowerCase().trim();
        if (cellValue == 'total' || cellValue == 'total:') {
          totalColumnIndex = j;
          break;
        }
      }

      if (totalColumnIndex == -1) {
        print('Total column not found in Life Expenses table');
        return null;
      }

      print(
          'Found Total column at index $totalColumnIndex in row $lifeExpensesHeaderIndex');

      // Get the value from the row right after the header (should be the total)
      // Typically Life Expenses table has: Header row, then Total row
      int totalRowIndex = lifeExpensesHeaderIndex + 1;

      if (totalRowIndex >= data.length ||
          totalColumnIndex >= data[totalRowIndex].length) {
        print('Total value row out of bounds');
        return null;
      }

      final totalValue = data[totalRowIndex][totalColumnIndex].toString();
      print('Actual Life expenses total: $totalValue');

      // Remove €, €, commas, and any whitespace before parsing
      final cleanValue = totalValue
          .replaceAll('€', '')
          .replaceAll('€', '')
          .replaceAll(',', '')
          .trim();
      print('Cleaned actual Life value: $cleanValue');
      return double.tryParse(cleanValue);
    } catch (error) {
      print('Error fetching actual life expenses: $error');
      return null;
    }
  }

  /// Fetch Investment history from Performance sheet (column G)
  /// Returns a map of period -> invested amount for the portfolio trend chart
  Future<Map<String, double>?> fetchInvestmentHistory() async {
    try {
      final spreadsheet = await findSpreadsheetByName('FinWise');
      if (spreadsheet == null) {
        print('FinWise spreadsheet not found');
        return null;
      }

      final metadata =
          await getSpreadsheetMetadata(spreadsheetId: spreadsheet.id!);
      if (metadata == null || metadata.sheets == null) {
        print('Unable to get spreadsheet metadata');
        return null;
      }

      // Find the Performance sheet
      final performanceSheet = metadata.sheets!.firstWhere(
        (sheet) => sheet.properties?.title?.toLowerCase() == 'performance',
        orElse: () => metadata.sheets!.first,
      );

      final sheetName = performanceSheet.properties?.title ?? 'Performance';

      // Fetch columns A (Period) and G (Investment) - Investment starts at G2
      final data = await fetchSheetData(
        spreadsheetId: spreadsheet.id!,
        range: '$sheetName!A:G',
      );

      if (data == null || data.isEmpty) {
        print('No data found in Performance sheet');
        return null;
      }

      // Find the Performance table header (look for "Period" in column A)
      int headerIndex = -1;
      int investmentColIndex = 6; // Column G = index 6

      for (int i = 0; i < data.length; i++) {
        if (data[i].isNotEmpty) {
          final firstCell = data[i][0].toString().toLowerCase().trim();
          if (firstCell.contains('period')) {
            headerIndex = i;
            // Also verify Investment column header
            if (data[i].length > investmentColIndex) {
              final investmentHeader =
                  data[i][investmentColIndex].toString().toLowerCase().trim();
              print(
                  'Found Performance header at row $i, Investment column header: "$investmentHeader"');
            }
            break;
          }
        }
      }

      if (headerIndex == -1) {
        print('Performance table header not found');
        return null;
      }

      // Parse data: Period -> Investment amount
      final investmentHistory = <String, double>{};

      for (int i = headerIndex + 1; i < data.length; i++) {
        final row = data[i];

        // Stop if we hit an empty row
        if (row.isEmpty || row[0].toString().trim().isEmpty) {
          break;
        }

        final period = row[0].toString().trim();

        // Get Investment value from column G (index 6)
        double investedAmount = 0.0;
        if (row.length > investmentColIndex) {
          final investedStr = row[investmentColIndex]
              .toString()
              .replaceAll('€', '')
              .replaceAll(',', '')
              .replaceAll(' ', '')
              .trim();
          investedAmount = double.tryParse(investedStr) ?? 0.0;
        }

        investmentHistory[period] = investedAmount;
      }

      print('Fetched ${investmentHistory.length} investment history entries');
      return investmentHistory;
    } catch (error) {
      print('Error fetching investment history: $error');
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
  /// New structure: Name, Balance, Total Invested, Total Balance, Profit
  /// Table can be at any column position (e.g., starting at column T)
  Future<PortfolioData?> fetchPortfolioInvestments() async {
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

      // Fetch the Portfolio table data - expand range to cover more columns
      final data = await fetchSheetData(
        spreadsheetId: spreadsheet.id!,
        range: '$sheetName!A:Z',
      );

      if (data == null || data.isEmpty) {
        print('No data found in Finances sheet');
        return null;
      }

      // Find the Portfolio table by searching for "Name" header in ANY column
      // The table can start at any column (e.g., column T)
      int portfolioRowIndex = -1;
      int portfolioColIndex = -1;

      for (int i = 0; i < data.length; i++) {
        if (data[i].isNotEmpty) {
          // Search each cell in the row for "Name" header
          for (int j = 0; j < data[i].length; j++) {
            final cellValue = data[i][j].toString().toLowerCase().trim();
            final cellWithoutColon =
                cellValue.replaceAll(RegExp(r'[:：∶]'), '').trim();

            if (cellWithoutColon == 'name') {
              // Verify this is Portfolio table by checking next column for "Balance"
              if (j + 1 < data[i].length) {
                final nextCell = data[i][j + 1].toString().toLowerCase().trim();
                final nextCellWithoutColon =
                    nextCell.replaceAll(RegExp(r'[:：∶]'), '').trim();
                if (nextCellWithoutColon == 'balance') {
                  portfolioRowIndex = i;
                  portfolioColIndex = j;
                  print('Found Portfolio table at row $i, column $j');
                  break;
                }
              }
            }
          }
          if (portfolioRowIndex != -1) break;
        }
      }

      if (portfolioRowIndex == -1 || portfolioColIndex == -1) {
        print('Portfolio table not found in Finances sheet');
        return null;
      }

      print(
          'Portfolio table header at row $portfolioRowIndex, starting column $portfolioColIndex');

      // Parse data starting from the row after the header
      final investments = <PortfolioInvestment>[];
      PortfolioSummary? summary;
      int consecutiveEmptyRows = 0;
      const maxEmptyRows = 10; // Stop after 10 consecutive empty rows

      for (int i = portfolioRowIndex + 1; i < data.length; i++) {
        final row = data[i];

        // Check if we have enough columns - skip rows without data in portfolio area
        if (row.length <= portfolioColIndex) {
          consecutiveEmptyRows++;
          if (consecutiveEmptyRows >= maxEmptyRows) break;
          continue;
        }

        // Get the name cell at the portfolio column
        final nameCell = row[portfolioColIndex].toString().trim();

        // Skip if we hit an empty name cell (might have more data below)
        if (nameCell.isEmpty) {
          consecutiveEmptyRows++;
          if (consecutiveEmptyRows >= maxEmptyRows) break;
          continue;
        }

        // Reset counter when we find valid data
        consecutiveEmptyRows = 0;

        try {
          // Extract the relevant columns starting from portfolioColIndex
          // Columns: Name (col+0), Balance (col+1), Total Invested (col+2), Total Balance (col+3), Profit (col+4)
          final portfolioRow = <dynamic>[];
          for (int c = portfolioColIndex;
              c < row.length && c < portfolioColIndex + 5;
              c++) {
            portfolioRow.add(row[c]);
          }

          final investment = PortfolioInvestment.fromRow(portfolioRow);
          investments.add(investment);
          print(
              'Parsed investment: ${investment.name} - ${investment.balance}');

          // Parse summary from the first data row (summary values are in relative columns 2, 3, 4)
          if (summary == null) {
            summary = PortfolioSummary.fromRow(portfolioRow);
            print('Parsed summary: $summary');
          }
        } catch (e) {
          print('Error parsing portfolio row $i: $e');
        }
      }

      // Create default summary if not parsed
      summary ??= PortfolioSummary(
        totalInvested: 0.0,
        totalBalance: 0.0,
        profitPercent: 0.0,
      );

      return PortfolioData(
        investments: investments,
        summary: summary,
      );
    } catch (error) {
      print('Error fetching portfolio data: $error');
      return null;
    }
  }

  /// Legacy method for backward compatibility
  @Deprecated('Use fetchPortfolioInvestments instead')
  Future<List<PortfolioStock>?> fetchPortfolioData() async {
    // Return empty list - this method is deprecated
    return [];
  }

  /// Helper method to find Portfolio table position
  /// Returns a map with 'rowIndex' and 'colIndex' or null if not found
  Map<String, int>? _findPortfolioTablePosition(List<List<dynamic>> data) {
    for (int i = 0; i < data.length; i++) {
      if (data[i].isNotEmpty) {
        for (int j = 0; j < data[i].length; j++) {
          final cellValue = data[i][j].toString().toLowerCase().trim();
          final cellWithoutColon =
              cellValue.replaceAll(RegExp(r'[:：∶]'), '').trim();

          if (cellWithoutColon == 'name') {
            if (j + 1 < data[i].length) {
              final nextCell = data[i][j + 1].toString().toLowerCase().trim();
              final nextCellWithoutColon =
                  nextCell.replaceAll(RegExp(r'[:：∶]'), '').trim();
              if (nextCellWithoutColon == 'balance') {
                return {'rowIndex': i, 'colIndex': j};
              }
            }
          }
        }
      }
    }
    return null;
  }

  /// Convert column index to Excel column letter (0 = A, 1 = B, etc.)
  String _colIndexToLetter(int index) {
    String result = '';
    int temp = index;
    while (temp >= 0) {
      result = String.fromCharCode(65 + (temp % 26)) + result;
      temp = (temp ~/ 26) - 1;
    }
    return result;
  }

  /// Add a new investment to the Portfolio table
  Future<bool> addInvestment(PortfolioInvestment investment) async {
    try {
      final spreadsheet = await findSpreadsheetByName('FinWise');
      if (spreadsheet == null) {
        print('FinWise spreadsheet not found');
        return false;
      }

      final metadata =
          await getSpreadsheetMetadata(spreadsheetId: spreadsheet.id!);
      if (metadata == null ||
          metadata.sheets == null ||
          metadata.sheets!.isEmpty) {
        print('No sheets found in spreadsheet');
        return false;
      }

      // Find Finances sheet
      final financesSheet = metadata.sheets!.firstWhere(
        (sheet) => sheet.properties?.title?.toLowerCase() == 'finances',
        orElse: () => metadata.sheets!.first,
      );

      final sheetName = financesSheet.properties?.title ?? 'Finances';

      // Fetch current data to find Portfolio table boundaries
      final data = await fetchSheetData(
          spreadsheetId: spreadsheet.id!, range: '$sheetName!A:Z');
      if (data == null || data.isEmpty) {
        print('No data found in $sheetName sheet');
        return false;
      }

      // Find the Portfolio table header (Name, Balance) in ANY column
      int portfolioHeaderRow = -1;
      int portfolioColIndex = -1;

      for (int i = 0; i < data.length; i++) {
        if (data[i].isNotEmpty) {
          for (int j = 0; j < data[i].length; j++) {
            final cellValue = data[i][j].toString().toLowerCase().trim();
            final cellWithoutColon =
                cellValue.replaceAll(RegExp(r'[:：∶]'), '').trim();

            if (cellWithoutColon == 'name') {
              // Verify this is Portfolio table by checking next column for "Balance"
              if (j + 1 < data[i].length) {
                final nextCell = data[i][j + 1].toString().toLowerCase().trim();
                final nextCellWithoutColon =
                    nextCell.replaceAll(RegExp(r'[:：∶]'), '').trim();
                if (nextCellWithoutColon == 'balance') {
                  portfolioHeaderRow = i;
                  portfolioColIndex = j;
                  print('Found Portfolio table at row $i, column $j');
                  break;
                }
              }
            }
          }
          if (portfolioHeaderRow != -1) break;
        }
      }

      if (portfolioHeaderRow == -1 || portfolioColIndex == -1) {
        print('Portfolio header not found');
        return false;
      }

      // Find the last row of Portfolio data
      final int dataStartRow = portfolioHeaderRow + 1;
      int lastDataRow = dataStartRow;
      int consecutiveEmpty = 0;

      for (int i = dataStartRow; i < data.length; i++) {
        if (data[i].length <= portfolioColIndex ||
            data[i][portfolioColIndex].toString().trim().isEmpty) {
          consecutiveEmpty++;
          if (consecutiveEmpty >= 3) break;
          continue;
        }
        consecutiveEmpty = 0;
        lastDataRow = i + 1; // Convert to 1-based
      }

      // Get the authenticated client
      final client = await _authService.getAuthenticatedClient();
      if (client == null) {
        print('Not authenticated');
        return false;
      }

      final sheetsApi = sheets.SheetsApi(client);

      // Write the investment data to the next available row
      final newRowNum = lastDataRow + 1; // 1-based, next row after last data
      final colLetter = _colIndexToLetter(portfolioColIndex);
      final colLetter2 = _colIndexToLetter(portfolioColIndex + 1);

      // Write columns at Portfolio table position (Name, Balance)
      await sheetsApi.spreadsheets.values.update(
        sheets.ValueRange.fromJson({
          'values': [
            [investment.name, investment.balance]
          ],
        }),
        spreadsheet.id!,
        '$sheetName!$colLetter$newRowNum:$colLetter2$newRowNum',
        valueInputOption: 'USER_ENTERED',
      );

      print(
          'Investment added successfully at row $newRowNum, columns $colLetter-$colLetter2');
      return true;
    } catch (error) {
      print('Error adding investment: $error');
      return false;
    }
  }

  /// Update an existing investment in the Portfolio table
  Future<bool> updateInvestment(
      String oldName, PortfolioInvestment updatedInvestment) async {
    try {
      final spreadsheet = await findSpreadsheetByName('FinWise');
      if (spreadsheet == null) {
        print('FinWise spreadsheet not found');
        return false;
      }

      final metadata =
          await getSpreadsheetMetadata(spreadsheetId: spreadsheet.id!);
      if (metadata == null ||
          metadata.sheets == null ||
          metadata.sheets!.isEmpty) {
        print('No sheets found in spreadsheet');
        return false;
      }

      // Find Finances sheet
      final financesSheet = metadata.sheets!.firstWhere(
        (sheet) => sheet.properties?.title?.toLowerCase() == 'finances',
        orElse: () => metadata.sheets!.first,
      );

      final sheetName = financesSheet.properties?.title ?? 'Finances';

      // Fetch current data
      final data = await fetchSheetData(
          spreadsheetId: spreadsheet.id!, range: '$sheetName!A:Z');
      if (data == null || data.isEmpty) {
        print('No data found in $sheetName sheet');
        return false;
      }

      // Find the Portfolio table header (Name, Balance) in ANY column
      int portfolioHeaderRow = -1;
      int portfolioColIndex = -1;

      for (int i = 0; i < data.length; i++) {
        if (data[i].isNotEmpty) {
          for (int j = 0; j < data[i].length; j++) {
            final cellValue = data[i][j].toString().toLowerCase().trim();
            final cellWithoutColon =
                cellValue.replaceAll(RegExp(r'[:：∶]'), '').trim();

            if (cellWithoutColon == 'name') {
              // Verify this is Portfolio table by checking next column for "Balance"
              if (j + 1 < data[i].length) {
                final nextCell = data[i][j + 1].toString().toLowerCase().trim();
                final nextCellWithoutColon =
                    nextCell.replaceAll(RegExp(r'[:：∶]'), '').trim();
                if (nextCellWithoutColon == 'balance') {
                  portfolioHeaderRow = i;
                  portfolioColIndex = j;
                  break;
                }
              }
            }
          }
          if (portfolioHeaderRow != -1) break;
        }
      }

      if (portfolioHeaderRow == -1 || portfolioColIndex == -1) {
        print('Portfolio header not found');
        return false;
      }

      // Find the row with the investment to update
      final int dataStartRow = portfolioHeaderRow + 1;
      int rowToUpdate = -1;

      for (int i = dataStartRow; i < data.length; i++) {
        if (data[i].length <= portfolioColIndex) {
          continue;
        }

        final cellValue = data[i][portfolioColIndex].toString().trim();
        if (cellValue.isEmpty) {
          continue;
        }

        if (cellValue == oldName) {
          rowToUpdate = i; // 0-based index
          break;
        }
      }

      if (rowToUpdate == -1) {
        print('Investment "$oldName" not found in sheet');
        return false;
      }

      // Get the authenticated client
      final client = await _authService.getAuthenticatedClient();
      if (client == null) {
        print('Not authenticated');
        return false;
      }

      final sheetsApi = sheets.SheetsApi(client);
      final rowNum = rowToUpdate + 1; // 1-based
      final colLetter = _colIndexToLetter(portfolioColIndex);
      final colLetter2 = _colIndexToLetter(portfolioColIndex + 1);

      // Update the investment data at the correct column position
      await sheetsApi.spreadsheets.values.update(
        sheets.ValueRange.fromJson({
          'values': [
            [updatedInvestment.name, updatedInvestment.balance]
          ],
        }),
        spreadsheet.id!,
        '$sheetName!$colLetter$rowNum:$colLetter2$rowNum',
        valueInputOption: 'USER_ENTERED',
      );

      print('Investment updated successfully at row $rowNum');
      return true;
    } catch (error) {
      print('Error updating investment: $error');
      return false;
    }
  }

  /// Delete an investment from the Portfolio table
  /// Clears the cells in the portfolio columns (doesn't delete entire row to preserve other data)
  Future<bool> deleteInvestment(PortfolioInvestment investment) async {
    try {
      final spreadsheet = await findSpreadsheetByName('FinWise');
      if (spreadsheet == null) {
        print('FinWise spreadsheet not found');
        return false;
      }

      final metadata =
          await getSpreadsheetMetadata(spreadsheetId: spreadsheet.id!);
      if (metadata == null ||
          metadata.sheets == null ||
          metadata.sheets!.isEmpty) {
        print('No sheets found in spreadsheet');
        return false;
      }

      // Find Finances sheet
      final financesSheet = metadata.sheets!.firstWhere(
        (sheet) => sheet.properties?.title?.toLowerCase() == 'finances',
        orElse: () => metadata.sheets!.first,
      );

      final sheetName = financesSheet.properties?.title ?? 'Finances';

      // Fetch current data
      final data = await fetchSheetData(
          spreadsheetId: spreadsheet.id!, range: '$sheetName!A:Z');
      if (data == null || data.isEmpty) {
        print('No data found in $sheetName sheet');
        return false;
      }

      // Find the Portfolio table header (Name, Balance) in ANY column
      int portfolioHeaderRow = -1;
      int portfolioColIndex = -1;

      for (int i = 0; i < data.length; i++) {
        if (data[i].isNotEmpty) {
          for (int j = 0; j < data[i].length; j++) {
            final cellValue = data[i][j].toString().toLowerCase().trim();
            final cellWithoutColon =
                cellValue.replaceAll(RegExp(r'[:：∶]'), '').trim();

            if (cellWithoutColon == 'name') {
              // Verify this is Portfolio table by checking next column for "Balance"
              if (j + 1 < data[i].length) {
                final nextCell = data[i][j + 1].toString().toLowerCase().trim();
                final nextCellWithoutColon =
                    nextCell.replaceAll(RegExp(r'[:：∶]'), '').trim();
                if (nextCellWithoutColon == 'balance') {
                  portfolioHeaderRow = i;
                  portfolioColIndex = j;
                  break;
                }
              }
            }
          }
          if (portfolioHeaderRow != -1) break;
        }
      }

      if (portfolioHeaderRow == -1 || portfolioColIndex == -1) {
        print('Portfolio header not found');
        return false;
      }

      // Find the row with the investment to delete
      final int dataStartRow = portfolioHeaderRow + 1;
      int rowToDelete = -1;

      for (int i = dataStartRow; i < data.length; i++) {
        if (data[i].length <= portfolioColIndex) {
          continue;
        }

        final cellValue = data[i][portfolioColIndex].toString().trim();
        if (cellValue.isEmpty) {
          continue;
        }

        if (cellValue == investment.name) {
          rowToDelete = i; // 0-based index
          break;
        }
      }

      if (rowToDelete == -1) {
        print('Investment "${investment.name}" not found in sheet');
        return false;
      }

      // Get the authenticated client
      final client = await _authService.getAuthenticatedClient();
      if (client == null) {
        print('Not authenticated');
        return false;
      }

      final sheetsApi = sheets.SheetsApi(client);
      final rowNum = rowToDelete + 1; // 1-based
      final colLetter = _colIndexToLetter(portfolioColIndex);
      final colLetter2 = _colIndexToLetter(portfolioColIndex + 1);

      // Clear the cells in the portfolio columns (don't delete entire row)
      await sheetsApi.spreadsheets.values.clear(
        sheets.ClearValuesRequest(),
        spreadsheet.id!,
        '$sheetName!$colLetter$rowNum:$colLetter2$rowNum',
      );

      print(
          'Investment "${investment.name}" deleted successfully from row $rowNum');
      return true;
    } catch (error) {
      print('Error deleting investment: $error');
      return false;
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
            print(
                'Found value for $columnKey at index $index: $value -> $parsed');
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
    Map<String, dynamic>?
        planStructure, // Optional: pass cached structure to avoid refetch
  }) async {
    try {
      // Use provided structure or fetch if not available
      final currentPlan = planStructure ?? await fetchCurrentMonthPlan();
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
            values: [
              [value]
            ],
          ));
        }
      }

      // Add updates for each field
      // Only update value columns - percentages are calculated by Excel formulas
      addUpdate('savings', savings);
      addUpdate('savings:', savings);
      addUpdate('investments', investments);
      addUpdate('investments:', investments);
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

      if (metadata == null ||
          metadata.sheets == null ||
          metadata.sheets!.isEmpty) {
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
              .replaceAll('.', '') // Remove thousand separators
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

      if (metadata == null ||
          metadata.sheets == null ||
          metadata.sheets!.isEmpty) {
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
        if (category == 'life' ||
            category == 'total' ||
            category == 'period' ||
            category == 'incomes' ||
            category == 'savings' ||
            category == 'investments') {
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
        final clearRange =
            '$sheetName!A${expensesHeaderRow + 2}:B${expensesEndRow}';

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

        final writeRange =
            '$sheetName!A${expensesHeaderRow + 2}:B${expensesHeaderRow + 1 + expenses.length}';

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
  Future<void> _recalculateExpensesInPlan(
      String spreadsheetId, String sheetName) async {
    try {
      // Fetch fixed expenses
      final fixedExpenses = await fetchFixedExpenses();

      if (fixedExpenses == null || fixedExpenses.isEmpty) {
        print('No fixed expenses to calculate');
        return;
      }

      // Calculate total
      final total =
          fixedExpenses.values.fold(0.0, (sum, amount) => sum + amount);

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
      final updateRange =
          '$sheetName!$columnLetter${rowIndex + 1}'; // +1 for 1-based indexing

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

      if (metadata == null ||
          metadata.sheets == null ||
          metadata.sheets!.isEmpty) {
        print('No sheets found in spreadsheet');
        return null;
      }

      // Try to find a dedicated Goals sheet first
      var goalsSheet = metadata.sheets!.firstWhere(
        (sheet) => sheet.properties?.title?.toLowerCase() == 'goals',
        orElse: () => metadata.sheets!.first,
      );

      String sheetName = goalsSheet.properties?.title ?? 'Goals';
      bool isGoalsSheet = sheetName.toLowerCase() == 'goals';

      // If no dedicated Goals sheet, look in Plan sheet for a Goals section
      if (!isGoalsSheet) {
        goalsSheet = metadata.sheets!.firstWhere(
          (sheet) => sheet.properties?.title?.toLowerCase() == 'plan',
          orElse: () => metadata.sheets!.first,
        );
        sheetName = goalsSheet.properties?.title ?? 'Plan';
      }

      // Fetch the sheet data
      final data = await fetchSheetData(
        spreadsheetId: spreadsheet.id!,
        range: '$sheetName!A:Z',
      );

      if (data == null || data.isEmpty) {
        print('No data found in $sheetName sheet');
        return null;
      }

      // Find the "Goals" section header row
      int goalsHeaderRow = -1;

      if (isGoalsSheet) {
        // In Goals sheet, look for "Name:" column header to identify header row
        for (int i = 0; i < data.length; i++) {
          if (data[i].isNotEmpty) {
            // Normalize: lowercase, trim, remove any type of colon character
            final cellValue = data[i][0].toString().toLowerCase().trim();
            final cellWithoutColon =
                cellValue.replaceAll(RegExp(r'[:：∶]'), '').trim();
            if (cellWithoutColon == 'name') {
              goalsHeaderRow = i;
              print(
                  'Found Goals table header at row $i in Goals sheet (cell value: "$cellValue")');
              break;
            }
          }
        }
      } else {
        // In Plan sheet, look for "Goals" section header
        for (int i = 0; i < data.length; i++) {
          if (data[i].isNotEmpty) {
            final firstCell = data[i][0].toString().toLowerCase().trim();
            if (firstCell == 'goals') {
              goalsHeaderRow = i;
              print('Found Goals section at row $i in Plan sheet');
              break;
            }
          }
        }
      }

      if (goalsHeaderRow == -1) {
        print(
            'Goals ${isGoalsSheet ? "table" : "section"} not found. Searched ${data.length} rows.');
        print(
            'First 10 rows: ${data.take(10).map((row) => row.isNotEmpty ? row[0] : "empty").toList()}');
        return [];
      }

      // Read goal data from rows after the Goals header
      // In Goals sheet: Row goalsHeaderRow = Column headers (Name:, Target price:, etc.), data starts at goalsHeaderRow + 1
      // In Plan sheet: Row goalsHeaderRow = "Goals" section, goalsHeaderRow + 1 = headers, data starts at goalsHeaderRow + 2
      final List<Goal> goals = [];

      final int dataStartRow =
          isGoalsSheet ? goalsHeaderRow + 1 : goalsHeaderRow + 2;
      print('Reading goals starting from row $dataStartRow');
      print('Sheet has ${data.length} total rows');

      for (int i = dataStartRow; i < data.length; i++) {
        if (data[i].isEmpty || data[i][0].toString().trim().isEmpty) {
          // Empty row - end of goals section
          break;
        }

        final name = data[i][0].toString().trim();

        // Skip rows starting with "Name:" (duplicate header)
        final nameLower = name.toLowerCase();
        final nameWithoutColon =
            nameLower.replaceAll(RegExp(r'[:：∶]'), '').trim();
        if (nameWithoutColon == 'name') {
          continue;
        }

        // Check if this is a new section header (only relevant for Plan sheet)
        if (!isGoalsSheet) {
          if (name.toLowerCase() == 'expenses' ||
              name.toLowerCase() == 'life' ||
              name.toLowerCase() == 'total' ||
              name.toLowerCase() == 'period' ||
              name.toLowerCase() == 'incomes' ||
              name.toLowerCase() == 'savings' ||
              name.toLowerCase() == 'investments' ||
              name.toLowerCase() == 'loans') {
            // Hit next section
            break;
          }
        }

        // Parse goal data
        // Columns: A=Name, B=Target price, C=Target date, D=Number of months left (calculated),
        //          E=Monthly savings (calculated), F=Amount saved, G=Remaining (calculated), H=Completed % (calculated)
        if (data[i].length >= 3) {
          final targetPriceStr =
              data[i].length > 1 ? data[i][1].toString().trim() : '';
          final targetDateStr =
              data[i].length > 2 ? data[i][2].toString().trim() : '';
          final monthsLeftStr =
              data[i].length > 3 ? data[i][3].toString().trim() : '';
          final monthlySavingsStr =
              data[i].length > 4 ? data[i][4].toString().trim() : '';
          final amountSavedStr =
              data[i].length > 5 ? data[i][5].toString().trim() : '';
          final remainingStr =
              data[i].length > 6 ? data[i][6].toString().trim() : '';
          final completedStr =
              data[i].length > 7 ? data[i][7].toString().trim() : '';

          // Parse amounts
          final targetPrice = double.tryParse(
                targetPriceStr
                    .replaceAll(RegExp(r'[€$,\s%]'), '')
                    .replaceAll('.', '')
                    .replaceAll(',', '.'),
              ) ??
              0.0;

          final monthlySavings = double.tryParse(
                monthlySavingsStr
                    .replaceAll(RegExp(r'[€$,\s%]'), '')
                    .replaceAll('.', '')
                    .replaceAll(',', '.'),
              ) ??
              0.0;

          final amountSaved = double.tryParse(
                amountSavedStr
                    .replaceAll(RegExp(r'[€$,\s%]'), '')
                    .replaceAll('.', '')
                    .replaceAll(',', '.'),
              ) ??
              0.0;

          // Parse months left from Excel (calculated column D)
          final monthsLeft =
              int.tryParse(monthsLeftStr.replaceAll(RegExp(r'[,\s]'), ''));

          // Parse remaining amount from Excel (calculated column G)
          final remaining = double.tryParse(
            remainingStr
                .replaceAll(RegExp(r'[€$,\s%]'), '')
                .replaceAll('.', '')
                .replaceAll(',', '.'),
          );

          // Parse completed percentage from Excel (calculated column H)
          // Handle both decimal (0.75) and percentage (75%) formats
          double? completedPercentage;
          if (completedStr.isNotEmpty) {
            final cleanedStr = completedStr
                .replaceAll(RegExp(r'[€$,\s%]'), '')
                .replaceAll(',', '.');
            final parsed = double.tryParse(cleanedStr);
            if (parsed != null) {
              // If value is <= 1, it's a decimal (like 0.75 = 75%)
              // If value is > 1, it's already a percentage (like 75)
              completedPercentage = parsed <= 1 ? parsed * 100 : parsed;
            }
          }

          // Parse target date if present
          DateTime? targetDate;
          if (targetDateStr.isNotEmpty) {
            targetDate = _parseTargetDate(targetDateStr);
          }

          print(
              'Parsed goal from row $i: $name, Target: $targetPrice, Saved: $amountSaved, Monthly: $monthlySavings, MonthsLeft: $monthsLeft, Completed: $completedPercentage%');

          goals.add(Goal(
            id: '${name}_$i', // Simple ID based on name and row
            name: name,
            targetAmount: targetPrice,
            currentAmount: amountSaved,
            monthlyAmount: monthlySavings,
            deadline: targetDate,
            monthsLeft: monthsLeft,
            completedPercentage: completedPercentage,
            remainingFromExcel: remaining,
          ));
        } else {
          print(
              'Skipping row $i: insufficient columns (${data[i].length} columns)');
        }
      }

      print(
          'Fetched ${goals.length} goals: ${goals.map((g) => g.name).toList()}');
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

      if (metadata == null ||
          metadata.sheets == null ||
          metadata.sheets!.isEmpty) {
        print('No sheets found in spreadsheet');
        return false;
      }

      // Try to find a dedicated Goals sheet first
      var goalsSheet = metadata.sheets!.firstWhere(
        (sheet) => sheet.properties?.title?.toLowerCase() == 'goals',
        orElse: () => metadata.sheets!.first,
      );

      String sheetName = goalsSheet.properties?.title ?? 'Goals';
      bool isGoalsSheet = sheetName.toLowerCase() == 'goals';

      // If no dedicated Goals sheet, look in Plan sheet for a Goals section
      if (!isGoalsSheet) {
        goalsSheet = metadata.sheets!.firstWhere(
          (sheet) => sheet.properties?.title?.toLowerCase() == 'plan',
          orElse: () => metadata.sheets!.first,
        );
        sheetName = goalsSheet.properties?.title ?? 'Plan';
      }

      // Fetch current data
      final data = await fetchSheetData(
        spreadsheetId: spreadsheet.id!,
        range: '$sheetName!A:Z',
      );

      if (data == null || data.isEmpty) {
        print('No data found in $sheetName sheet');
        return false;
      }

      // Find the "Goals" header row
      int goalsHeaderRow = -1;

      if (isGoalsSheet) {
        // In Goals sheet, look for "Name:" column header
        for (int i = 0; i < data.length; i++) {
          if (data[i].isNotEmpty &&
              data[i][0].toString().toLowerCase().trim() == 'name:') {
            goalsHeaderRow = i;
            break;
          }
        }
      } else {
        // In Plan sheet, look for "Goals" section header
        for (int i = 0; i < data.length; i++) {
          if (data[i].isNotEmpty) {
            final firstCell = data[i][0].toString().toLowerCase().trim();
            if (firstCell == 'goals') {
              goalsHeaderRow = i;
              break;
            }
          }
        }
      }

      if (goalsHeaderRow == -1) {
        print('Goals ${isGoalsSheet ? "table" : "section"} not found');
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

      // Prepare goals data - ONLY write to non-formula columns
      // Columns: A=Name, B=Target price, C=Target date, D=Months until target (formula), E=Monthly savings (formula), F=Amount saved, G=Remaining (formula), H=Completed % (formula)
      // Only write to A-C and F, skip D, E, G, H which are formulas
      final dataStartRow =
          isGoalsSheet ? goalsHeaderRow + 1 : goalsHeaderRow + 2;

      final batchData = <sheets.ValueRange>[];

      for (int i = 0; i < goals.length; i++) {
        final goal = goals[i];
        // Convert from array index to sheet row number (add 1 because sheets are 1-based)
        final rowNum = dataStartRow + i + 1;

        // Format deadline as month/day/year if present
        String targetDateStr = '';
        if (goal.deadline != null) {
          targetDateStr =
              '${goal.deadline!.month}/${goal.deadline!.day}/${goal.deadline!.year}';
        }

        // Write columns A-C (Name, Target price, Target date)
        batchData.add(sheets.ValueRange.fromJson({
          'range': '$sheetName!A$rowNum:C$rowNum',
          'values': [
            [goal.name, goal.targetAmount, targetDateStr]
          ],
        }));

        // Write column F only (Amount saved) - skip D, E which are formulas
        batchData.add(sheets.ValueRange.fromJson({
          'range': '$sheetName!F$rowNum',
          'values': [
            [goal.currentAmount]
          ],
        }));
      }

      // Clear any extra rows if we have fewer goals than before
      if (goalsEndRow > dataStartRow + goals.length) {
        // Convert indices to row numbers for clearing
        final clearStartRow = dataStartRow + goals.length + 1;
        final clearEndRow = goalsEndRow + 1;
        batchData.add(sheets.ValueRange.fromJson({
          'range': '$sheetName!A$clearStartRow:H$clearEndRow',
          'values': [],
        }));
      }

      // OPTIMIZED: Use batchUpdate to write all updates in ONE API call
      final batchUpdateRequest = sheets.BatchUpdateValuesRequest(
        valueInputOption: 'USER_ENTERED',
        data: batchData,
      );

      await sheetsApi.spreadsheets.values.batchUpdate(
        batchUpdateRequest,
        spreadsheet.id!,
      );

      // Copy formulas to new rows if we have more goals than before
      // Goals formula columns: D (3), E (4), G (6), H (7) - 0-based indices
      final existingRowCount = goalsEndRow - dataStartRow;
      if (goals.length > existingRowCount && existingRowCount > 0) {
        // We have new rows - copy formulas from the first data row
        final sourceRowNum = dataStartRow + 1; // First data row (1-based)
        final newRowNums = <int>[];

        for (int i = existingRowCount; i < goals.length; i++) {
          newRowNums.add(dataStartRow + i + 1); // Convert to 1-based row number
        }

        await _copyFormulasToNewRows(
          sheetsApi: sheetsApi,
          spreadsheetId: spreadsheet.id!,
          sheetName: sheetName,
          sourceRowNum: sourceRowNum,
          destRowNums: newRowNums,
          formulaColumns: [3, 4, 6, 7], // D, E, G, H columns
        );
      }

      // Update fixed expenses to include goal monthly amounts
      await _updateFixedExpensesWithGoals(spreadsheet.id!, goals);

      print('Goals updated successfully (formulas preserved)');
      return true;
    } catch (error) {
      print('Error updating goals: $error');
      return false;
    }
  }

  /// Add a new goal using insertDimension (like "Insert row below" in Excel)
  /// This ensures the new row is part of the existing table and inherits formulas
  Future<bool> addGoal(Goal goal) async {
    try {
      final spreadsheet = await findSpreadsheetByName('FinWise');
      if (spreadsheet == null) {
        print('FinWise spreadsheet not found');
        return false;
      }

      final metadata =
          await getSpreadsheetMetadata(spreadsheetId: spreadsheet.id!);
      if (metadata == null ||
          metadata.sheets == null ||
          metadata.sheets!.isEmpty) {
        print('No sheets found in spreadsheet');
        return false;
      }

      // Find Goals sheet
      var goalsSheet = metadata.sheets!.firstWhere(
        (sheet) => sheet.properties?.title?.toLowerCase() == 'goals',
        orElse: () => metadata.sheets!.first,
      );

      String sheetName = goalsSheet.properties?.title ?? 'Goals';
      bool isGoalsSheet = sheetName.toLowerCase() == 'goals';
      int? sheetId = goalsSheet.properties?.sheetId;

      if (!isGoalsSheet) {
        goalsSheet = metadata.sheets!.firstWhere(
          (sheet) => sheet.properties?.title?.toLowerCase() == 'plan',
          orElse: () => metadata.sheets!.first,
        );
        sheetName = goalsSheet.properties?.title ?? 'Plan';
        sheetId = goalsSheet.properties?.sheetId;
      }

      // Fetch current data to find table boundaries
      final data = await fetchSheetData(
          spreadsheetId: spreadsheet.id!, range: '$sheetName!A:Z');
      if (data == null || data.isEmpty) {
        print('No data found in $sheetName sheet');
        return false;
      }

      // Find the header row
      int goalsHeaderRow = -1;
      if (isGoalsSheet) {
        for (int i = 0; i < data.length; i++) {
          if (data[i].isNotEmpty) {
            final cellValue = data[i][0].toString().toLowerCase().trim();
            final cellWithoutColon =
                cellValue.replaceAll(RegExp(r'[:：∶]'), '').trim();
            if (cellWithoutColon == 'name') {
              goalsHeaderRow = i;
              break;
            }
          }
        }
      } else {
        for (int i = 0; i < data.length; i++) {
          if (data[i].isNotEmpty) {
            final firstCell = data[i][0].toString().toLowerCase().trim();
            if (firstCell == 'goals') {
              goalsHeaderRow = i;
              break;
            }
          }
        }
      }

      if (goalsHeaderRow == -1) {
        print('Goals header not found');
        return false;
      }

      // Find the last row of goals data
      final int dataStartRow =
          isGoalsSheet ? goalsHeaderRow + 1 : goalsHeaderRow + 2;
      int lastDataRow = dataStartRow;
      for (int i = dataStartRow; i < data.length; i++) {
        if (data[i].isEmpty || data[i][0].toString().trim().isEmpty) {
          break;
        }
        // Check for section headers if in Plan sheet
        if (!isGoalsSheet) {
          final name = data[i][0].toString().trim().toLowerCase();
          if (name == 'expenses' ||
              name == 'life' ||
              name == 'total' ||
              name == 'period' ||
              name == 'incomes' ||
              name == 'savings' ||
              name == 'investments' ||
              name == 'loans') {
            break;
          }
        }
        lastDataRow = i + 1; // Convert to 1-based
      }

      // Get the authenticated client
      final client = await _authService.getAuthenticatedClient();
      if (client == null) {
        print('Not authenticated');
        return false;
      }

      final sheetsApi = sheets.SheetsApi(client);

      // Insert new row using insertDimension (like "Insert row below" in Excel)
      final newRowIndex = lastDataRow; // 0-based index for where to insert
      await sheetsApi.spreadsheets.batchUpdate(
        sheets.BatchUpdateSpreadsheetRequest(
          requests: [
            sheets.Request(
              insertDimension: sheets.InsertDimensionRequest(
                range: sheets.DimensionRange(
                  sheetId: sheetId,
                  dimension: 'ROWS',
                  startIndex: newRowIndex,
                  endIndex: newRowIndex + 1,
                ),
                inheritFromBefore: true, // Inherit formatting from row above
              ),
            ),
          ],
        ),
        spreadsheet.id!,
      );

      // Copy formulas from the first data row to the new row
      final sourceRowNum = dataStartRow + 1; // First data row (1-based)
      final newRowNum = newRowIndex + 1; // New row (1-based)

      await _copyFormulasToNewRows(
        sheetsApi: sheetsApi,
        spreadsheetId: spreadsheet.id!,
        sheetName: sheetName,
        sourceRowNum: sourceRowNum,
        destRowNums: [newRowNum],
        formulaColumns: [
          3,
          4,
          6,
          7
        ], // D, E, G, H columns (Number of months, Monthly savings, Remaining, Completed)
      );

      // Write the editable data to the new row
      // Columns: A=Name, B=Target price, C=Target date, F=Amount saved
      String targetDateStr = '';
      if (goal.deadline != null) {
        targetDateStr =
            '${goal.deadline!.month}/${goal.deadline!.day}/${goal.deadline!.year}';
      }

      // Write columns A-C (Name, Target price, Target date)
      await sheetsApi.spreadsheets.values.update(
        sheets.ValueRange.fromJson({
          'values': [
            [goal.name, goal.targetAmount, targetDateStr]
          ],
        }),
        spreadsheet.id!,
        '$sheetName!A$newRowNum:C$newRowNum',
        valueInputOption: 'USER_ENTERED',
      );

      // Write column F (Amount saved)
      await sheetsApi.spreadsheets.values.update(
        sheets.ValueRange.fromJson({
          'values': [
            [goal.currentAmount]
          ],
        }),
        spreadsheet.id!,
        '$sheetName!F$newRowNum',
        valueInputOption: 'USER_ENTERED',
      );

      print('Goal added successfully with insertDimension');
      return true;
    } catch (error) {
      print('Error adding goal: $error');
      return false;
    }
  }

  /// Delete a goal by removing the entire row from the spreadsheet
  Future<bool> deleteGoal(Goal goal) async {
    try {
      final spreadsheet = await findSpreadsheetByName('FinWise');
      if (spreadsheet == null) {
        print('FinWise spreadsheet not found');
        return false;
      }

      final metadata =
          await getSpreadsheetMetadata(spreadsheetId: spreadsheet.id!);
      if (metadata == null ||
          metadata.sheets == null ||
          metadata.sheets!.isEmpty) {
        print('No sheets found in spreadsheet');
        return false;
      }

      // Find Goals sheet
      var goalsSheet = metadata.sheets!.firstWhere(
        (sheet) => sheet.properties?.title?.toLowerCase() == 'goals',
        orElse: () => metadata.sheets!.first,
      );

      String sheetName = goalsSheet.properties?.title ?? 'Goals';
      bool isGoalsSheet = sheetName.toLowerCase() == 'goals';
      int? sheetId = goalsSheet.properties?.sheetId;

      if (!isGoalsSheet) {
        goalsSheet = metadata.sheets!.firstWhere(
          (sheet) => sheet.properties?.title?.toLowerCase() == 'plan',
          orElse: () => metadata.sheets!.first,
        );
        sheetName = goalsSheet.properties?.title ?? 'Plan';
        sheetId = goalsSheet.properties?.sheetId;
      }

      // Fetch current data to find the goal row
      final data = await fetchSheetData(
          spreadsheetId: spreadsheet.id!, range: '$sheetName!A:Z');
      if (data == null || data.isEmpty) {
        print('No data found in $sheetName sheet');
        return false;
      }

      // Find the header row
      int goalsHeaderRow = -1;
      if (isGoalsSheet) {
        for (int i = 0; i < data.length; i++) {
          if (data[i].isNotEmpty) {
            final cellValue = data[i][0].toString().toLowerCase().trim();
            final cellWithoutColon =
                cellValue.replaceAll(RegExp(r'[:：∶]'), '').trim();
            if (cellWithoutColon == 'name') {
              goalsHeaderRow = i;
              break;
            }
          }
        }
      } else {
        for (int i = 0; i < data.length; i++) {
          if (data[i].isNotEmpty) {
            final firstCell = data[i][0].toString().toLowerCase().trim();
            if (firstCell == 'goals') {
              goalsHeaderRow = i;
              break;
            }
          }
        }
      }

      if (goalsHeaderRow == -1) {
        print('Goals header not found');
        return false;
      }

      // Find the row with the goal to delete
      final int dataStartRow =
          isGoalsSheet ? goalsHeaderRow + 1 : goalsHeaderRow + 2;
      int rowToDelete = -1;

      for (int i = dataStartRow; i < data.length; i++) {
        if (data[i].isEmpty || data[i][0].toString().trim().isEmpty) {
          break;
        }

        final rowName = data[i][0].toString().trim();

        // Check for section headers if in Plan sheet
        if (!isGoalsSheet) {
          final name = rowName.toLowerCase();
          if (name == 'expenses' ||
              name == 'life' ||
              name == 'total' ||
              name == 'period' ||
              name == 'incomes' ||
              name == 'savings' ||
              name == 'investments' ||
              name == 'loans') {
            break;
          }
        }

        // Match by name
        if (rowName == goal.name) {
          rowToDelete = i; // 0-based index
          break;
        }
      }

      if (rowToDelete == -1) {
        print('Goal "${goal.name}" not found in sheet');
        return false;
      }

      // Get the authenticated client
      final client = await _authService.getAuthenticatedClient();
      if (client == null) {
        print('Not authenticated');
        return false;
      }

      final sheetsApi = sheets.SheetsApi(client);

      // Delete the row using deleteDimension
      await sheetsApi.spreadsheets.batchUpdate(
        sheets.BatchUpdateSpreadsheetRequest(
          requests: [
            sheets.Request(
              deleteDimension: sheets.DeleteDimensionRequest(
                range: sheets.DimensionRange(
                  sheetId: sheetId,
                  dimension: 'ROWS',
                  startIndex: rowToDelete,
                  endIndex: rowToDelete + 1,
                ),
              ),
            ),
          ],
        ),
        spreadsheet.id!,
      );

      print('Goal "${goal.name}" deleted successfully');
      return true;
    } catch (error) {
      print('Error deleting goal: $error');
      return false;
    }
  }

  /// Update fixed expenses to include monthly amounts from goals
  Future<void> _updateFixedExpensesWithGoals(
      String spreadsheetId, List<Goal> goals) async {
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
          print(
              'Column $columnKey: index out of bounds or null (colIndex=$colIndex, values.length=${values.length})');
          return;
        }

        // Read the raw value from spreadsheet
        final rawValue = values[colIndex];
        print(
            'Column $columnKey (index $colIndex): raw value from spreadsheet = $rawValue (type: ${rawValue.runtimeType})');

        final oldValue = double.tryParse(rawValue.toString()) ?? 0.0;
        final difference = newValue - oldValue;

        result[columnKey] = {
          'original': oldValue,
          'difference': difference,
          'new': newValue,
        };

        print(
            'Column $columnKey: original=$oldValue, new=$newValue, diff=$difference');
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
  Future<bool> clearNetworthReferences(
      Map<String, Map<String, double>>? differences) async {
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
      final previousMonthRowIndex =
          networthStartIndex + networthDataList.length - 1;

      final client = await _authService.getAuthenticatedClient();
      if (client == null) {
        print('Not authenticated');
        return false;
      }

      final sheetsApi = sheets.SheetsApi(client);

      // IMPORTANT: Fetch previous month row's formulas and calculated values AFTER new row insertion
      // This ensures we get the RECALCULATED Savings value (which depends on other modified values)
      final rowRange =
          '$sheetName!A${previousMonthRowIndex + 1}:H${previousMonthRowIndex + 1}';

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

      if (currentValues.values == null ||
          currentValues.values!.isEmpty ||
          currentFormulas.values == null ||
          currentFormulas.values!.isEmpty) {
        print('No values found in previous month row');
        return false;
      }

      // These are the RECALCULATED values (including Savings which depends on other columns)
      final values = currentValues.values!.first;
      final formulas = currentFormulas.values!.first;

      print(
          'Freezing previous month row ${previousMonthRowIndex + 1} with recalculated values');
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
            print(
                'Column $columnName: kept original formula (difference will be added to Life) -> $newValue');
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
                print(
                    'Column $columnName: kept formula with adjustment -> $newValue');
              } else {
                // No adjustment - keep original formula
                newValue = formula;
                print('Column $columnName: kept original formula -> $newValue');
              }
            } else {
              // No difference info - keep original formula
              newValue = formula;
              print(
                  'Column $columnName: kept original formula (no diff info) -> $newValue');
            }
          } else if (columnName == 'life') {
            // Life Expenses: Add Savings difference here instead of in Savings column
            // When Savings decreases (negative diff), Life Expenses increases (so we SUBTRACT the savings diff)
            final savingsDiff =
                (differences != null && differences.containsKey('savings'))
                    ? differences['savings']!['difference']!
                    : 0.0;
            final lifeDiff =
                (differences != null && differences.containsKey('life'))
                    ? differences['life']!['difference']!
                    : 0.0;

            // Total difference for Life = its own difference - Savings difference (opposite sign)
            final totalDifference = lifeDiff - savingsDiff;

            if (totalDifference != 0) {
              final origInt =
                  (differences != null && differences.containsKey('life'))
                      ? differences['life']!['original']!.toInt()
                      : (double.tryParse(value.toString())?.toInt() ?? 0);
              final diffInt = totalDifference.toInt();

              if (totalDifference > 0) {
                newValue = '=$origInt+$diffInt';
              } else {
                newValue = '=$origInt$diffInt';
              }
              print(
                  'Column $columnName: value with Life diff ($lifeDiff) + Savings diff ($savingsDiff) = $totalDifference -> $newValue');
            } else {
              final valueInt =
                  double.tryParse(value.toString())?.toInt() ?? value;
              newValue = valueInt;
              print('Column $columnName: no adjustment -> $newValue');
            }
          } else {
            // Other columns: Convert to value + difference
            if (columnName != null &&
                differences != null &&
                differences.containsKey(columnName)) {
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
                  newValue =
                      '=$origInt$diffInt'; // diffInt is negative, includes the minus sign
                }
                print(
                    'Column $columnName: formula with adjustment -> $newValue');
              } else {
                // No significant adjustment (rounds to 0) - just use the calculated value as integer
                final valueInt =
                    double.tryParse(value.toString())?.toInt() ?? value;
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
            values: [
              [newValue]
            ],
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

      print(
          'Successfully replaced ${updates.length} formulas with values in previous month (row ${previousMonthRowIndex + 1})');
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
        final currentRowRange =
            '$financesSheetName!A${rowIndex + 1}:H${rowIndex + 1}';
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

        print(
            'Inserted new row at index $newRowIndex (row ${newRowIndex + 1})');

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
        final range =
            '$financesSheetName!B${newRowIndex + 1}:H${newRowIndex + 1}'; // Columns B-H
        await sheetsApi.spreadsheets.values.update(
          sheets.ValueRange(
              values: [newRowData.sublist(1)]), // Skip period column
          spreadsheet.id!,
          range,
          valueInputOption: 'USER_ENTERED',
        );

        // Step 4: Write the period separately to ensure it's set correctly
        print(
            'Setting period for new row ${newRowIndex + 1} to: $newMonthPeriod');
        await updateCellValue(
          spreadsheetId: spreadsheet.id!,
          range: '$financesSheetName!A${newRowIndex + 1}',
          value: newMonthPeriod,
        );

        print(
            'Successfully added new month row ${newRowIndex + 1} with period: $newMonthPeriod');

        // Verify the period was set correctly
        final verifyPeriod = await sheetsApi.spreadsheets.values.get(
          spreadsheet.id!,
          '$financesSheetName!A${newRowIndex + 1}',
        );
        print(
            'Verified period value in cell A${newRowIndex + 1}: ${verifyPeriod.values?.first.first}');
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
        final currentPlanRowRange =
            '$planSheetName!A${rowIndex + 1}:Z${rowIndex + 1}';
        final currentPlanFormulas = await sheetsApi.spreadsheets.values.get(
          spreadsheet.id!,
          currentPlanRowRange,
          valueRenderOption: 'FORMULA',
        );

        if (currentPlanFormulas.values != null &&
            currentPlanFormulas.values!.isNotEmpty) {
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

          print(
              'Inserted new row in Plan table at index $newPlanRowIndex (row ${newPlanRowIndex + 1})');

          // Prepare new row data
          final newPlanRowData = <dynamic>[];
          for (int i = 0; i < planFormulas.length; i++) {
            if (i == 0) {
              newPlanRowData.add(newMonthPeriod);
            } else {
              final formula = planFormulas[i].toString();
              if (formula.startsWith('=')) {
                final incrementedFormula =
                    _incrementFormulaReferences(formula, 1);
                newPlanRowData.add(incrementedFormula);
              } else if (formula.isNotEmpty) {
                newPlanRowData.add(formula);
              } else {
                newPlanRowData.add('');
              }
            }
          }

          // Write data to inserted row
          final planRange =
              '$planSheetName!A${newPlanRowIndex + 1}:${String.fromCharCode(65 + newPlanRowData.length - 1)}${newPlanRowIndex + 1}';
          await sheetsApi.spreadsheets.values.update(
            sheets.ValueRange(values: [newPlanRowData]),
            spreadsheet.id!,
            planRange,
            valueInputOption: 'USER_ENTERED',
          );

          print(
              'Successfully added new Plan row ${newPlanRowIndex + 1} with formulas');

          // Apply number formatting
          await _formatPlanRow(
              spreadsheet.id!, planSheetName, newPlanRowIndex, planData);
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
      final metadata =
          await getSpreadsheetMetadata(spreadsheetId: spreadsheetId);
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
      final metadata =
          await getSpreadsheetMetadata(spreadsheetId: spreadsheetId);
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
      final performanceSheetName =
          performanceSheet.properties?.title ?? 'Performance';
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
        if (data[i].isNotEmpty &&
            data[i][0].toString().toLowerCase().trim().contains('period')) {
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
      final lastRowRange =
          '$performanceSheetName!A${lastPerformanceRow + 1}:Z${lastPerformanceRow + 1}';
      final lastRowFormulas = await sheetsApi.spreadsheets.values.get(
        spreadsheet.id!,
        lastRowRange,
        valueRenderOption: 'FORMULA',
      );

      if (lastRowFormulas.values != null &&
          lastRowFormulas.values!.isNotEmpty) {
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

        print(
            'Inserted new row in Performance sheet at index $newRowIndex (row ${newRowIndex + 1})');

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
              final incrementedFormula =
                  _incrementFormulaReferences(formula, 1);
              newPerformanceRowData.add(incrementedFormula);
            } else if (formula.isNotEmpty) {
              newPerformanceRowData.add(formula);
            } else {
              newPerformanceRowData.add('');
            }
          }
        }

        // Write data to inserted row
        final performanceRange =
            '$performanceSheetName!A${newRowIndex + 1}:${String.fromCharCode(65 + newPerformanceRowData.length - 1)}${newRowIndex + 1}';
        await sheetsApi.spreadsheets.values.update(
          sheets.ValueRange(values: [newPerformanceRowData]),
          spreadsheet.id!,
          performanceRange,
          valueInputOption: 'USER_ENTERED',
        );

        print(
            'Successfully added new Performance row ${newRowIndex + 1} with formulas');

        // Apply formatting
        await _formatPerformanceRow(spreadsheet.id!, performanceSheetName,
            newRowIndex, performanceHeaderIndex, data);
      }

      return true;
    } catch (error) {
      print('Error updating performance table: $error');
      return false;
    }
  }

  /// Fetch loans from the Loans sheet or Loans section in Plan sheet
  Future<List<Loan>?> fetchLoans() async {
    try {
      // Find the FinWise spreadsheet
      final spreadsheet = await findSpreadsheetByName('FinWise');

      if (spreadsheet == null) {
        print('FinWise spreadsheet not found');
        return null;
      }

      // Get spreadsheet metadata to find the Loans sheet
      final metadata = await getSpreadsheetMetadata(
        spreadsheetId: spreadsheet.id!,
      );

      if (metadata == null ||
          metadata.sheets == null ||
          metadata.sheets!.isEmpty) {
        print('No sheets found in spreadsheet');
        return null;
      }

      // Try to find a dedicated Loans sheet first
      var loansSheet = metadata.sheets!.firstWhere(
        (sheet) => sheet.properties?.title?.toLowerCase() == 'loans',
        orElse: () => metadata.sheets!.first,
      );

      String sheetName = loansSheet.properties?.title ?? 'Loans';
      bool isLoansSheet = sheetName.toLowerCase() == 'loans';

      // If no dedicated Loans sheet, look in Plan sheet for a Loans section
      if (!isLoansSheet) {
        loansSheet = metadata.sheets!.firstWhere(
          (sheet) => sheet.properties?.title?.toLowerCase() == 'plan',
          orElse: () => metadata.sheets!.first,
        );
        sheetName = loansSheet.properties?.title ?? 'Plan';
      }

      // Fetch the sheet data
      final data = await fetchSheetData(
        spreadsheetId: spreadsheet.id!,
        range: '$sheetName!A:Z',
      );

      if (data == null || data.isEmpty) {
        print('No data found in $sheetName sheet');
        return [];
      }

      int loansHeaderRow = -1;

      if (isLoansSheet) {
        // In Loans sheet, look for "Name:" column header to identify header row
        for (int i = 0; i < data.length; i++) {
          if (data[i].isNotEmpty) {
            // Normalize: lowercase, trim, remove any type of colon character
            final cellValue = data[i][0].toString().toLowerCase().trim();
            final cellWithoutColon =
                cellValue.replaceAll(RegExp(r'[:：∶]'), '').trim();
            if (cellWithoutColon == 'name') {
              loansHeaderRow = i;
              print(
                  'Found Loans table header at row $i in Loans sheet (cell value: "$cellValue")');
              break;
            }
          }
        }
      } else {
        // In Plan sheet, look for "Loans" section header
        for (int i = 0; i < data.length; i++) {
          if (data[i].isNotEmpty) {
            final firstCell = data[i][0].toString().toLowerCase().trim();
            if (firstCell == 'loans') {
              loansHeaderRow = i;
              print('Found Loans section at row $i in Plan sheet');
              break;
            }
          }
        }
      }

      if (loansHeaderRow == -1) {
        print(
            'Loans ${isLoansSheet ? "table" : "section"} not found. Searched ${data.length} rows.');
        print(
            'First 10 rows: ${data.take(10).map((row) => row.isNotEmpty ? row[0] : "empty").toList()}');
        return [];
      }

      // Read loan data from rows after the header
      // In Loans sheet: Row loansHeaderRow = Column headers (Name:, Principal amount:, etc.), data starts at loansHeaderRow + 1
      // In Plan sheet: Row loansHeaderRow = "Loans" section, loansHeaderRow + 1 = headers, data starts at loansHeaderRow + 2
      final List<Loan> loans = [];

      final int dataStartRow =
          isLoansSheet ? loansHeaderRow + 1 : loansHeaderRow + 2;
      print('Reading loans starting from row $dataStartRow');
      print('Sheet has ${data.length} total rows');

      for (int i = dataStartRow; i < data.length; i++) {
        if (data[i].isEmpty || data[i][0].toString().trim().isEmpty) {
          // Empty row - end of loans section
          break;
        }

        final name = data[i][0].toString().trim();

        // Skip rows starting with "Name:" (duplicate header)
        final nameLower = name.toLowerCase();
        final nameWithoutColon =
            nameLower.replaceAll(RegExp(r'[:：∶]'), '').trim();
        if (nameWithoutColon == 'name') {
          continue;
        }

        // Check if this is a new section header (only relevant for Plan sheet)
        if (!isLoansSheet) {
          if (name.toLowerCase() == 'goals' ||
              name.toLowerCase() == 'expenses' ||
              name.toLowerCase() == 'life' ||
              name.toLowerCase() == 'total' ||
              name.toLowerCase() == 'period' ||
              name.toLowerCase() == 'incomes' ||
              name.toLowerCase() == 'savings' ||
              name.toLowerCase() == 'investments') {
            // Hit next section
            break;
          }
        }

        // Parse loan data
        // Columns: A=Name, B=Principal amount, C=Target date, D=Number of months left (calculated),
        //          E=Monthly payment (calculated), F=Interest rate, G=Outstanding (calculated), H=Total paid, I=Completed (calculated)
        if (data[i].length >= 3) {
          final principalStr =
              data[i].length > 1 ? data[i][1].toString().trim() : '';
          final targetDateStr =
              data[i].length > 2 ? data[i][2].toString().trim() : '';
          final monthsLeftStr =
              data[i].length > 3 ? data[i][3].toString().trim() : '';
          final monthlyPaymentStr =
              data[i].length > 4 ? data[i][4].toString().trim() : '';
          final rateStr =
              data[i].length > 5 ? data[i][5].toString().trim() : '';
          final outstandingStr =
              data[i].length > 6 ? data[i][6].toString().trim() : '';
          final totalPaidStr =
              data[i].length > 7 ? data[i][7].toString().trim() : '';
          final completedStr =
              data[i].length > 8 ? data[i][8].toString().trim() : '';

          // Parse amounts and numbers
          final principal = double.tryParse(
                principalStr
                    .replaceAll(RegExp(r'[€$,\s%]'), '')
                    .replaceAll('.', '')
                    .replaceAll(',', '.'),
              ) ??
              0.0;

          // Parse target date
          DateTime? targetDate;
          if (targetDateStr.isNotEmpty) {
            targetDate = _parseTargetDate(targetDateStr);
          }

          // Parse months left (calculated column D)
          final monthsLeft =
              int.tryParse(monthsLeftStr.replaceAll(RegExp(r'[,\s]'), ''));

          final monthlyPayment = double.tryParse(
                monthlyPaymentStr
                    .replaceAll(RegExp(r'[€$,\s%]'), '')
                    .replaceAll('.', '')
                    .replaceAll(',', '.'),
              ) ??
              0.0;

          final rate = double.tryParse(
                rateStr
                    .replaceAll(RegExp(r'[€$,\s%]'), '')
                    .replaceAll(',', '.'),
              ) ??
              0.0;

          final outstanding = double.tryParse(
                outstandingStr
                    .replaceAll(RegExp(r'[€$,\s%]'), '')
                    .replaceAll('.', '')
                    .replaceAll(',', '.'),
              ) ??
              0.0;

          final totalPaid = double.tryParse(
                totalPaidStr
                    .replaceAll(RegExp(r'[€$,\s%]'), '')
                    .replaceAll('.', '')
                    .replaceAll(',', '.'),
              ) ??
              0.0;

          // Parse completed percentage from Excel (calculated column I)
          // Handle both decimal (0.75) and percentage (75%) formats
          double? completedPercentage;
          if (completedStr.isNotEmpty) {
            final cleanedStr = completedStr
                .replaceAll(RegExp(r'[€$,\s%]'), '')
                .replaceAll(',', '.');
            final parsed = double.tryParse(cleanedStr);
            if (parsed != null) {
              // If value is <= 1, it's a decimal (like 0.75 = 75%)
              // If value is > 1, it's already a percentage (like 75)
              completedPercentage = parsed <= 1 ? parsed * 100 : parsed;
            }
          }

          print(
              'Parsed loan from row $i: $name, Principal: $principal, TargetDate: $targetDate, MonthsLeft: $monthsLeft, Monthly: $monthlyPayment, Rate: $rate%, Outstanding: $outstanding, TotalPaid: $totalPaid, Completed: $completedPercentage%');

          loans.add(Loan(
            id: '${name}_$i', // Simple ID based on name and row
            name: name,
            principalAmount: principal,
            targetDate: targetDate,
            monthsLeft: monthsLeft,
            monthlyPayment: monthlyPayment,
            interestRate: rate,
            outstandingBalance: outstanding,
            totalPaymentsMade: totalPaid,
            completedFromExcel: completedPercentage,
          ));
        }
      }

      print(
          'Fetched ${loans.length} loans: ${loans.map((l) => l.name).toList()}');
      return loans;
    } catch (error) {
      print('Error fetching loans: $error');
      return null;
    }
  }

  /// Update loans in the Loans sheet or Loans section in Plan sheet
  /// Takes a list of Loan objects
  Future<bool> updateLoans(List<Loan> loans) async {
    try {
      // Find the FinWise spreadsheet
      final spreadsheet = await findSpreadsheetByName('FinWise');

      if (spreadsheet == null) {
        print('FinWise spreadsheet not found');
        return false;
      }

      // Get spreadsheet metadata to find the Loans sheet
      final metadata = await getSpreadsheetMetadata(
        spreadsheetId: spreadsheet.id!,
      );

      if (metadata == null ||
          metadata.sheets == null ||
          metadata.sheets!.isEmpty) {
        print('No sheets found in spreadsheet');
        return false;
      }

      // Try to find a dedicated Loans sheet first
      var loansSheet = metadata.sheets!.firstWhere(
        (sheet) => sheet.properties?.title?.toLowerCase() == 'loans',
        orElse: () => metadata.sheets!.first,
      );

      String sheetName = loansSheet.properties?.title ?? 'Loans';
      bool isLoansSheet = sheetName.toLowerCase() == 'loans';

      // If no dedicated Loans sheet, look in Plan sheet for a Loans section
      if (!isLoansSheet) {
        loansSheet = metadata.sheets!.firstWhere(
          (sheet) => sheet.properties?.title?.toLowerCase() == 'plan',
          orElse: () => metadata.sheets!.first,
        );
        sheetName = loansSheet.properties?.title ?? 'Plan';
      }

      // Fetch current data
      final data = await fetchSheetData(
        spreadsheetId: spreadsheet.id!,
        range: '$sheetName!A:Z',
      );

      if (data == null || data.isEmpty) {
        print('No data found in $sheetName sheet');
        return false;
      }

      int loansHeaderRow = 0;

      // Find header row
      if (isLoansSheet) {
        // In Loans sheet, look for "Name:" column header to identify header row
        loansHeaderRow = -1;
        for (int i = 0; i < data.length; i++) {
          if (data[i].isNotEmpty &&
              data[i][0].toString().toLowerCase().trim() == 'name:') {
            loansHeaderRow = i;
            print('Found Loans table header at row $i in Loans sheet');
            break;
          }
        }

        if (loansHeaderRow == -1) {
          print('Loans table header not found in Loans sheet');
          return false;
        }
      } else {
        // In Plan sheet, look for "Loans" section header
        loansHeaderRow = -1;
        for (int i = 0; i < data.length; i++) {
          if (data[i].isNotEmpty) {
            final firstCell = data[i][0].toString().toLowerCase().trim();
            if (firstCell == 'loans') {
              loansHeaderRow = i;
              print('Found Loans section at row $i in Plan sheet');
              break;
            }
          }
        }

        if (loansHeaderRow == -1) {
          print('Loans section not found in Plan sheet');
          return false;
        }
      }

      // Find where the loans data ends
      final int dataStartRow =
          isLoansSheet ? loansHeaderRow + 1 : loansHeaderRow + 2;
      int loansEndRow = dataStartRow;
      for (int i = dataStartRow; i < data.length; i++) {
        if (data[i].isEmpty || data[i][0].toString().trim().isEmpty) {
          loansEndRow = i;
          break;
        }

        final name = data[i][0].toString().trim().toLowerCase();

        // Check if this is a new section header (if in Plan sheet)
        if (!isLoansSheet) {
          if (name == 'goals' ||
              name == 'expenses' ||
              name == 'life' ||
              name == 'total' ||
              name == 'period' ||
              name == 'incomes' ||
              name == 'savings' ||
              name == 'investments') {
            loansEndRow = i;
            break;
          }
        }
      }

      // Get the authenticated client for API calls
      final client = await _authService.getAuthenticatedClient();

      if (client == null) {
        print('Not authenticated. Please sign in first.');
        return false;
      }

      final sheetsApi = sheets.SheetsApi(client);

      // Prepare loans data - ONLY write to non-formula columns
      // Columns: A=Name, B=Principal amount, C=Target date, D=Number of months left (formula),
      //          E=Monthly payment (formula), F=Interest rate, G=Outstanding (formula), H=Total paid, I=Completed (formula)
      // Editable columns: A, B, C, F, H
      // Formula columns (skip): D, E, G, I

      final batchData = <sheets.ValueRange>[];

      for (int i = 0; i < loans.length; i++) {
        final loan = loans[i];
        // Convert from array index to sheet row number (add 1 because sheets are 1-based)
        final rowNum = dataStartRow + i + 1;

        // Format target date as month/day/year if present
        String targetDateStr = '';
        if (loan.targetDate != null) {
          targetDateStr =
              '${loan.targetDate!.month}/${loan.targetDate!.day}/${loan.targetDate!.year}';
        }

        // Write columns A-C (Name, Principal amount, Target date)
        batchData.add(sheets.ValueRange.fromJson({
          'range': '$sheetName!A$rowNum:C$rowNum',
          'values': [
            [loan.name, loan.principalAmount, targetDateStr]
          ],
        }));

        // Write column F (Interest rate) - skip D, E which are formulas
        // Excel expects decimal format (0.05 for 5%), so divide by 100
        batchData.add(sheets.ValueRange.fromJson({
          'range': '$sheetName!F$rowNum',
          'values': [
            [loan.interestRate / 100]
          ],
        }));

        // Write column H (Total paid) - skip G which is Outstanding formula
        batchData.add(sheets.ValueRange.fromJson({
          'range': '$sheetName!H$rowNum',
          'values': [
            [loan.totalPaymentsMade]
          ],
        }));
      }

      // Clear any extra rows if we have fewer loans than before
      if (loansEndRow > dataStartRow + loans.length) {
        // Convert indices to row numbers for clearing
        final clearStartRow = dataStartRow + loans.length + 1;
        final clearEndRow = loansEndRow + 1;
        batchData.add(sheets.ValueRange.fromJson({
          'range': '$sheetName!A$clearStartRow:I$clearEndRow',
          'values': [],
        }));
      }

      // OPTIMIZED: Use batchUpdate to write all updates in ONE API call
      final batchUpdateRequest = sheets.BatchUpdateValuesRequest(
        valueInputOption: 'USER_ENTERED',
        data: batchData,
      );

      await sheetsApi.spreadsheets.values.batchUpdate(
        batchUpdateRequest,
        spreadsheet.id!,
      );

      // Copy formulas to new rows if we have more loans than before
      // Loans formula columns: D (3), E (4), G (6), I (8) - 0-based indices
      // Formula columns: Number of months left, Monthly payment, Outstanding, Completed
      final existingRowCount = loansEndRow - dataStartRow;
      if (loans.length > existingRowCount && existingRowCount > 0) {
        // We have new rows - copy formulas from the first data row
        final sourceRowNum = dataStartRow + 1; // First data row (1-based)
        final newRowNums = <int>[];

        for (int i = existingRowCount; i < loans.length; i++) {
          newRowNums.add(dataStartRow + i + 1); // Convert to 1-based row number
        }

        await _copyFormulasToNewRows(
          sheetsApi: sheetsApi,
          spreadsheetId: spreadsheet.id!,
          sheetName: sheetName,
          sourceRowNum: sourceRowNum,
          destRowNums: newRowNums,
          formulaColumns: [
            3,
            4,
            6,
            8
          ], // D, E, G, I columns (Months left, Monthly Payment, Outstanding, Completed %)
        );
      }

      print('Loans updated successfully (formulas preserved)');
      return true;
    } catch (error) {
      print('Error updating loans: $error');
      return false;
    }
  }

  /// Add a new loan using insertDimension (like "Insert row below" in Excel)
  /// This ensures the new row is part of the existing table and inherits formulas
  Future<bool> addLoan(Loan loan) async {
    try {
      final spreadsheet = await findSpreadsheetByName('FinWise');
      if (spreadsheet == null) {
        print('FinWise spreadsheet not found');
        return false;
      }

      final metadata =
          await getSpreadsheetMetadata(spreadsheetId: spreadsheet.id!);
      if (metadata == null ||
          metadata.sheets == null ||
          metadata.sheets!.isEmpty) {
        print('No sheets found in spreadsheet');
        return false;
      }

      // Find Loans sheet
      var loansSheet = metadata.sheets!.firstWhere(
        (sheet) => sheet.properties?.title?.toLowerCase() == 'loans',
        orElse: () => metadata.sheets!.first,
      );

      String sheetName = loansSheet.properties?.title ?? 'Loans';
      bool isLoansSheet = sheetName.toLowerCase() == 'loans';
      int? sheetId = loansSheet.properties?.sheetId;

      if (!isLoansSheet) {
        loansSheet = metadata.sheets!.firstWhere(
          (sheet) => sheet.properties?.title?.toLowerCase() == 'plan',
          orElse: () => metadata.sheets!.first,
        );
        sheetName = loansSheet.properties?.title ?? 'Plan';
        sheetId = loansSheet.properties?.sheetId;
      }

      // Fetch current data to find table boundaries
      final data = await fetchSheetData(
          spreadsheetId: spreadsheet.id!, range: '$sheetName!A:Z');
      if (data == null || data.isEmpty) {
        print('No data found in $sheetName sheet');
        return false;
      }

      // Find the header row
      int loansHeaderRow = -1;
      if (isLoansSheet) {
        for (int i = 0; i < data.length; i++) {
          if (data[i].isNotEmpty) {
            final cellValue = data[i][0].toString().toLowerCase().trim();
            final cellWithoutColon =
                cellValue.replaceAll(RegExp(r'[:：∶]'), '').trim();
            if (cellWithoutColon == 'name') {
              loansHeaderRow = i;
              break;
            }
          }
        }
      } else {
        for (int i = 0; i < data.length; i++) {
          if (data[i].isNotEmpty) {
            final firstCell = data[i][0].toString().toLowerCase().trim();
            if (firstCell == 'loans') {
              loansHeaderRow = i;
              break;
            }
          }
        }
      }

      if (loansHeaderRow == -1) {
        print('Loans header not found');
        return false;
      }

      // Find the last row of loans data
      final int dataStartRow =
          isLoansSheet ? loansHeaderRow + 1 : loansHeaderRow + 2;
      int lastDataRow = dataStartRow;
      for (int i = dataStartRow; i < data.length; i++) {
        if (data[i].isEmpty || data[i][0].toString().trim().isEmpty) {
          break;
        }
        // Check for section headers if in Plan sheet
        if (!isLoansSheet) {
          final name = data[i][0].toString().trim().toLowerCase();
          if (name == 'goals' ||
              name == 'expenses' ||
              name == 'life' ||
              name == 'total' ||
              name == 'period' ||
              name == 'incomes' ||
              name == 'savings' ||
              name == 'investments') {
            break;
          }
        }
        lastDataRow = i + 1; // Convert to 1-based
      }

      // Get the authenticated client
      final client = await _authService.getAuthenticatedClient();
      if (client == null) {
        print('Not authenticated');
        return false;
      }

      final sheetsApi = sheets.SheetsApi(client);

      // Insert new row using insertDimension (like "Insert row below" in Excel)
      final newRowIndex = lastDataRow; // 0-based index for where to insert
      await sheetsApi.spreadsheets.batchUpdate(
        sheets.BatchUpdateSpreadsheetRequest(
          requests: [
            sheets.Request(
              insertDimension: sheets.InsertDimensionRequest(
                range: sheets.DimensionRange(
                  sheetId: sheetId,
                  dimension: 'ROWS',
                  startIndex: newRowIndex,
                  endIndex: newRowIndex + 1,
                ),
                inheritFromBefore: true, // Inherit formatting from row above
              ),
            ),
          ],
        ),
        spreadsheet.id!,
      );

      // Copy formulas from the first data row to the new row
      final sourceRowNum = dataStartRow + 1; // First data row (1-based)
      final newRowNum = newRowIndex + 1; // New row (1-based)

      await _copyFormulasToNewRows(
        sheetsApi: sheetsApi,
        spreadsheetId: spreadsheet.id!,
        sheetName: sheetName,
        sourceRowNum: sourceRowNum,
        destRowNums: [newRowNum],
        formulaColumns: [
          3,
          4,
          6,
          8
        ], // D, E, G, I columns (Months left, Monthly Payment, Outstanding, Completed %)
      );

      // Write the editable data to the new row
      // Columns: A=Name, B=Principal amount, C=Target date, F=Interest rate, H=Total paid
      String targetDateStr = '';
      if (loan.targetDate != null) {
        targetDateStr =
            '${loan.targetDate!.month}/${loan.targetDate!.day}/${loan.targetDate!.year}';
      }

      // Write columns A-C (Name, Principal amount, Target date)
      await sheetsApi.spreadsheets.values.update(
        sheets.ValueRange.fromJson({
          'values': [
            [loan.name, loan.principalAmount, targetDateStr]
          ],
        }),
        spreadsheet.id!,
        '$sheetName!A$newRowNum:C$newRowNum',
        valueInputOption: 'USER_ENTERED',
      );

      // Write column F (Interest rate) - Excel expects decimal format (0.05 for 5%)
      await sheetsApi.spreadsheets.values.update(
        sheets.ValueRange.fromJson({
          'values': [
            [loan.interestRate / 100]
          ],
        }),
        spreadsheet.id!,
        '$sheetName!F$newRowNum',
        valueInputOption: 'USER_ENTERED',
      );

      // Write column H (Total paid)
      await sheetsApi.spreadsheets.values.update(
        sheets.ValueRange.fromJson({
          'values': [
            [loan.totalPaymentsMade]
          ],
        }),
        spreadsheet.id!,
        '$sheetName!H$newRowNum',
        valueInputOption: 'USER_ENTERED',
      );

      print('Loan added successfully with insertDimension');
      return true;
    } catch (error) {
      print('Error adding loan: $error');
      return false;
    }
  }

  /// Delete a loan by removing the entire row from the spreadsheet
  Future<bool> deleteLoan(Loan loan) async {
    try {
      final spreadsheet = await findSpreadsheetByName('FinWise');
      if (spreadsheet == null) {
        print('FinWise spreadsheet not found');
        return false;
      }

      final metadata =
          await getSpreadsheetMetadata(spreadsheetId: spreadsheet.id!);
      if (metadata == null ||
          metadata.sheets == null ||
          metadata.sheets!.isEmpty) {
        print('No sheets found in spreadsheet');
        return false;
      }

      // Find Loans sheet
      var loansSheet = metadata.sheets!.firstWhere(
        (sheet) => sheet.properties?.title?.toLowerCase() == 'loans',
        orElse: () => metadata.sheets!.first,
      );

      String sheetName = loansSheet.properties?.title ?? 'Loans';
      bool isLoansSheet = sheetName.toLowerCase() == 'loans';
      int? sheetId = loansSheet.properties?.sheetId;

      if (!isLoansSheet) {
        loansSheet = metadata.sheets!.firstWhere(
          (sheet) => sheet.properties?.title?.toLowerCase() == 'plan',
          orElse: () => metadata.sheets!.first,
        );
        sheetName = loansSheet.properties?.title ?? 'Plan';
        sheetId = loansSheet.properties?.sheetId;
      }

      // Fetch current data to find the loan row
      final data = await fetchSheetData(
          spreadsheetId: spreadsheet.id!, range: '$sheetName!A:Z');
      if (data == null || data.isEmpty) {
        print('No data found in $sheetName sheet');
        return false;
      }

      // Find the header row
      int loansHeaderRow = -1;
      if (isLoansSheet) {
        for (int i = 0; i < data.length; i++) {
          if (data[i].isNotEmpty) {
            final cellValue = data[i][0].toString().toLowerCase().trim();
            final cellWithoutColon =
                cellValue.replaceAll(RegExp(r'[:：∶]'), '').trim();
            if (cellWithoutColon == 'name') {
              loansHeaderRow = i;
              break;
            }
          }
        }
      } else {
        for (int i = 0; i < data.length; i++) {
          if (data[i].isNotEmpty) {
            final firstCell = data[i][0].toString().toLowerCase().trim();
            if (firstCell == 'loans') {
              loansHeaderRow = i;
              break;
            }
          }
        }
      }

      if (loansHeaderRow == -1) {
        print('Loans header not found');
        return false;
      }

      // Find the row with the loan to delete
      final int dataStartRow =
          isLoansSheet ? loansHeaderRow + 1 : loansHeaderRow + 2;
      int rowToDelete = -1;

      for (int i = dataStartRow; i < data.length; i++) {
        if (data[i].isEmpty || data[i][0].toString().trim().isEmpty) {
          break;
        }

        final rowName = data[i][0].toString().trim();

        // Check for section headers if in Plan sheet
        if (!isLoansSheet) {
          final name = rowName.toLowerCase();
          if (name == 'goals' ||
              name == 'expenses' ||
              name == 'life' ||
              name == 'total' ||
              name == 'period' ||
              name == 'incomes' ||
              name == 'savings' ||
              name == 'investments') {
            break;
          }
        }

        // Match by name
        if (rowName == loan.name) {
          rowToDelete = i; // 0-based index
          break;
        }
      }

      if (rowToDelete == -1) {
        print('Loan "${loan.name}" not found in sheet');
        return false;
      }

      // Get the authenticated client
      final client = await _authService.getAuthenticatedClient();
      if (client == null) {
        print('Not authenticated');
        return false;
      }

      final sheetsApi = sheets.SheetsApi(client);

      // Delete the row using deleteDimension
      await sheetsApi.spreadsheets.batchUpdate(
        sheets.BatchUpdateSpreadsheetRequest(
          requests: [
            sheets.Request(
              deleteDimension: sheets.DeleteDimensionRequest(
                range: sheets.DimensionRange(
                  sheetId: sheetId,
                  dimension: 'ROWS',
                  startIndex: rowToDelete,
                  endIndex: rowToDelete + 1,
                ),
              ),
            ),
          ],
        ),
        spreadsheet.id!,
      );

      print('Loan "${loan.name}" deleted successfully');
      return true;
    } catch (error) {
      print('Error deleting loan: $error');
      return false;
    }
  }

  // ============================================================================
  // COMPOUNDING METHODS
  // ============================================================================

  /// Fetch Compounding Plan data from CompoundingPlan or Compounding Plan sheet
  Future<List<CompoundingPlanYear>?> fetchCompoundingPlan() async {
    try {
      final spreadsheet = await findSpreadsheetByName('FinWise');
      if (spreadsheet == null) {
        print('FinWise spreadsheet not found');
        return null;
      }

      // Get sheet metadata to find the correct sheet name
      final metadata =
          await getSpreadsheetMetadata(spreadsheetId: spreadsheet.id!);
      if (metadata == null || metadata.sheets == null) {
        print('Could not get spreadsheet metadata');
        return [];
      }

      // Find sheet - try both "Compounding Plan" (with space) and "CompoundingPlan" (without space)
      final planSheet = metadata.sheets!.firstWhere(
        (s) {
          final title = s.properties?.title?.toLowerCase() ?? '';
          return title == 'compounding plan' || title == 'compoundingplan';
        },
        orElse: () => metadata.sheets!.first,
      );

      final sheetName = planSheet.properties?.title ?? 'Compounding Plan';
      final sheetNameLower = sheetName.toLowerCase();
      if (sheetNameLower != 'compounding plan' &&
          sheetNameLower != 'compoundingplan') {
        print('Compounding Plan sheet not found');
        return [];
      }

      print('Found compounding plan sheet: $sheetName');

      final data = await fetchSheetData(
        spreadsheetId: spreadsheet.id!,
        range: '$sheetName!A:L',
      );

      if (data == null || data.isEmpty) {
        print('No data found in $sheetName sheet');
        return [];
      }

      // Debug: Print first few rows to understand structure
      print('CompoundingPlan raw data - first 5 rows:');
      for (int i = 0; i < data.length && i < 5; i++) {
        print('  Row $i: ${data[i]}');
      }

      // Find header row (look for "Calendar Year" or "Year" in first column)
      int headerRow = -1;
      for (int i = 0; i < data.length; i++) {
        if (data[i].isNotEmpty) {
          final firstCell = data[i][0].toString().toLowerCase().trim();
          print('  Checking row $i, first cell: "$firstCell"');
          if (firstCell == 'calendar year' || firstCell == 'year') {
            headerRow = i;
            print('  Found header at row $i');
            break;
          }
        }
      }

      if (headerRow == -1) {
        print('CompoundingPlan header row not found');
        return [];
      }

      final List<CompoundingPlanYear> planYears = [];
      for (int i = headerRow + 1; i < data.length; i++) {
        if (data[i].isEmpty || data[i][0].toString().trim().isEmpty) {
          break;
        }

        try {
          final year = CompoundingPlanYear.fromRow(data[i]);
          print(
              '  Parsed Plan year ${year.calendarYear}: invested=${year.invested}, principal=${year.principalAmount}, interest=${year.forecastedInterest}');
          planYears.add(year);
        } catch (e) {
          print('Error parsing CompoundingPlan row $i: $e');
        }
      }

      print('Fetched ${planYears.length} compounding plan years');
      return planYears;
    } catch (error) {
      print('Error fetching compounding plan: $error');
      return null;
    }
  }

  /// Fetch Compounding Performance data from CompoundingPerformance or Compounding Performance sheet
  Future<List<CompoundingPerformanceYear>?>
      fetchCompoundingPerformance() async {
    try {
      final spreadsheet = await findSpreadsheetByName('FinWise');
      if (spreadsheet == null) {
        print('FinWise spreadsheet not found');
        return null;
      }

      // Get sheet metadata to find the correct sheet name
      final metadata =
          await getSpreadsheetMetadata(spreadsheetId: spreadsheet.id!);
      if (metadata == null || metadata.sheets == null) {
        print('Could not get spreadsheet metadata');
        return [];
      }

      // Find sheet - try both "Compounding Performance" (with space) and "CompoundingPerformance" (without space)
      final perfSheet = metadata.sheets!.firstWhere(
        (s) {
          final title = s.properties?.title?.toLowerCase() ?? '';
          return title == 'compounding performance' ||
              title == 'compoundingperformance';
        },
        orElse: () => metadata.sheets!.first,
      );

      final sheetName =
          perfSheet.properties?.title ?? 'Compounding Performance';
      final sheetNameLower = sheetName.toLowerCase();
      if (sheetNameLower != 'compounding performance' &&
          sheetNameLower != 'compoundingperformance') {
        print('Compounding Performance sheet not found');
        return [];
      }

      print('Found compounding performance sheet: $sheetName');

      final data = await fetchSheetData(
        spreadsheetId: spreadsheet.id!,
        range: '$sheetName!A:O',
      );

      if (data == null || data.isEmpty) {
        print('No data found in $sheetName sheet');
        return [];
      }

      // Debug: Print first few rows to understand structure
      print('CompoundingPerformance raw data - first 5 rows:');
      for (int i = 0; i < data.length && i < 5; i++) {
        print('  Row $i: ${data[i]}');
      }

      // Find header row (look for "Calendar Year" or "Year" in first column)
      int headerRow = -1;
      for (int i = 0; i < data.length; i++) {
        if (data[i].isNotEmpty) {
          final firstCell = data[i][0].toString().toLowerCase().trim();
          print('  Checking row $i, first cell: "$firstCell"');
          if (firstCell == 'calendar year' || firstCell == 'year') {
            headerRow = i;
            print('  Found header at row $i');
            break;
          }
        }
      }

      if (headerRow == -1) {
        print('CompoundingPerformance header row not found');
        return [];
      }

      final List<CompoundingPerformanceYear> perfYears = [];
      for (int i = headerRow + 1; i < data.length; i++) {
        if (data[i].isEmpty || data[i][0].toString().trim().isEmpty) {
          break;
        }

        try {
          final year = CompoundingPerformanceYear.fromRow(data[i]);
          print(
              '  Parsed Perf year ${year.calendarYear} (${year.yearLabel}): invested=${year.totalInvested}, principal=${year.totalPrincipalAmount}, interest=${year.totalInterestReal}');
          perfYears.add(year);
        } catch (e) {
          print('Error parsing CompoundingPerformance row $i: $e');
        }
      }

      print('Fetched ${perfYears.length} compounding performance years');
      return perfYears;
    } catch (error) {
      print('Error fetching compounding performance: $error');
      return null;
    }
  }

  /// Update Compounding Plan with new data (replaces all rows)
  Future<bool> updateCompoundingPlan(
      List<CompoundingPlanYear> planYears) async {
    try {
      final spreadsheet = await findSpreadsheetByName('FinWise');
      if (spreadsheet == null) {
        print('FinWise spreadsheet not found');
        return false;
      }

      final client = await _authService.getAuthenticatedClient();
      if (client == null) {
        print('Not authenticated');
        return false;
      }

      final sheetsApi = sheets.SheetsApi(client);

      // Get sheet metadata to find sheet ID
      final metadata =
          await getSpreadsheetMetadata(spreadsheetId: spreadsheet.id!);
      if (metadata == null) return false;

      // Find sheet - try both "Compounding Plan" (with space) and "CompoundingPlan" (without space)
      final planSheet = metadata.sheets?.firstWhere(
        (s) {
          final title = s.properties?.title?.toLowerCase() ?? '';
          return title == 'compounding plan' || title == 'compoundingplan';
        },
        orElse: () => metadata.sheets!.first,
      );

      final sheetName = planSheet?.properties?.title ?? '';
      final sheetNameLower = sheetName.toLowerCase();
      if (sheetNameLower != 'compounding plan' &&
          sheetNameLower != 'compoundingplan') {
        print('Compounding Plan sheet not found');
        return false;
      }

      final sheetId = planSheet!.properties!.sheetId!;

      // Fetch existing data to find header row
      final existingData = await fetchSheetData(
        spreadsheetId: spreadsheet.id!,
        range: '$sheetName!A:H',
      );

      int headerRow = 0;
      if (existingData != null) {
        for (int i = 0; i < existingData.length; i++) {
          if (existingData[i].isNotEmpty &&
              existingData[i][0].toString().toLowerCase().trim() == 'year') {
            headerRow = i;
            break;
          }
        }
      }

      // Clear existing data rows (keep header)
      final dataStartRow = headerRow + 2; // 1-indexed, after header

      // Delete all rows after header first
      if (existingData != null && existingData.length > headerRow + 1) {
        final rowsToDelete = existingData.length - headerRow - 1;
        if (rowsToDelete > 0) {
          await sheetsApi.spreadsheets.batchUpdate(
            sheets.BatchUpdateSpreadsheetRequest(
              requests: [
                sheets.Request(
                  deleteDimension: sheets.DeleteDimensionRequest(
                    range: sheets.DimensionRange(
                      sheetId: sheetId,
                      dimension: 'ROWS',
                      startIndex: headerRow + 1,
                      endIndex: existingData.length,
                    ),
                  ),
                ),
              ],
            ),
            spreadsheet.id!,
          );
        }
      }

      // Insert new rows
      if (planYears.isNotEmpty) {
        final values = planYears.map((year) => year.toRow()).toList();

        await sheetsApi.spreadsheets.values.update(
          sheets.ValueRange(values: values),
          spreadsheet.id!,
          '$sheetName!A$dataStartRow:L${dataStartRow + planYears.length - 1}',
          valueInputOption: 'USER_ENTERED',
        );
      }

      print('Updated CompoundingPlan with ${planYears.length} years');
      return true;
    } catch (error) {
      print('Error updating compounding plan: $error');
      return false;
    }
  }

  /// Add a performance year to CompoundingPerformance sheet
  Future<bool> addCompoundingPerformanceYear(
      CompoundingPerformanceYear year) async {
    try {
      final spreadsheet = await findSpreadsheetByName('FinWise');
      if (spreadsheet == null) {
        print('FinWise spreadsheet not found');
        return false;
      }

      final client = await _authService.getAuthenticatedClient();
      if (client == null) {
        print('Not authenticated');
        return false;
      }

      final sheetsApi = sheets.SheetsApi(client);

      // Get sheet metadata
      final metadata =
          await getSpreadsheetMetadata(spreadsheetId: spreadsheet.id!);
      if (metadata == null) return false;

      // Find sheet - try both "Compounding Performance" (with space) and "CompoundingPerformance" (without space)
      final perfSheet = metadata.sheets?.firstWhere(
        (s) {
          final title = s.properties?.title?.toLowerCase() ?? '';
          return title == 'compounding performance' ||
              title == 'compoundingperformance';
        },
        orElse: () => metadata.sheets!.first,
      );

      final sheetName = perfSheet?.properties?.title ?? '';
      final sheetNameLower = sheetName.toLowerCase();
      if (sheetNameLower != 'compounding performance' &&
          sheetNameLower != 'compoundingperformance') {
        print('Compounding Performance sheet not found');
        return false;
      }

      final sheetId = perfSheet!.properties!.sheetId!;

      // Fetch existing data to find where to insert
      final existingData = await fetchSheetData(
        spreadsheetId: spreadsheet.id!,
        range: '$sheetName!A:E',
      );

      int headerRow = 0;
      int lastDataRow = 0;

      if (existingData != null) {
        for (int i = 0; i < existingData.length; i++) {
          if (existingData[i].isNotEmpty) {
            final firstCell =
                existingData[i][0].toString().toLowerCase().trim();
            if (firstCell == 'year') {
              headerRow = i;
            } else if (headerRow > 0 &&
                existingData[i][0].toString().trim().isNotEmpty) {
              lastDataRow = i;
            }
          }
        }
      }

      // Insert new row after last data row
      final newRowIndex = lastDataRow > 0 ? lastDataRow + 1 : headerRow + 1;

      // Insert row
      await sheetsApi.spreadsheets.batchUpdate(
        sheets.BatchUpdateSpreadsheetRequest(
          requests: [
            sheets.Request(
              insertDimension: sheets.InsertDimensionRequest(
                range: sheets.DimensionRange(
                  sheetId: sheetId,
                  dimension: 'ROWS',
                  startIndex: newRowIndex,
                  endIndex: newRowIndex + 1,
                ),
              ),
            ),
          ],
        ),
        spreadsheet.id!,
      );

      // Write the data
      await sheetsApi.spreadsheets.values.update(
        sheets.ValueRange(values: [year.toRow()]),
        spreadsheet.id!,
        '$sheetName!A${newRowIndex + 1}:N${newRowIndex + 1}',
        valueInputOption: 'USER_ENTERED',
      );

      print('Added performance year ${year.calendarYear}');
      return true;
    } catch (error) {
      print('Error adding compounding performance year: $error');
      return false;
    }
  }

  /// Delete a performance year from CompoundingPerformance sheet
  Future<bool> deleteCompoundingPerformanceYear(int year) async {
    try {
      final spreadsheet = await findSpreadsheetByName('FinWise');
      if (spreadsheet == null) {
        print('FinWise spreadsheet not found');
        return false;
      }

      final client = await _authService.getAuthenticatedClient();
      if (client == null) {
        print('Not authenticated');
        return false;
      }

      final sheetsApi = sheets.SheetsApi(client);

      // Get sheet metadata
      final metadata =
          await getSpreadsheetMetadata(spreadsheetId: spreadsheet.id!);
      if (metadata == null) return false;

      // Find sheet - try both "Compounding Performance" (with space) and "CompoundingPerformance" (without space)
      final perfSheet = metadata.sheets?.firstWhere(
        (s) {
          final title = s.properties?.title?.toLowerCase() ?? '';
          return title == 'compounding performance' ||
              title == 'compoundingperformance';
        },
        orElse: () => metadata.sheets!.first,
      );

      final sheetName = perfSheet?.properties?.title ?? '';
      final sheetNameLower = sheetName.toLowerCase();
      if (sheetNameLower != 'compounding performance' &&
          sheetNameLower != 'compoundingperformance') {
        print('Compounding Performance sheet not found');
        return false;
      }

      final sheetId = perfSheet!.properties!.sheetId!;

      // Find the row with this year
      final existingData = await fetchSheetData(
        spreadsheetId: spreadsheet.id!,
        range: '$sheetName!A:E',
      );

      if (existingData == null) return false;

      int rowToDelete = -1;
      for (int i = 0; i < existingData.length; i++) {
        if (existingData[i].isNotEmpty) {
          final yearValue = int.tryParse(existingData[i][0].toString().trim());
          if (yearValue == year) {
            rowToDelete = i;
            break;
          }
        }
      }

      if (rowToDelete == -1) {
        print('Year $year not found in $sheetName');
        return false;
      }

      // Delete the row
      await sheetsApi.spreadsheets.batchUpdate(
        sheets.BatchUpdateSpreadsheetRequest(
          requests: [
            sheets.Request(
              deleteDimension: sheets.DeleteDimensionRequest(
                range: sheets.DimensionRange(
                  sheetId: sheetId,
                  dimension: 'ROWS',
                  startIndex: rowToDelete,
                  endIndex: rowToDelete + 1,
                ),
              ),
            ),
          ],
        ),
        spreadsheet.id!,
      );

      print('Deleted performance year $year');
      return true;
    } catch (error) {
      print('Error deleting compounding performance year: $error');
      return false;
    }
  }
}
