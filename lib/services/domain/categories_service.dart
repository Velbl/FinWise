import '../sheet_schema.dart';
import '../sheets_client.dart';
import 'sheet_values.dart';

enum CategoryKind { spending, fixed }

/// Why a category change was refused.
enum CategoryProblem { empty, invalid, duplicate, full, missing, failed }

/// Where a category is used: spending entries, or the fixed-expense row.
class CategoryUsage {
  final int rows;
  final double amount;
  const CategoryUsage(this.rows, this.amount);
}

/// "(auto)" rows are formulas owned by the sheet.
bool isAutoCategory(String name) => name.trim().endsWith('(auto)');

bool sameCategory(String a, String b) =>
    a.trim().toLowerCase() == b.trim().toLowerCase();

/// Checks a new or renamed category. [renaming] is the old name.
CategoryProblem? checkCategoryName(
  String name,
  List<String> existing, {
  String? renaming,
}) {
  final text = name.trim();
  if (text.isEmpty) return CategoryProblem.empty;
  // Leading formula characters would be evaluated by Sheets; * ? ~ are
  // wildcards in the SUMIFS totals; "(auto)" is reserved.
  if (text.length > 40 ||
      RegExp(r"^[=+\-@']|[*?~<>]").hasMatch(text) ||
      isAutoCategory(text)) {
    return CategoryProblem.invalid;
  }
  for (final other in existing) {
    if (renaming != null && sameCategory(other, renaming)) continue;
    if (sameCategory(other, text)) return CategoryProblem.duplicate;
  }
  return null;
}

/// Positions of the rows whose [column] holds [name].
List<int> rowsWithCategory(List<List<dynamic>> rows, int column, String name) =>
    [
      for (var i = 0; i < rows.length; i++)
        if (sameCategory(asText(cellAt(rows[i], column)), name)) i,
    ];

/// Category lists on Settings, kept in step with the rows that use them.
class CategoriesService {
  static final CategoriesService _instance = CategoriesService._internal();
  factory CategoriesService() => _instance;
  CategoriesService._internal();

  final SheetsClient _client = SheetsClient();

  String _listRange(CategoryKind kind) => kind == CategoryKind.spending
      ? SheetSchema.rangeSettingsExpenseCategories
      : SheetSchema.rangeSettingsFixedCategories;

  String _tableRange(CategoryKind kind) => kind == CategoryKind.spending
      ? SheetSchema.rangeSpendingLogTable
      : SheetSchema.rangeFixedExpensesTable;

  /// Table column holding the category.
  int _column(CategoryKind kind) => kind == CategoryKind.spending ? 1 : 0;

  Future<List<List<dynamic>>?> _rows(CategoryKind kind) async {
    final rows = await _client.read(_tableRange(kind), unformatted: true);
    if (rows == null || rows.isEmpty) return null;
    return rows.skip(1).toList();
  }

  /// The Settings list; null when it can't be read. The header above the list
  /// is read too, so an empty list isn't mistaken for a failed read.
  Future<List<String>?> _list(CategoryKind kind) async {
    final loc = await _client.namedRange(_listRange(kind));
    if (loc == null) return null;
    final rows = await _client.read(loc.a1(
      row1: loc.startRow, // 1-based row above the list
      row2: loc.endRow,
      col1: 0,
      col2: 0,
    ));
    if (rows == null || rows.isEmpty) return null;
    return [
      for (final row in rows.skip(1))
        if (!rowIsEmpty(row)) asText(row[0]),
    ];
  }

  /// Categories of [kind]. Fixed ones include names that exist only as rows.
  Future<List<String>?> fetch(CategoryKind kind) async {
    final list = await _list(kind);
    if (list == null || kind == CategoryKind.spending) return list;
    final rows = await _rows(kind);
    if (rows == null) return null;
    final result = [...list];
    for (final row in rows) {
      if (rowIsEmpty(row)) continue;
      final name = asText(row[0]);
      if (isAutoCategory(name)) continue;
      if (!result.any((other) => sameCategory(other, name))) result.add(name);
    }
    return result;
  }

  Future<CategoryUsage?> usage(CategoryKind kind, String name) async {
    final rows = await _rows(kind);
    if (rows == null) return null;
    final used = rowsWithCategory(rows, _column(kind), name);
    final amountColumn = kind == CategoryKind.spending ? 3 : 1;
    return CategoryUsage(
      used.length,
      used.fold(
          0, (sum, i) => sum + (asDouble(cellAt(rows[i], amountColumn)) ?? 0)),
    );
  }

  Future<CategoryProblem?> add(CategoryKind kind, String name) async {
    final all = await fetch(kind);
    if (all == null) return CategoryProblem.failed;
    final problem = checkCategoryName(name, all);
    if (problem != null) return problem;
    return _save(kind, [...all, name.trim()]);
  }

  Future<CategoryProblem?> rename(
      CategoryKind kind, String from, String to) async {
    final all = await fetch(kind);
    if (all == null) return CategoryProblem.failed;
    if (!all.any((c) => sameCategory(c, from))) return CategoryProblem.missing;
    final problem = checkCategoryName(to, all, renaming: from);
    if (problem != null) return problem;
    return _save(
      kind,
      [for (final c in all) sameCategory(c, from) ? to.trim() : c],
      from: from,
      replacement: [to.trim()],
    );
  }

  /// Removes a category. Spending entries move to [moveTo], or keep their old
  /// name when it is null; a fixed-expense row is cleared.
  Future<CategoryProblem?> delete(
    CategoryKind kind,
    String name, {
    String? moveTo,
  }) async {
    final all = await fetch(kind);
    if (all == null) return CategoryProblem.failed;
    if (!all.any((c) => sameCategory(c, name))) return CategoryProblem.missing;
    return _save(
      kind,
      all.where((c) => !sameCategory(c, name)).toList(),
      from: name,
      replacement: kind == CategoryKind.fixed
          ? const ['', '', '']
          : (moveTo == null ? null : [moveTo]),
    );
  }

  /// Writes the list and, in the same request, the rows that used [from].
  /// [replacement] starts at the category column.
  Future<CategoryProblem?> _save(
    CategoryKind kind,
    List<String> categories, {
    String? from,
    List<String>? replacement,
  }) async {
    final list = await _client.namedRange(_listRange(kind));
    final table = await _client.namedRange(_tableRange(kind));
    if (list == null || table == null) return CategoryProblem.failed;
    final capacity = list.endRow - list.startRow;
    if (categories.length > capacity) return CategoryProblem.full;

    final writes = <String, List<List<Object?>>>{
      _listRange(kind): [
        for (var i = 0; i < capacity; i++)
          [i < categories.length ? categories[i] : ''],
      ],
    };
    if (from != null && replacement != null) {
      final rows = await _rows(kind);
      if (rows == null) return CategoryProblem.failed;
      final column = _column(kind);
      for (final i in rowsWithCategory(rows, column, from)) {
        final row = table.firstDataRow1 + i;
        writes[table.a1(
          row1: row,
          row2: row,
          col1: column,
          col2: column + replacement.length - 1,
        )] = [replacement];
      }
    }
    return await _client.writeBatch(writes) ? null : CategoryProblem.failed;
  }
}
