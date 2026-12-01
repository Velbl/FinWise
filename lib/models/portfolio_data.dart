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
