import 'package:flutter/foundation.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:googleapis/sheets/v4.dart' as sheets;

import 'domain/sheet_values.dart' as sv;
import 'google_auth_service.dart';
import 'sheet_schema.dart';

/// Where a named range lives, resolved from spreadsheet metadata.
/// Row/column indices follow GridRange semantics: zero-based, start
/// inclusive, end exclusive.
class NamedRangeLocation {
  final String sheetTitle;
  final int sheetId;
  final int startRow;
  final int endRow;
  final int startCol;
  final int endCol;

  const NamedRangeLocation({
    required this.sheetTitle,
    required this.sheetId,
    required this.startRow,
    required this.endRow,
    required this.startCol,
    required this.endCol,
  });

  /// 1-based sheet row of the table's first data row (header sits at
  /// [startRow]).
  int get firstDataRow1 => startRow + 2;

  /// How many data rows the range covers (excluding the header row).
  int get dataRowCount => endRow - startRow - 1;

  /// A1 range for a block of table cells. [row1]/[row2] are 1-based sheet
  /// rows, [col1]/[col2] zero-based table-column indices (offset from
  /// [startCol]).
  String a1({
    required int row1,
    required int row2,
    required int col1,
    required int col2,
  }) {
    final from = '${sv.colLetter(startCol + col1)}$row1';
    final to = '${sv.colLetter(startCol + col2)}$row2';
    return "'$sheetTitle'!$from:$to";
  }
}

/// Thin client over the Sheets/Drive APIs for the v2026.3 architecture.
///
/// Responsibilities (and nothing more):
///  - resolve the user's active FinWise spreadsheet ONCE and cache it
///    (the legacy service re-runs a Drive search on nearly every call);
///  - detect the schema version via the `App_SchemaVersion` named range
///    (legacy v2026.2 sheets don't have it);
///  - generic read/write by named range, so domain services never touch
///    A1 notation outside [SheetSchema].
class SheetsClient {
  static final SheetsClient _instance = SheetsClient._internal();
  factory SheetsClient() => _instance;
  SheetsClient._internal();

  final GoogleAuthService _authService = GoogleAuthService();

  String? _spreadsheetId;
  String? _schemaVersion;
  Map<String, NamedRangeLocation>? _namedRanges;

  /// Clear cached discovery (after sign-out, migration, or tests).
  void invalidate() {
    _spreadsheetId = null;
    _schemaVersion = null;
    _namedRanges = null;
  }

  Future<sheets.SheetsApi?> _sheetsApi() async {
    final client = await _authService.getAuthenticatedClient();
    return client == null ? null : sheets.SheetsApi(client);
  }

  /// The active spreadsheet, discovered among Drive files whose name
  /// contains "FinWise":
  ///  - migration artifacts are excluded by name (archive / preview /
  ///    in-flight migration copies);
  ///  - a file named exactly "FinWise" wins (that's what both the legacy
  ///    template and the migration produce);
  ///  - otherwise the oldest remaining match (pre-Phase-3 rule).
  Future<String?> activeSpreadsheetId() async {
    if (_spreadsheetId != null) return _spreadsheetId;

    final client = await _authService.getAuthenticatedClient();
    if (client == null) return null;

    try {
      final response = await drive.DriveApi(client).files.list(
            q: "name contains 'FinWise' and "
                "mimeType = 'application/vnd.google-apps.spreadsheet' "
                'and trashed = false',
            corpora: 'user',
            includeItemsFromAllDrives: true,
            supportsAllDrives: true,
            orderBy: 'createdTime asc',
            $fields: 'files(id, name, createdTime)',
          );
      final files = (response.files ?? []).where((file) {
        final name = (file.name ?? '').toLowerCase();
        return !name.contains('archive') &&
            !name.contains('preview') &&
            !name.contains('migrat'); // migrating / migration abandoned
      }).toList();
      if (files.isEmpty) return null;

      _spreadsheetId = files
          .firstWhere((file) => file.name == 'FinWise',
              orElse: () => files.first)
          .id;
      return _spreadsheetId;
    } catch (e) {
      debugPrint('SheetsClient: spreadsheet discovery failed: $e');
      return null;
    }
  }

  /// Schema version of the active spreadsheet: [SheetSchema.version] when
  /// the `App_SchemaVersion` named range exists, otherwise '2026.2'.
  Future<String> schemaVersion() async {
    if (_schemaVersion != null) return _schemaVersion!;

    const legacy = '2026.2';
    final id = await activeSpreadsheetId();
    final api = await _sheetsApi();
    if (id == null || api == null) return legacy;

    try {
      final result = await api.spreadsheets.values.get(
        id,
        SheetSchema.rangeAppSchemaVersion,
      );
      final value = result.values?.first.first.toString().trim();
      _schemaVersion = (value == null || value.isEmpty) ? legacy : value;
    } catch (_) {
      // Named range doesn't exist -> pre-v2026.3 layout.
      _schemaVersion = legacy;
    }
    return _schemaVersion!;
  }

