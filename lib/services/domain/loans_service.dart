import '../../models/loan.dart';
import '../sheet_schema.dart';
import '../sheets_client.dart';
import 'fixed_expenses_service.dart';
import 'sheet_values.dart';

/// v2026.3 Loans sheet access (named range `Loans_Table`).
///
/// Input columns: A Name, B Principal, C Installment with L Term (months), or
/// D Target Payoff Date (one of the two), F Principal paid, J Interest paid
/// K Interest rate % and M Start date (optional). E/G/H/I are seeded formulas (months left,
/// outstanding, monthly payment, progress %); an installment in C drives E
/// and H, otherwise the date in D does. All inputs live on the [Loan]
/// model, so updates rewrite the whole input surface with blank padding.
class LoansService {
  static final LoansService _instance = LoansService._internal();
  factory LoansService() => _instance;
  LoansService._internal();

  final SheetsClient _client = SheetsClient();

  static double? _positive(double? value) =>
      value != null && value > 0 ? value : null;

  Future<List<Loan>?> fetchLoans() async {
    final rows = await _client.read(
      SheetSchema.rangeLoansTable,
      unformatted: true,
    );
    if (rows == null || rows.isEmpty) return null;

    final loans = <Loan>[];
    var index = 0;
    for (final row in rows.skip(1)) {
      if (rowIsEmpty(row)) break;
      index++;
      final name = asText(row[0]);
      loans.add(Loan(
        id: '${name}_$index',
        name: name,
        principalAmount: asDouble(cellAt(row, 1)) ?? 0.0,
        installment: _positive(asDouble(cellAt(row, 2))),
        targetDate: asDate(cellAt(row, 3)),
        monthsLeft: asInt(cellAt(row, 4)),
        totalPaymentsMade: asDouble(cellAt(row, 5)) ?? 0.0,
        interestPaid: _positive(asDouble(cellAt(row, 9))),
        interestRate: _positive(asDouble(cellAt(row, 10))),
        termMonths: _positive(asDouble(cellAt(row, 11)))?.round(),
        startDate: asDate(cellAt(row, 12)),
        outstandingBalance: asDouble(cellAt(row, 6)) ?? 0.0,
        monthlyPayment: asDouble(cellAt(row, 7)) ?? 0.0,
        completedFromExcel: asDouble(cellAt(row, 8)),
      ));
    }
    return loans;
  }

  Future<bool> updateLoans(List<Loan> loans) async {
    final loc = await _client.namedRange(SheetSchema.rangeLoansTable);
    if (loc == null) return false;

    final inputBlock = <List<Object?>>[
      for (final loan in loans)
        [
          loan.name,
          loan.principalAmount,
          loan.installment ?? '',
          loan.targetDate != null ? dateOut(loan.targetDate!) : '',
        ],
    ];
    final paidBlock = <List<Object?>>[
      for (final loan in loans) [loan.totalPaymentsMade],
    ];
    final interestBlock = <List<Object?>>[
      for (final loan in loans)
        [
          loan.interestPaid ?? '',
          loan.interestRate ?? '',
          loan.termMonths ?? '',
          loan.startDate != null ? dateOut(loan.startDate!) : '',
        ],
    ];
    while (inputBlock.length < loc.dataRowCount) {
      inputBlock.add(['', '', '', '']);
      paidBlock.add(['']);
      interestBlock.add(['', '', '', '']);
    }

    final lastRow = loc.firstDataRow1 + inputBlock.length - 1;
    final ok = await _client.writeBatch({
      loc.a1(row1: loc.firstDataRow1, row2: lastRow, col1: 0, col2: 3):
          inputBlock,
      loc.a1(row1: loc.firstDataRow1, row2: lastRow, col1: 5, col2: 5):
          paidBlock,
      loc.a1(row1: loc.firstDataRow1, row2: lastRow, col1: 9, col2: 12):
          interestBlock,
    });
    // Loan installments must count in the fixed total, even on sheets that
    // never had (or lost) the "Loan payments (auto)" row.
    if (ok) await FixedExpensesService().ensureLoanPaymentsRow();
    return ok;
  }

  Future<bool> addLoan(Loan loan) async {
    final loans = await fetchLoans();
    if (loans == null) return false;
    return updateLoans([...loans, loan]);
  }

  Future<bool> deleteLoan(Loan loan) async {
    final loans = await fetchLoans();
    if (loans == null) return false;
    loans.removeWhere(
        (existing) => existing.id == loan.id || existing.name == loan.name);
    return updateLoans(loans);
  }
}
