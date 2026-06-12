import 'package:fin_wise/services/migration_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MigrationService.cleanNumber', () {
    test('parses formatted legacy values', () {
      expect(MigrationService.cleanNumber('1,234.56 €'), 1234.56);
      expect(MigrationService.cleanNumber('30%'), 30.0);
      expect(MigrationService.cleanNumber(42), 42.0);
    });

    test('returns null for blanks and text', () {
      expect(MigrationService.cleanNumber(null), isNull);
      expect(MigrationService.cleanNumber(''), isNull);
      expect(MigrationService.cleanNumber('Period'), isNull);
    });
  });

  group('MigrationService.percentOrDerived', () {
    test('prefers the explicit percent', () {
      expect(MigrationService.percentOrDerived(25, 999, 1000), 25);
    });

    test('derives from amount/income when percent is missing', () {
      expect(MigrationService.percentOrDerived(null, 300, 1000), 30);
    });

    test('falls back to zero without enough data', () {
      expect(MigrationService.percentOrDerived(null, 300, null), 0);
      expect(MigrationService.percentOrDerived(null, 300, 0), 0);
      expect(MigrationService.percentOrDerived(null, null, 1000), 0);
    });
  });

  group('MigrationService.normalizePercent', () {
    test('converts fraction-style rates (0.07 -> 7)', () {
      expect(MigrationService.normalizePercent(0.07), closeTo(7, 1e-9));
      expect(MigrationService.normalizePercent(0.02), closeTo(2, 1e-9));
    });

    test('converts multiplier-style rates (1.07 -> 7)', () {
      expect(MigrationService.normalizePercent(1.07), closeTo(7, 1e-9));
    });

    test('keeps whole-percent values and zero as typed', () {
      expect(MigrationService.normalizePercent(7), 7);
      expect(MigrationService.normalizePercent(2.5), 2.5);
      expect(MigrationService.normalizePercent(0.5), 0.5);
      expect(MigrationService.normalizePercent(0), 0);
    });
  });

  group('MigrationService.normalizeYear', () {
    test("fixes the legacy quirk: split labels mean the END year", () {
      // The legacy parser returns 2023 for "23'-24'" (pinned by the
      // characterization test); migration corrects it to 2024.
      expect(MigrationService.normalizeYear("23'-24'", 2023), 2024);
      expect(MigrationService.normalizeYear("24' - 25'", 2024), 2025);
    });

    test('keeps the model parse for plain labels', () {
      expect(MigrationService.normalizeYear('2023', 2023), 2023);
      expect(MigrationService.normalizeYear('23', 2023), 2023);
      expect(MigrationService.normalizeYear('', 0), 0);
    });
  });
}
