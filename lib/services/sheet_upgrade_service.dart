import 'package:flutter/foundation.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:googleapis/sheets/v4.dart' as sheets;

import 'domain/sheet_values.dart';
import 'domain/upgrade_plan.dart';
import 'google_auth_service.dart';
import 'migration_service.dart' show MigrationCheck, MigrationReport;
import 'sheet_schema.dart';
import 'sheets_client.dart';
import 'template_service.dart';

/// In-place upgrade of a v2026.3 sheet to the template 2026.6 layout.
///
/// The plan is validated and a backup is made before the first change. The
/// template version is written last, so an interrupted upgrade is offered
/// again and can be repeated.
class SheetUpgradeService {
  static final SheetUpgradeService _instance = SheetUpgradeService._internal();
  factory SheetUpgradeService() => _instance;
  SheetUpgradeService._internal();

  Future<MigrationReport> upgrade() async {
    try {
      return await _upgrade();
    } catch (e) {
      debugPrint('SheetUpgradeService: $e');
      return MigrationReport(success: false, error: e.toString());
    }
  }

  Future<MigrationReport> _upgrade() async {
    final client = await GoogleAuthService().getAuthenticatedClient();
    if (client == null) {
      return const MigrationReport(success: false, error: 'Not signed in.');
    }
    final id = await SheetsClient().discoverSpreadsheetOrThrow();
    if (id == null) {
      return const MigrationReport(
          success: false, error: 'No FinWise spreadsheet found.');
    }
    final api = sheets.SheetsApi(client);

    var meta = await _metadata(api, id);
    final layoutErrors = _layoutErrors(meta);
    if (layoutErrors.isNotEmpty) return _refused(layoutErrors);

    final template = TemplateService();
    // Sheets from 2026.6 on already have the live open month; they only
    // need the steps added since.
    final needsLiveMonth = !SheetSchema.templateAtLeast(
      await _templateVersion(api, id),
      SheetSchema.liveMonthTemplateVersion,
    );

    final checks = <MigrationCheck>[];
    final notes = <String>[];
    var dashboardOk = true;

    if (needsLiveMonth) {
      final hasContributions = _sheetTitles(meta).contains(
        SheetSchema.contributions,
      );
      final plan = await _readPlan(api, id, hasContributions);
      final settingsErrors = await _conflicts(api, id, meta, hasContributions);
      final errors = [...plan.errors, ...settingsErrors];
      if (errors.isNotEmpty) return _refused(errors);

      final backup = await _backup(api, drive.DriveApi(client), id);
      notes.add('Backup: $backup');

      if (!hasContributions) {
        if (!await template.upgradeActiveSheetToContributions(
          seedBefore: plan.openMonth,
        )) {
          return MigrationReport(
            success: false,
            error: 'Adding the Contributions sheet failed.',
            notes: notes,
          );
        }
        meta = await _metadata(api, id);
      }

      await api.spreadsheets.batchUpdate(
        sheets.BatchUpdateSpreadsheetRequest(
          requests: template.upgradeRequests(meta),
        ),
        id,
      );
      await api.spreadsheets.values.batchUpdate(
        sheets.BatchUpdateValuesRequest(
          valueInputOption: 'USER_ENTERED',
          data: template.upgradeValues(plan),
        ),
        id,
      );
      SheetsClient().invalidate();

      final check = await _verifySavings(api, id, plan);
      checks.add(check);
      notes.addAll(plan.notes);
      if (!check.passed) {
        return MigrationReport(
          success: false,
          checks: checks,
          notes: notes,
          error: 'Verification failed; the sheet is not marked as upgraded.',
        );
      }
      dashboardOk = await template.addDashboardChartsToActiveSheet();
    } else {
      final backup = await _backup(api, drive.DriveApi(client), id);
      notes.add('Backup: $backup');
    }

    // 2026.7.0: Loans column C is the monthly installment, not the
    // interest rate.
    await api.spreadsheets.batchUpdate(
      sheets.BatchUpdateSpreadsheetRequest(
        requests: template.loanInstallmentRequests(meta),
      ),
      id,
    );
    await api.spreadsheets.values.batchUpdate(
      sheets.BatchUpdateValuesRequest(
        valueInputOption: 'USER_ENTERED',
        data: template.loanInstallmentValues(),
      ),
      id,
    );
    notes.add('Loans: the interest rate column is now the monthly '
        'installment; the old interest rates were removed.');

    // 2026.8.0: Total Paid becomes Principal paid (values stay); optional
    // Interest paid and Interest rate % columns are added.
    await api.spreadsheets.batchUpdate(
      sheets.BatchUpdateSpreadsheetRequest(
        requests: template.loanInterestRequests(meta),
      ),
      id,
    );
    await api.spreadsheets.values.batchUpdate(
      sheets.BatchUpdateValuesRequest(
        valueInputOption: 'RAW',
        data: template.loanInterestValues(),
      ),
      id,
    );
    notes.add('Loans: Total Paid is now Principal paid; Interest paid and '
        'Interest rate % columns were added.');

    // 2026.11.0: income sources move from Settings into the Incomes table.
    await _upgradeIncomes(api, id, template);
    notes.add('Incomes: your monthly income is now a recurring source in the '
        'Incomes sheet; the open month adds up that table.');

    // 2026.12.0: the Assets table; net worth nets linked loans.
    await _upgradeAssets(api, id, template);
    notes.add('Assets: a new Assets sheet. Your open month\'s assets became '
        'a row named "Assets"; the open month adds up that table.');

    // 2026.13.0: the projection rebase checkbox and formula.
    await _upgradeProjectionRebase(api, id, template);
    notes.add('Projection: a new "Projection from actuals" checkbox in '
        'Settings (off). Switched on, a plan year starts from the previous '
        'year\'s actual value when it is filled.');

    await api.spreadsheets.values.batchUpdate(
      sheets.BatchUpdateValuesRequest(
        valueInputOption: 'RAW',
        data: template.versionValues(),
      ),
      id,
    );
    SheetsClient().invalidate();

    return MigrationReport(
      success: true,
      checks: checks,
      notes: [
        ...notes,
        if (!dashboardOk) 'The Dashboard charts could not be rebuilt.',
      ],
      newSpreadsheetId: id,
    );
  }

