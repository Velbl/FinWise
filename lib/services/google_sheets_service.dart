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
