import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../providers/finance_data_provider.dart';
import '../services/app_settings_service.dart';
import '../services/domain/categories_service.dart';
import '../services/domain/spending_service.dart';
import '../services/finance_repository.dart';
import '../theme/fw_theme.dart';
import '../utils/amount_input.dart';

/// Quick entry for a Spending Log expense, as a bottom sheet: amount first
/// (autofocus, numeric keyboard), then a category chip, optional description.
/// "Add another" keeps the sheet open. Saves through [FinanceRepository] and
/// refreshes the provider; only failures produce a SnackBar.
///
/// Returns the number of entries added.
Future<int> showAddSpendingSheet(
  BuildContext context, {
  List<String>? categories,
}) async {
  final cats = categories ??
      await FinanceRepository().fetchCategories(CategoryKind.spending) ??
      const <String>[];
  if (!context.mounted) return 0;
  return showAddExpenseSheet(
    context,
    categories: cats,
    onAdd: (category, name, amountEur) async {
      final t = AppLocalizations.of(context);
      final provider = context.read<FinanceDataProvider>();
      try {
        final ok = await FinanceRepository().addSpendingEntry(
          category: category,
          description: name,
          amount: amountEur,
        );
        if (!ok) return t.addSpendingFailed('—');
      } on SpendingLogFullException {
        return t.spendingLogFull;
      } catch (e) {
        return t.addSpendingFailed(e.toString());
      }
      provider.invalidateLifeExpenses();
      provider.loadLifeExpensesTable(forceRefresh: true);
      provider.loadAnalyticsData(forceRefresh: true);
      return null;
    },
  );
}

/// Saves one expense; returns an error message, or null on success. Amount is
/// in EUR.
typedef AddExpenseCallback = Future<String?> Function(
    String category, String name, double amountEur);

/// The shared add-expense bottom sheet, used for variable (Spending Log) and
/// fixed expenses: amount, category chip, mandatory name. [onAdd] does the
/// actual write. Returns the number of expenses added.
Future<int> showAddExpenseSheet(
  BuildContext context, {
  required List<String> categories,
  required AddExpenseCallback onAdd,
  String? title,
  String? noCategoriesText,
}) async {
  final added = await showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _AddExpenseSheet(
      categories: categories,
      onAdd: onAdd,
      title: title,
      noCategoriesText: noCategoriesText,
    ),
  );
  return added ?? 0;
}

class _AddExpenseSheet extends StatefulWidget {
  final List<String> categories;
  final AddExpenseCallback onAdd;
  final String? title;
  final String? noCategoriesText;
  const _AddExpenseSheet(
      {required this.categories,
      required this.onAdd,
      this.title,
      this.noCategoriesText});

  @override
  State<_AddExpenseSheet> createState() => _AddExpenseSheetState();
}

class _AddExpenseSheetState extends State<_AddExpenseSheet> {
  final _amount = TextEditingController();
  final _description = TextEditingController();
  final _amountFocus = FocusNode();
  final _descriptionFocus = FocusNode();
  late String? _category =
      widget.categories.isNotEmpty ? widget.categories.first : null;
  bool _saving = false;
  int _added = 0;
  String? _lastAdded;

  @override
  void dispose() {
    _amount.dispose();
    _description.dispose();
    _amountFocus.dispose();
    _descriptionFocus.dispose();
    super.dispose();
  }

  bool get _valid {
    final a = parseAmount(_amount.text);
    return a != null &&
        a > 0 &&
        (_category?.isNotEmpty ?? false) &&
        _description.text.trim().isNotEmpty;
  }

  Future<void> _save({required bool another}) async {
    if (!_valid || _saving) return;
    final t = AppLocalizations.of(context);
    final settings = AppSettingsService();
    final messenger = ScaffoldMessenger.of(context);
    final amountEur = settings.convertToEur(parseAmount(_amount.text)!);
    final category = _category!;
    setState(() => _saving = true);
    final error =
        await widget.onAdd(category, _description.text.trim(), amountEur);
    if (!mounted) return;
    if (error != null) {
      setState(() => _saving = false);
      messenger.showSnackBar(SnackBar(
        content: Text(error),
        backgroundColor: FwColors.negative,
      ));
      return;
    }
    _added++;
    if (another) {
      setState(() {
        _saving = false;
        _lastAdded =
            t.addSpendingAdded(settings.formatCurrency(amountEur), category);
        _amount.clear();
        _description.clear();
      });
      _amountFocus.requestFocus();
    } else {
      Navigator.pop(context, _added);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final symbol = AppSettingsService().currency.symbol;
    return SingleChildScrollView(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 12,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: FwColors.outline,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(widget.title ?? t.addSpendingTitle,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w600)),
          if (_lastAdded != null) ...[
            const SizedBox(height: 6),
            Row(children: [
              const Icon(Icons.check_circle,
                  color: FwColors.positive, size: 16),
              const SizedBox(width: 6),
              Expanded(
                child: Text(_lastAdded!,
                    style: const TextStyle(
                        color: FwColors.textMuted, fontSize: 13)),
              ),
            ]),
          ],
          const SizedBox(height: 16),
          TextField(
            controller: _amount,
            focusNode: _amountFocus,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(
                color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold),
            decoration: InputDecoration(
              hintText: '0',
              prefixText: '$symbol ',
              prefixStyle:
                  const TextStyle(color: FwColors.textMuted, fontSize: 24),
            ),
            onChanged: (_) => setState(() {}),
            textInputAction: TextInputAction.next,
            // Next: continue straight to the description with a text keyboard.
            onSubmitted: (_) => _descriptionFocus.requestFocus(),
          ),
          const SizedBox(height: 16),
          if (widget.categories.isEmpty)
            Text(widget.noCategoriesText ?? t.addSpendingNoCategories,
                style: const TextStyle(color: FwColors.warning))
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in widget.categories)
                  ChoiceChip(
                    label: Text(c),
                    selected: c == _category,
                    showCheckmark: false,
                    selectedColor: FwColors.accent.withValues(alpha: 0.2),
                    backgroundColor: FwColors.surfaceHigh,
                    side: BorderSide(
                        color: c == _category
                            ? FwColors.accent
                            : Colors.transparent),
                    labelStyle: TextStyle(
                        color: c == _category ? FwColors.accent : Colors.white),
                    onSelected: (_) {
                      setState(() => _category = c);
                      _descriptionFocus.requestFocus();
                    },
                  ),
              ],
            ),
          const SizedBox(height: 16),
          TextField(
            controller: _description,
            focusNode: _descriptionFocus,
            keyboardType: TextInputType.text,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(color: Colors.white),
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _save(another: false),
            decoration: InputDecoration(labelText: t.addSpendingDescription),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed:
                      _valid && !_saving ? () => _save(another: true) : null,
                  child: Text(t.addSpendingAnother),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed:
                      _valid && !_saving ? () => _save(another: false) : null,
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: FwColors.bg),
                        )
                      : Text(t.commonAdd),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
