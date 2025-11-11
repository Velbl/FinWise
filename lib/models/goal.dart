class Goal {
  final String id;
  final String name;
  final double targetAmount;
  final double currentAmount;
  final double monthlyAmount;
  final DateTime? deadline;

  Goal({
    required this.id,
    required this.name,
    required this.targetAmount,
    required this.currentAmount,
    required this.monthlyAmount,
    this.deadline,
  });

  double get progress => targetAmount > 0 ? (currentAmount / targetAmount).clamp(0.0, 1.0) : 0.0;

  double get remainingAmount => (targetAmount - currentAmount).clamp(0.0, double.infinity);

  int get progressPercentage => (progress * 100).round();

  factory Goal.fromMap(Map<String, dynamic> map) {
    return Goal(
      id: map['id'] as String,
      name: map['name'] as String,
      targetAmount: map['targetAmount'] as double,
      currentAmount: map['currentAmount'] as double,
      monthlyAmount: map['monthlyAmount'] as double,
      deadline: map['deadline'] != null ? DateTime.parse(map['deadline'] as String) : null,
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
    };
  }

  Goal copyWith({
    String? id,
    String? name,
    double? targetAmount,
    double? currentAmount,
    double? monthlyAmount,
    DateTime? deadline,
  }) {
    return Goal(
      id: id ?? this.id,
      name: name ?? this.name,
      targetAmount: targetAmount ?? this.targetAmount,
      currentAmount: currentAmount ?? this.currentAmount,
      monthlyAmount: monthlyAmount ?? this.monthlyAmount,
      deadline: deadline ?? this.deadline,
    );
  }
}
