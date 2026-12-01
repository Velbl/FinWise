import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../providers/finance_data_provider.dart';
import '../services/app_settings_service.dart';
import '../services/finance_repository.dart';
import '../utils/amount_input.dart';

/// Edit the income every new month starts with.
Future<void> showMonthlyIncomeSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: const Color(0xFF1E2432),
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => const _MonthlyIncomeSheet(),
  );
}

class _MonthlyIncomeSheet extends StatefulWidget {
  const _MonthlyIncomeSheet();

  @override
  State<_MonthlyIncomeSheet> createState() => _MonthlyIncomeSheetState();
}

class _MonthlyIncomeSheetState extends State<_MonthlyIncomeSheet> {
  static const _mint = Color(0xFF4ECDC4);
  static const _red = Color(0xFFFF6B6B);
  static const _muted = Color(0xFF9CA3AF);

  final _controller = TextEditingController();
  bool _loading = true;
  bool _saving = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final income = await FinanceRepository().fetchMonthlyIncome();
    if (!mounted) return;
    setState(() {
      _loading = false;
      _failed = income == null;
      if (income != null) {
        _controller.text =
            AppSettingsService().convertFromEur(income).toStringAsFixed(2);
      }
    });
  }

  Future<void> _save() async {
    final amount = parseAmount(_controller.text);
    if (amount == null || amount < 0) return;
    final provider = context.read<FinanceDataProvider>();
    setState(() {
      _saving = true;
      _failed = false;
    });
    final ok = await FinanceRepository()
        .setMonthlyIncome(AppSettingsService().convertToEur(amount));
    // The settings cell may be written even when the budget sync fails.
    provider.invalidateIncome();
    await provider.loadBudgetPlan(forceRefresh: true);
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() {
        _saving = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 24, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            t.incomeMonthly,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            t.incomeMonthlyHint,
            style: const TextStyle(color: _muted, fontSize: 13),
          ),
          const SizedBox(height: 16),
          if (_loading)
            const Center(child: CircularProgressIndicator(color: _mint))
          else
            TextField(
              controller: _controller,
              enabled: !_saving,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(color: Colors.white, fontSize: 20),
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xFF252B3B),
                suffixText: AppSettingsService().currency.symbol,
                suffixStyle: const TextStyle(color: _mint),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          if (_failed) ...[
            const SizedBox(height: 12),
            Text(t.incomeFailed, style: const TextStyle(color: _red)),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _loading || _saving ? null : _save,
            style: FilledButton.styleFrom(
              backgroundColor: _mint,
              foregroundColor: const Color(0xFF14161F),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: Text(t.commonSave),
          ),
        ],
      ),
    );
  }
}
