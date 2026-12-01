import 'package:flutter/foundation.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:googleapis/sheets/v4.dart' as sheets;

import '../models/compounding_data.dart';
import '../models/goal.dart';
import '../models/loan.dart';
import '../models/networth_data.dart';
import '../models/portfolio_data.dart';
import 'domain/sheet_values.dart';
import 'google_auth_service.dart';
import 'google_sheets_service.dart';
import 'sheet_schema.dart';
import 'sheets_client.dart';
import 'template_service.dart';

/// One verification line in the migration report.
class MigrationCheck {
  final String name;
  final bool passed;
  final String detail;
  const MigrationCheck(this.name, this.passed, this.detail);
}

class MigrationReport {
  final bool success;
  final List<MigrationCheck> checks;
  final List<String> notes;
  final String? newSpreadsheetId;
  final String? error;

  const MigrationReport({
    required this.success,
    this.checks = const [],
    this.notes = const [],
    this.newSpreadsheetId,
    this.error,
  });

  String render() {
    final buffer = StringBuffer();
    buffer.writeln(success ? 'MIGRATION SUCCESSFUL' : 'MIGRATION FAILED');
    if (error != null) buffer.writeln('Error: $error');
    for (final check in checks) {
      buffer.writeln('${check.passed ? '✓' : '✗'} ${check.name}'
          '${check.detail.isEmpty ? '' : ' — ${check.detail}'}');
    }
    for (final note in notes) {
      buffer.writeln('• $note');
    }
    return buffer.toString();
  }
}

/// One-off, verified migration of a v2026.2 spreadsheet to the v2026.3
/// layout (Part 4 of `docs/v2026.3-redesign-plan.md`).
///
/// Safety contract:
///  - the old spreadsheet is opened **read-only**; the only change ever made
///    to it is the final rename to "FinWise (archive v2026.2)";
///  - data lands in a freshly generated template (working title
///    "FinWise (migrating)", invisible to discovery);
///  - the renames happen only after every verification check passes;
///  - rollback at any point = delete the new file.
class MigrationService {
  static final MigrationService _instance = MigrationService._internal();
  factory MigrationService() => _instance;
  MigrationService._internal();

  static const String workingTitle = 'FinWise (migrating)';
  static const String finalTitle = 'FinWise';
  static const String archiveTitle = 'FinWise (archive v2026.2)';
  static const String abandonedTitle = 'FinWise (migration abandoned)';
  static const double _tolerance = 0.05;

  /// Retry on per-minute quota errors (HTTP 429): the window resets every
  /// minute, so one ~65s wait is usually enough.
  Future<T> _retry<T>(Future<T> Function() call) async {
    for (var attempt = 0;; attempt++) {
      try {
        return await call();
      } on sheets.DetailedApiRequestError catch (e) {
        if (e.status != 429 || attempt >= 2) rethrow;
        debugPrint('MigrationService: quota hit, waiting 65s (attempt '
            '${attempt + 1})');
        await Future.delayed(const Duration(seconds: 65));
      }
    }
  }

  final GoogleSheetsService _legacy = GoogleSheetsService();

  // -------------------------------------------------------------------
  // Pure transforms (unit-tested)
  // -------------------------------------------------------------------

  /// Strip the formatting the legacy sheet shows ("1,234.56 €", "30%").
  static double? cleanNumber(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    final text = value.toString().replaceAll(RegExp(r'[€$,%\s]'), '');
    if (text.isEmpty) return null;
    return double.tryParse(text);
  }

  /// Percent input for the v3 Budget: prefer the legacy percent cell, fall
  /// back to deriving it from amount/income.
  static double percentOrDerived(
      double? percent, double? amount, double? income) {
    if (percent != null) return percent;
    if (amount != null && income != null && income > 0) {
      return amount / income * 100;
    }
    return 0;
  }

  /// Normalise a return/inflation rate to the v3 whole-percent convention
  /// (7 == 7%). The legacy compounding sheet was user-maintained, so rates
  /// appear in three styles: fraction (0.07), growth multiplier (1.07), or
  /// already whole percent (7).
  static double normalizePercent(double value) {
    if (value <= 0) return value;
    if (value <= 0.2) return value * 100; // 0.07 -> 7
    if (value > 1.0 && value <= 1.2) return (value - 1) * 100; // 1.07 -> 7
    return value; // 7, 2, 0.5 -> as typed
  }

  /// Fix the legacy year-parser quirk: "23'-24'" means the season ENDING in
  /// 2024, but `CompoundingPerformanceYear.fromRow` returns 2023 (its regex
  /// never matches the `'-` separator). Migration normalises to the end
  /// year; plain labels keep the model's parse.
  static int normalizeYear(String label, int fallback) {
    final match =
        RegExp(r"^(\d{2})'\s*-\s*(\d{2})'?$").firstMatch(label.trim());
    if (match != null) return 2000 + int.parse(match.group(2)!);
    return fallback;
  }

  // -------------------------------------------------------------------
  // Migration
  // -------------------------------------------------------------------

