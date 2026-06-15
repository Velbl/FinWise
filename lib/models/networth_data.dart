class NetworthData {
  final String period;
  final double incomes;
  final double savings;
  final double portfolio;
  final double assets;
  final double expenses;
  final double life;
  final double networth;

  NetworthData({
    required this.period,
    required this.incomes,
    required this.savings,
    required this.portfolio,
    required this.assets,
    required this.expenses,
    required this.life,
    required this.networth,
  });

  /// Parse a row from the spreadsheet into NetworthData
  /// Expected format: [Period, Incomes, Savings, Portfolio, Assets, Expenses, Life, Networth]
  factory NetworthData.fromRow(List<dynamic> row) {
    return NetworthData(
      period: row.isNotEmpty ? row[0].toString() : '',
      incomes: _parseDouble(row, 1),
      savings: _parseDouble(row, 2),
      portfolio: _parseDouble(row, 3),
      assets: _parseDouble(row, 4),
      expenses: _parseDouble(row, 5),
      life: _parseDouble(row, 6),
      networth: _parseDouble(row, 7),
    );
  }

  static double _parseDouble(List<dynamic> row, int index) {
    if (index >= row.length) return 0.0;
    final value = row[index];
    if (value == null || value.toString().isEmpty) return 0.0;

    // Remove currency symbols and spaces
    final cleanValue = value
        .toString()
        .replaceAll('€', '')
        .replaceAll(',', '')
        .replaceAll(' ', '')
        .trim();

    return double.tryParse(cleanValue) ?? 0.0;
  }

  @override
  String toString() {
    return 'NetworthData(period: $period, incomes: $incomes, savings: $savings, '
        'portfolio: $portfolio, assets: $assets, expenses: $expenses, '
        'life: $life, networth: $networth)';
  }
}
