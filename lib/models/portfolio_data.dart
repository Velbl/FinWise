/// Model for Portfolio Investment data from Google Sheets
/// New structure: Name, Balance (per investment), with summary values
class PortfolioInvestment {
  final String name; // e.g., "S&P", "BYD", "BMW"
  final double balance; // Current balance of this investment

  /// Optional pricing/cost-basis fields (v2026.3): present when read from the
  /// sheet, used by the contribution flow. A non-empty [ticker] means the
  /// holding is live-priced (GOOGLEFINANCE) and contributions buy [units].
  final String? ticker;
  final double invested; // cost basis, = SUMIF(Contributions amount)
  final double units; // = SUMIF(Contributions units)
  final double? livePrice; // GOOGLEFINANCE price, null for manual holdings

  PortfolioInvestment({
    required this.name,
    required this.balance,
    this.ticker,
    this.invested = 0.0,
    this.units = 0.0,
    this.livePrice,
  });

  bool get hasTicker => ticker != null && ticker!.trim().isNotEmpty;

  /// Parse from Google Sheets row
  /// Expected format: [Name, Balance, ...]
  factory PortfolioInvestment.fromRow(List<dynamic> row) {
    if (row.isEmpty) {
      throw Exception('Invalid portfolio row: empty row');
    }

    final name = row[0].toString().trim();
    if (name.isEmpty) {
      throw Exception('Invalid portfolio row: empty name');
    }

    // Parse balance (remove currency symbols and commas)
    double balance = 0.0;
    if (row.length > 1) {
      final balanceStr = row[1]
          .toString()
          .replaceAll('€', '')
          .replaceAll(',', '')
          .replaceAll(' ', '')
          .trim();
      balance = double.tryParse(balanceStr) ?? 0.0;
    }

    return PortfolioInvestment(
      name: name,
      balance: balance,
    );
  }

  /// Create a copy with updated values
  PortfolioInvestment copyWith({
    String? name,
    double? balance,
    String? ticker,
    double? invested,
    double? units,
    double? livePrice,
  }) {
    return PortfolioInvestment(
      name: name ?? this.name,
      balance: balance ?? this.balance,
      ticker: ticker ?? this.ticker,
      invested: invested ?? this.invested,
      units: units ?? this.units,
      livePrice: livePrice ?? this.livePrice,
    );
  }

  @override
  String toString() {
    return 'PortfolioInvestment(name: $name, balance: $balance)';
  }
}

/// Model for Portfolio Summary data (unique for all investments)
class PortfolioSummary {
  final double totalInvested; // Total amount invested across all investments
  final double totalBalance; // Total current value across all investments
  final double profitPercent; // Profit percentage

  PortfolioSummary({
    required this.totalInvested,
    required this.totalBalance,
    required this.profitPercent,
  });

  /// Calculate absolute profit
  double get absoluteProfit => totalBalance - totalInvested;

  /// Check if portfolio is in profit
  bool get isPositive => profitPercent > 0;

  /// Parse from the first data row of Portfolio table
  /// Expected format: [Name, Balance, Total Invested, Total Balance, Profit]
  factory PortfolioSummary.fromRow(List<dynamic> row) {
    double totalInvested = 0.0;
    double totalBalance = 0.0;
    double profitPercent = 0.0;

    // Column C (index 2) - Total Invested
    if (row.length > 2) {
      final investedStr = row[2]
          .toString()
          .replaceAll('€', '')
          .replaceAll(',', '')
          .replaceAll(' ', '')
          .trim();
      totalInvested = double.tryParse(investedStr) ?? 0.0;
    }

    // Column D (index 3) - Total Balance
    if (row.length > 3) {
      final balanceStr = row[3]
          .toString()
          .replaceAll('€', '')
          .replaceAll(',', '')
          .replaceAll(' ', '')
          .trim();
      totalBalance = double.tryParse(balanceStr) ?? 0.0;
    }

    // Column E (index 4) - Profit (percentage)
    if (row.length > 4) {
      final profitStr =
          row[4].toString().replaceAll('%', '').replaceAll(',', '.').trim();
      profitPercent = double.tryParse(profitStr) ?? 0.0;
    }

    return PortfolioSummary(
      totalInvested: totalInvested,
      totalBalance: totalBalance,
      profitPercent: profitPercent,
    );
  }

  @override
  String toString() {
    return 'PortfolioSummary(totalInvested: $totalInvested, totalBalance: $totalBalance, profitPercent: $profitPercent%)';
  }
}

/// Combined Portfolio data with investments and summary
class PortfolioData {
  final List<PortfolioInvestment> investments;
  final PortfolioSummary summary;

  PortfolioData({
    required this.investments,
    required this.summary,
  });

  @override
  String toString() {
    return 'PortfolioData(investments: ${investments.length}, summary: $summary)';
  }
}

/// Legacy model for backward compatibility - keeping for reference
/// Will be removed once migration is complete
@Deprecated('Use PortfolioInvestment instead')
class PortfolioStock {
  final String ticker;
  final String companyName;
  final String exchange;
  final double balance;
  final double? currentPrice;
  final double? priceChange;
  final double? priceChangePercent;
  final List<double>? priceHistory;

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

  factory PortfolioStock.fromRow(List<dynamic> row) {
    if (row.length < 4) {
      throw Exception('Invalid portfolio row: insufficient columns');
    }

    final balanceStr =
        row[3].toString().replaceAll('€', '').replaceAll(',', '').trim();
    final balance = double.tryParse(balanceStr) ?? 0.0;

    return PortfolioStock(
      ticker: row[0].toString().trim(),
      companyName: row[1].toString().trim(),
      exchange: row[2].toString().trim(),
      balance: balance,
    );
  }

  bool get isPositive => (priceChangePercent ?? 0) >= 0;

  String get formattedPriceChange {
    if (priceChange == null) return '--';
    final sign = isPositive ? '+' : '';
    return '$sign${priceChange!.toStringAsFixed(2)}';
  }

  String get formattedPriceChangePercent {
    if (priceChangePercent == null) return '--';
    final sign = isPositive ? '+' : '';
    return '$sign${priceChangePercent!.toStringAsFixed(2)}%';
  }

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