  Future<MigrationReport> migrate() async {
    try {
      final compatibility = await SheetsClient().compatibility();
      if (compatibility != SheetCompatibility.legacy) {
        return MigrationReport(
          success: false,
          error: compatibility == SheetCompatibility.current
              ? 'Active spreadsheet is already v2026.3 — nothing to migrate.'
              : 'Active spreadsheet is not a v2026.2 FinWise sheet.',
        );
      }
      final activeId = await SheetsClient().discoverSpreadsheetOrThrow();

      final client = await GoogleAuthService().getAuthenticatedClient();
      if (client == null) {
        return const MigrationReport(success: false, error: 'Not signed in.');
      }
      final api = sheets.SheetsApi(client);

      // ---- 1. Read everything from the old spreadsheet (read-only). ----
      // The legacy fetchers pick the newest-modified exact match, while
      // SheetsClient picks the oldest. Duplicate "FinWise" files (a known
      // artifact of an old OAuth scope) could therefore migrate the wrong
      // copy or leave a stale one active, so require exactly one.
      final driveApi = drive.DriveApi(client);
      final exactMatches = (await driveApi.files.list(
            q: "name = '$finalTitle' and "
                "mimeType='application/vnd.google-apps.spreadsheet' "
                'and trashed=false',
            spaces: 'drive',
            orderBy: 'modifiedTime desc',
            $fields: 'files(id, name, createdTime, modifiedTime)',
          ))
              .files ??
          [];
      if (exactMatches.isEmpty) {
        return const MigrationReport(
            success: false,
            error: 'No spreadsheet named exactly "FinWise" found in Drive.');
      }
      if (exactMatches.length > 1) {
        return MigrationReport(
          success: false,
          error: '${exactMatches.length} spreadsheets are named exactly '
              '"$finalTitle". Rename or trash the ones you don\'t use, then '
              'try again.',
          notes: [
            for (final file in exactMatches)
              'docs.google.com/spreadsheets/d/${file.id} '
                  '(modified ${file.modifiedTime})',
          ],
        );
      }
      final oldFile = exactMatches.first;
      if (oldFile.id != activeId) {
        return const MigrationReport(
          success: false,
          error: 'The spreadsheet the app found is not the one named exactly '
              '"FinWise". Check your Drive and try again.',
        );
      }
      final duplicateNotes = <String>[];

      // Leftovers from earlier attempts: the read-only Drive scope can't
      // trash files, so park them under a name discovery ignores.
      final orphans = (await driveApi.files.list(
            q: "name = '$workingTitle' and "
                "mimeType='application/vnd.google-apps.spreadsheet' "
                'and trashed=false',
            spaces: 'drive',
            $fields: 'files(id, name)',
          ))
              .files ??
          [];
      for (final orphan in orphans) {
        await _retry(() => _rename(api, orphan.id!, abandonedTitle));
      }
      if (orphans.isNotEmpty) {
        duplicateNotes.add('${orphans.length} leftover file(s) from earlier '
            'attempts renamed to "$abandonedTitle" — trash them in Drive '
            'when convenient.');
      }

      // The legacy fetchers each re-discover the spreadsheet (2+ reads per
      // call) and swallow errors into null. Pace them to stay under the
      // per-minute read quota, and ABORT on null — a quota error mistaken
      // for "no data" would migrate an empty table.
      Future<T> paced<T>(String what, Future<T?> Function() fetch) async {
        await Future.delayed(const Duration(milliseconds: 1500));
        final result = await fetch();
        if (result == null) {
          throw StateError('Reading $what from the legacy sheet failed — '
              'if this was the API quota (it resets every minute), wait a '
              'minute and re-run.');
        }
        return result;
      }

      // Direct, step-by-step read of the Networth table so a failure
      // reports exactly what the legacy file looks like.
      final netWorth = await _readLegacyNetWorth(oldFile.id!);
      final budgetRows = await _readLegacyBudget(oldFile.id!);
      final lifeExpenses =
          await paced('life expenses', _legacy.fetchLifeExpensesTable);
      final legacyLifeTotal = await _legacy.fetchActualLifeExpenses();
      final fixedExpenses =
          await paced('fixed expenses', _legacy.fetchFixedExpensesFromFinances);
      final goals = await paced('goals', _legacy.fetchGoals);
      final loans = await paced('loans', _legacy.fetchLoans);
      final portfolio =
          await paced('portfolio', _legacy.fetchPortfolioInvestments);
      final compPlan =
          await paced('compounding plan', _legacy.fetchCompoundingPlan);
      final compPerf = await paced(
          'compounding performance', _legacy.fetchCompoundingPerformance);

      // Loan rows in legacy Fixed Expenses were app-synced; v3 replaces
      // them with the cross-sheet formula row, so they must not migrate.
      final userFixed = Map.of(fixedExpenses)
        ..removeWhere((name, _) => name.startsWith('Loan: '));

      final notes = <String>[
        ...duplicateNotes,
        if (fixedExpenses.length != userFixed.length)
          '${fixedExpenses.length - userFixed.length} app-synced "Loan: …" '
              'fixed-expense row(s) dropped — the v3 sheet derives loan '
              'payments via formula.',
        if (portfolio.summary.totalInvested > 0)
          "v2026.2 had no per-investment 'Invested' amount (only the total: "
              '${portfolio.summary.totalInvested.toStringAsFixed(2)} €). It '
              'was apportioned by balance and seeded across prior months in '
              'the new Contributions ledger — adjust those rows if needed.',
      ];

      // ---- 2. Generate the fresh v3 template (hidden working title). ----
      final newId =
          await TemplateService().generateTemplate(title: workingTitle);
      final locations = await _retry(() => _resolveNamedRanges(api, newId));

      // ---- 3. Write the data into the new file's input columns. ----
      final writes = <String, List<List<Object?>>>{};
      _buildNetWorthWrites(writes, locations, netWorth, loans);
      _buildBudgetWrites(writes, locations, budgetRows);
      _markForUpgrade(writes, locations);
      _buildSpendingLogWrites(writes, locations, lifeExpenses);
      await _buildFixedExpensesWrites(api, newId, writes, locations, userFixed);
      _buildGoalsWrites(writes, locations, goals);
      _buildLoansWrites(writes, locations, loans);
      _buildPortfolioWrites(writes, locations, portfolio);
      _buildContributionsWrites(writes, locations, portfolio, netWorth.length);
      _buildProjectionWrites(writes, locations, compPlan, compPerf);

      await _retry(() => api.spreadsheets.values.batchUpdate(
            sheets.BatchUpdateValuesRequest(
              valueInputOption: 'USER_ENTERED',
              data: [
                for (final entry in writes.entries)
                  sheets.ValueRange(range: entry.key, values: entry.value),
              ],
            ),
            newId,
          ));

      // ---- 4. Verify before touching anything discoverable. ----
      final checks = await _verify(
        api: api,
        newId: newId,
        netWorth: netWorth,
        budgetRows: budgetRows,
        lifeExpenses: lifeExpenses,
        legacyLifeTotal: legacyLifeTotal,
        userFixed: userFixed,
        goals: goals,
        loans: loans,
        portfolio: portfolio,
        compPlan: compPlan,
        compPerf: compPerf,
      );

      final allPassed = checks.every((check) => check.passed);
      if (!allPassed) {
        notes.add('Old spreadsheet untouched; the app keeps using it. The '
            'new file stays as "$workingTitle" for inspection — delete it '
            'to roll back.');
        return MigrationReport(
          success: false,
          checks: checks,
          notes: notes,
          newSpreadsheetId: newId,
        );
      }

      // ---- 5. Green report: archive the old file, promote the new. ----
      await _retry(() => _rename(api, oldFile.id!, archiveTitle));
      try {
        await _retry(() => _rename(api, newId, finalTitle));
      } catch (_) {
        // Neither file would be discoverable now, and the next login would
        // generate an empty sheet — put the old name back.
        await _retry(() => _rename(api, oldFile.id!, finalTitle));
        rethrow;
      }
      SheetsClient().invalidate();

      notes.add('Old spreadsheet renamed to "$archiveTitle" (data intact). '
          'The app now uses the new v2026.3 sheet.');
      return MigrationReport(
        success: true,
        checks: checks,
        notes: notes,
        newSpreadsheetId: newId,
      );
    } catch (e) {
      debugPrint('MigrationService: $e');
      return MigrationReport(success: false, error: e.toString());
    }
  }

