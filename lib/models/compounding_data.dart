/// Data models for Compounding feature

/// Represents a single year in the Compounding Plan
/// Columns: Calendar Year, Job Description, Age, Forecasted Annual Gross Salary,
///          Monthly Investment, Anual Investment, Inflation Rate, Annual Interest Rate,
///          Annual ROI, Invested, Principal Amount, Forecasted Interest
class CompoundingPlanYear {
  final int calendarYear;
  final String jobDescription;
  final int age;
  final double forecastedAnnualGrossSalary;
  final double monthlyInvestment;
  final double annualInvestment;
  final double inflationRate;
  final double annualInterestRate;
  final double annualROI;
  final double invested;
  final double principalAmount;
  final double forecastedInterest;

  CompoundingPlanYear({
    required this.calendarYear,
    required this.jobDescription,
    required this.age,
    required this.forecastedAnnualGrossSalary,
    required this.monthlyInvestment,
    required this.annualInvestment,
    required this.inflationRate,
    required this.annualInterestRate,
    required this.annualROI,
    required this.invested,
    required this.principalAmount,
    required this.forecastedInterest,
  });

  /// Create from Google Sheets row
  factory CompoundingPlanYear.fromRow(List<dynamic> row) {
    return CompoundingPlanYear(
      calendarYear: _parseInt(row, 0),
      jobDescription: _parseString(row, 1),
      age: _parseInt(row, 2),
      forecastedAnnualGrossSalary: _parseDouble(row, 3),
      monthlyInvestment: _parseDouble(row, 4),
      annualInvestment: _parseDouble(row, 5),
      inflationRate: _parseDouble(row, 6),
      annualInterestRate: _parseDouble(row, 7),
      annualROI: _parseDouble(row, 8),
      invested: _parseDouble(row, 9),
      principalAmount: _parseDouble(row, 10),
      forecastedInterest: _parseDouble(row, 11),
    );
  }

  /// Convert to row for Google Sheets
  List<dynamic> toRow() {
    return [
      calendarYear,
      jobDescription,
      age,
      forecastedAnnualGrossSalary,
      monthlyInvestment,
      annualInvestment,
      inflationRate,
      annualInterestRate,
      annualROI,
      invested,
      principalAmount,
      forecastedInterest,
    ];
  }

  static String _parseString(List<dynamic> row, int index) {
    if (index >= row.length) return '';
    return row[index]?.toString() ?? '';
  }

  static int _parseInt(List<dynamic> row, int index) {
    if (index >= row.length) return 0;
    final value = row[index];
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value.replaceAll(',', '')) ?? 0;
    return 0;
  }

  static double _parseDouble(List<dynamic> row, int index) {
    if (index >= row.length) return 0.0;
    final value = row[index];
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) {
      // Handle currency symbols, percentage strings, and thousand separators
      String cleanValue = value
          .replaceAll('€', '')
          .replaceAll('\$', '')
          .replaceAll('£', '')
          .replaceAll('¥', '')
          .replaceAll('%', '')
          .replaceAll(',', '')
          .replaceAll(' ', '')
          .trim();
      return double.tryParse(cleanValue) ?? 0.0;
    }
    return 0.0;
  }

  CompoundingPlanYear copyWith({
    int? calendarYear,
    String? jobDescription,
    int? age,
    double? forecastedAnnualGrossSalary,
    double? monthlyInvestment,
    double? annualInvestment,
    double? inflationRate,
    double? annualInterestRate,
    double? annualROI,
    double? invested,
    double? principalAmount,
    double? forecastedInterest,
  }) {
    return CompoundingPlanYear(
      calendarYear: calendarYear ?? this.calendarYear,
      jobDescription: jobDescription ?? this.jobDescription,
      age: age ?? this.age,
      forecastedAnnualGrossSalary:
          forecastedAnnualGrossSalary ?? this.forecastedAnnualGrossSalary,
      monthlyInvestment: monthlyInvestment ?? this.monthlyInvestment,
      annualInvestment: annualInvestment ?? this.annualInvestment,
      inflationRate: inflationRate ?? this.inflationRate,
      annualInterestRate: annualInterestRate ?? this.annualInterestRate,
      annualROI: annualROI ?? this.annualROI,
      invested: invested ?? this.invested,
      principalAmount: principalAmount ?? this.principalAmount,
      forecastedInterest: forecastedInterest ?? this.forecastedInterest,
    );
  }
}

