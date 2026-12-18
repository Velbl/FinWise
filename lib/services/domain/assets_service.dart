import '../../models/asset.dart';
import '../sheet_schema.dart';
import '../sheets_client.dart';
import 'sheet_values.dart';

/// Rows of the Assets table (`TemplateService.assetRows`).
const int kAssetCapacity = 40;

/// Reads and writes the Assets table (`Assets_Table`).
///
/// Input columns: A Name, B Paid, C Value now, D Purchase costs, E Selling
/// cost %, F Linked loan. G..I are formulas (loan outstanding, potential,
/// profit / loss): read, never written. Every input column is on [Asset], so
/// an update rewrites the whole input surface, blank-padded so removed rows
/// disappear. The open month's Assets in Net Worth is a formula over this
/// table.
class AssetsService {
  static final AssetsService _instance = AssetsService._internal();
  factory AssetsService() => _instance;
  AssetsService._internal();

  final SheetsClient _client = SheetsClient();

  Future<List<Asset>?> fetchAssets() async {
    final rows = await _client.read(
      SheetSchema.rangeAssetsTable,
      unformatted: true,
    );
    if (rows == null || rows.isEmpty) return null;
    return parseAssets(rows.skip(1).toList());
  }

  Future<bool> updateAssets(List<Asset> assets) async {
    final loc = await _client.namedRange(SheetSchema.rangeAssetsTable);
    if (loc == null || assets.length > loc.dataRowCount) return false;

    final block = <List<Object?>>[
      for (final asset in assets) assetCells(asset),
    ];
    while (block.length < loc.dataRowCount) {
      block.add(['', '', '', '', '', '']);
    }
    return _client.writeBatch({
      loc.a1(
        row1: loc.firstDataRow1,
        row2: loc.firstDataRow1 + block.length - 1,
        col1: 0,
        col2: 5,
      ): block,
    });
  }

  Future<bool> addAsset(Asset asset) async {
    final assets = await fetchAssets();
    if (assets == null) return false;
    return updateAssets([...assets, asset]);
  }

  Future<bool> replaceAsset(Asset old, Asset asset) async {
    final assets = await fetchAssets();
    if (assets == null) return false;
    final index = assets.indexWhere((a) => a.id == old.id);
    if (index == -1) return false;
    assets[index] = asset;
    return updateAssets(assets);
  }

  Future<bool> deleteAsset(Asset asset) async {
    final assets = await fetchAssets();
    if (assets == null) return false;
    final index = assets.indexWhere((a) => a.id == asset.id);
    if (index == -1) return false;
    assets.removeAt(index);
    return updateAssets(assets);
  }
}

/// Data rows (header stripped) as read unformatted; stops at the first row
/// without a name.
List<Asset> parseAssets(List<List<dynamic>> rows) {
  final assets = <Asset>[];
  for (final row in rows) {
    if (rowIsEmpty(row)) break;
    final name = asText(row[0]);
    final loan = asText(cellAt(row, 5));
    assets.add(Asset(
      id: '${name}_${assets.length + 1}',
      name: name,
      paid: asDouble(cellAt(row, 1)) ?? 0,
      valueNow: asDouble(cellAt(row, 2)) ?? 0,
      purchaseCosts: asDouble(cellAt(row, 3)),
      sellingCostPercent: asDouble(cellAt(row, 4)) ?? 0,
      linkedLoan: loan.isEmpty ? null : loan,
      loanOutstanding: asDouble(cellAt(row, 6)) ?? 0,
      potential: asDouble(cellAt(row, 7)) ?? 0,
      profit: asDouble(cellAt(row, 8)) ?? 0,
    ));
  }
  return assets;
}

/// The input cells A..F of [asset].
List<Object> assetCells(Asset asset) => [
      asset.name,
      asset.paid,
      asset.valueNow,
      asset.purchaseCosts ?? '',
      asset.sellingCostPercent == 0 ? '' : asset.sellingCostPercent,
      asset.linkedLoan ?? '',
    ];
