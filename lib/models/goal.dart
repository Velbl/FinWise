/// Reserved goal name that flags a goal as the user's emergency fund. The app
/// surfaces this goal as a dedicated card (target = desired safety net, current
/// = saved so far) and hides it from the ordinary goals list.
const String kEmergencyFundName = 'Emergency Fund';

class Goal {
  final String id;
  final String name;
  final double targetAmount;
  final double currentAmount;
  final double monthlyAmount;
  final DateTime? deadline;
  final int? monthsLeft; // From Excel "Number of months left" column
  final double? completedPercentage; // From Excel "Completed" column
  final double? remainingFromExcel; // From Excel "Remaining" column

  Goal({
    required this.id,
    required this.name,
    required this.targetAmount,
    required this.currentAmount,
    required this.monthlyAmount,
    this.deadline,
    this.monthsLeft,
    this.completedPercentage,
    this.remainingFromExcel,
  });

  /// Whether this goal is the reserved emergency fund.
  bool get isEmergencyFund =>
      name.trim().toLowerCase() == kEmergencyFundName.toLowerCase();

  /// Use Excel's completed percentage if available, otherwise calculate
  double get progress => completedPercentage != null
      ? (completedPercentage! / 100).clamp(0.0, 1.0)
      : (targetAmount > 0
          ? (currentAmount / targetAmount).clamp(0.0, 1.0)
          : 0.0);

  /// Use Excel's remaining amount if available, otherwise calculate
  double get remainingAmount =>
      remainingFromExcel ??
      (targetAmount - currentAmount).clamp(0.0, double.infinity);

  /// Use Excel's completed percentage if available, otherwise calculate
  int get progressPercentage =>
      completedPercentage?.round() ?? (progress * 100).round();

  /// Use Excel's months left if available, otherwise calculate
  int get monthsUntilTarget {
    if (monthsLeft != null) return monthsLeft!;

    if (deadline == null) return 0;

    final now = DateTime.now();
    if (deadline!.isBefore(now)) return 0;

    // Calculate difference in months
    int months =
        (deadline!.year - now.year) * 12 + (deadline!.month - now.month);

    // If we haven't reached the day of the month yet, don't count the current month
    if (deadline!.day < now.day) {
      months--;
    }

    return months.clamp(0, double.infinity.toInt());
  }

  factory Goal.fromMap(Map<String, dynamic> map) {
    return Goal(
      id: map['id'] as String,
      name: map['name'] as String,
      targetAmount: map['targetAmount'] as double,
      currentAmount: map['currentAmount'] as double,
      monthlyAmount: map['monthlyAmount'] as double,
      deadline: map['deadline'] != null
          ? DateTime.parse(map['deadline'] as String)
          : null,
      monthsLeft: map['monthsLeft'] as int?,
      completedPercentage: map['completedPercentage'] as double?,
      remainingFromExcel: map['remainingFromExcel'] as double?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'targetAmount': targetAmount,
      'currentAmount': currentAmount,
      'monthlyAmount': monthlyAmount,
      'deadline': deadline?.toIso8601String(),
      'monthsLeft': monthsLeft,
      'completedPercentage': completedPercentage,
      'remainingFromExcel': remainingFromExcel,
    };
  }

  Goal copyWith({
    String? id,
    String? name,
    double? targetAmount,
    double? currentAmount,
    double? monthlyAmount,
    DateTime? deadline,
    int? monthsLeft,
    double? completedPercentage,
    double? remainingFromExcel,
  }) {
    return Goal(
      id: id ?? this.id,
      name: name ?? this.name,
      targetAmount: targetAmount ?? this.targetAmount,
      currentAmount: currentAmount ?? this.currentAmount,
      monthlyAmount: monthlyAmount ?? this.monthlyAmount,
      deadline: deadline ?? this.deadline,
      monthsLeft: monthsLeft ?? this.monthsLeft,
      completedPercentage: completedPercentage ?? this.completedPercentage,
      remainingFromExcel: remainingFromExcel ?? this.remainingFromExcel,
    );
  }
}
