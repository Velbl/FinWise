import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/income_entry.dart';
import '../providers/finance_data_provider.dart';
import '../services/app_settings_service.dart';
import '../services/domain/incomes_service.dart';
import '../services/domain/sheet_values.dart';
import '../services/finance_repository.dart';
import '../l10n/app_localizations.dart';
import '../utils/amount_input.dart';
import '../widgets/settings_button.dart';

/// What the add/edit dialog returns; amount in the display currency.
class _IncomeForm {
  final String source;
  final double amount;
  final DateTime? date;
  const _IncomeForm(this.source, this.amount, this.date);
}

/// Income sources: recurring ones (counted every month) and one-offs (counted
/// in their month). The open month's income is their sum.
class IncomesPage extends StatefulWidget {
  const IncomesPage({super.key});

  @override
  State<IncomesPage> createState() => _IncomesPageState();
}

class _IncomesPageState extends State<IncomesPage> {
  final FinanceRepository _repo = FinanceRepository();
  List<IncomeEntry>? _entries;
  bool _loading = true;
  bool _failed = false;

  static const _bg = Color(0xFF14161F);
  static const _card = Color(0xFF1E2432);
  static const _mint = Color(0xFF4ECDC4);
  static const _red = Color(0xFFFF6B6B);
  static const _muted = Color(0xFF9CA3AF);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final entries = await _repo.fetchIncomeEntries();
    if (!mounted) return;
    setState(() {
      _entries = entries;
      _failed = entries == null;
      _loading = false;
    });
  }

  /// Run a write, then reload everything that depends on income.
  Future<void> _write(Future<bool> Function() action) async {
    final provider = context.read<FinanceDataProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final t = AppLocalizations.of(context);
    setState(() => _loading = true);
    var ok = false;
    String? error;
    try {
      ok = await action();
    } on IncomesFullException {
      error = t.incomeFull;
    } catch (e) {
      error = t.commonError('$e');
    }
    // The entry may be written even when the budget sync fails.
    await provider.invalidateIncome();
    await _load();
    if (!ok || error != null) {
      messenger.showSnackBar(SnackBar(
        content: Text(error ?? t.incomeSaveFailed),
        backgroundColor: _red,
      ));
    }
  }

  Future<void> _edit([IncomeEntry? entry]) async {
    final form = await showDialog<_IncomeForm>(
      context: context,
      builder: (_) => _IncomeDialog(entry: entry),
    );
    if (form == null || !mounted) return;
    final amount = AppSettingsService().convertToEur(form.amount);
    await _write(() => entry == null
        ? _repo.addIncome(source: form.source, amount: amount, date: form.date)
        : _repo.updateIncome(entry,
            source: form.source, amount: amount, date: form.date));
  }

  Future<void> _delete(IncomeEntry entry) async {
    final t = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _card,
        title: Text(t.incomeDeleteTitle,
            style: const TextStyle(color: Colors.white)),
        content: Text(entry.source, style: const TextStyle(color: _muted)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(t.commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(t.commonDelete, style: const TextStyle(color: _red)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _write(() => _repo.deleteIncome(entry));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _card,
        elevation: 0,
        title: Text(
          t.incomeTitle,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: const [SettingsButton()],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: _mint,
        foregroundColor: _bg,
        onPressed: _loading || _failed ? null : _edit,
        child: const Icon(Icons.add),
      ),
      body: Consumer<FinanceDataProvider>(
        builder: (context, provider, child) {
          return ListenableBuilder(
            listenable: AppSettingsService(),
            builder: (context, _) {
              if (_loading || provider.isLoadingNetworthData) {
                return const Center(
                  child: CircularProgressIndicator(color: _mint),
                );
              }
              if (_failed) {
                return Center(
                  child: TextButton(
                    onPressed: () {
                      setState(() => _loading = true);
                      _load();
                    },
                    child: Text(t.incomeSaveFailed),
                  ),
                );
              }
              final entries = _entries ?? const <IncomeEntry>[];
              final recurring = entries.where((e) => e.isRecurring).toList();
              final oneOffs = entries.where((e) => !e.isRecurring).toList();
              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 88),
                children: [
                  _buildHeroCard(provider.currentIncome ?? 0),
                  const SizedBox(height: 20),
                  _section(
                      t.incomeRecurring, recurring, t.incomeEmptyRecurring),
                  const SizedBox(height: 20),
                  _section(t.incomeOneOffs, oneOffs, t.incomeEmptyOneOff),
                  const SizedBox(height: 20),
                  _buildHistory(provider),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildHeroCard(double currentIncomeEur) {
    final t = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t.incomeThisMonth,
            style: const TextStyle(
              color: _muted,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            AppSettingsService().formatCurrency(currentIncomeEur),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 40,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            t.incomeThisMonthHint,
            style: const TextStyle(color: _muted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _section(String title, List<IncomeEntry> entries, String empty) {
    final locale = Localizations.localeOf(context).toString();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        if (entries.isEmpty)
          Text(empty, style: const TextStyle(color: _muted, fontSize: 13))
        else
          for (final entry in entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                tileColor: _card,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                leading: Icon(
                  entry.isRecurring ? Icons.event_repeat : Icons.bolt,
                  color: _mint,
                ),
                title: Text(
                  entry.source.isEmpty ? '—' : entry.source,
                  style: const TextStyle(color: Colors.white),
                ),
                subtitle: entry.date == null
                    ? null
                    : Text(
                        DateFormat.yMMMd(locale).format(entry.date!),
                        style: const TextStyle(color: _muted, fontSize: 12),
                      ),
                onTap: () => _edit(entry),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      AppSettingsService().formatCurrency(entry.amount),
                      style: const TextStyle(
                          color: _mint, fontWeight: FontWeight.w600),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline,
                          color: _muted, size: 20),
                      onPressed: () => _delete(entry),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }

  /// Income of the last six months, newest first, from Net Worth.
  Widget _buildHistory(FinanceDataProvider provider) {
    final t = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final months = (provider.networthData ?? const []).reversed.take(6);
    if (months.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(t.incomeHistory,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: _card,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            children: [
              for (final month in months)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _monthLabel(month.period, locale),
                        style: const TextStyle(color: _muted),
                      ),
                      Text(
                        AppSettingsService().formatCurrency(month.incomes),
                        style: const TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  String _monthLabel(String period, String locale) {
    final date = parsePeriod(period);
    return date == null ? period : DateFormat.yMMM(locale).format(date);
  }
}

/// Add or edit one income. A recurring source has no date.
class _IncomeDialog extends StatefulWidget {
  final IncomeEntry? entry;
  const _IncomeDialog({this.entry});

  @override
  State<_IncomeDialog> createState() => _IncomeDialogState();
}

class _IncomeDialogState extends State<_IncomeDialog> {
  late final TextEditingController _source;
  late final TextEditingController _amount;
  late bool _recurring;
  late DateTime _date;

  static const _card = Color(0xFF1E2432);
  static const _field = Color(0xFF2A3142);
  static const _mint = Color(0xFF4ECDC4);
  static const _muted = Color(0xFF9CA3AF);

  @override
  void initState() {
    super.initState();
    final entry = widget.entry;
    _source = TextEditingController(text: entry?.source ?? '');
    _amount = TextEditingController(
        text: entry == null
            ? ''
            : AppSettingsService()
                .convertFromEur(entry.amount)
                .toStringAsFixed(2));
    _recurring = entry?.isRecurring ?? true;
    _date = entry?.date ?? DateTime.now();
  }

  @override
  void dispose() {
    _source.dispose();
    _amount.dispose();
    super.dispose();
  }

  InputDecoration _decoration(String label) => InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: _muted),
        filled: true,
        fillColor: _field,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      );

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  void _submit() {
    final amount = parseAmount(_amount.text);
    if (amount == null || amount < 0) return;
    Navigator.pop(
      context,
      _IncomeForm(
        _source.text.trim(),
        amount,
        _recurring ? null : DateTime(_date.year, _date.month, _date.day),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    return AlertDialog(
      backgroundColor: _card,
      title: Text(
        widget.entry == null ? t.incomeAddTitle : t.incomeEditTitle,
        style: const TextStyle(color: Colors.white),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _source,
              autofocus: true,
              style: const TextStyle(color: Colors.white),
              decoration: _decoration(t.incomeSource),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _amount,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(color: Colors.white),
              decoration: _decoration(t.commonAmount).copyWith(
                suffixText: AppSettingsService().currency.symbol,
                suffixStyle: const TextStyle(color: _mint),
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeThumbColor: _mint,
              title: Text(t.incomeRepeats,
                  style: const TextStyle(color: Colors.white, fontSize: 14)),
              value: _recurring,
              onChanged: (v) => setState(() => _recurring = v),
            ),
            if (!_recurring)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event, color: _mint),
                title: Text(t.incomeDate,
                    style: const TextStyle(color: _muted, fontSize: 13)),
                subtitle: Text(
                  DateFormat.yMMMd(locale).format(_date),
                  style: const TextStyle(color: Colors.white),
                ),
                onTap: _pickDate,
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(t.commonCancel),
        ),
        TextButton(onPressed: _submit, child: Text(t.commonSave)),
      ],
    );
  }
}
