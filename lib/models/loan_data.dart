import 'dart:math';

/// Strategy for applying extra payments
enum PaymentStrategy {
  reduceTerm, // Keep payment same, reduce loan term
  reducePayment, // Reduce monthly payment, keep term same
}

/// Type of interest rate for the loan
enum InterestRateType {
  fixed, // Fixed interest rate for entire term
  variable, // Variable interest rate for entire term
  combined, // Combination of fixed and variable rates
}

/// Configuration for combined interest rate (fixed + variable periods)
class CombinedInterestRateConfig {
  final double fixedRate;
  final double variableRate;
  final int fixedPeriodMonths; // Number of months at fixed rate

  CombinedInterestRateConfig({
    required this.fixedRate,
    required this.variableRate,
    required this.fixedPeriodMonths,
  });

  /// Create config from years instead of months
  factory CombinedInterestRateConfig.fromYears({
    required double fixedRate,
    required double variableRate,
    required double fixedPeriodYears,
  }) {
    return CombinedInterestRateConfig(
      fixedRate: fixedRate,
      variableRate: variableRate,
      fixedPeriodMonths: (fixedPeriodYears * 12).round(),
    );
  }

  /// Create config from percentage of total term
  factory CombinedInterestRateConfig.fromPercentage({
    required double fixedRate,
    required double variableRate,
    required double fixedPeriodPercent,
    required int totalTermMonths,
  }) {
    return CombinedInterestRateConfig(
      fixedRate: fixedRate,
      variableRate: variableRate,
      fixedPeriodMonths: ((fixedPeriodPercent / 100) * totalTermMonths).round(),
    );
  }

  /// Get the interest rate for a specific month
  double getRateForMonth(int month) {
    return month <= fixedPeriodMonths ? fixedRate : variableRate;
  }
}

/// Represents a one-time early payment at a specific month
class EarlyPayment {
  final int month;
  final double amount;

  EarlyPayment({
    required this.month,
    required this.amount,
  });

  EarlyPayment copyWith({
    int? month,
    double? amount,
  }) {
    return EarlyPayment(
      month: month ?? this.month,
      amount: amount ?? this.amount,
    );
  }
}

/// Represents a single payment in the loan amortization schedule
class LoanPayment {
  final int month;
  final double payment;
  final double principal;
  final double interest;
  final double remainingBalance;
  final double extraPayment;
  final double oneTimePayment;

  LoanPayment({
    required this.month,
    required this.payment,
    required this.principal,
    required this.interest,
    required this.remainingBalance,
    this.extraPayment = 0,
    this.oneTimePayment = 0,
  });

  double get totalPayment => payment + extraPayment + oneTimePayment;
}

/// Represents a complete loan scenario with all payments
class LoanScenario {
  final String name;
  final double loanAmount;
  final double annualInterestRate;
  final int termMonths;
  final double monthlyExtraPayment;
  final List<EarlyPayment> earlyPayments;
  final PaymentStrategy? strategy;
  final List<LoanPayment> payments;

  LoanScenario({
    required this.name,
    required this.loanAmount,
    required this.annualInterestRate,
    required this.termMonths,
    this.monthlyExtraPayment = 0,
    this.earlyPayments = const [],
    this.strategy,
    required this.payments,
  });

  double get totalInterestPaid {
    return payments.fold(0.0, (sum, payment) => sum + payment.interest);
  }

  double get totalPaid {
    return payments.fold(0.0, (sum, payment) => sum + payment.totalPayment);
  }

  double get totalEarlyPayments {
    return payments.fold(0.0, (sum, payment) => sum + payment.oneTimePayment);
  }

  int get actualTermMonths => payments.length;

  double get monthlySavings {
    if (monthlyExtraPayment > 0) {
      return 0; // No monthly savings with extra payments
    }
    return 0;
  }
}

/// Calculator for loan amortization
class LoanCalculator {
  /// Calculate monthly payment using the standard mortgage formula
  /// P = L[c(1 + c)^n]/[(1 + c)^n - 1]
  /// where:
  /// P = monthly payment
  /// L = loan amount
  /// c = monthly interest rate (annual rate / 12)
  /// n = number of payments (term in months)
  static double calculateMonthlyPayment({
    required double loanAmount,
    required double annualInterestRate,
    required int termMonths,
  }) {
    if (annualInterestRate == 0) {
      return loanAmount / termMonths;
    }

    final monthlyRate = annualInterestRate / 100 / 12;
    final denominator = pow(1 + monthlyRate, termMonths) - 1;
    final numerator = monthlyRate * pow(1 + monthlyRate, termMonths);

    return loanAmount * (numerator / denominator);
  }

