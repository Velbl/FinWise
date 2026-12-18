import 'package:flutter_test/flutter_test.dart';

import 'package:fin_wise/services/sheet_schema.dart';
import 'package:fin_wise/services/template_service.dart';

void main() {
  interestTests();
  test('the 2026.7.0 loans step clears C and rewrites E and H', () {
    final values = TemplateService().loanInstallmentValues();
    final byRange = {for (final v in values) v.range: v.values!};
    const rows = TemplateService.loanRows;

    final c = byRange["'Loans'!C1:C${rows + 1}"]!;
    expect(c.first, ['Installment']);
    expect(c, hasLength(rows + 1));
    expect(c.skip(1).every((row) => row.single == ''), isTrue,
        reason: 'old interest rates must not be read as installments');

    final e = byRange["'Loans'!E2:E${rows + 1}"]!;
    final h = byRange["'Loans'!H2:H${rows + 1}"]!;
    expect(e, hasLength(rows));
    expect(h, hasLength(rows));
    expect(
        e.first.single,
        '=IF(\$A2="","",IF(C2>0,IF(G2<=0,0,IFERROR(ROUNDUP(NPER(IF(N(K2)>0,'
        'K2/1200,IF(N(L2)>0,IFERROR(RATE(L2,-C2,B2),0),0)),-C2,G2),0),"")),'
        'IF(D2="","",MAX(0,DATEDIF(TODAY(),D2,"M")))))');
    expect(h.last.single,
        '=IF(\$A${rows + 1}="","",IF(C${rows + 1}>0,MIN(C${rows + 1},MAX(0,G${rows + 1})),IF(N(E${rows + 1})>0,G${rows + 1}/E${rows + 1},0)))');
  });

  test('the schema documents the same loan formulas', () {
    final columns = SheetSchema.loansTable.columns;
    expect(columns[2].header, 'Installment');
    expect(columns[2].role, CellRole.input);
    expect(columns[4].formulaTemplate, contains('RATE(L{row},-C{row},B{row})'));
    expect(columns[7].formulaTemplate, contains('MIN(C{row},MAX(0,G{row}))'));
  });

  test('2026.6 sheets skip the live-month upgrade but still upgrade', () {
    expect(
        SheetSchema.templateAtLeast(
            '2026.6.1', SheetSchema.liveMonthTemplateVersion),
        isTrue);
    expect(
        SheetSchema.templateAtLeast(
            '2026.5.1', SheetSchema.liveMonthTemplateVersion),
        isFalse);
    expect(SheetSchema.isTemplateCurrent('2026.6.1'), isFalse);
  });
}

void interestTests() {
  test('the 2026.8.0 loans step renames F and adds the interest headers', () {
    final byRange = {
      for (final v in TemplateService().loanInterestValues()) v.range: v.values!
    };
    expect(byRange["'Loans'!F1"], [
      ['Principal paid']
    ]);
    expect(byRange["'Loans'!J1:K1"], [
      ['Interest paid', 'Interest rate %']
    ]);
    expect(byRange["'Loans'!L1:M1"], [
      ['Term (months)', 'Start date']
    ]);
    final columns = SheetSchema.loansTable.columns;
    expect(columns, hasLength(13));
    expect(columns[12].role, CellRole.input);
    expect(columns[9].role, CellRole.input);
    expect(columns[10].role, CellRole.input);
    expect(columns[11].role, CellRole.input);
  });
}