  /// Adds the Incomes sheet and hands the Settings income over to it. Runs
  /// again when interrupted: it is needed while the sheet is missing or the
  /// Settings_MonthlyIncome name still exists, which is deleted last, in one
  /// request with the clearing of its cell.
  Future<void> _upgradeIncomes(
    sheets.SheetsApi api,
    String id,
    TemplateService template,
  ) async {
    var meta = await _metadata(api, id);
    sheets.NamedRange? legacy;
    for (final nr in meta.namedRanges ?? <sheets.NamedRange>[]) {
      if (nr.name == SheetSchema.rangeSettingsMonthlyIncome) legacy = nr;
    }
    final hasSheet = _sheetTitles(meta).contains(SheetSchema.incomes);
    if (hasSheet && legacy == null) return;

    // Read before anything changes: the old monthly income and the open
    // month's income.
    var monthly = 0.0;
    if (legacy != null) {
      final cell = await api.spreadsheets.values.get(
        id,
        SheetSchema.rangeSettingsMonthlyIncome,
        valueRenderOption: 'UNFORMATTED_VALUE',
      );
      final rows = cell.values ?? const <List<Object?>>[];
      monthly = rows.isEmpty ? 0 : asDouble(cellAt(rows.first, 0)) ?? 0;
    }
    final nw = await api.spreadsheets.values.get(
      id,
      "'${SheetSchema.netWorth}'!A2:B",
      valueRenderOption: 'UNFORMATTED_VALUE',
      dateTimeRenderOption: 'SERIAL_NUMBER',
    );
    final months = nw.values ?? const <List<Object?>>[];
    final count = firstFreeIndex(months);
    if (count == 0) throw Exception('Net Worth has no month.');
    final openMonth = parsePeriod(months[count - 1][0]);
    if (openMonth == null) throw Exception('The open month is not a date.');
    final openIncome = asDouble(cellAt(months[count - 1], 1)) ?? 0;

    if (!hasSheet) {
      await api.spreadsheets.batchUpdate(
        sheets.BatchUpdateSpreadsheetRequest(
          requests: [template.addIncomesSheetRequest()],
        ),
        id,
      );
      meta = await _metadata(api, id);
    }
    await api.spreadsheets.batchUpdate(
      sheets.BatchUpdateSpreadsheetRequest(
        requests: template.incomesRequests(meta),
      ),
      id,
    );
    await api.spreadsheets.values.batchUpdate(
      sheets.BatchUpdateValuesRequest(
        valueInputOption: 'USER_ENTERED',
        data: template.incomesValues(
          monthlyIncome: monthly,
          openIncome: openIncome,
          openMonth: openMonth,
          openRow: count + 1,
        ),
      ),
      id,
    );
    await api.spreadsheets.batchUpdate(
      sheets.BatchUpdateSpreadsheetRequest(
        requests: template.incomesHandOverRequests(meta, legacy?.namedRangeId),
      ),
      id,
    );
    SheetsClient().invalidate();
  }

