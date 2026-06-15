class Loan {
  final String id;
  final String name;
  final double principalAmount;
  final DateTime? targetDate; // Target date for loan payoff
  final int?
      monthsLeft; // From Excel "Number of months left" column (calculated)
  final double monthlyPayment; // From Excel (calculated)
  final double interestRate; // Editable
  final double outstandingBalance; // From Excel (calculated)
  final double totalPaymentsMade; // Editable - main column user updates monthly
  final double?
      completedFromExcel; // From Excel "Completed" column (percentage)

  Loan({
    required this.id,
    required this.name,
    required this.principalAmount,
    this.targetDate,
    this.monthsLeft,
    required this.monthlyPayment,
    required this.interestRate,
    required this.outstandingBalance,
    required this.totalPaymentsMade,
    this.completedFromExcel,
  });

  /// Use Excel's completed percentage if available, otherwise calculate from principal/outstanding
  int get completionPercentage {
    if (completedFromExcel != null) {
      return completedFromExcel!.round().clamp(0, 100);
    }
    if (principalAmount <= 0) return 0;
    final paidAmount = principalAmount - outstandingBalance;
    return ((paidAmount / principalAmount) * 100).clamp(0, 100).round();
  }

  /// Calculate remaining amount to pay
  double get remainingAmount => outstandingBalance.clamp(0, double.infinity);

  /// Check if loan is fully paid
  bool get isFullyPaid => outstandingBalance <= 0;

  /// Get months until target date
  int get monthsUntilTarget {
    if (monthsLeft != null) return monthsLeft!;

    if (targetDate == null) return 0;

    final now = DateTime.now();
    if (targetDate!.isBefore(now)) return 0;

    int months =
        (targetDate!.year - now.year) * 12 + (targetDate!.month - now.month);
    if (targetDate!.day < now.day) {
      months--;
    }
    return months.clamp(0, double.infinity.toInt());
  }

  factory Loan.fromMap(Map<String, dynamic> map) {
    return Loan(
      id: map['id'] as String,
      name: map['name'] as String,
      principalAmount: (map['principalAmount'] as num).toDouble(),
      targetDate: map['targetDate'] != null
          ? DateTime.parse(map['targetDate'] as String)
          : null,
      monthsLeft: map['monthsLeft'] as int?,
      monthlyPayment: (map['monthlyPayment'] as num).toDouble(),
      interestRate: (map['interestRate'] as num).toDouble(),
      outstandingBalance: (map['outstandingBalance'] as num).toDouble(),
      totalPaymentsMade: (map['totalPaymentsMade'] as num).toDouble(),
      completedFromExcel: map['completedFromExcel'] != null
          ? (map['completedFromExcel'] as num).toDouble()
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'principalAmount': principalAmount,
      'targetDate': targetDate?.toIso8601String(),
      'monthsLeft': monthsLeft,
      'monthlyPayment': monthlyPayment,
      'interestRate': interestRate,
      'outstandingBalance': outstandingBalance,
      'totalPaymentsMade': totalPaymentsMade,
      'completedFromExcel': completedFromExcel,
    };
  }

  Loan copyWith({
    String? id,
    String? name,
    double? principalAmount,
    DateTime? targetDate,
    int? monthsLeft,
    double? monthlyPayment,
    double? interestRate,
    double? outstandingBalance,
    double? totalPaymentsMade,
    double? completedFromExcel,
  }) {
    return Loan(
      id: id ?? this.id,
      name: name ?? this.name,
      principalAmount: principalAmount ?? this.principalAmount,
      targetDate: targetDate ?? this.targetDate,
      monthsLeft: monthsLeft ?? this.monthsLeft,
      monthlyPayment: monthlyPayment ?? this.monthlyPayment,
      interestRate: interestRate ?? this.interestRate,
      outstandingBalance: outstandingBalance ?? this.outstandingBalance,
      totalPaymentsMade: totalPaymentsMade ?? this.totalPaymentsMade,
      completedFromExcel: completedFromExcel ?? this.completedFromExcel,
    );
  }
}
