import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../utils/month_date.dart';

/// Picker of a loan's start month. Picking a month reports it through
/// [onChanged]; the dialog then fills in the estimated paid amounts, which the
/// user can still edit.
class LoanStartDateField extends StatelessWidget {
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;
  final Color accent;

  const LoanStartDateField({
    super.key,
    required this.value,
    required this.onChanged,
    this.accent = const Color(0xFFFF6B6B),
  });

  Future<void> _pick(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: value ?? DateTime(now.year, now.month, 1),
      firstDate: DateTime(now.year - 50),
      lastDate: DateTime(now.year, now.month + 1, 0),
      helpText: AppLocalizations.of(context).loanStartDate,
    );
    if (picked == null) return;
    // Whole months are counted, so the day doesn't matter.
    onChanged(DateTime(picked.year, picked.month, 1));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          key: const Key('loanStartDate'),
          onTap: () => _pick(context),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: t.loanStartDate,
              labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
              enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: accent),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    value == null ? '—' : monthYearLabel(value!, t.localeName),
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
                if (value != null)
                  InkWell(
                    onTap: () => onChanged(null),
                    child: const Icon(Icons.clear,
                        color: Color(0xFF9CA3AF), size: 18),
                  ),
                const SizedBox(width: 8),
                Icon(Icons.calendar_month, color: accent, size: 18),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          t.loanStartDateHint,
          style: const TextStyle(color: Color(0xFF6B7280), fontSize: 12),
        ),
      ],
    );
  }
}