  /// Adds the Assets sheet and turns the open month's Assets cell into the
  /// formula over it. Needed while the sheet is missing or that cell is
  /// still a plain value, so an interrupted run is repeated safely.
  Future<void> _upgradeAssets(
    sheets.SheetsApi api,
    String id,
    TemplateService template,
  ) async {
    var meta = await _metadata(api, id);
    final hasSheet = _sheetTitles(meta).contains(SheetSchema.assets);

    final nw = await api.spreadsheets.values.get(
      id,
      "'${SheetSchema.netWorth}'!A2:E",
      valueRenderOption: 'FORMULA',
      dateTimeRenderOption: 'SERIAL_NUMBER',
    );
    final months = nw.values ?? const <List<Object?>>[];
    final count = firstFreeIndex(months);
    if (count == 0) throw Exception('Net Worth has no month.');
    final cell = cellAt(months[count - 1], 4);
    final isFormula = cell is String && cell.startsWith('=');
    if (hasSheet && isFormula) return;

    final openAssets = isFormula ? 0.0 : asDouble(cell) ?? 0.0;
    if (!hasSheet) {
      await api.spreadsheets.batchUpdate(
        sheets.BatchUpdateSpreadsheetRequest(
          requests: [template.addAssetsSheetRequest()],
        ),
        id,
      );
      meta = await _metadata(api, id);
    }
    await api.spreadsheets.batchUpdate(
      sheets.BatchUpdateSpreadsheetRequest(
        requests: template.assetsRequests(meta),
      ),
      id,
    );
    await api.spreadsheets.values.batchUpdate(
      sheets.BatchUpdateValuesRequest(
        valueInputOption: 'USER_ENTERED',
        data: template.assetsValues(
          openAssets: openAssets,
          openRow: count + 1,
        ),
      ),
      id,
    );
    SheetsClient().invalidate();
  }

  /// Adds the rebase checkbox and rewrites the Projected Value formulas.
  /// The checkbox value is written only while its name is missing, so a
  /// repeated run keeps the user's choice.
  Future<void> _upgradeProjectionRebase(
    sheets.SheetsApi api,
    String id,
    TemplateService template,
  ) async {
    final meta = await _metadata(api, id);
    final hasName = (meta.namedRanges ?? <sheets.NamedRange>[])
        .any((nr) => nr.name == SheetSchema.rangeSettingsProjectionRebase);
    await api.spreadsheets.batchUpdate(
      sheets.BatchUpdateSpreadsheetRequest(
        requests: template.projectionRebaseRequests(meta),
      ),
      id,
    );
    await api.spreadsheets.values.batchUpdate(
      sheets.BatchUpdateValuesRequest(
        valueInputOption: 'USER_ENTERED',
        data: [
          if (!hasName) ...template.projectionRebaseSettingValues(),
          ...template.projectionRebaseValues(),
        ],
      ),
      id,
    );
    SheetsClient().invalidate();
  }

  /// The sheet's `_App` TemplateVersion, or null when it has none. A failed
  /// read throws: guessing would run the wrong steps.
  Future<String?> _templateVersion(sheets.SheetsApi api, String id) async {
    final result =
        await api.spreadsheets.values.get(id, SheetSchema.rangeAppSyncState);
    for (final row in result.values ?? const <List<Object?>>[]) {
      if (asText(cellAt(row, 0)) == 'TemplateVersion') {
        return asText(cellAt(row, 1));
      }
    }
    return null;
  }

