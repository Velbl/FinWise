import 'sheet_values.dart';

/// Units below this are rounding noise.
const double kUnitEpsilon = 1e-7;

/// One row of the Contributions ledger. Amounts are EUR; the original fields
/// keep the trade as executed. Sales have negative units and amount.
class LedgerTrade {
  final DateTime date;
  final String holding;

  /// Cash moved, commission included: paid (+) or received (−).
  final double amount;
  final double units;
  final double price;
  final double commission;

  final String currency;
  final double originalPrice;
  final double originalCommission;
  final String tradeId;

  const LedgerTrade({
    required this.date,
    required this.holding,
    required this.amount,
    required this.units,
    this.price = 0,
    this.commission = 0,
    this.currency = '',
    this.originalPrice = 0,
    this.originalCommission = 0,
    this.tradeId = '',
  });

  bool get isSale => amount < 0 || units < 0;

  /// Estimated rows (seeded by an upgrade or migration) have no original
  /// currency, and manual holdings have no units; neither can be taxed.
  bool get hasOriginal =>
      currency.isNotEmpty && originalPrice > 0 && units.abs() > kUnitEpsilon;

  /// Null for blank or unreadable rows.
  static LedgerTrade? fromRow(List<dynamic> row) {
    final date = asDate(cellAt(row, 0));
    final holding = asText(cellAt(row, 1));
    if (date == null || holding.isEmpty) return null;
    double value(int col) => asDouble(cellAt(row, col)) ?? 0;
    return LedgerTrade(
      date: date,
      holding: holding,
      amount: value(2),
      units: value(3),
      price: value(4),
      commission: value(5),
      currency: asText(cellAt(row, 8)).toUpperCase(),
      originalPrice: value(9),
      originalCommission: value(10),
      tradeId: asText(cellAt(row, 11)),
    );
  }

  /// Columns A-F.
  List<Object> get mainCells => [
        dateOut(date),
        holding,
        amount,
        units,
        price,
        commission,
      ];

  /// Columns I-L.
  List<Object> get originalCells => [
        currency,
        currency.isEmpty ? '' : originalPrice,
        currency.isEmpty ? '' : originalCommission,
        tradeId,
      ];
}

/// Part of a purchase consumed by a sale.
class LotMatch {
  final LedgerTrade buy;
  final double units;
  const LotMatch(this.buy, this.units);
}

/// A sale with the purchases it consumed, first in first out.
class SaleMatch {
  final LedgerTrade sale;
  final List<LotMatch> lots;

  /// Sold units for which the ledger holds no purchase.
  final double unmatchedUnits;

  const SaleMatch(this.sale, this.lots, this.unmatchedUnits);

  bool get complete => unmatchedUnits <= kUnitEpsilon && lots.isNotEmpty;

  /// EUR profit after commissions; null when purchases are missing. Treating
  /// the missing part as free would invent a profit.
  double? get profit {
    if (!complete) return null;
    var cost = 0.0;
    for (final lot in lots) {
      cost += lot.buy.amount * (lot.units / lot.buy.units);
    }
    return -sale.amount - cost;
  }
}

/// Matches every sale in [trades] to earlier purchases of the same holding.
/// Trades are ordered by day; entries of the same day keep their order.
List<SaleMatch> matchSales(List<LedgerTrade> trades) {
  final byHolding = <String, List<LedgerTrade>>{};
  for (final trade in trades) {
    byHolding.putIfAbsent(trade.holding.toLowerCase(), () => []).add(trade);
  }

  final results = <SaleMatch>[];
  for (final group in byHolding.values) {
    final lots = <_Lot>[];
    for (final trade in _byDay(group)) {
      if (!trade.isSale) {
        if (trade.units > kUnitEpsilon) lots.add(_Lot(trade));
        continue;
      }
      var left = trade.units.abs();
      final matches = <LotMatch>[];
      while (left > kUnitEpsilon && lots.isNotEmpty) {
        final lot = lots.first;
        final used = left < lot.units ? left : lot.units;
        matches.add(LotMatch(lot.trade, used));
        left -= used;
        lot.units -= used;
        if (lot.units <= kUnitEpsilon) lots.removeAt(0);
      }
      results.add(SaleMatch(trade, matches, left > kUnitEpsilon ? left : 0));
    }
  }
  return results;
}

/// Stable order by calendar day (List.sort isn't stable).
List<LedgerTrade> _byDay(List<LedgerTrade> trades) {
  final order = List.generate(trades.length, (i) => i)
    ..sort((a, b) {
      final days = dateSerial(trades[a].date) - dateSerial(trades[b].date);
      return days != 0 ? days : a - b;
    });
  return [for (final i in order) trades[i]];
}

class _Lot {
  final LedgerTrade trade;
  double units;
  _Lot(this.trade) : units = trade.units;
}

/// Realized Profit column for [rows] (raw ledger rows, blanks included).
List<Object> realizedProfits(List<LedgerTrade?> rows) {
  final profits = Map<LedgerTrade, double?>.identity();
  for (final match in matchSales(rows.whereType<LedgerTrade>().toList())) {
    profits[match.sale] = match.profit;
  }
  return [
    for (final row in rows) (row == null ? null : profits[row]) ?? '',
  ];
}

/// Net amount per month. Undated rows still count as invested, so they are
/// filed before every real month.
Map<DateTime, double> investedByMonth(
    Iterable<MapEntry<DateTime?, double>> rows) {
  final result = <DateTime, double>{};
  for (final row in rows) {
    final date = row.key;
    final month = date == null ? DateTime(0) : DateTime(date.year, date.month);
    result[month] = (result[month] ?? 0) + row.value;
  }
  return result;
}

/// Total invested up to the end of [month].
double investedThrough(Map<DateTime, double> byMonth, DateTime? month) {
  if (month == null) return 0;
  var total = 0.0;
  byMonth.forEach((m, amount) {
    if (!m.isAfter(month)) total += amount;
  });
  return total;
}