  // -------------------------------------------------------------------
  // Legacy reads
  // -------------------------------------------------------------------

  /// Networth table read with explicit failure detail at every step, so an
  /// aborted migration reports WHY instead of a bare "could not read".
  Future<List<NetworthData>> _readLegacyNetWorth(String spreadsheetId) async {
    final meta =
        await _legacy.getSpreadsheetMetadata(spreadsheetId: spreadsheetId);
    if (meta == null) {
      throw StateError(
          'Could not load metadata for the legacy spreadsheet ($spreadsheetId).');
    }
    final titles = [
      for (final sheet in meta.sheets ?? <sheets.Sheet>[])
        sheet.properties?.title ?? '?',
    ];
    if (titles.isEmpty) {
      throw StateError('Legacy spreadsheet has no sheets at all.');
    }
    final financesTitle = titles.firstWhere(
      (t) => t.toLowerCase() == LegacySchema.sheetFinances.toLowerCase(),
      orElse: () => titles.first,
    );

    final data = await _legacy.fetchSheetData(
      spreadsheetId: spreadsheetId,
      range: "'$financesTitle'!A:H",
    );
    if (data == null || data.isEmpty) {
      throw StateError('No data in "$financesTitle"!A:H. '
          'Sheets present: ${titles.join(', ')}.');
    }

    var headerIndex = -1;
    for (var i = 0; i < data.length; i++) {
      if (data[i].isNotEmpty &&
          data[i][0].toString().toLowerCase().contains('period')) {
        headerIndex = i;
        break;
      }
    }
    if (headerIndex == -1) {
      final sample = data
          .take(6)
          .map((row) => row.isEmpty ? '(empty)' : '"${row[0]}"')
          .join(', ');
      throw StateError('No "Period" header found in column A of '
          '"$financesTitle". Sheets present: ${titles.join(', ')}. '
          'First column-A cells: $sample.');
    }

    final rows = <NetworthData>[];
    for (var i = headerIndex + 1; i < data.length; i++) {
      if (rowIsEmpty(data[i])) break;
      rows.add(NetworthData.fromRow(data[i]));
    }
    if (rows.isEmpty) {
      throw StateError('Networth header found at row ${headerIndex + 1} of '
          '"$financesTitle" but there are no data rows below it.');
    }
    return rows;
  }