  MigrationReport _refused(List<String> errors) => MigrationReport(
        success: false,
        error: 'Nothing was changed.',
        notes: errors,
      );

  Future<sheets.Spreadsheet> _metadata(sheets.SheetsApi api, String id) =>
      api.spreadsheets.get(
        id,
        $fields: 'properties.title,'
            'sheets(properties(sheetId,title,gridProperties)),'
            'namedRanges(namedRangeId,name,range)',
      );

  Set<String> _sheetTitles(sheets.Spreadsheet meta) => {
        for (final s in meta.sheets ?? <sheets.Sheet>[])
          s.properties?.title ?? '',
      };

  /// Formulas address some cells directly, so a sheet whose tables were moved
  /// can't be upgraded safely.
  List<String> _layoutErrors(sheets.Spreadsheet meta) {
    final errors = <String>[];
    final titles = _sheetTitles(meta);
    for (final title in SheetSchema.sheetOrder) {
      // Added if missing.
      if (title == SheetSchema.contributions ||
          title == SheetSchema.incomes ||
          title == SheetSchema.assets) {
        continue;
      }
      if (!titles.contains(title)) errors.add('Sheet "$title" is missing.');
    }
    const origin = {
      SheetSchema.rangeNetWorthTable: [0, 0],
      SheetSchema.rangeBudgetTable: [0, 0],
      SheetSchema.rangeSpendingLogTable: [0, 0],
      SheetSchema.rangeFixedExpensesTable: [0, 0],
      SheetSchema.rangePortfolioTable: [0, 0],
      SheetSchema.rangeSettingsExpenseCategories: [6, 0],
    };
    final byName = {
      for (final nr in meta.namedRanges ?? <sheets.NamedRange>[])
        nr.name: nr.range,
    };
    for (final entry in origin.entries) {
      final range = byName[entry.key];
      if (range == null) {
        errors.add('Named range ${entry.key} is missing.');
      } else if ((range.startRowIndex ?? 0) != entry.value[0] ||
          (range.startColumnIndex ?? 0) != entry.value[1]) {
        errors.add('${entry.key} was moved from its original place.');
      }
    }
    return errors;
  }

  Future<UpgradePlan> _readPlan(
      sheets.SheetsApi api, String id, bool hasContributions) async {
    final ranges = [
      SheetSchema.rangeNetWorthTable,
      SheetSchema.rangeBudgetTable,
      SheetSchema.rangeFixedExpensesTable,
      // Whole columns: deleted rows may have shrunk the named range.
      "'${SheetSchema.spendingLog}'!A1:D",
      SheetSchema.rangeLoansTable,
      "'${SheetSchema.netWorth}'!A1:I",
      if (hasContributions) "'${SheetSchema.contributions}'!A1:F",
    ];
    final batch = await api.spreadsheets.values.batchGet(
      id,
      ranges: ranges,
      valueRenderOption: 'UNFORMATTED_VALUE',
      dateTimeRenderOption: 'SERIAL_NUMBER',
    );
    List<List<dynamic>> data(int i) =>
        (batch.valueRanges?[i].values ?? const []).skip(1).toList();

    final loans = data(4)
        .fold<double>(0, (sum, row) => sum + (asDouble(cellAt(row, 6)) ?? 0));
    return buildUpgradePlan(
      // Column I holds loans already frozen by an interrupted run.
      netWorth: data(5),
      budget: data(1),
      fixedExpenses: data(2),
      spendingLog: data(3),
      contributions: hasContributions ? data(6) : const [],
      loansOutstanding: loans,
      now: DateTime.now(),
    );
  }

