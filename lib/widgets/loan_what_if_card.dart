import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../models/loan.dart';
import '../services/app_settings_service.dart';
import '../utils/amount_input.dart';

/// In-place "what if I pay extra?" calculator for a specific loan.
///
/// Takes the loan's remaining balance and current monthly payment and shows
/// how an extra monthly amount shortens the payoff. Loans carry no interest
/// rate (the payment already includes it), so this is plain division.
/// Self-contained (no sheet writes).
class LoanWhatIfCard extends StatefulWidget {
  final Loan loan;
  const LoanWhatIfCard({super.key, required this.loan});

  @override
  State<LoanWhatIfCard> createState() => _LoanWhatIfCardState();
}

class _LoanWhatIfCardState extends State<LoanWhatIfCard> {
  static const _purple = Color(0xFFFF6B6B);
  static const _mint = Color(0xFF4ECDC4);
  static const _card = Color(0xFF1E2432);
  static const _field = Color(0xFF2A3142);
  static const _muted = Color(0xFF9CA3AF);

  final _extraController = TextEditingController();
  double _extra = 0;

  @override
  void dispose() {
    _extraController.dispose();
    super.dispose();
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

    final rate = loan.effectiveRate;
    final baseMonths = monthsToRepay(balance, basePay, ratePercent: rate);
    final extraMonths =
        monthsToRepay(balance, basePay + _extra, ratePercent: rate);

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
          Row(
            children: [
              const Icon(Icons.calculate_outlined, color: _purple, size: 20),
              const SizedBox(width: 8),
              Text(
                AppLocalizations.of(context).whatIfTitle,
                style: const TextStyle(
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
                ? AppLocalizations.of(context).whatIfPaidOff
                : !canModel
                    ? AppLocalizations.of(context).whatIfNoPayment
                    : AppLocalizations.of(context)
                        .whatIfModel(settings.formatCurrency(basePay)),
            style: const TextStyle(color: _muted, fontSize: 12),
          ),
          if (canModel) ...[
            const SizedBox(height: 16),
            TextField(
              controller: _extraController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(color: Colors.white, fontSize: 18),
              onChanged: (v) => setState(
                  () => _extra = settings.convertToEur(parseAmount(v) ?? 0)),
              decoration: InputDecoration(
                labelText: AppLocalizations.of(context).loanCalcExtraPerMonth,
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
            _resultRow(
              AppLocalizations.of(context).whatIfPayoffTime,
              _months(baseMonths),
              _extra > 0 ? _months(extraMonths) : null,
            ),
            if (_extra > 0) ...[
              const SizedBox(height: 14),
              _savingsBanner(monthsSaved: baseMonths - extraMonths),
            ],
          ],
        ],
      ),
    );
  }

  String _months(int m) {
    final y = m ~/ 12;
    final r = m % 12;
    final t = AppLocalizations.of(context);
    if (y == 0) return t.lcMonthsShort(m);
    if (r == 0) return t.whatIfYears(y);
    return t.lcPeriodYearsMonths(y, r);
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
            ? AppLocalizations.of(context).whatIfAddAmount
            : AppLocalizations.of(context).whatIfSooner(_months(monthsSaved)),
        style: const TextStyle(
          color: _mint,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
