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

  /// Optional annual nominal rate in percent (Loans!K). Overrides the rate
  /// derived from the installment and [termMonths] (e.g. after a change of a
  /// variable rate).
  final double? interestRate;

  /// Number of installments of the bank's offer (Loans!L), with the
  /// [installment]. Null for loans given by a payoff date.
  final int? termMonths;

  /// Optional first month of the loan (Loans!M). Only used to estimate the
  /// principal and interest paid so far.
  final DateTime? startDate;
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
    this.termMonths,
    this.startDate,
    this.completedFromExcel,
  });

  /// Annual nominal rate used for interest: the entered rate, else the one
  /// implied by the installment, the number of months and the principal.
  double? get effectiveRate {
    final entered = interestRate;
    if (entered != null && entered > 0) return entered;
    final months = termMonths;
    final pay = installment;
    if (months == null || months <= 0 || pay == null || pay <= 0) return null;
    final implied = impliedAnnualRate(principalAmount, pay, months);
    return implied > 0 ? implied : null;
  }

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
      termMonths: map['termMonths'] as int?,
      startDate: map['startDate'] != null
          ? DateTime.parse(map['startDate'] as String)
          : null,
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
      'termMonths': termMonths,
      'startDate': startDate?.toIso8601String(),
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
    int? termMonths,
    bool clearTermMonths = false,
    DateTime? startDate,
    bool clearStartDate = false,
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
      termMonths: clearTermMonths ? null : termMonths ?? this.termMonths,
      startDate: clearStartDate ? null : startDate ?? this.startDate,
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

/// Annual nominal rate (percent) at which [months] installments of
/// [installment] repay [principal] (the sheet's RATE). 0 when the installments
/// only add up to the principal or less.
double impliedAnnualRate(double principal, double installment, int months) {
  if (principal <= 0 || installment <= 0 || months <= 0) return 0;
  if (installment * months <= principal) return 0;
  // Present value of the installments at monthly rate r, minus the principal.
  double gap(double r) =>
      installment * (1 - math.pow(1 + r, -months)) / r - principal;
  var low = 1e-9;
  var high = 1.0;
  for (var i = 0; i < 200; i++) {
    final mid = (low + high) / 2;
    if (gap(mid) > 0) {
      low = mid;
    } else {
      high = mid;
    }
  }
  return (low + high) / 2 * 1200;
}

/// What closing a month adds to a loan: the installment minus the month's
/// interest is principal (at most what is left). Null when the loan has no
/// installment or rate (entered or implied by its term), or nothing is owed.
LoanMonthSplit? loanMonthAccrual(Loan loan) {
  final installment = loan.installment;
  final rate = loan.effectiveRate;
  if (installment == null || installment <= 0) return null;
  if (rate == null || rate <= 0 || loan.outstandingBalance <= 0) return null;
  final interest = monthlyInterest(loan.outstandingBalance, rate);
  final principal =
      (installment - interest).clamp(0.0, loan.outstandingBalance).toDouble();
  return LoanMonthSplit(principal, interest);
}

/// Principal and interest paid since a loan's start month; a starting value
/// the user can still edit.
class LoanPaidEstimate {
  final double principal;
  final double interest;
  const LoanPaidEstimate(this.principal, this.interest);
}

/// Estimates what was paid on [principal] since [start] with a monthly
/// [installment]: one installment for each month from the start month to the
/// current one. With the annual nominal [ratePercent] each installment first
/// covers the month's interest; without it all of it is principal. Never more
/// than [principal] in total.
LoanPaidEstimate estimateLoanPaid({
  required double principal,
  required double installment,
  double? ratePercent,
  required DateTime start,
  DateTime? now,
}) {
  if (principal <= 0 || installment <= 0) return const LoanPaidEstimate(0, 0);
  final today = now ?? DateTime.now();
  final elapsed = (today.year - start.year) * 12 + today.month - start.month;
  var outstanding = principal;
  var paidPrincipal = 0.0;
  var paidInterest = 0.0;
  for (var i = 0; i < elapsed && i < 1200 && outstanding > 0; i++) {
    final interest = monthlyInterest(outstanding, ratePercent);
    final part = (installment - interest).clamp(0.0, outstanding).toDouble();
    outstanding -= part;
    paidPrincipal += part;
    paidInterest += interest;
  }
  return LoanPaidEstimate(paidPrincipal, paidInterest);
}

/// One month's split of an installment.
class LoanMonthSplit {
  final double principal;
  final double interest;
  const LoanMonthSplit(this.principal, this.interest);
}
