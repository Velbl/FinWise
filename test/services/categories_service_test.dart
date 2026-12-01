import 'package:fin_wise/services/domain/categories_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const existing = ['Food', 'Fun'];

  test('accepts a new name', () {
    expect(checkCategoryName(' Pets ', existing), isNull);
    expect(checkCategoryName('Kućni ljubimci', existing), isNull);
  });

  test('refuses duplicates regardless of case and spaces', () {
    expect(checkCategoryName(' food ', existing), CategoryProblem.duplicate);
  });

  test('a rename may change only the case', () {
    expect(checkCategoryName('FOOD', existing, renaming: 'Food'), isNull);
    expect(checkCategoryName('fun', existing, renaming: 'Food'),
        CategoryProblem.duplicate);
  });

  test('refuses names the sheet would misread', () {
    for (final name in ['=A1', '+x', '-x', '@x', "'x", 'a*', 'a?', '<>']) {
      expect(checkCategoryName(name, existing), CategoryProblem.invalid,
          reason: name);
    }
    expect(checkCategoryName('Loan payments (auto)', existing),
        CategoryProblem.invalid);
    expect(checkCategoryName('x' * 41, existing), CategoryProblem.invalid);
    expect(checkCategoryName('  ', existing), CategoryProblem.empty);
  });

  test('finds every row of a category', () {
    final rows = [
      [1, 'Food', '', 5],
      <dynamic>[],
      [2, 'food ', '', 6],
      [3, 'Food court', '', 7],
    ];
    expect(rowsWithCategory(rows, 1, 'Food'), [0, 2]);
  });
}