  /// All rows of the legacy Plan budget block (the legacy service only
  /// exposes the current month). Formatted read + string cleaning, exactly
  /// like the production parser.
  Future<List<_LegacyBudgetRow>> _readLegacyBudget(String spreadsheetId) async {
    const lastRow = LegacySchema.planFixedExpensesHeaderRow - 1;
    final data = await _legacy.fetchSheetData(
      spreadsheetId: spreadsheetId,
      range: '${LegacySchema.sheetPlan}!A1:Z$lastRow',
    );
    if (data == null || data.isEmpty) return [];

    int headerIndex = -1;
    for (var i = 0; i < data.length; i++) {
      if (data[i].isNotEmpty &&
          data[i][0].toString().toLowerCase().contains('period')) {
        headerIndex = i;
        break;
      }
    }
    if (headerIndex == -1) return [];

    final columnMap = <String, int>{};
    for (var j = 0; j < data[headerIndex].length; j++) {
      columnMap[data[headerIndex][j].toString().trim().toLowerCase()] = j;
    }
    double? value(List<dynamic> row, List<String> keys) {
      for (final key in keys) {
        final index = columnMap[key];
        if (index == null || index >= row.length) continue;
        final parsed = cleanNumber(row[index]);
        if (parsed != null) return parsed;
      }
      return null;
    }

    final rows = <_LegacyBudgetRow>[];
    for (var i = headerIndex + 1; i < data.length; i++) {
      final row = data[i];
      if (rowIsEmpty(row)) break;
      rows.add(_LegacyBudgetRow(
        period: row[0].toString().trim(),
        income: value(row, ['incomes:', 'incomes']),
        savingsPercent: value(row, ['savings %', 'savings%']),
        savings: value(row, ['savings:', 'savings']),
        investmentsPercent: value(row, ['investments %', 'investments%']),
        investments: value(row, ['investments:', 'investments']),
        expensesPercent: value(row, ['expenses %', 'expenses%']),
        expenses: value(row, ['expenses:', 'expenses']),
      ));
    }
    return rows;
  }

  // -------------------------------------------------------------------
  // Write builders (input columns only — formulas come from the template)
  // -------------------------------------------------------------------

  void _buildNetWorthWrites(
    Map<String, List<List<Object?>>> writes,
    Map<String, NamedRangeLocation> locations,
    List<NetworthData> netWorth,
    List<Loan> loans,
  ) {
    final loc = locations[SheetSchema.rangeNetWorthTable]!;
    final outstanding =
        loans.fold<double>(0, (sum, l) => sum + l.outstandingBalance);
    writes[loc.a1(
        row1: loc.firstDataRow1,
        row2: loc.firstDataRow1 + netWorth.length - 1,
        col1: 8,
        col2: 8)] = [
      for (var i = 0; i < netWorth.length; i++) [outstanding],
    ];
    writes[loc.a1(
        row1: loc.firstDataRow1,
        row2: loc.firstDataRow1 + netWorth.length - 1,
        col1: 0,
        col2: 6)] = [
      for (final month in netWorth)
        [
          month.period,
          month.incomes,
          month.savings,
          month.portfolio,
          month.assets,
          month.expenses,
          month.life,
        ],
    ];
  }

  void _buildBudgetWrites(
    Map<String, List<List<Object?>>> writes,
    Map<String, NamedRangeLocation> locations,
    List<_LegacyBudgetRow> budgetRows,
  ) {
    final loc = locations[SheetSchema.rangeBudgetTable]!;
    if (budgetRows.isEmpty) {
      // Clear the template's starter row.
      final row = loc.firstDataRow1;
      writes[loc.a1(row1: row, row2: row, col1: 0, col2: 2)] = [
        ['', '', ''],
      ];
      for (final col in const [4, 6]) {
        writes[loc.a1(row1: row, row2: row, col1: col, col2: col)] = [
          [''],
        ];
      }
      return;
    }
    final last = loc.firstDataRow1 + budgetRows.length - 1;

    writes[loc.a1(row1: loc.firstDataRow1, row2: last, col1: 0, col2: 2)] = [
      for (final row in budgetRows)
        [
          row.period,
          row.income ?? 0,
          percentOrDerived(row.savingsPercent, row.savings, row.income),
        ],
    ];
    writes[loc.a1(row1: loc.firstDataRow1, row2: last, col1: 4, col2: 4)] = [
      for (final row in budgetRows)
        [
          percentOrDerived(row.investmentsPercent, row.investments, row.income),
        ],
    ];
    writes[loc.a1(row1: loc.firstDataRow1, row2: last, col1: 6, col2: 6)] = [
      for (final row in budgetRows)
        [percentOrDerived(row.expensesPercent, row.expenses, row.income)],
    ];
  }

