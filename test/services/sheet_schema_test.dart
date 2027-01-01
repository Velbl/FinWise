import 'package:flutter_test/flutter_test.dart';

import 'package:fin_wise/services/sheet_schema.dart';
import 'package:fin_wise/services/template_service.dart';

void main() {
  group('SheetSchema.classify', () {
    SheetCompatibility classify(String? version, List<String> titles,
            {String? template = SheetSchema.minTemplateVersion}) =>
        SheetSchema.classify(
          schemaVersion: version,
          sheetTitles: titles,
          templateVersion: template,
        );

    test('current schema version is usable', () {
      expect(classify(' 2026.3 ', SheetSchema.sheetOrder),
          SheetCompatibility.current);
    });

    test('older or unknown template versions need an upgrade', () {
      for (final template in [
        null,
        '',
        '2026.5.1',
        '2026.6.1',
        '2026.7.0',
        '2026.8.0',
        '2026.9.0',
        '2026.10.0',
        '2026.11.0',
        '2026.12.0',
        '2025.9.9',
        'x.y.z'
      ]) {
        expect(classify('2026.3', SheetSchema.sheetOrder, template: template),
            SheetCompatibility.outdated,
            reason: '$template');
      }
      for (final template in ['2026.13.0', '2026.13.1', '2027.0.0']) {
        expect(classify('2026.3', SheetSchema.sheetOrder, template: template),
            SheetCompatibility.current,
            reason: template);
      }
      expect(SheetSchema.isTemplateCurrent(TemplateService.templateVersion),
          isTrue);
    });

    test('other or blank versions are unrecognized, never legacy', () {
      expect(classify('2027.1', ['Finances', 'Plan']),
          SheetCompatibility.unrecognized);
      expect(
          classify('', ['Finances', 'Plan']), SheetCompatibility.unrecognized);
    });

    test('legacy is recognized by its sheet titles', () {
      expect(classify(null, ['finances', 'Plan', 'Performance']),
          SheetCompatibility.legacy);
    });

    test('a missing version alone does not mean legacy', () {
      expect(classify(null, SheetSchema.sheetOrder),
          SheetCompatibility.unrecognized);
      expect(classify(null, ['Sheet1']), SheetCompatibility.unrecognized);
    });
  });

  group('SheetSchema integrity', () {
    test('tab order and sheet map agree', () {
      expect(SheetSchema.sheetOrder, hasLength(16));
      expect(SheetSchema.sheetOrder.toSet(), hasLength(16));
      expect(SheetSchema.sheets.keys.toSet(), SheetSchema.sheetOrder.toSet());

      for (final entry in SheetSchema.sheets.entries) {
        expect(entry.value.title, entry.key);
      }
    });

    test('only the _App sheet is hidden', () {
      final hidden = SheetSchema.sheets.values
          .where((s) => s.hidden)
          .map((s) => s.title)
          .toList();

      expect(hidden, [SheetSchema.appMeta]);
    });

    test('named ranges are unique across all tables', () {
      final names = <String>[];
      for (final sheet in SheetSchema.sheets.values) {
        for (final table in sheet.tables) {
          names.add(table.namedRange);
        }
      }

      expect(names.toSet().length, names.length,
          reason: 'duplicate named range would make addressing ambiguous');
    });

    test('column indices are contiguous from zero in every table', () {
      for (final sheet in SheetSchema.sheets.values) {
        for (final table in sheet.tables) {
          final indices = table.columns.map((c) => c.index).toList();
          expect(
            indices,
            List<int>.generate(table.columns.length, (i) => i),
            reason: 'gaps in ${table.namedRange} would break row mapping',
          );
        }
      }
    });

    test('headers are unique within each table', () {
      for (final sheet in SheetSchema.sheets.values) {
        for (final table in sheet.tables) {
          expect(
            table.headers.toSet().length,
            table.headers.length,
            reason: 'duplicate header in ${table.namedRange}',
          );
        }
      }
    });

    test('formula templates only appear on formula columns', () {
      for (final sheet in SheetSchema.sheets.values) {
        for (final table in sheet.tables) {
          for (final col in table.columns) {
            if (col.formulaTemplate != null) {
              expect(
                col.role,
                CellRole.formula,
                reason:
                    '${table.namedRange}/${col.header} has a template but is not a formula column',
              );
              expect(
                col.formulaTemplate,
                contains('{row}'),
                reason:
                    '${table.namedRange}/${col.header} template must be row-relative',
              );
            }
          }
        }
      }
    });

    test('net worth formula is Savings+Portfolio+Assets minus Loans', () {
      final netWorthCol = SheetSchema.netWorthTable.columns[7];

      expect(netWorthCol.header, 'Net Worth');
      expect(netWorthCol.formulaTemplate, '=C{row}+D{row}+E{row}');
      expect(SheetSchema.netWorthTable.columns[8].header, 'Loans');
    });

    test('performance table covers every category with Plan/Actual/Δ', () {
      final headers = SheetSchema.performanceTable.headers;

      expect(headers.first, 'Period');
      for (final category in SheetSchema.performanceCategories) {
        expect(headers, contains('$category Plan'));
        expect(headers, contains('$category Actual'));
        expect(headers, contains('$category Δ'));
      }
      expect(
        headers,
        hasLength(1 + SheetSchema.performanceCategories.length * 3),
      );
    });
  });
}