/// Represents a single year in the Compounding Performance (actual data)
/// Columns A-O (15 columns):
/// A: Calendar Year, B: Job Description, C: Age, D: Annual Gross Salary,
/// E: Annual Investment, F: Annual Inflation Rate, G: Annual Interest Rate (Nominal),
/// H: Annual ROI (Real), I: Annual Interest - nominal, J: Annual Interest (real),
/// K: Total Invested, L: Total Principal Amount, M: Total Interest - nominal,
/// N: Total Interest (real), O: Total ROI
class CompoundingPerformanceYear {
  final int calendarYear;
  final String yearLabel; // Original format for display if non-numeric
  final String jobDescription;
  final int age;
  final double annualGrossSalary;
  final double annualInvestment;
  final double annualInflationRate;
  final double annualInterestRate; // Nominal yearly return
  final double annualROI; // Real (inflation-adjusted) ROI
  final double annualInterestNominal; // Nominal profit for this year
  final double annualInterestReal; // Real profit for this year
  final double totalInvested; // Cumulative invested
  final double totalPrincipalAmount; // Portfolio value (nominal)
  final double totalInterestNominal; // Cumulative nominal profit
  final double totalInterestReal; // Cumulative real profit
  final double totalROI; // Total ROI since inception

  CompoundingPerformanceYear({
    required this.calendarYear,
    this.yearLabel = '',
    required this.jobDescription,
    required this.age,
    required this.annualGrossSalary,
    required this.annualInvestment,
    required this.annualInflationRate,
    required this.annualInterestRate,
    required this.annualROI,
    required this.annualInterestNominal,
    required this.annualInterestReal,
    required this.totalInvested,
    required this.totalPrincipalAmount,
    required this.totalInterestNominal,
    required this.totalInterestReal,
    required this.totalROI,
  });

  /// Create from Google Sheets row (columns A-O, indices 0-14)
  factory CompoundingPerformanceYear.fromRow(List<dynamic> row) {
    final yearRaw = _parseString(row, 0);
    final yearNum = _parseYearFromString(yearRaw);

    return CompoundingPerformanceYear(
      calendarYear: yearNum,
      yearLabel: yearRaw,
      jobDescription: _parseString(row, 1),
      age: _parseInt(row, 2),
      annualGrossSalary: _parseDouble(row, 3),
      annualInvestment: _parseDouble(row, 4),
      annualInflationRate: _parseDouble(row, 5),
      annualInterestRate: _parseDouble(row, 6),
      annualROI: _parseDouble(row, 7),
      annualInterestNominal: _parseDouble(row, 8),
      annualInterestReal: _parseDouble(row, 9),
      totalInvested: _parseDouble(row, 10),
      totalPrincipalAmount: _parseDouble(row, 11),
      totalInterestNominal: _parseDouble(row, 12),
      totalInterestReal: _parseDouble(row, 13),
      totalROI: _parseDouble(row, 14),
    );
  }

  /// Convert to row for Google Sheets
  List<dynamic> toRow() {
    return [
      yearLabel.isNotEmpty ? yearLabel : calendarYear,
      jobDescription,
      age,
      annualGrossSalary,
      annualInvestment,
      annualInflationRate,
      annualInterestRate,
      annualROI,
      annualInterestNominal,
      annualInterestReal,
      totalInvested,
      totalPrincipalAmount,
      totalInterestNominal,
      totalInterestReal,
      totalROI,
    ];
  }

  static String _parseString(List<dynamic> row, int index) {
    if (index >= row.length) return '';
    return row[index]?.toString() ?? '';
  }

