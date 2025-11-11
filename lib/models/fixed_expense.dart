class FixedExpense {
  final String category;
  final double amount;

  FixedExpense({
    required this.category,
    required this.amount,
  });

  factory FixedExpense.fromMap(Map<String, dynamic> map) {
    return FixedExpense(
      category: map['category'] as String,
      amount: map['amount'] as double,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'category': category,
      'amount': amount,
    };
  }

  FixedExpense copyWith({
    String? category,
    double? amount,
  }) {
    return FixedExpense(
      category: category ?? this.category,
      amount: amount ?? this.amount,
    );
  }
}