  /// Migrated months are plain values. An older template version makes the
  /// app offer the in-place upgrade, which turns the last one into the live
  /// open month.
  void _markForUpgrade(
    Map<String, List<List<Object?>>> writes,
    Map<String, NamedRangeLocation> locations,
  ) {
    final loc = locations[SheetSchema.rangeAppSyncState]!;
    final row = loc.firstDataRow1 + 1; // SchemaVersion, then TemplateVersion
    writes[loc.a1(row1: row, row2: row, col1: 0, col2: 1)] = [
      ['TemplateVersion', '2026.5.1'],
    ];
  }

  void _buildSpendingLogWrites(
    Map<String, List<List<Object?>>> writes,
    Map<String, NamedRangeLocation> locations,
    List<Map<String, dynamic>> lifeExpenses,
  ) {
    if (lifeExpenses.isEmpty) return;
    final loc = locations[SheetSchema.rangeSpendingLogTable]!;
    writes[loc.a1(
        row1: loc.firstDataRow1,
        row2: loc.firstDataRow1 + lifeExpenses.length - 1,
        col1: 0,
        col2: 3)] = [
      for (final expense in lifeExpenses)
        [
          dateOut(asDate(expense['lastUpdated']) ?? DateTime.now()),
          expense['name'].toString(),
          'Migrated from v2026.2',
          (expense['amount'] as num).toDouble(),
        ],
    ];
  }

  /// User rows go in first, the template's "(auto)" formula rows are kept
  /// (re-emitted as formula text below them), the rest is blank-padded.
  Future<void> _buildFixedExpensesWrites(
    sheets.SheetsApi api,
    String newId,
    Map<String, List<List<Object?>>> writes,
    Map<String, NamedRangeLocation> locations,
    Map<String, double> userFixed,
  ) async {
    final loc = locations[SheetSchema.rangeFixedExpensesTable]!;
    final existing = await _retry(() => api.spreadsheets.values.get(
          newId,
          SheetSchema.rangeFixedExpensesTable,
          valueRenderOption: 'FORMULA',
        ));

    // Auto rows keep their amount formula + note (col C); legacy user rows
    // have no description, so column C is left blank.
    final autoRows = <List<Object?>>[];
    for (final row in (existing.values ?? []).skip(1)) {
      if (rowIsEmpty(row)) continue;
      final amount = asText(cellAt(row, 1));
      if (amount.startsWith('=')) {
        autoRows.add([asText(row[0]), amount, asText(cellAt(row, 2))]);
      }
    }

    final data = <List<Object?>>[
      for (final entry in userFixed.entries) [entry.key, entry.value, ''],
      ...autoRows,
    ];
    while (data.length < loc.dataRowCount) {
      data.add(['', '', '']);
    }
    writes[loc.a1(
        row1: loc.firstDataRow1,
        row2: loc.firstDataRow1 + data.length - 1,
        col1: 0,
        col2: 2)] = data;
  }

  /// Seed the Contributions ledger from the legacy portfolio: each holding's
  /// cost basis (the portfolio-wide Total Invested apportioned by balance, or
  /// the balance itself when no invested total exists) spread evenly across
  /// the prior tracked months. This gives Portfolio Invested/Units a starting
  /// point (they're SUMIF over this ledger in v2026.3) without inflating the
  /// current-month "invested this month" indicator.
  void _buildContributionsWrites(
    Map<String, List<List<Object?>>> writes,
    Map<String, NamedRangeLocation> locations,
    PortfolioData? portfolio,
    int trackedMonths,
  ) {
    final investments = portfolio?.investments ?? [];
    if (investments.isEmpty) return;
    final loc = locations[SheetSchema.rangeContributionsTable];
    if (loc == null) return;

    final totalBalance = investments.fold<double>(0, (s, i) => s + i.balance);
    final totalInvested = portfolio?.summary.totalInvested ?? 0;

    // Spread over prior whole months (ending last month), bounded so the seed
    // never overflows the ledger's row capacity.
    final capByRows = (loc.dataRowCount ~/ investments.length);
    var months = trackedMonths;
    if (months < 1) months = 1;
    if (months > 24) months = 24;
    if (capByRows >= 1 && months > capByRows) months = capByRows;

    final now = DateTime.now();
    final rows = <List<Object?>>[];
    for (final inv in investments) {
      final basis = (totalInvested > 0 && totalBalance > 0)
          ? totalInvested * (inv.balance / totalBalance)
          : inv.balance;
      if (basis <= 0) continue;
      final perMonth = basis / months;
      for (var k = 0; k < months; k++) {
        // k=0 → last month, going further back; current month stays empty.
        final d = DateTime(now.year, now.month - 1 - k, 1);
        // Legacy holdings have no units/price/commission — Amount only.
        rows.add([dateOut(d), inv.name, perMonth, 0, 0, 0]);
      }
    }
    if (rows.isEmpty) return;

    writes[loc.a1(
        row1: loc.firstDataRow1,
        row2: loc.firstDataRow1 + rows.length - 1,
        col1: 0,
        col2: 5)] = rows;
  }