  /// Parse year from various formats: "23'-24'", "2023", "23", etc.
  static int _parseYearFromString(String value) {
    if (value.isEmpty) return 0;

    // Try to parse as regular integer first (handles "2023", "2024", etc.)
    final directParse = int.tryParse(value.replaceAll(',', '').trim());
    if (directParse != null) {
      // If it's a 2-digit year, add 2000
      return directParse < 100 ? 2000 + directParse : directParse;
    }

    // Handle format like "23'-24'" - extract the second part (end year)
    final regex = RegExp(r"(\d{2})['\-](\d{2})");
    final match = regex.firstMatch(value);
    if (match != null) {
      final endYear = int.tryParse(match.group(2) ?? '0') ?? 0;
      return 2000 + endYear;
    }

    // Try to extract any 2-digit number from the string
    final numRegex = RegExp(r'(\d{2})');
    final numMatch = numRegex.firstMatch(value);
    if (numMatch != null) {
      final year = int.tryParse(numMatch.group(1) ?? '0') ?? 0;
      return 2000 + year;
    }

    return 0;
  }

  static int _parseInt(List<dynamic> row, int index) {
    if (index >= row.length) return 0;
    final value = row[index];
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value.replaceAll(',', '')) ?? 0;
    return 0;
  }

  static double _parseDouble(List<dynamic> row, int index) {
    if (index >= row.length) return 0.0;
    final value = row[index];
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) {
      // Handle currency symbols, percentage strings, and thousand separators
      String cleanValue = value
          .replaceAll('€', '')
          .replaceAll('\$', '')
          .replaceAll('£', '')
          .replaceAll('¥', '')
          .replaceAll('%', '')
          .replaceAll(',', '')
          .replaceAll(' ', '')
          .trim();
      return double.tryParse(cleanValue) ?? 0.0;
    }
    return 0.0;
  }
}

/// Calculator input model
class CompoundingCalculatorInput {
  final double initialInvestment;
  final double monthlyContribution;
  final double expectedReturn; // Annual percentage
  final int years;
  final int compoundingFrequency; // 1=annually, 12=monthly, 365=daily

  CompoundingCalculatorInput({
    required this.initialInvestment,
    required this.monthlyContribution,
    required this.expectedReturn,
    required this.years,
    this.compoundingFrequency = 12, // Default to monthly
  });

  /// Calculate compound interest with monthly contributions
  CompoundingCalculatorResult calculate() {
    final List<CompoundingYearBreakdown> yearlyBreakdown = [];

    double totalValue = initialInvestment;
    double totalPrincipal = initialInvestment;
    final double monthlyRate = expectedReturn / 100 / 12;

    for (int year = 1; year <= years; year++) {
      // Calculate for each month in this year
      for (int month = 1; month <= 12; month++) {
        // Add interest first
        totalValue *= (1 + monthlyRate);
        // Then add monthly contribution
        totalValue += monthlyContribution;
        totalPrincipal += monthlyContribution;
      }

      final totalInterest = totalValue - totalPrincipal;

      yearlyBreakdown.add(CompoundingYearBreakdown(
        year: year,
        totalPrincipal: totalPrincipal,
        totalInterest: totalInterest,
        totalValue: totalValue,
      ));
    }

    return CompoundingCalculatorResult(
      finalValue: totalValue,
      totalPrincipal: totalPrincipal,
      totalInterest: totalValue - totalPrincipal,
      yearlyBreakdown: yearlyBreakdown,
    );
  }
}

/// Calculator result model
class CompoundingCalculatorResult {
  final double finalValue;
  final double totalPrincipal;
  final double totalInterest;
  final List<CompoundingYearBreakdown> yearlyBreakdown;

  CompoundingCalculatorResult({
    required this.finalValue,
    required this.totalPrincipal,
    required this.totalInterest,
    required this.yearlyBreakdown,
  });
}

/// Year breakdown for calculator chart
class CompoundingYearBreakdown {
  final int year;
  final double totalPrincipal;
  final double totalInterest;
  final double totalValue;

  CompoundingYearBreakdown({
    required this.year,
    required this.totalPrincipal,
    required this.totalInterest,
    required this.totalValue,
  });
}

/// Combined data for Plan vs Performance comparison
class CompoundingComparison {
  final List<CompoundingPlanYear> planData;
  final List<CompoundingPerformanceYear> performanceData;

  CompoundingComparison({
    required this.planData,
    required this.performanceData,
  });

  /// Get years that have both plan and performance data
  List<int> get overlappingYears {
    final planYears = planData.map((e) => e.calendarYear).toSet();
    final perfYears = performanceData.map((e) => e.calendarYear).toSet();
    return planYears.intersection(perfYears).toList()..sort();
  }
}
