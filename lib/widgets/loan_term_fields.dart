import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/loan.dart';
import '../services/app_settings_service.dart';
import '../utils/amount_input.dart';
import '../utils/month_date.dart';

/// The two ways to give a loan's repayment term. The user picks one.
enum LoanTermMode { offer, endDate }

/// The term a [LoanTermFields] describes. Either an [installment] with the
/// number of [months] (the bank's offer) or a [targetDate]; never both.
class LoanTerm {
  final double? installment;
  final int? months;
  final DateTime? targetDate;

  const LoanTerm({this.installment, this.months, this.targetDate});

  bool get isComplete =>
      (installment != null && months != null) || targetDate != null;
}

/// Term inputs of the add/edit loan dialogs: two cards, of which the user
/// selects exactly one.
///
/// - Option A: the monthly installment and number of months of the bank's
///   offer. The installment is kept as entered.
/// - Option B: the date by which the loan must be repaid. The sheet
///   calculates the monthly installment from it.
class LoanTermFields extends StatefulWidget {
  /// Amount still owed (EUR), for the installment preview of option B.
  final double outstanding;
  final Loan? initial;
  final ValueChanged<LoanTerm> onChanged;
  final Color accent;

  const LoanTermFields({
    super.key,
    required this.outstanding,
    required this.onChanged,
    this.initial,
    this.accent = const Color(0xFFFF6B6B),
  });

  @override
  State<LoanTermFields> createState() => _LoanTermFieldsState();
}

class _LoanTermFieldsState extends State<LoanTermFields> {
  late LoanTermMode _mode;
  final _installmentController = TextEditingController();
  final _monthsController = TextEditingController();
  DateTime? _endDate;

  @override
  void initState() {
    super.initState();
    final loan = widget.initial;
    final settings = AppSettingsService();
    if (loan?.installment != null) {
      _mode = LoanTermMode.offer;
      _installmentController.text =
          settings.convertFromEur(loan!.installment!).toStringAsFixed(2);
      if (loan.termMonths != null) {
        _monthsController.text = '${loan.termMonths}';
      }
    } else if (loan?.targetDate != null) {
      _mode = LoanTermMode.endDate;
      _endDate = loan!.targetDate;
    } else {
      _mode = LoanTermMode.offer;
    }
  }

  @override
  void dispose() {
    _installmentController.dispose();
    _monthsController.dispose();
    super.dispose();
  }

  LoanTerm get _term {
    switch (_mode) {
      case LoanTermMode.offer:
        final amount = parseAmount(_installmentController.text);
        final months = int.tryParse(_monthsController.text.trim());
        return LoanTerm(
          installment: amount != null && amount > 0
              ? AppSettingsService().convertToEur(amount)
              : null,
          months: months != null && months > 0 ? months : null,
        );
      case LoanTermMode.endDate:
        return LoanTerm(targetDate: _endDate);
    }
  }

  void _changed() {
    setState(() {});
    widget.onChanged(_term);
  }

  void _select(LoanTermMode mode) {
    if (_mode == mode) return;
    _mode = mode;
    _changed();
  }

  Future<void> _pickEndDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate != null && _endDate!.isAfter(now)
          ? _endDate!
          : DateTime(now.year + 1, now.month, 1),
      firstDate: DateTime(now.year, now.month, 1),
      lastDate: DateTime(now.year + 50),
      helpText: AppLocalizations.of(context).loanEndDatePick,
    );
    if (picked == null) return;
    // The sheet counts whole months, so the day doesn't matter.
    _endDate = DateTime(picked.year, picked.month, 1);
    _changed();
  }

  /// Option A: months and payoff month. Option B: the calculated installment.
  String? _preview(AppLocalizations t) {
    final term = _term;
    if (_mode == LoanTermMode.offer) {
      final months = term.months;
      if (months == null) return null;
      final now = DateTime.now();
      return t.loanTermPreview(
        months,
        monthYearLabel(DateTime(now.year, now.month + months, 1), t.localeName),
      );
    }
    final date = term.targetDate;
    if (date == null || widget.outstanding <= 0) return null;
    final months = monthsUntil(date);
    if (months <= 0) return null;
    return t.loanOptionDateResult(
        AppSettingsService().formatCurrency(widget.outstanding / months));
  }

  InputDecoration _decoration(String label, {String? prefix}) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
      prefixText: prefix,
      prefixStyle: TextStyle(color: widget.accent),
      enabledBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: widget.accent),
      ),
      focusedBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: widget.accent, width: 2),
      ),
    );
  }

  /// A selectable card; its inputs show only while it is selected, the other
  /// card stays collapsed so the choice is visible.
  Widget _card({
    required Key key,
    required LoanTermMode mode,
    required String title,
    required String hint,
    required Widget inputs,
  }) {
    final selected = _mode == mode;
    return InkWell(
      key: key,
      borderRadius: BorderRadius.circular(12),
      onTap: () => _select(mode),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected
              ? widget.accent.withValues(alpha: 0.10)
              : const Color(0xFF14161F),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? widget.accent : const Color(0xFF3A3F50),
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: selected ? widget.accent : const Color(0xFF6B7280),
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: selected ? Colors.white : const Color(0xFF9CA3AF),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(left: 28, top: 2),
              child: Text(
                hint,
                style: const TextStyle(color: Color(0xFF6B7280), fontSize: 12),
              ),
            ),
            if (selected) ...[const SizedBox(height: 8), inputs],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final symbol = AppSettingsService().currency.symbol;
    final preview = _preview(t);

    final previewText = preview == null
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              preview,
              style: TextStyle(
                color: widget.accent,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          t.loanTermLabel,
          style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 12),
        ),
        const SizedBox(height: 8),
        _card(
          key: const Key('loanTermOffer'),
          mode: LoanTermMode.offer,
          title: t.loanOptionOfferTitle,
          hint: t.loanOptionOfferHint,
          inputs: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                key: const Key('loanInstallment'),
                controller: _installmentController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                style: const TextStyle(color: Colors.white),
                decoration:
                    _decoration(t.loanInstallmentLabel, prefix: '$symbol '),
                onChanged: (_) => _changed(),
              ),
              TextField(
                key: const Key('loanMonths'),
                controller: _monthsController,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.white),
                decoration: _decoration(t.loanMonthsLabel),
                onChanged: (_) => _changed(),
              ),
              previewText,
            ],
          ),
        ),
        const SizedBox(height: 8),
        _card(
          key: const Key('loanTermEndDate'),
          mode: LoanTermMode.endDate,
          title: t.loanOptionDateTitle,
          hint: t.loanOptionDateHint,
          inputs: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                key: const Key('loanEndDate'),
                onTap: _pickEndDate,
                child: InputDecorator(
                  decoration: _decoration(t.loanEndDatePick),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _endDate == null
                              ? '—'
                              : monthYearLabel(_endDate!, t.localeName),
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                      Icon(Icons.calendar_month,
                          color: widget.accent, size: 18),
                    ],
                  ),
                ),
              ),
              previewText,
            ],
          ),
        ),
      ],
    );
  }
}
