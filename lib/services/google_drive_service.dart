import 'package:flutter/foundation.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'google_auth_service.dart';

/// Service for uploading files to Google Drive
class GoogleDriveService {
  static final GoogleDriveService _instance = GoogleDriveService._internal();
  factory GoogleDriveService() => _instance;
  GoogleDriveService._internal();

  final GoogleAuthService _authService = GoogleAuthService();

  /// Folder that holds the spreadsheet the app creates for a new user.
  static const String appFolder = 'FinWise';
  static const String loanFolder = 'Loan Offers';
  static const String taxFolder = 'Tax documents';
  static const String excelMimeType =
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

  Future<drive.DriveApi> _driveApi() async {
    final client = await _authService.getAuthenticatedClient();
    if (client == null) {
      throw Exception('Not authenticated. Please sign in first.');
    }
    return drive.DriveApi(client);
  }

  /// Create or get a folder in Google Drive.
  ///
  /// With only the drive.file scope the list holds folders this app created;
  /// the isAppAuthorized check skips any other folder of the same name.
  Future<String> _getOrCreateFolder(drive.DriveApi api, String name) async {
    final existing = await api.files.list(
      q: "name='$name' and "
          "mimeType='application/vnd.google-apps.folder' and trashed=false",
      spaces: 'drive',
      $fields: 'files(id, isAppAuthorized)',
    );
    for (final folder in existing.files ?? <drive.File>[]) {
      if (folder.isAppAuthorized == true && folder.id != null) {
        return folder.id!;
      }
    }

    final created = await api.files.create(
      drive.File()
        ..name = name
        ..mimeType = 'application/vnd.google-apps.folder',
    );
    final id = created.id;
    if (id == null) throw Exception('Failed to create $name folder');
    return id;
  }

  /// Move [fileId] (created by this app) into the [folder] folder, creating
  /// the folder when needed. Returns false on failure: the file then stays
  /// where it was and still works.
  Future<bool> moveIntoFolder(String fileId, String folder) async {
    try {
      final api = await _driveApi();
      final folderId = await _getOrCreateFolder(api, folder);
      final file =
          await api.files.get(fileId, $fields: 'parents') as drive.File;
      final parents = (file.parents ?? const <String>[])
          .where((p) => p != folderId)
          .join(',');
      await api.files.update(
        drive.File(),
        fileId,
        addParents: folderId,
        removeParents: parents.isEmpty ? null : parents,
      );
      return true;
    } catch (e) {
      debugPrint('GoogleDriveService: moving $fileId to $folder failed: $e');
      return false;
    }
  }

  /// Upload Excel file to Google Drive in "Loan Offers" folder
  Future<String?> uploadExcelFile({
    required Uint8List fileBytes,
    required String fileName,
  }) =>
      uploadFile(
        fileBytes: fileBytes,
        fileName: fileName,
        mimeType: excelMimeType,
        folder: loanFolder,
      );

  Future<String?> uploadFile({
    required Uint8List fileBytes,
    required String fileName,
    required String mimeType,
    required String folder,
  }) async {
    try {
      final api = await _driveApi();
      final folderId = await _getOrCreateFolder(api, folder);

      final uploaded = await api.files.create(
        drive.File()
          ..name = fileName
          ..parents = [folderId]
          ..mimeType = mimeType,
        uploadMedia: drive.Media(
          Stream.fromIterable([fileBytes]),
          fileBytes.length,
        ),
      );
      return uploaded.id;
    } catch (e) {
      debugPrint('GoogleDriveService: upload failed: $e');
      rethrow;
    }
  }
}
