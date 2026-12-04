import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/loan.dart';
import '../services/app_settings_service.dart';
import '../utils/amount_input.dart';
import '../utils/month_date.dart';

/// How a loan's repayment term is given.
enum LoanTermMode { installment, endDate, months }

/// The term a [LoanTermFields] describes. Exactly one of [installment]
/// (EUR per month) and [targetDate] is set when the term is complete.
class LoanTerm {
  final double? installment;
  final DateTime? targetDate;

  const LoanTerm({this.installment, this.targetDate});

  bool get isComplete => installment != null || targetDate != null;
}

/// Term inputs of the add/edit loan dialogs: a fixed monthly installment, the
/// month of the last installment, or a number of months. The sheet stores
/// the installment (Loans!C) or the payoff date (Loans!D); months become a
/// date. A preview shows the months left and the payoff month.
class LoanTermFields extends StatefulWidget {
  /// Amount still owed (EUR), for the preview of the installment mode.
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
      _mode = LoanTermMode.installment;
      _installmentController.text =
          settings.convertFromEur(loan!.installment!).toStringAsFixed(2);
    } else if (loan?.targetDate != null) {
      _mode = LoanTermMode.endDate;
      _endDate = loan!.targetDate;
    } else {
      _mode = LoanTermMode.installment;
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
      case LoanTermMode.installment:
        final amount = parseAmount(_installmentController.text);
        return LoanTerm(
          installment: amount != null && amount > 0
              ? AppSettingsService().convertToEur(amount)
              : null,
        );
      case LoanTermMode.endDate:
        return LoanTerm(targetDate: _endDate);
      case LoanTermMode.months:
        final months = int.tryParse(_monthsController.text.trim());
        return LoanTerm(
          targetDate:
              months != null && months > 0 ? dateFromMonths(months) : null,
        );
    }
  }

  void _changed() {
    setState(() {});
    widget.onChanged(_term);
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

  String? _preview(AppLocalizations t) {
    final term = _term;
    int? months;
    DateTime? payoff;
    if (term.installment != null) {
      months = monthsToRepay(widget.outstanding, term.installment!);
      final now = DateTime.now();
      payoff = DateTime(now.year, now.month + months, 1);
    } else if (term.targetDate != null) {
      payoff = term.targetDate;
      months = monthsUntil(payoff!);
    }
    if (months == null || payoff == null) return null;
    return t.loanTermPreview(months, monthYearLabel(payoff, t.localeName));
  }

  InputDecoration _decoration(String label, {String? prefix, String? suffix}) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
      prefixText: prefix,
      prefixStyle: TextStyle(color: widget.accent),
      suffixText: suffix,
      suffixStyle: TextStyle(color: widget.accent),
      enabledBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: widget.accent),
      ),
      focusedBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: widget.accent, width: 2),
      ),
    );
  }

  Widget _input(AppLocalizations t) {
    final symbol = AppSettingsService().currency.symbol;
    switch (_mode) {
      case LoanTermMode.installment:
        return TextField(
          key: const Key('loanInstallment'),
          controller: _installmentController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: const TextStyle(color: Colors.white),
          decoration: _decoration(t.loanInstallmentLabel, prefix: '$symbol '),
          onChanged: (_) => _changed(),
        );
      case LoanTermMode.endDate:
        return InkWell(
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
                Icon(Icons.calendar_month, color: widget.accent, size: 18),
              ],
            ),
          ),
        );
      case LoanTermMode.months:
        return TextField(
          key: const Key('loanMonths'),
          controller: _monthsController,
          keyboardType: TextInputType.number,
          style: const TextStyle(color: Colors.white),
          decoration: _decoration(t.loanMonthsLabel),
          onChanged: (_) => _changed(),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final preview = _preview(t);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          t.loanTermLabel,
          style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 12),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<LoanTermMode>(
            key: const Key('loanTermMode'),
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              foregroundColor: Colors.white,
              selectedForegroundColor: Colors.white,
              selectedBackgroundColor: widget.accent.withValues(alpha: 0.35),
              side: const BorderSide(color: Color(0xFF3A3F50)),
              textStyle: const TextStyle(fontSize: 12),
              visualDensity: VisualDensity.compact,
            ),
            segments: [
              ButtonSegment(
                  value: LoanTermMode.installment,
                  label: Text(t.loanTermInstallment)),
              ButtonSegment(
                  value: LoanTermMode.endDate, label: Text(t.loanTermEndDate)),
              ButtonSegment(
                  value: LoanTermMode.months, label: Text(t.loanTermMonths)),
            ],
            selected: {_mode},
            onSelectionChanged: (s) {
              _mode = s.first;
              _changed();
            },
          ),
        ),
        const SizedBox(height: 8),
        _input(t),
        if (preview != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              preview,
              style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 12),
            ),
          ),
      ],
    );
  }
}
