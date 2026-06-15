import 'dart:typed_data';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;
import 'google_auth_service.dart';

/// Service for uploading files to Google Drive
class GoogleDriveService {
  static final GoogleDriveService _instance = GoogleDriveService._internal();
  factory GoogleDriveService() => _instance;
  GoogleDriveService._internal();

  final GoogleAuthService _authService = GoogleAuthService();

  /// Create or get "Loan Offers" folder in Google Drive
  Future<String?> _getOrCreateLoanOffersFolder() async {
    try {
      print('DEBUG: Getting authenticated client...');
      final client = await _authService.getAuthenticatedClient();
      if (client == null) {
        print(
            'ERROR: Authentication client is null - user may not be signed in');
        throw Exception('Not authenticated. Please sign in first.');
      }

      print('DEBUG: Creating Drive API instance...');
      final driveApi = drive.DriveApi(client as http.Client);

      // Search for existing folder
      print('DEBUG: Searching for existing Loan Offers folder...');
      final query =
          "name='Loan Offers' and mimeType='application/vnd.google-apps.folder' and trashed=false";
      final fileList = await driveApi.files.list(
        q: query,
        spaces: 'drive',
        $fields: 'files(id, name)',
      );

      if (fileList.files != null && fileList.files!.isNotEmpty) {
        print('DEBUG: Found existing folder: ${fileList.files!.first.id}');
        return fileList.files!.first.id;
      }

      // Create folder if it doesn't exist
      print('DEBUG: Creating new Loan Offers folder...');
      final folder = drive.File()
        ..name = 'Loan Offers'
        ..mimeType = 'application/vnd.google-apps.folder';

      final createdFolder = await driveApi.files.create(folder);
      print('DEBUG: Created folder with ID: ${createdFolder.id}');
      return createdFolder.id;
    } catch (e, stackTrace) {
      print('ERROR in _getOrCreateLoanOffersFolder: $e');
      print('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Upload Excel file to Google Drive in "Loan Offers" folder
  Future<String?> uploadExcelFile({
    required Uint8List fileBytes,
    required String fileName,
  }) async {
    try {
      print(
          'DEBUG: Starting Excel upload for $fileName (${fileBytes.length} bytes)');
      final client = await _authService.getAuthenticatedClient();
      if (client == null) {
        throw Exception('Not authenticated');
      }

      print('DEBUG: Getting/creating folder...');
      final folderId = await _getOrCreateLoanOffersFolder();
      if (folderId == null) {
        throw Exception('Failed to create/access Loan Offers folder');
      }

      print('DEBUG: Folder ID: $folderId');
      final driveApi = drive.DriveApi(client as http.Client);

      // Create file metadata
      print('DEBUG: Creating file metadata...');
      final fileMetadata = drive.File()
        ..name = fileName
        ..parents = [folderId]
        ..mimeType =
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

      // Upload file
      print('DEBUG: Starting upload...');
      final media = drive.Media(
        Stream.fromIterable([fileBytes]),
        fileBytes.length,
      );

      final uploadedFile = await driveApi.files.create(
        fileMetadata,
        uploadMedia: media,
      );

      print('SUCCESS: Excel file uploaded: ${uploadedFile.id}');
      return uploadedFile.id;
    } catch (e, stackTrace) {
      print('ERROR uploading Excel file: $e');
      print('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Get file web view link
  Future<String?> getFileLink(String fileId) async {
    try {
      final client = await _authService.getAuthenticatedClient();
      if (client == null) {
        return null;
      }

      final driveApi = drive.DriveApi(client as http.Client);
      final file = await driveApi.files.get(
        fileId,
        $fields: 'webViewLink',
      ) as drive.File;

      return file.webViewLink;
    } catch (e) {
      print('Error getting file link: $e');
      return null;
    }
  }
}