  void _buildGoalsWrites(
    Map<String, List<List<Object?>>> writes,
    Map<String, NamedRangeLocation> locations,
    List<Goal> goals,
  ) {
    if (goals.isEmpty) return;
    final loc = locations[SheetSchema.rangeGoalsTable]!;
    final last = loc.firstDataRow1 + goals.length - 1;
    writes[loc.a1(row1: loc.firstDataRow1, row2: last, col1: 0, col2: 2)] = [
      for (final goal in goals)
        [
          goal.name,
          goal.targetAmount,
          goal.deadline != null ? dateOut(goal.deadline!) : '',
        ],
    ];
    writes[loc.a1(row1: loc.firstDataRow1, row2: last, col1: 5, col2: 5)] = [
      for (final goal in goals) [goal.currentAmount],
    ];
  }

  void _buildLoansWrites(
    Map<String, List<List<Object?>>> writes,
    Map<String, NamedRangeLocation> locations,
    List<Loan> loans,
  ) {
    if (loans.isEmpty) return;
    final loc = locations[SheetSchema.rangeLoansTable]!;
    final last = loc.firstDataRow1 + loans.length - 1;
    writes[loc.a1(row1: loc.firstDataRow1, row2: last, col1: 0, col2: 3)] = [
      for (final loan in loans)
        [
          loan.name,
          loan.principalAmount,
          loan.interestRate,
          loan.targetDate != null ? dateOut(loan.targetDate!) : '',
        ],
    ];
    writes[loc.a1(row1: loc.firstDataRow1, row2: last, col1: 5, col2: 5)] = [
      for (final loan in loans) [loan.totalPaymentsMade],
    ];
  }

  void _buildPortfolioWrites(
    Map<String, List<List<Object?>>> writes,
    Map<String, NamedRangeLocation> locations,
    PortfolioData? portfolio,
  ) {
    final investments = portfolio?.investments ?? [];
    if (investments.isEmpty) return;
    final loc = locations[SheetSchema.rangePortfolioTable]!;
    final last = loc.firstDataRow1 + investments.length - 1;
    writes[loc.a1(row1: loc.firstDataRow1, row2: last, col1: 0, col2: 0)] = [
      for (final inv in investments) [inv.name],
    ];
    // Legacy investments have no ticker; a typed balance replaces the
    // seeded Units*Price formula by design.
    writes[loc.a1(row1: loc.firstDataRow1, row2: last, col1: 4, col2: 4)] = [
      for (final inv in investments) [inv.balance],
    ];
  }

  void _buildProjectionWrites(
    Map<String, List<List<Object?>>> writes,
    Map<String, NamedRangeLocation> locations,
    List<CompoundingPlanYear> plan,
    List<CompoundingPerformanceYear> performance,
  ) {
    if (plan.isEmpty && performance.isEmpty) return;
    final loc = locations[SheetSchema.rangeProjectionTable]!;

    final actualsByYear = {
      for (final year in performance)
        normalizeYear(year.yearLabel, year.calendarYear): year,
    };
    final planYears = plan.map((p) => p.calendarYear).toSet();
    final extraActuals = actualsByYear.keys
        .where((year) => !planYears.contains(year))
        .toList()
      ..sort();

    final shared = <List<Object?>>[]; // A..D: year, age, note, plan monthly
    final planPct = <List<Object?>>[]; // F..G: return %, inflation %
    final actuals = <List<Object?>>[]; // K..N

    for (final p in plan) {
      shared
          .add([p.calendarYear, p.age, p.jobDescription, p.monthlyInvestment]);
      planPct.add([
        normalizePercent(p.annualInterestRate),
        normalizePercent(p.inflationRate),
      ]);
      final actual = actualsByYear[p.calendarYear];
      actuals.add(actual == null
          ? ['', '', '', '']
          : [
              actual.annualInvestment,
              normalizePercent(actual.annualInterestRate),
              actual.totalInvested,
              actual.totalPrincipalAmount,
            ]);
    }
    for (final year in extraActuals) {
      final actual = actualsByYear[year]!;
      shared.add([year, actual.age, actual.jobDescription, '']);
      planPct.add(['', '']);
      actuals.add([
        actual.annualInvestment,
        normalizePercent(actual.annualInterestRate),
        actual.totalInvested,
        actual.totalPrincipalAmount,
      ]);
    }

    final last = loc.firstDataRow1 + shared.length - 1;
    writes[loc.a1(row1: loc.firstDataRow1, row2: last, col1: 0, col2: 3)] =
        shared;
    writes[loc.a1(row1: loc.firstDataRow1, row2: last, col1: 5, col2: 6)] =
        planPct;
    writes[loc.a1(row1: loc.firstDataRow1, row2: last, col1: 10, col2: 13)] =
        actuals;
  }

  // -------------------------------------------------------------------
  // Verification
  // -------------------------------------------------------------------

