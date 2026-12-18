import 'dart:math' as math;

class Loan {
  final String id;
  final String name;
  final double principalAmount;
  final DateTime? targetDate; // Target date for loan payoff
  final int?
      monthsLeft; // From Excel "Number of months left" column (calculated)
  final double monthlyPayment; // From Excel (calculated)
  /// Fixed monthly installment the user entered (Loans!C), or null when the
  /// term comes from the target date.
  final double? installment;
  final double outstandingBalance; // From Excel (calculated)
  /// Principal paid so far (glavnica, Loans!F). Editable; the user updates it
  /// monthly. Outstanding = principal - principal paid.
  final double totalPaymentsMade;

  /// Optional interest paid so far (kamata, Loans!J). Reference only.
  final double? interestPaid;

  /// Optional interest rate in percent (Loans!K). Reference only.
  final double? interestRate;
  final double?
      completedFromExcel; // From Excel "Completed" column (percentage)

  Loan({
    required this.id,
    required this.name,
    required this.principalAmount,
    this.targetDate,
    this.monthsLeft,
    required this.monthlyPayment,
    this.installment,
    required this.outstandingBalance,
    required this.totalPaymentsMade,
    this.interestPaid,
    this.interestRate,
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
      installment: (map['installment'] as num?)?.toDouble(),
      outstandingBalance: (map['outstandingBalance'] as num).toDouble(),
      totalPaymentsMade: (map['totalPaymentsMade'] as num).toDouble(),
      interestPaid: (map['interestPaid'] as num?)?.toDouble(),
      interestRate: (map['interestRate'] as num?)?.toDouble(),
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
      'installment': installment,
      'outstandingBalance': outstandingBalance,
      'totalPaymentsMade': totalPaymentsMade,
      'interestPaid': interestPaid,
      'interestRate': interestRate,
      'completedFromExcel': completedFromExcel,
    };
  }

  /// [clearTargetDate] / [clearInstallment] switch a loan between the two
  /// ways of setting its term (a null argument keeps the current value).
  Loan copyWith({
    String? id,
    String? name,
    double? principalAmount,
    DateTime? targetDate,
    bool clearTargetDate = false,
    int? monthsLeft,
    double? monthlyPayment,
    double? installment,
    bool clearInstallment = false,
    double? outstandingBalance,
    double? totalPaymentsMade,
    double? interestPaid,
    bool clearInterestPaid = false,
    double? interestRate,
    bool clearInterestRate = false,
    double? completedFromExcel,
  }) {
    return Loan(
      id: id ?? this.id,
      name: name ?? this.name,
      principalAmount: principalAmount ?? this.principalAmount,
      targetDate: clearTargetDate ? null : targetDate ?? this.targetDate,
      monthsLeft: monthsLeft ?? this.monthsLeft,
      monthlyPayment: monthlyPayment ?? this.monthlyPayment,
      installment: clearInstallment ? null : installment ?? this.installment,
      outstandingBalance: outstandingBalance ?? this.outstandingBalance,
      totalPaymentsMade: totalPaymentsMade ?? this.totalPaymentsMade,
      interestPaid:
          clearInterestPaid ? null : interestPaid ?? this.interestPaid,
      interestRate:
          clearInterestRate ? null : interestRate ?? this.interestRate,
      completedFromExcel: completedFromExcel ?? this.completedFromExcel,
    );
  }
}

/// Whole months from the start of this month to [target] (0 when past).
int monthsUntil(DateTime target, {DateTime? now}) {
  final today = now ?? DateTime.now();
  final months = (target.year - today.year) * 12 + target.month - today.month;
  return months < 0 ? 0 : months;
}

/// Interest of one month on [outstanding] at the bank's annual nominal
/// [ratePercent] (monthly interest = outstanding * rate / 12).
double monthlyInterest(double outstanding, double? ratePercent) {
  if (outstanding <= 0 || ratePercent == null || ratePercent <= 0) return 0;
  return outstanding * ratePercent / 1200;
}

/// Months needed to repay [outstanding] at [installment] a month, with the
/// annual nominal [ratePercent] when known. Returns 0 when nothing is owed
/// and [neverRepaid] when the installment doesn't cover the interest.
int monthsToRepay(double outstanding, double installment,
    {double? ratePercent, int neverRepaid = 0}) {
  if (outstanding <= 0 || installment <= 0) return 0;
  if (ratePercent == null || ratePercent <= 0) {
    return (outstanding / installment - 1e-9).ceil();
  }
  final r = ratePercent / 1200;
  if (installment <= outstanding * r) return neverRepaid;
  // NPER: n = -ln(1 - r * PV / PMT) / ln(1 + r)
  final n = -math.log(1 - r * outstanding / installment) / math.log(1 + r);
  return (n - 1e-9).ceil();
}

/// What closing a month adds to a loan: the installment minus the month's
/// interest is principal (at most what is left). Null when the loan has no
/// installment or rate, or nothing is owed.
LoanMonthSplit? loanMonthAccrual(Loan loan) {
  final installment = loan.installment;
  final rate = loan.interestRate;
  if (installment == null || installment <= 0) return null;
  if (rate == null || rate <= 0 || loan.outstandingBalance <= 0) return null;
  final interest = monthlyInterest(loan.outstandingBalance, rate);
  final principal =
      (installment - interest).clamp(0.0, loan.outstandingBalance).toDouble();
  return LoanMonthSplit(principal, interest);
}

/// One month's split of an installment.
class LoanMonthSplit {
  final double principal;
  final double interest;
  const LoanMonthSplit(this.principal, this.interest);
}