  /// The cells the upgrade claims must be free, unless a previous run already
  /// claimed them.
  Future<List<String>> _conflicts(
    sheets.SheetsApi api,
    String id,
    sheets.Spreadsheet meta,
    bool hasContributions,
  ) async {
    final claimed = (meta.namedRanges ?? <sheets.NamedRange>[])
        .any((nr) => nr.name == SheetSchema.rangeSettingsMonthlyIncome);
    if (claimed) return const [];

    final columns = <String, int>{
      for (final s in meta.sheets ?? <sheets.Sheet>[])
        s.properties?.title ?? '':
            s.properties?.gridProperties?.columnCount ?? 0,
    };
    // Ranges outside the grid can't be read (and are free anyway).
    final ranges = [
      "'${SheetSchema.settings}'!D3:E36",
      if ((columns[SheetSchema.netWorth] ?? 0) >= 9)
        "'${SheetSchema.netWorth}'!I1:I${TemplateService.netWorthRows + 1}",
      if ((columns[SheetSchema.spendingLog] ?? 0) >= 12)
        "'${SheetSchema.spendingLog}'!K1:L17",
      if (hasContributions && (columns[SheetSchema.contributions] ?? 0) >= 12)
        "'${SheetSchema.contributions}'!G1:L${TemplateService.contributionRows + 1}",
    ];
    final batch = await api.spreadsheets.values.batchGet(id, ranges: ranges);
    final errors = <String>[];
    for (var i = 0; i < ranges.length; i++) {
      final occupied = (batch.valueRanges?[i].values ?? const [])
          .any((row) => row.any((cell) => !isBlank(cell)));
      if (occupied) {
        errors.add('${ranges[i]} is not empty. Move that content and '
            'try again.');
      }
    }
    return errors;
  }

  /// A full Drive copy where the scope allows it (files the app created),
  /// otherwise a copy of the values. Throws when neither works. "archive" in
  /// the name keeps it out of discovery.
  Future<String> _backup(
      sheets.SheetsApi api, drive.DriveApi driveApi, String id) async {
    final now = DateTime.now();
    final stamp = '${dateOut(now)} ${now.hour.toString().padLeft(2, '0')}'
        '${now.minute.toString().padLeft(2, '0')}';
    final title = 'FinWise (archive before '
        '${SheetSchema.minTemplateVersion}, $stamp)';
    try {
      final copy =
          await driveApi.files.copy(drive.File(name: title), id, $fields: 'id');
      if (copy.id != null) return title;
    } catch (e) {
      debugPrint('SheetUpgradeService: Drive copy failed: $e');
    }

    final meta = await api.spreadsheets.get(
      id,
      $fields: 'sheets(properties(title,gridProperties))',
    );
    final titles = [
      for (final s in meta.sheets ?? <sheets.Sheet>[]) s.properties!.title!,
    ];
    final values = await api.spreadsheets.values.batchGet(
      id,
      ranges: [for (final t in titles) "'$t'"],
      valueRenderOption: 'FORMATTED_VALUE',
    );
    final created = await api.spreadsheets.create(sheets.Spreadsheet(
      properties: sheets.SpreadsheetProperties(title: title),
      sheets: [
        for (final s in meta.sheets ?? <sheets.Sheet>[])
          sheets.Sheet(
            properties: sheets.SheetProperties(
              title: s.properties!.title,
              gridProperties: s.properties!.gridProperties,
            ),
          ),
      ],
    ));
    await api.spreadsheets.values.batchUpdate(
      sheets.BatchUpdateValuesRequest(
        valueInputOption: 'RAW',
        data: [
          for (var i = 0; i < titles.length; i++)
            if (values.valueRanges![i].values?.isNotEmpty ?? false)
              sheets.ValueRange(
                range: "'${titles[i]}'!A1",
                values: values.valueRanges![i].values,
              ),
        ],
      ),
      created.spreadsheetId!,
    );
    return '$title (values only)';
  }

  Future<MigrationCheck> _verifySavings(
      sheets.SheetsApi api, String id, UpgradePlan plan) async {
    final result = await api.spreadsheets.values.get(
      id,
      "'${SheetSchema.netWorth}'!C${plan.openRow}",
      valueRenderOption: 'UNFORMATTED_VALUE',
    );
    final rows = result.values ?? const [];
    final actual =
        rows.isEmpty || rows.first.isEmpty ? null : asDouble(rows.first.first);
    return MigrationCheck(
      'Savings unchanged',
      actual != null && (actual - plan.savings).abs() <= 0.05,
      '${actual?.toStringAsFixed(2) ?? 'unreadable'} vs '
          '${plan.savings.toStringAsFixed(2)}',
    );
  }
}
