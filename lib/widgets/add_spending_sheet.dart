import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../utils/category_label.dart';
import '../providers/finance_data_provider.dart';
import '../services/app_settings_service.dart';
import '../services/domain/categories_service.dart';
import '../services/domain/spending_service.dart';
import '../services/finance_repository.dart';
import '../theme/fw_theme.dart';
import '../utils/amount_input.dart';
import 'amount_numpad.dart';

/// Quick entry for a Spending Log expense, as a bottom sheet in three steps:
/// amount (on-screen numpad), category (chips), name (system keyboard, only
/// here). The Add bar is pinned above the input zone. "Add another" keeps the
/// sheet open. Saves through [FinanceRepository] and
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

enum _Step { amount, category, name }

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
  /// Last category used per sheet kind (title), for the current app session.
  static final Map<String, String> _lastCategory = {};

  // Mobile: the amount is a buffer edited by the numpad (always a dot as the
  // separator); web keeps a text field so a hardware keyboard and paste work.
  String _amountBuffer = '';
  final _amountController = TextEditingController();
  final _name = TextEditingController();
  final _amountFocus = FocusNode();
  final _nameFocus = FocusNode();
  late String? _category = _initialCategory();
  _Step _step = _Step.amount;
  bool _saving = false;
  int _added = 0;
  String? _lastAdded;

  String get _kind => widget.title ?? '';

  String? _initialCategory() {
    final last = _lastCategory[_kind];
    return last != null && widget.categories.contains(last) ? last : null;
  }

  @override
  void initState() {
    super.initState();
    _nameFocus.addListener(() {
      if (_nameFocus.hasFocus && _step != _Step.name) {
        setState(() => _step = _Step.name);
      }
    });
    _amountFocus.addListener(() {
      if (_amountFocus.hasFocus && _step != _Step.amount) {
        setState(() => _step = _Step.amount);
      }
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    _name.dispose();
    _amountFocus.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  String get _amountText => kIsWeb ? _amountController.text : _amountBuffer;

  double? get _amountValue => parseAmount(_amountText);

  bool get _amountOk => (_amountValue ?? 0) > 0;

  bool get _valid =>
      _amountOk &&
      (_category?.isNotEmpty ?? false) &&
      _name.text.trim().isNotEmpty;

  void _goTo(_Step step) {
    setState(() => _step = step);
    if (step == _Step.name) {
      _nameFocus.requestFocus();
    } else if (step == _Step.amount && kIsWeb) {
      _amountFocus.requestFocus();
    } else {
      FocusManager.instance.primaryFocus?.unfocus();
    }
  }

  /// The next field that still needs input after the amount.
  void _next() =>
      _goTo((_category?.isEmpty ?? true) ? _Step.category : _Step.name);

  Future<void> _save({required bool another}) async {
    if (!_valid || _saving) return;
    final t = AppLocalizations.of(context);
    final settings = AppSettingsService();
    final messenger = ScaffoldMessenger.of(context);
    final amountEur = settings.convertToEur(_amountValue!);
    final category = _category!;
    setState(() => _saving = true);
    final error = await widget.onAdd(category, _name.text.trim(), amountEur);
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
    _lastCategory[_kind] = category;
    if (another) {
      setState(() {
        _saving = false;
        _lastAdded = t.addSpendingAdded(
            settings.formatCurrency(amountEur), categoryLabel(t, category));
        _amountBuffer = '';
        _amountController.clear();
        _name.clear();
      });
      _goTo(_Step.amount);
    } else {
      Navigator.pop(context, _added);
    }
  }

  Widget _field({
    required _Step step,
    required String label,
    required Widget child,
    VoidCallback? onTap,
  }) {
    final active = _step == step;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: FwColors.surfaceHigh,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
              color: active ? FwColors.accent : Colors.transparent, width: 1.5),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        color: active ? FwColors.accent : FwColors.textMuted,
                        fontSize: 12)),
                const SizedBox(height: 2),
                child,
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _amountField(String symbol, String separator) {
    if (kIsWeb) {
      return TextField(
        controller: _amountController,
        focusNode: _amountFocus,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: const TextStyle(
            color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
        decoration: InputDecoration(
          isDense: true,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          filled: false,
          hintText: '0',
          prefixText: '$symbol ',
        ),
        onChanged: (_) => setState(() {}),
        textInputAction: TextInputAction.next,
        onSubmitted: (_) => _amountOk ? _next() : null,
      );
    }
    final empty = _amountBuffer.isEmpty;
    return Text(
      '$symbol ${empty ? '0' : _amountBuffer.replaceAll('.', separator)}',
      key: const ValueKey('amount-display'),
      style: TextStyle(
          color: empty ? FwColors.textMuted : Colors.white,
          fontSize: 28,
          fontWeight: FontWeight.bold),
    );
  }

  Widget _categoryZone(AppLocalizations t) {
    if (widget.categories.isEmpty) {
      return Text(widget.noCategoriesText ?? t.addSpendingNoCategories,
          style: const TextStyle(color: FwColors.warning));
    }
    return SingleChildScrollView(
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final c in widget.categories)
            ChoiceChip(
              label: Text(categoryLabel(AppLocalizations.of(context), c)),
              selected: c == _category,
              showCheckmark: false,
              selectedColor: FwColors.accent.withValues(alpha: 0.2),
              backgroundColor: FwColors.surfaceHigh,
              side: BorderSide(
                  color: c == _category ? FwColors.accent : Colors.transparent),
              labelStyle: TextStyle(
                  color: c == _category ? FwColors.accent : Colors.white),
              onSelected: (_) {
                setState(() => _category = c);
                _goTo(_Step.name);
              },
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final symbol = AppSettingsService().currency.symbol;
    final separator =
        Localizations.localeOf(context).languageCode == 'sr' ? ',' : '.';

    Widget? zone;
    if (_step == _Step.category) {
      zone = SizedBox(height: AmountNumpad.height, child: _categoryZone(t));
    } else if (_step == _Step.amount && !kIsWeb) {
      zone = AmountNumpad(
        decimalSeparator: separator,
        nextEnabled: _amountOk,
        onNext: _next,
        onKey: (k) =>
            setState(() => _amountBuffer = applyAmountKey(_amountBuffer, k)),
      );
    }

    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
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
            const SizedBox(height: 12),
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
            const SizedBox(height: 12),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _field(
                      step: _Step.amount,
                      label: t.commonAmount,
                      onTap: () => _goTo(_Step.amount),
                      child: _amountField(symbol, separator),
                    ),
                    _field(
                      step: _Step.category,
                      label: t.addSpendingCategory,
                      onTap: () => _goTo(_Step.category),
                      child: Text(
                        _category ?? t.addSpendingPickCategory,
                        style: TextStyle(
                            color: _category == null
                                ? FwColors.textMuted
                                : Colors.white,
                            fontSize: 18),
                      ),
                    ),
                    _field(
                      step: _Step.name,
                      label: t.addSpendingDescription,
                      onTap: () => _goTo(_Step.name),
                      child: TextField(
                        controller: _name,
                        focusNode: _nameFocus,
                        keyboardType: TextInputType.text,
                        textCapitalization: TextCapitalization.sentences,
                        onChanged: (_) => setState(() {}),
                        style:
                            const TextStyle(color: Colors.white, fontSize: 18),
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _save(another: false),
                        decoration: InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          filled: false,
                          contentPadding: EdgeInsets.zero,
                          hintText: t.addSpendingNameHint,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 4),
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
            if (zone != null) ...[const SizedBox(height: 12), zone],
          ],
        ),
      ),
    );
  }
}
