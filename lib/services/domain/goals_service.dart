import '../../models/goal.dart';
import '../sheet_schema.dart';
import '../sheets_client.dart';
import 'sheet_values.dart';

/// v2026.3 Goals sheet access (named range `Goals_Table`).
///
/// Input columns: A Name, B Target Amount, C Target Date, F Saved So Far.
/// D/E/G/H are seeded formulas (months left, monthly saving needed,
/// remaining, progress %) — read, never written. Because every input column
/// is represented on the [Goal] model, updates can safely rewrite the whole
/// input surface (with blank padding so removed goals disappear).
class GoalsService {
  static final GoalsService _instance = GoalsService._internal();
  factory GoalsService() => _instance;
  GoalsService._internal();

  final SheetsClient _client = SheetsClient();

  Future<List<Goal>?> fetchGoals() async {
    final rows = await _client.read(
      SheetSchema.rangeGoalsTable,
      unformatted: true,
    );
    if (rows == null || rows.isEmpty) return null;

    final goals = <Goal>[];
    var index = 0;
    for (final row in rows.skip(1)) {
      if (rowIsEmpty(row)) break;
      index++;
      final name = asText(row[0]);
      goals.add(Goal(
        id: '${name}_$index',
        name: name,
        targetAmount: asDouble(cellAt(row, 1)) ?? 0.0,
        deadline: asDate(cellAt(row, 2)),
        monthsLeft: asInt(cellAt(row, 3)),
        monthlyAmount: asDouble(cellAt(row, 4)) ?? 0.0,
        currentAmount: asDouble(cellAt(row, 5)) ?? 0.0,
        remainingFromExcel: asDouble(cellAt(row, 6)),
        completedPercentage: asDouble(cellAt(row, 7)),
      ));
    }
    return goals;
  }

  Future<bool> updateGoals(List<Goal> goals) async {
    final loc = await _client.namedRange(SheetSchema.rangeGoalsTable);
    if (loc == null) return false;

    final nameBlock = <List<Object?>>[
      for (final goal in goals)
        [
          goal.name,
          goal.targetAmount,
          goal.deadline != null ? dateOut(goal.deadline!) : '',
        ],
    ];
    final savedBlock = <List<Object?>>[
      for (final goal in goals) [goal.currentAmount],
    ];
    while (nameBlock.length < loc.dataRowCount) {
      nameBlock.add(['', '', '']);
      savedBlock.add(['']);
    }

    final lastRow = loc.firstDataRow1 + nameBlock.length - 1;
    return _client.writeBatch({
      loc.a1(row1: loc.firstDataRow1, row2: lastRow, col1: 0, col2: 2):
          nameBlock,
      loc.a1(row1: loc.firstDataRow1, row2: lastRow, col1: 5, col2: 5):
          savedBlock,
    });
  }

  Future<bool> addGoal(Goal goal) async {
    final goals = await fetchGoals();
    if (goals == null) return false;
    return updateGoals([...goals, goal]);
  }

  Future<bool> deleteGoal(Goal goal) async {
    final goals = await fetchGoals();
    if (goals == null) return false;
    goals.removeWhere(
        (existing) => existing.id == goal.id || existing.name == goal.name);
    return updateGoals(goals);
  }
}