  Future<bool> isV3() async => (await schemaVersion()) == SheetSchema.version;

  /// Read a named range, or an A1 sub-range derived from one via
  /// [NamedRangeLocation.a1].
  ///
  /// [unformatted] returns raw numbers and date serials instead of display
  /// strings; [formulas] returns formula text (`=...`) for formula cells.
  Future<List<List<dynamic>>?> read(
    String range, {
    bool unformatted = false,
    bool formulas = false,
  }) async {
    final id = await activeSpreadsheetId();
    final api = await _sheetsApi();
    if (id == null || api == null) return null;

    try {
      final result = await api.spreadsheets.values.get(
        id,
        range,
        valueRenderOption:
            formulas ? 'FORMULA' : (unformatted ? 'UNFORMATTED_VALUE' : null),
        dateTimeRenderOption: unformatted && !formulas ? 'SERIAL_NUMBER' : null,
      );
      return result.values;
    } catch (e) {
      debugPrint('SheetsClient: read($range) failed: $e');
      return null;
    }
  }

  /// Resolve a named range to its sheet/grid position (cached). Domain
  /// services use this to derive sub-ranges for writes that must not touch
  /// formula columns.
  Future<NamedRangeLocation?> namedRange(String name) async {
    if (_namedRanges != null) return _namedRanges![name];

    final id = await activeSpreadsheetId();
    final api = await _sheetsApi();
    if (id == null || api == null) return null;

    try {
      final meta = await api.spreadsheets.get(
        id,
        $fields: 'sheets.properties(sheetId,title),'
            'namedRanges(name,range)',
      );
      final titles = <int, String>{
        for (final sheet in meta.sheets ?? <sheets.Sheet>[])
          if (sheet.properties?.sheetId != null)
            sheet.properties!.sheetId!: sheet.properties!.title ?? '',
      };
      _namedRanges = {
        for (final nr in meta.namedRanges ?? <sheets.NamedRange>[])
          if (nr.name != null && nr.range != null)
            nr.name!: NamedRangeLocation(
              sheetTitle: titles[nr.range!.sheetId ?? 0] ?? '',
              sheetId: nr.range!.sheetId ?? 0,
              startRow: nr.range!.startRowIndex ?? 0,
              endRow: nr.range!.endRowIndex ?? 0,
              startCol: nr.range!.startColumnIndex ?? 0,
              endCol: nr.range!.endColumnIndex ?? 0,
            ),
      };
      return _namedRanges![name];
    } catch (e) {
      debugPrint('SheetsClient: namedRange($name) failed: $e');
      return null;
    }
  }

  /// Overwrite a named range (values shorter than the range leave the
  /// remainder untouched — pad with '' to clear).
  Future<bool> write(String range, List<List<Object?>> values) async {
    final id = await activeSpreadsheetId();
    final api = await _sheetsApi();
    if (id == null || api == null) return false;

    try {
      await api.spreadsheets.values.update(
        sheets.ValueRange(values: values),
        id,
        range,
        valueInputOption: 'USER_ENTERED',
      );
      return true;
    } catch (e) {
      debugPrint('SheetsClient: write($range) failed: $e');
      return false;
    }
  }

  /// Write several ranges in one round-trip (USER_ENTERED).
  Future<bool> writeBatch(Map<String, List<List<Object?>>> data) async {
    if (data.isEmpty) return true;
    final id = await activeSpreadsheetId();
    final api = await _sheetsApi();
    if (id == null || api == null) return false;

    try {
      await api.spreadsheets.values.batchUpdate(
        sheets.BatchUpdateValuesRequest(
          valueInputOption: 'USER_ENTERED',
          data: [
            for (final entry in data.entries)
              sheets.ValueRange(range: entry.key, values: entry.value),
          ],
        ),
        id,
      );
      return true;
    } catch (e) {
      debugPrint('SheetsClient: writeBatch failed: $e');
      return false;
    }
  }

  /// Structurally delete [count] rows starting at zero-based [startIndex].
  Future<bool> deleteRows(int sheetId, int startIndex, int count) =>
      batchUpdate([
        sheets.Request(
          deleteDimension: sheets.DeleteDimensionRequest(
            range: sheets.DimensionRange(
              sheetId: sheetId,
              dimension: 'ROWS',
              startIndex: startIndex,
              endIndex: startIndex + count,
            ),
          ),
        ),
      ]);

  /// Run raw structural requests (row insertion/deletion etc.) against the
  /// active spreadsheet.
  Future<bool> batchUpdate(List<sheets.Request> requests) async {
    final id = await activeSpreadsheetId();
    final api = await _sheetsApi();
    if (id == null || api == null) return false;

    try {
      await api.spreadsheets.batchUpdate(
        sheets.BatchUpdateSpreadsheetRequest(requests: requests),
        id,
      );
      // Structural changes can move named ranges; re-resolve next time.
      _namedRanges = null;
      return true;
    } catch (e) {
      debugPrint('SheetsClient: batchUpdate failed: $e');
      return false;
    }
  }
}
