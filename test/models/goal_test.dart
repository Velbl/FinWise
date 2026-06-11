import 'package:flutter_test/flutter_test.dart';

import 'package:fin_wise/models/goal.dart';

void main() {
  Goal makeGoal({
    double targetAmount = 1000,
    double currentAmount = 250,
    int? monthsLeft,
    double? completedPercentage,
    double? remainingFromExcel,
    DateTime? deadline,
  }) {
    return Goal(
      id: 'g1',
      name: 'Test goal',
      targetAmount: targetAmount,
      currentAmount: currentAmount,
      monthlyAmount: 100,
      deadline: deadline,
      monthsLeft: monthsLeft,
      completedPercentage: completedPercentage,
      remainingFromExcel: remainingFromExcel,
    );
  }

  group('Goal derived values', () {
    test('prefers sheet-computed values when present', () {
      final goal = makeGoal(
        completedPercentage: 40,
        remainingFromExcel: 600,
        monthsLeft: 7,
      );

      expect(goal.progress, 0.4);
      expect(goal.progressPercentage, 40);
      expect(goal.remainingAmount, 600);
      expect(goal.monthsUntilTarget, 7);
    });

    test('falls back to local calculation without sheet values', () {
      final goal = makeGoal(targetAmount: 1000, currentAmount: 250);

      expect(goal.progress, 0.25);
      expect(goal.progressPercentage, 25);
      expect(goal.remainingAmount, 750);
    });

    test('clamps progress to [0,1] and remaining to >= 0', () {
      final overfunded = makeGoal(targetAmount: 1000, currentAmount: 1500);

      expect(overfunded.progress, 1.0);
      expect(overfunded.remainingAmount, 0);
    });

    test('handles zero target without dividing by zero', () {
      final goal = makeGoal(targetAmount: 0, currentAmount: 0);

      expect(goal.progress, 0);
      expect(goal.progressPercentage, 0);
    });

    test('months until target is 0 for past or missing deadlines', () {
      expect(makeGoal().monthsUntilTarget, 0);
      expect(
        makeGoal(deadline: DateTime(2020, 1, 1)).monthsUntilTarget,
        0,
      );
    });

    test('round-trips through toMap/fromMap', () {
      final goal = makeGoal(
        completedPercentage: 40,
        deadline: DateTime(2027, 3, 1),
      );
      final copy = Goal.fromMap(goal.toMap());

      expect(copy.name, goal.name);
      expect(copy.targetAmount, goal.targetAmount);
      expect(copy.deadline, goal.deadline);
      expect(copy.completedPercentage, goal.completedPercentage);
    });
  });
}