  /// Generate complete amortization schedule
  static LoanScenario generateAmortizationSchedule({
    required String scenarioName,
    required double loanAmount,
    required double annualInterestRate,
    required int termMonths,
    double monthlyExtraPayment = 0,
    List<EarlyPayment> earlyPayments = const [],
    PaymentStrategy? strategy,
    CombinedInterestRateConfig? combinedRateConfig,
  }) {
    final monthlyPayment = calculateMonthlyPayment(
      loanAmount: loanAmount,
      annualInterestRate: annualInterestRate,
      termMonths: termMonths,
    );

    final payments = <LoanPayment>[];
    double remainingBalance = loanAmount;
    double currentMonthlyPayment = monthlyPayment;
    int month = 1;

    // Create a map of early payments for quick lookup
    final earlyPaymentMap = <int, double>{};
    for (final earlyPayment in earlyPayments) {
      earlyPaymentMap[earlyPayment.month] = earlyPayment.amount;
    }

    while (remainingBalance > 0.01 && month <= termMonths * 2) {
      // Get interest rate for this month (supports combined rates)
      final currentAnnualRate =
          combinedRateConfig?.getRateForMonth(month) ?? annualInterestRate;
      final monthlyRate = currentAnnualRate / 100 / 12;

      // Interest for this month
      final interestPayment = remainingBalance * monthlyRate;

      // Principal payment
      double principalPayment = currentMonthlyPayment - interestPayment;

      // Add recurring extra payment to principal
      double extraPayment = monthlyExtraPayment;

      // Check if there's a one-time early payment this month
      double oneTimePayment = earlyPaymentMap[month] ?? 0;

      // Ensure we don't overpay
      final totalExtraPayments = extraPayment + oneTimePayment;
      if (principalPayment + totalExtraPayments > remainingBalance) {
        final availableForExtra = remainingBalance - principalPayment;
        if (availableForExtra < 0) {
          principalPayment = remainingBalance;
          extraPayment = 0;
          oneTimePayment = 0;
        } else {
          // Distribute available amount proportionally
          if (totalExtraPayments > 0) {
            final ratio = availableForExtra / totalExtraPayments;
            extraPayment = extraPayment * ratio;
            oneTimePayment = oneTimePayment * ratio;
          }
        }
      }

      // Update remaining balance
      remainingBalance -= (principalPayment + extraPayment + oneTimePayment);

      // Ensure balance doesn't go negative due to rounding
      if (remainingBalance < 0) {
        remainingBalance = 0;
      }

      payments.add(LoanPayment(
        month: month,
        payment: currentMonthlyPayment,
        principal: principalPayment,
        interest: interestPayment,
        remainingBalance: remainingBalance,
        extraPayment: extraPayment,
        oneTimePayment: oneTimePayment,
      ));

      // If strategy is reduce payment, recalculate payment for remaining term
      if (strategy == PaymentStrategy.reducePayment &&
          remainingBalance > 0.01 &&
          oneTimePayment > 0) {
        final remainingMonths = termMonths - month;
        if (remainingMonths > 0) {
          currentMonthlyPayment = calculateMonthlyPayment(
            loanAmount: remainingBalance,
            annualInterestRate: annualInterestRate,
            termMonths: remainingMonths,
          );
        }
      }

      month++;
    }

    return LoanScenario(
      name: scenarioName,
      loanAmount: loanAmount,
      annualInterestRate: annualInterestRate,
      termMonths: termMonths,
      monthlyExtraPayment: monthlyExtraPayment,
      earlyPayments: earlyPayments,
      strategy: strategy,
      payments: payments,
    );
  }

  /// Calculate savings from extra payments
  static LoanComparison comparePaymentOptions({
    required double loanAmount,
    required double annualInterestRate,
    required int termMonths,
    double monthlyExtraPayment = 0,
    List<EarlyPayment> earlyPayments = const [],
    CombinedInterestRateConfig? combinedRateConfig,
  }) {
    final standardScenario = generateAmortizationSchedule(
      scenarioName: 'Standard Payment',
      loanAmount: loanAmount,
      annualInterestRate: annualInterestRate,
      termMonths: termMonths,
      combinedRateConfig: combinedRateConfig,
    );

    final reduceTermScenario = generateAmortizationSchedule(
      scenarioName: 'Reduce Term',
      loanAmount: loanAmount,
      annualInterestRate: annualInterestRate,
      termMonths: termMonths,
      monthlyExtraPayment: monthlyExtraPayment,
      earlyPayments: earlyPayments,
      strategy: PaymentStrategy.reduceTerm,
      combinedRateConfig: combinedRateConfig,
    );

    final reducePaymentScenario = generateAmortizationSchedule(
      scenarioName: 'Reduce Payment',
      loanAmount: loanAmount,
      annualInterestRate: annualInterestRate,
      termMonths: termMonths,
      monthlyExtraPayment: monthlyExtraPayment,
      earlyPayments: earlyPayments,
      strategy: PaymentStrategy.reducePayment,
      combinedRateConfig: combinedRateConfig,
    );

    return LoanComparison(
      standardScenario: standardScenario,
      reduceTermScenario: reduceTermScenario,
      reducePaymentScenario: reducePaymentScenario,
    );
  }

  /// Calculate loan amount from apartment price and down payment percentage
  static double calculateLoanAmount({
    required double apartmentPrice,
    required double downPaymentPercent,
  }) {
    return apartmentPrice * (1 - downPaymentPercent / 100);
  }

  /// Calculate down payment amount
  static double calculateDownPayment({
    required double apartmentPrice,
    required double downPaymentPercent,
  }) {
    return apartmentPrice * (downPaymentPercent / 100);
  }
}

/// Comparison between loan payment scenarios
class LoanComparison {
  final LoanScenario standardScenario;
  final LoanScenario reduceTermScenario;
  final LoanScenario reducePaymentScenario;

  LoanComparison({
    required this.standardScenario,
    required this.reduceTermScenario,
    required this.reducePaymentScenario,
  });

  // For backward compatibility
  LoanScenario get acceleratedScenario => reduceTermScenario;

  double get reduceTermInterestSavings {
    return standardScenario.totalInterestPaid -
        reduceTermScenario.totalInterestPaid;
  }

  int get reduceTermTimeSaved {
    return standardScenario.actualTermMonths -
        reduceTermScenario.actualTermMonths;
  }

  double get reducePaymentInterestSavings {
    return standardScenario.totalInterestPaid -
        reducePaymentScenario.totalInterestPaid;
  }

  int get reducePaymentTimeSaved {
    return standardScenario.actualTermMonths -
        reducePaymentScenario.actualTermMonths;
  }

  // Legacy getters for backward compatibility
  double get interestSavings => reduceTermInterestSavings;
  int get timeSavedMonths => reduceTermTimeSaved;
  double get totalSavings => interestSavings;
}