  Future<List<MigrationCheck>> _verify({
    required sheets.SheetsApi api,
    required String newId,
    required List<NetworthData> netWorth,
    required List<_LegacyBudgetRow> budgetRows,
    required List<Map<String, dynamic>> lifeExpenses,
    required double? legacyLifeTotal,
    required Map<String, double> userFixed,
    required List<Goal> goals,
    required List<Loan> loans,
    required PortfolioData? portfolio,
    required List<CompoundingPlanYear> compPlan,
    required List<CompoundingPerformanceYear> compPerf,
  }) async {
    // One batched read for all verification ranges (quota-friendly).
    const verifyRanges = [
      SheetSchema.rangeNetWorthTable,
      SheetSchema.rangeBudgetTable,
      SheetSchema.rangeSpendingLogTable,
      SheetSchema.rangeFixedExpensesTable,
      SheetSchema.rangeGoalsTable,
      SheetSchema.rangeLoansTable,
      SheetSchema.rangePortfolioTable,
      SheetSchema.rangeProjectionTable,
    ];
    final batch = await _retry(() => api.spreadsheets.values.batchGet(
          newId,
          ranges: verifyRanges,
          valueRenderOption: 'UNFORMATTED_VALUE',
          dateTimeRenderOption: 'SERIAL_NUMBER',
        ));
    final byRange = <String, List<List<dynamic>>>{
      for (var i = 0; i < verifyRanges.length; i++)
        verifyRanges[i]: batch.valueRanges?[i].values ?? [],
    };
    Future<List<List<dynamic>>> read(String range) async => byRange[range]!;

    List<List<dynamic>> dataRows(List<List<dynamic>> rows) =>
        rows.skip(1).where((row) => !rowIsEmpty(row)).toList();
    double sum(Iterable<double> values) =>
        values.fold(0.0, (total, v) => total + v);
    bool close(double a, double b) => (a - b).abs() <= _tolerance;

    final checks = <MigrationCheck>[];
    void check(String name, bool passed, String detail) =>
        checks.add(MigrationCheck(name, passed, detail));

    // Net worth: row count, per-column sums, recomputed total.
    final nwRows = dataRows(await read(SheetSchema.rangeNetWorthTable));
    check('Net Worth rows', nwRows.length == netWorth.length,
        '${nwRows.length}/${netWorth.length}');
    final colNames = ['Income', 'Savings', 'Portfolio', 'Assets'];
    final legacyCols = [
      sum(netWorth.map((m) => m.incomes)),
      sum(netWorth.map((m) => m.savings)),
      sum(netWorth.map((m) => m.portfolio)),
      sum(netWorth.map((m) => m.assets)),
    ];
    for (var c = 0; c < colNames.length; c++) {
      final migrated =
          sum(nwRows.map((row) => asDouble(cellAt(row, c + 1)) ?? 0));
      check('Net Worth ${colNames[c]} total', close(migrated, legacyCols[c]),
          '${migrated.toStringAsFixed(2)} vs ${legacyCols[c].toStringAsFixed(2)}');
    }
    // Compare the new formula column against the RECOMPUTED components.
    // The legacy stored Net Worth cells can disagree with their own row
    // (manual edits in the old sheet) — that's a legacy inconsistency to
    // surface as info, not a migration failure.
    // v2026.3 Net Worth = Savings+Portfolio+Assets − Loans, and the migration
    // writes the same current loans total to every month, so the expected
    // sum is the component sum minus loans×(row count).
    final newNetWorthSum =
        sum(nwRows.map((row) => asDouble(cellAt(row, 7)) ?? 0));
    final componentsSum =
        sum(netWorth.map((m) => m.savings + m.portfolio + m.assets));
    final loansTotal = sum(loans.map((l) => l.outstandingBalance));
    final expectedNetWorth = componentsSum - loansTotal * nwRows.length;
    check(
        'Net Worth formula total',
        close(newNetWorthSum, expectedNetWorth),
        '${newNetWorthSum.toStringAsFixed(2)} vs '
            '${expectedNetWorth.toStringAsFixed(2)} '
            '(savings+portfolio+assets − loans)');
    final selfInconsistent = [
      for (final m in netWorth)
        if ((m.networth - (m.savings + m.portfolio + m.assets)).abs() >
            _tolerance)
          '${m.period} (stored ${m.networth.toStringAsFixed(2)}, components '
              'sum to '
              '${(m.savings + m.portfolio + m.assets).toStringAsFixed(2)})',
    ];
    if (selfInconsistent.isNotEmpty) {
      check(
          'Legacy Net Worth self-consistency',
          true,
          "info: the OLD sheet's stored Net Worth differs from its own "
              'Savings+Portfolio+Assets in ${selfInconsistent.length} month(s); '
              'the v3 sheet recomputes these correctly: '
              '${selfInconsistent.join('; ')}');
    }

    // Budget.
    final budgetData = dataRows(await read(SheetSchema.rangeBudgetTable));
    check('Budget rows', budgetData.length == budgetRows.length,
        '${budgetData.length}/${budgetRows.length}');

    // Spending log.
    final logRows = dataRows(await read(SheetSchema.rangeSpendingLogTable));
    final logSum = sum(logRows.map((row) => asDouble(cellAt(row, 3)) ?? 0));
    final sourceSum =
        sum(lifeExpenses.map((e) => (e['amount'] as num).toDouble()));
    check('Spending Log rows', logRows.length == lifeExpenses.length,
        '${logRows.length}/${lifeExpenses.length}');
    check('Spending Log total', close(logSum, sourceSum),
        '${logSum.toStringAsFixed(2)} vs ${sourceSum.toStringAsFixed(2)}');
    if (legacyLifeTotal != null && !close(sourceSum, legacyLifeTotal)) {
      check(
          'Spending Log vs legacy L2 cell',
          true,
          'info: legacy total cell showed '
              '${legacyLifeTotal.toStringAsFixed(2)} but its rows sum to '
              '${sourceSum.toStringAsFixed(2)} (rows migrated as-is)');
    }

    // Fixed expenses: the migrated user rows, autos excluded.
    final fixedRows = dataRows(await read(SheetSchema.rangeFixedExpensesTable))
        .where((row) => userFixed.containsKey(asText(row[0])))
        .toList();
    final fixedSum = sum(fixedRows.map((row) => asDouble(cellAt(row, 1)) ?? 0));
    check('Fixed Expenses rows', fixedRows.length == userFixed.length,
        '${fixedRows.length}/${userFixed.length}');
    check(
        'Fixed Expenses total',
        close(fixedSum, sum(userFixed.values)),
        '${fixedSum.toStringAsFixed(2)} vs '
            '${sum(userFixed.values).toStringAsFixed(2)}');

    // Goals / loans.
    final goalRows = dataRows(await read(SheetSchema.rangeGoalsTable));
    check('Goals rows', goalRows.length == goals.length,
        '${goalRows.length}/${goals.length}');
    final goalTargets =
        sum(goalRows.map((row) => asDouble(cellAt(row, 1)) ?? 0));
    check(
        'Goals target total',
        close(goalTargets, sum(goals.map((g) => g.targetAmount))),
        goalTargets.toStringAsFixed(2));

    final loanRows = dataRows(await read(SheetSchema.rangeLoansTable));
    check('Loans rows', loanRows.length == loans.length,
        '${loanRows.length}/${loans.length}');
    final loanPrincipals =
        sum(loanRows.map((row) => asDouble(cellAt(row, 1)) ?? 0));
    check(
        'Loans principal total',
        close(loanPrincipals, sum(loans.map((l) => l.principalAmount))),
        loanPrincipals.toStringAsFixed(2));

    // Portfolio.
    final investments = portfolio?.investments ?? [];
    final portfolioRows = dataRows(await read(SheetSchema.rangePortfolioTable));
    final balances =
        sum(portfolioRows.map((row) => asDouble(cellAt(row, 4)) ?? 0));
    check('Portfolio rows', portfolioRows.length == investments.length,
        '${portfolioRows.length}/${investments.length}');
    check(
        'Portfolio balance total',
        close(balances, sum(investments.map((i) => i.balance))),
        balances.toStringAsFixed(2));

    // Projection.
    final projectionRows =
        dataRows(await read(SheetSchema.rangeProjectionTable));
    final expectedYears = {
      ...compPlan.map((p) => p.calendarYear),
      ...compPerf.map((p) => normalizeYear(p.yearLabel, p.calendarYear)),
    };
    check('Projection rows', projectionRows.length == expectedYears.length,
        '${projectionRows.length}/${expectedYears.length}');
    final actualRows =
        projectionRows.where((row) => !isBlank(cellAt(row, 13))).length;
    check('Projection actual years', actualRows == compPerf.length,
        '$actualRows/${compPerf.length}');

    return checks;
  }

