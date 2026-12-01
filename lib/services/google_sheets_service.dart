import 'package:googleapis/sheets/v4.dart' as sheets;
import 'package:googleapis/drive/v3.dart' as drive;
import 'google_auth_service.dart';
import '../models/portfolio_data.dart';
import '../models/goal.dart';
import '../models/loan.dart';
import '../models/compounding_data.dart';

/// Reader of the v2026.2 layout, used only by MigrationService.
class GoogleSheetsService {
  static final GoogleSheetsService _instance = GoogleSheetsService._internal();
  factory GoogleSheetsService() => _instance;
  GoogleSheetsService._internal();

  final GoogleAuthService _authService = GoogleAuthService();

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

}
