/// One row of the Assets table (see `SheetSchema.assetsTable`). Amounts are
/// EUR, like everywhere in the models.
class Asset {
  final String id;
  final String name;

  /// What the asset cost, without purchase costs.
  final double paid;
  final double valueNow;

  /// Optional taxes and fees paid when buying; null when empty.
  final double? purchaseCosts;

  /// Whole number: 3 = 3% of the value is lost when selling.
  final double sellingCostPercent;

  /// Name of a loan in the Loans table, or null.
  final String? linkedLoan;

  /// Outstanding principal of the linked loan (formula, 0 without a link).
  final double loanOutstanding;

  /// Value now − loan outstanding − selling costs (formula).
  final double potential;

  /// Value now − paid − purchase costs − interest paid on the linked loan
  /// (formula).
  final double profit;

  const Asset({
    required this.id,
    required this.name,
    required this.paid,
    required this.valueNow,
    this.purchaseCosts,
    this.sellingCostPercent = 0,
    this.linkedLoan,
    this.loanOutstanding = 0,
    this.potential = 0,
    this.profit = 0,
  });

  /// A new asset as the user enters it; the sheet computes the rest.
  const Asset.input({
    required this.name,
    required this.paid,
    required this.valueNow,
    this.purchaseCosts,
    this.sellingCostPercent = 0,
    this.linkedLoan,
  })  : id = '',
        loanOutstanding = 0,
        potential = 0,
        profit = 0;

  bool get hasLoan => linkedLoan != null;

  /// What selling would cost, from [valueNow].
  double get sellingCosts => valueNow * sellingCostPercent / 100;

  /// What counts toward net worth: value minus the linked loan.
  double get netValue => valueNow - loanOutstanding;
}