  // -------------------------------------------------------------------
  // Plumbing
  // -------------------------------------------------------------------

  Future<Map<String, NamedRangeLocation>> _resolveNamedRanges(
      sheets.SheetsApi api, String spreadsheetId) async {
    final meta = await api.spreadsheets.get(
      spreadsheetId,
      $fields: 'sheets.properties(sheetId,title),namedRanges(name,range)',
    );
    final titles = <int, String>{
      for (final sheet in meta.sheets ?? <sheets.Sheet>[])
        if (sheet.properties?.sheetId != null)
          sheet.properties!.sheetId!: sheet.properties!.title ?? '',
    };
    return {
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
  }

  /// Rename via the Sheets API — works with the `spreadsheets` scope (our
  /// Drive scopes can't modify a file the app didn't create).
  Future<void> _rename(
      sheets.SheetsApi api, String spreadsheetId, String title) async {
    await api.spreadsheets.batchUpdate(
      sheets.BatchUpdateSpreadsheetRequest(requests: [
        sheets.Request(
          updateSpreadsheetProperties:
              sheets.UpdateSpreadsheetPropertiesRequest(
            properties: sheets.SpreadsheetProperties(title: title),
            fields: 'title',
          ),
        ),
      ]),
      spreadsheetId,
    );
  }
}

/// One month of the legacy Plan budget block.
class _LegacyBudgetRow {
  final String period;
  final double? income;
  final double? savingsPercent;
  final double? savings;
  final double? investmentsPercent;
  final double? investments;
  final double? expensesPercent;
  final double? expenses;

  const _LegacyBudgetRow({
    required this.period,
    this.income,
    this.savingsPercent,
    this.savings,
    this.investmentsPercent,
    this.investments,
    this.expensesPercent,
    this.expenses,
  });
}
