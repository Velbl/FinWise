/// Model for Portfolio/Stock data from Google Sheets
class PortfolioStock {
  final String ticker; // e.g., "NVDA", "VWCE"
  final String companyName; // e.g., "NVIDIA CORP"
  final String exchange; // e.g., "NASDAQ.NMS", "IBIS2"
  final double balance; // Current balance from Google Sheets
  final double? currentPrice; // Current stock price (from API, optional for now)
  final double? priceChange; // Price change amount (from API, optional for now)
  final double? priceChangePercent; // Price change percentage (from API, optional for now)
  final List<double>? priceHistory; // Historical prices for mini chart (optional for now)

  PortfolioStock({
    required this.ticker,
    required this.companyName,
    required this.exchange,
    required this.balance,
    this.currentPrice,
    this.priceChange,
    this.priceChangePercent,
    this.priceHistory,
  });

  /// Parse from Google Sheets row
  /// Expected format: [Ticker, Company Name, Exchange, Balance, ...]
  factory PortfolioStock.fromRow(List<dynamic> row) {
    if (row.length < 4) {
      throw Exception('Invalid portfolio row: insufficient columns');
    }

    // Parse balance (remove currency symbols and commas)
    final balanceStr = row[3].toString().replaceAll('€', '').replaceAll(',', '').trim();
    final balance = double.tryParse(balanceStr) ?? 0.0;

    return PortfolioStock(
      ticker: row[0].toString().trim(),
      companyName: row[1].toString().trim(),
      exchange: row[2].toString().trim(),
      balance: balance,
    );
  }

  /// Check if stock has positive price change
  bool get isPositive => (priceChangePercent ?? 0) >= 0;

  /// Get formatted price change with sign
  String get formattedPriceChange {
    if (priceChange == null) return '--';
    final sign = isPositive ? '+' : '';
    return '$sign${priceChange!.toStringAsFixed(2)}';
  }

  /// Get formatted price change percentage with sign
  String get formattedPriceChangePercent {
    if (priceChangePercent == null) return '--';
    final sign = isPositive ? '+' : '';
    return '$sign${priceChangePercent!.toStringAsFixed(2)}%';
  }

  /// Create a copy with updated real-time data from Yahoo Finance
  PortfolioStock copyWithRealTimeData({
    double? currentPrice,
    double? priceChange,
    double? priceChangePercent,
    List<double>? priceHistory,
  }) {
    return PortfolioStock(
      ticker: ticker,
      companyName: companyName,
      exchange: exchange,
      balance: balance,
      currentPrice: currentPrice ?? this.currentPrice,
      priceChange: priceChange ?? this.priceChange,
      priceChangePercent: priceChangePercent ?? this.priceChangePercent,
      priceHistory: priceHistory ?? this.priceHistory,
    );
  }

  @override
  String toString() {
    return 'PortfolioStock(ticker: $ticker, company: $companyName, exchange: $exchange, balance: $balance, price: $currentPrice)';
  }
}
