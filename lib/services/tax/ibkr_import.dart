import '../domain/ledger.dart';
import 'ibkr_csv.dart';
import 'nbs_rates.dart';

/// What to do with the trades of one symbol.
class SymbolImport {
  final String symbol;

  /// Trades not yet in the ledger.
  final List<IbkrTrade> trades;

  /// Trades already imported (same Trade ID).
  final int duplicates;

  /// Target holding; a name that doesn't exist yet is created. Null = skip.
  String? holding;

  /// Drop the holding's rows that weren't imported, so its units aren't
  /// counted twice.
  bool replaceExisting;

  SymbolImport({
    required this.symbol,
    required this.trades,
    required this.duplicates,
    this.holding,
    this.replaceExisting = false,
  });
}

/// "NASDAQ:VOO" -> "VOO"
String bareTicker(String ticker) => ticker.trim().split(':').last.toUpperCase();

/// Groups a statement by symbol and suggests the matching holding.
/// [tickers] maps holding names to their tickers (may be empty).
List<SymbolImport> planImport({
  required IbkrStatement statement,
  required List<LedgerTrade> ledger,
  required Map<String, String> tickers,
}) {
  final known = {
    for (final trade in ledger)
      if (trade.tradeId.isNotEmpty) trade.tradeId,
  };
  final symbols = <String, List<IbkrTrade>>{};
  for (final trade in statement.trades) {
    symbols.putIfAbsent(trade.symbol, () => []).add(trade);
  }
  return [
    for (final entry in symbols.entries)
      SymbolImport(
        symbol: entry.key,
        trades: entry.value.where((t) => !known.contains(t.id)).toList(),
        duplicates: entry.value.where((t) => known.contains(t.id)).length,
        holding: _suggest(entry.key, tickers),
      ),
  ];
}

String _suggest(String symbol, Map<String, String> tickers) {
  for (final holding in tickers.entries) {
    if (holding.value.isNotEmpty && bareTicker(holding.value) == symbol) {
      return holding.key;
    }
  }
  for (final name in tickers.keys) {
    if (name.toUpperCase() == symbol) return name;
  }
  return symbol;
}

/// The holding's rows that did not come from an import.
int manualRows(List<LedgerTrade> ledger, String holding) => ledger
    .where((t) =>
        t.tradeId.isEmpty && t.holding.toLowerCase() == holding.toLowerCase())
    .length;

/// Ledger rows for the chosen trades, converted to EUR at the NBS rate of the
/// trade date. Throws when a rate is missing.
Future<List<LedgerTrade>> convertTrades(
  List<SymbolImport> imports,
  NbsRates rates,
) async {
  final result = <LedgerTrade>[];
  for (final import in imports) {
    final holding = import.holding;
    if (holding == null) continue;
    for (final trade in import.trades) {
      final toEur = trade.currency == 'EUR'
          ? 1.0
          : await rates.rate(trade.currency, trade.date) /
              await rates.rate('EUR', trade.date);
      final net = trade.quantity * trade.price;
      result.add(LedgerTrade(
        date: trade.date,
        holding: holding,
        // Commission raises the cost and lowers the proceeds.
        amount: (net + trade.commission) * toEur,
        units: trade.quantity,
        price: trade.price * toEur,
        commission: trade.commission * toEur,
        currency: trade.currency,
        originalPrice: trade.price,
        originalCommission: trade.commission,
        tradeId: trade.id,
      ));
    }
  }
  return result;
}
