import 'package:flutter/material.dart';
import '../models/loan.dart';
import '../services/app_settings_service.dart';

/// In-place "what if I pay extra?" calculator for a specific loan.
///
/// Simulates the loan's actual remaining balance and current monthly payment,
/// then shows how an extra monthly amount shortens the payoff and cuts total
/// interest. Self-contained (no sheet writes) — pure local modelling.
class LoanWhatIfCard extends StatefulWidget {
  final Loan loan;
  const LoanWhatIfCard({super.key, required this.loan});

  @override
  State<LoanWhatIfCard> createState() => _LoanWhatIfCardState();
}

class _PayoffResult {
  final int months;
  final double interest;
  final bool valid; // false if the payment can't cover monthly interest
  const _PayoffResult(this.months, this.interest, this.valid);
}

class _LoanWhatIfCardState extends State<LoanWhatIfCard> {
  static const _purple = Color(0xFF9B59B6);
  static const _mint = Color(0xFF4ECDC4);
  static const _card = Color(0xFF1E2432);
  static const _field = Color(0xFF252B3B);
  static const _muted = Color(0xFF9CA3AF);

  final _extraController = TextEditingController();
  double _extra = 0;

  @override
  void dispose() {
    _extraController.dispose();
    super.dispose();
  }

  /// Amortise [balance] at [annualRate]% with a fixed total monthly [pay].
  _PayoffResult _simulate(double balance, double annualRate, double pay) {
    if (pay <= 0) return const _PayoffResult(0, 0, false);
    final r = annualRate / 100 / 12;
    var bal = balance;
    var interest = 0.0;
    var months = 0;
    while (bal > 0.01 && months < 1200) {
      final i = bal * r;
      final principal = pay - i;
      if (principal <= 0.01) return const _PayoffResult(0, 0, false);
      bal -= principal;
      interest += i;
      months++;
    }
    return _PayoffResult(months, interest, true);
  }

  @override
  Widget build(BuildContext context) {
    final settings = AppSettingsService();
    final loan = widget.loan;
    final balance = loan.outstandingBalance;
    final basePay = loan.monthlyPayment;
    final symbol = settings.currency.symbol;

    final paidOff = balance <= 0.01;
    final canModel = !paidOff && basePay > 0;

    final base = _simulate(balance, loan.interestRate, basePay);
    final withExtra = _simulate(balance, loan.interestRate, basePay + _extra);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _purple.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.calculate_outlined, color: _purple, size: 20),
              SizedBox(width: 8),
              Text(
                'What if I pay extra?',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            paidOff
                ? 'This loan is already paid off. 🎉'
                : !canModel
                    ? 'Add a monthly payment to this loan to model extra payments.'
                    : 'Model an extra amount on top of your '
                        '${settings.formatCurrency(basePay)} monthly payment.',
            style: const TextStyle(color: _muted, fontSize: 12),
          ),
          if (canModel) ...[
            const SizedBox(height: 16),
            TextField(
              controller: _extraController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(color: Colors.white, fontSize: 18),
              onChanged: (v) =>
                  setState(() => _extra = double.tryParse(v.trim()) ?? 0),
              decoration: InputDecoration(
                labelText: 'Extra per month',
                labelStyle: const TextStyle(color: _muted),
                prefixText: '$symbol ',
                prefixStyle: const TextStyle(color: _purple, fontSize: 18),
                filled: true,
                fillColor: _field,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _purple, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (!base.valid)
              const Text(
                'The current monthly payment barely covers interest — '
                'increase it to make progress.',
                style: TextStyle(color: Color(0xFFFF6B6B), fontSize: 13),
              )
            else ...[
              _resultRow(
                'Payoff time',
                _months(base.months),
                _extra > 0 && withExtra.valid
                    ? _months(withExtra.months)
                    : null,
              ),
              const SizedBox(height: 10),
              _resultRow(
                'Total interest',
                settings.formatCurrency(base.interest),
                _extra > 0 && withExtra.valid
                    ? settings.formatCurrency(withExtra.interest)
                    : null,
              ),
              if (_extra > 0 && withExtra.valid) ...[
                const SizedBox(height: 14),
                _savingsBanner(
                  monthsSaved: base.months - withExtra.months,
                  interestSaved: base.interest - withExtra.interest,
                  settings: settings,
                ),
              ],
            ],
          ],
        ],
      ),
    );
  }

  String _months(int m) {
    final y = m ~/ 12;
    final r = m % 12;
    if (y == 0) return '$m mo';
    if (r == 0) return '${y}y';
    return '${y}y ${r}m';
  }

  Widget _resultRow(String label, String base, String? after) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: _muted, fontSize: 13)),
        Row(
          children: [
            Text(
              base,
              style: TextStyle(
                color: after != null ? _muted : Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w500,
                decoration: after != null ? TextDecoration.lineThrough : null,
              ),
            ),
            if (after != null) ...[
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6),
                child: Icon(Icons.arrow_forward, color: _muted, size: 14),
              ),
              Text(
                after,
                style: const TextStyle(
                  color: _mint,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _savingsBanner({
    required int monthsSaved,
    required double interestSaved,
    required AppSettingsService settings,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _mint.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        monthsSaved <= 0
            ? 'Add an amount to see your savings.'
            : 'Pay off ${_months(monthsSaved)} sooner and save '
                '${settings.formatCurrency(interestSaved)} in interest.',
        style: const TextStyle(
          color: _mint,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
