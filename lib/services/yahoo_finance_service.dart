import 'dart:convert';
import 'package:http/http.dart' as http;

/// Service to fetch real-time stock data from Yahoo Finance API
class YahooFinanceService {
  static final YahooFinanceService _instance = YahooFinanceService._internal();
  factory YahooFinanceService() => _instance;
  YahooFinanceService._internal();

  // Yahoo Finance API endpoints
  static const String _baseUrl = 'https://query1.finance.yahoo.com';

  /// Fetch current quote data for a stock symbol
  /// Returns a map with: price, change, changePercent
  Future<Map<String, dynamic>?> fetchQuote(String symbol) async {
    try {
      final url = Uri.parse(
        '$_baseUrl/v8/finance/chart/$symbol?interval=1d&range=1d',
      );

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['chart'] != null &&
            data['chart']['result'] != null &&
            data['chart']['result'].isNotEmpty) {

          final result = data['chart']['result'][0];
          final meta = result['meta'];

          if (meta != null) {
            final currentPrice = meta['regularMarketPrice']?.toDouble() ?? 0.0;
            final previousClose = meta['previousClose']?.toDouble() ?? 0.0;
            final change = currentPrice - previousClose;
            final changePercent = previousClose > 0
                ? (change / previousClose * 100)
                : 0.0;

            return {
              'price': currentPrice,
              'change': change,
              'changePercent': changePercent,
              'currency': meta['currency'] ?? 'USD',
              'symbol': meta['symbol'] ?? symbol,
            };
          }
        }
      } else {
        print('Error fetching quote for $symbol: ${response.statusCode}');
      }

      return null;
    } catch (e) {
      print('Error fetching quote for $symbol: $e');
      return null;
    }
  }

  /// Fetch historical price data for a mini chart
  /// Returns a list of closing prices
  Future<List<double>?> fetchHistoricalPrices(String symbol, {int days = 7}) async {
    try {
      final url = Uri.parse(
        '$_baseUrl/v8/finance/chart/$symbol?interval=1d&range=${days}d',
      );

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['chart'] != null &&
            data['chart']['result'] != null &&
            data['chart']['result'].isNotEmpty) {

          final result = data['chart']['result'][0];
          final indicators = result['indicators'];

          if (indicators != null &&
              indicators['quote'] != null &&
              indicators['quote'].isNotEmpty) {

            final quote = indicators['quote'][0];
            final closes = quote['close'] as List?;

            if (closes != null) {
              // Filter out null values and convert to doubles
              return closes
                  .where((price) => price != null)
                  .map((price) => (price as num).toDouble())
                  .toList();
            }
          }
        }
      } else {
        print('Error fetching historical prices for $symbol: ${response.statusCode}');
      }

      return null;
    } catch (e) {
      print('Error fetching historical prices for $symbol: $e');
      return null;
    }
  }

  /// Fetch quotes for multiple symbols in batch
  /// Returns a map of symbol -> quote data
  Future<Map<String, Map<String, dynamic>>> fetchMultipleQuotes(
    List<String> symbols,
  ) async {
    final results = <String, Map<String, dynamic>>{};

    // Fetch quotes in parallel
    final futures = symbols.map((symbol) => fetchQuote(symbol));
    final quotes = await Future.wait(futures);

    for (int i = 0; i < symbols.length; i++) {
      if (quotes[i] != null) {
        results[symbols[i]] = quotes[i]!;
      }
    }

    return results;
  }

  /// Search for stock symbols (for future use)
  Future<List<Map<String, String>>?> searchSymbol(String query) async {
    try {
      final url = Uri.parse(
        'https://query2.finance.yahoo.com/v1/finance/search?q=$query&quotesCount=10&newsCount=0',
      );

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['quotes'] != null) {
          final quotes = data['quotes'] as List;
          return quotes.map((quote) => {
            'symbol': quote['symbol']?.toString() ?? '',
            'name': quote['shortname']?.toString() ?? quote['longname']?.toString() ?? '',
            'exchange': quote['exchange']?.toString() ?? '',
          }).toList();
        }
      }

      return null;
    } catch (e) {
      print('Error searching symbol: $e');
      return null;
    }
  }
}
