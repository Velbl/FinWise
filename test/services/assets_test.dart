import 'package:fin_wise/models/asset.dart';
import 'package:fin_wise/services/domain/assets_service.dart';
import 'package:fin_wise/services/domain/live_month.dart';
import 'package:fin_wise/services/sheet_schema.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parseAssets reads inputs and computed columns, stops at a blank row',
      () {
    final assets = parseAssets([
      ['Flat', 100000, 120000, 2000, 3, 'Mortgage', 60000, 56400, 9000],
      ['Car', 8000, 6000, '', '', '', '', 6000, -2000],
      ['', '', '', '', '', '', '', '', ''],
      ['After blank', 1, 1],
    ]);
    expect(assets.length, 2);
    expect(assets[0].name, 'Flat');
    expect(assets[0].linkedLoan, 'Mortgage');
    expect(assets[0].purchaseCosts, 2000);
    expect(assets[0].sellingCostPercent, 3);
    expect(assets[0].netValue, 60000);
    expect(assets[0].potential, 56400);
    expect(assets[1].linkedLoan, isNull);
    expect(assets[1].purchaseCosts, isNull);
    expect(assets[1].hasLoan, isFalse);
    expect(assets[1].profit, -2000);
  });

  test('assetCells writes blanks for the optional inputs', () {
    expect(
      assetCells(const Asset.input(name: 'Car', paid: 8000, valueNow: 6000)),
      ['Car', 8000, 6000, '', '', ''],
    );
    expect(
      assetCells(const Asset.input(
        name: 'Flat',
        paid: 1,
        valueNow: 2,
        purchaseCosts: 3,
        sellingCostPercent: 4,
        linkedLoan: 'Mortgage',
      )),
      ['Flat', 1, 2, 3, 4, 'Mortgage'],
    );
  });

  test('selling costs come from the value', () {
    const asset = Asset.input(
        name: 'Flat', paid: 1, valueNow: 200000, sellingCostPercent: 3);
    expect(asset.sellingCosts, 6000);
  });

  test('the open month nets the linked loans', () {
    expect(LiveMonth.assets, contains("'Assets'!\$C\$2:\$C\$41"));
    expect(LiveMonth.assets, contains("'Assets'!\$G\$2:\$G\$41"));
    expect(LiveMonth.inputs(5)[3], LiveMonth.assets);
    expect(LiveMonth.inputs(5, assets: 12.5)[3], 12.5);
  });

  test('the Assets table is registered and its formulas stay on formulas', () {
    expect(SheetSchema.sheets[SheetSchema.assets]!.tables,
        [SheetSchema.assetsTable]);
    expect(SheetSchema.sheetOrder, contains(SheetSchema.assets));
    final columns = SheetSchema.assetsTable.columns;
    expect(columns.length, 9);
    expect([for (final c in columns.skip(6)) c.formulaTemplate != null],
        everyElement(isTrue));
  });
}
