import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/spending_entry.dart';
import '../providers/finance_data_provider.dart';
import '../services/finance_repository.dart';
import '../services/app_settings_service.dart';
import '../services/domain/categories_service.dart';
import '../utils/amount_input.dart';
import '../widgets/category_bar_chart.dart';
import '../widgets/domain_summary_header.dart';
import '../widgets/settings_button.dart';
import '../widgets/unsaved_changes_banner.dart';
import 'categories_page.dart';
import 'category_entries_page.dart';
import 'segmented_domain_page.dart';

class FixedExpensesConfigPage extends StatefulWidget {
  /// When true, renders without its own AppBar so it can sit inside a
  /// [SegmentedDomainPage] tab; sort + conditional save move to a slim
  /// in-body toolbar.
  final bool embedded;

  const FixedExpensesConfigPage({super.key, this.embedded = false});

  @override
  State<FixedExpensesConfigPage> createState() =>
      _FixedExpensesConfigPageState();
}

enum SortOrder {
  nameAsc,
  nameDesc,
  valueAsc,
  valueDesc,
}

class _FixedExpensesConfigPageState extends State<FixedExpensesConfigPage>
    implements SegmentActionHost {
  final FinanceRepository _sheetsService = FinanceRepository();
  final Map<String, double> _expenses = {};
  final Map<String, String> _descriptions = {};
  bool _isLoading = true;
  String? _errorMessage;
  bool _hasChanges = false;
  SortOrder _sortOrder = SortOrder.nameAsc;

  /// Fixed categories from the sheet, offered as suggestions next to the
  /// names already in use. Free text is allowed too.
  List<String> _sheetCategories = const [];

  List<String> get _categories {
    final seen = <String>{};
    final result = <String>[];
    for (final c in [..._sheetCategories, ..._expenses.keys]) {
      if (isAutoCategory(c)) continue;
      if (seen.add(c.toLowerCase())) result.add(c);
    }
    return result;
  }

  Future<void> _loadCategories() async {
    final categories = await _sheetsService.fetchCategories(CategoryKind.fixed);
    if (mounted && categories != null) {
      setState(() => _sheetCategories = categories);
    }
  }

  Future<void> _openCategories() async {
    if (_hasChanges) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).categorySaveFirst)),
      );
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => const CategoriesPage(initialKind: CategoryKind.fixed),
      ),
    );
    await _loadCategories();
  }

  /// "(auto)" rows are sheet formulas; true (with a message) if [name] is one.
  bool _refuseAutoRow(String name) {
    if (!isAutoCategory(name)) return false;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).fixedAutoRow)),
    );
    return true;
  }

  /// Category breakdown above the list; scrolls with it. Tap a category to
  /// drill into it (F3).
  Widget _listHeader() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CategoryBarChart(data: _expenses, onCategoryTap: _openCategory),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 16, 8),
            child: Text(
              AppLocalizations.of(context).fixedAllExpenses,
              style: const TextStyle(
                color: Color(0xFF9CA3AF),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      );

  late final FinanceDataProvider _provider;

  /// Provider data this page currently shows.
  Map<String, double>? _shown;

  /// Changes made elsewhere (loan payments, renamed categories) show up here
  /// unless the user has unsaved edits.
  void _onProviderChanged() {
    final data = _provider.fixedExpenses;
    if (!mounted || _hasChanges || _isLoading) return;
    if (data == null || identical(data, _shown)) return;
    _loadFromProvider();
  }

  @override
  void dispose() {
    _provider.removeListener(_onProviderChanged);
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _provider = context.read<FinanceDataProvider>()
      ..addListener(_onProviderChanged);
    _loadCategories();
    // Load from Provider cache (data already preloaded)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadFromProvider();
    });
  }

  void _openCategory(String category) {
    // A fixed expense is a single recurring row, so the drill-down shows just
    // that row (note as description), for parity with the Spending page (F3).
    final entries = [
      for (final e in _expenses.entries)
        if (e.key == category)
          SpendingEntry(
            date: null,
            category: e.key,
            description: _descriptions[e.key] ?? '',
            amount: e.value,
            rowOffset: -1,
          ),
    ];
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CategoryEntriesPage(
          category: category,
          accent: const Color(0xFF4ECDC4),
          entries: entries,
        ),
      ),
    );
  }

  /// A type-ahead category field seeded from [_categories] but accepting any
  /// free-text value, used by both the Add and Edit dialogs.
  Widget _categoryAutocomplete({
    required String label,
    required String initialValue,
    required ValueChanged<String> onChanged,
  }) {
    return Autocomplete<String>(
      initialValue: TextEditingValue(text: initialValue),
      optionsBuilder: (textValue) {
        final query = textValue.text.trim().toLowerCase();
        if (query.isEmpty) return _categories;
        return _categories
            .where((c) => c.toLowerCase().contains(query))
            .toList();
      },
      onSelected: onChanged,
      fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
        return TextField(
          controller: controller,
          focusNode: focusNode,
          style: const TextStyle(color: Colors.white),
          onChanged: onChanged,
          decoration: InputDecoration(
            labelText: label,
            labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
            enabledBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: Color(0xFF4ECDC4)),
            ),
            focusedBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: Color(0xFF4ECDC4), width: 2),
            ),
          ),
        );
      },
      optionsViewBuilder: (context, onSelected, options) {
        return Align(
          alignment: Alignment.topLeft,
          child: Material(
            color: const Color(0xFF1E2432),
            elevation: 4,
            borderRadius: BorderRadius.circular(8),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 200, maxWidth: 260),
              child: ListView(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                children: [
                  for (final option in options)
                    InkWell(
                      onTap: () => onSelected(option),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        child: Text(
                          option,
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _loadFromProvider() {
    final provider = context.read<FinanceDataProvider>();
    final cachedExpenses = provider.fixedExpenses;

    _shown = cachedExpenses;
    if (cachedExpenses != null) {
      setState(() {
        _expenses.clear();
        _expenses.addAll(cachedExpenses);
        _descriptions
          ..clear()
          ..addAll(provider.fixedExpenseDescriptions ?? const {});
        _isLoading = false;
        _hasChanges = false;
      });
    } else {
      // If no cached data, load it
      _loadExpenses();
    }
  }

  Future<void> _loadExpenses() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final provider = context.read<FinanceDataProvider>();
      await provider.loadFixedExpenses(forceRefresh: true);

      final expenses = provider.fixedExpenses;

      if (expenses != null) {
        setState(() {
          _expenses.clear();
          _expenses.addAll(expenses);
          _descriptions
            ..clear()
            ..addAll(provider.fixedExpenseDescriptions ?? const {});
          _isLoading = false;
          _hasChanges = false;
        });
      } else {
        setState(() {
          _errorMessage = AppLocalizations.of(context).expensesNoData;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = AppLocalizations.of(context).expensesLoadError('$e');
        _isLoading = false;
      });
    }
  }

  Future<void> _saveExpenses() async {
    final backupExpenses = Map<String, double>.from(_expenses);
    final provider = context.read<FinanceDataProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final saveFailedText = AppLocalizations.of(context).fixedSaveFailed;
    setState(() => _hasChanges = false);

    final success = await _sheetsService
        .updateFixedExpensesInFinances(_expenses, descriptions: _descriptions);

    if (success) {
      // Record the local last-modified date for the "This Month" header.
      await AppSettingsService().markFixedExpensesModified();
      provider.invalidateFixedExpenses();
      provider.loadFixedExpenses(forceRefresh: true);
      provider.loadAnalyticsData(forceRefresh: true);
      return;
    }

    if (!mounted) return;
    setState(() {
      _expenses
        ..clear()
        ..addAll(backupExpenses);
      _hasChanges = true;
    });
    messenger.showSnackBar(
      SnackBar(
        content: Text(saveFailedText),
        backgroundColor: const Color(0xFFFF6B6B),
      ),
    );
  }

  void _addExpense() {
    var category = '';
    final amountController = TextEditingController();
    final descriptionController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E2432),
        title: Text(
          AppLocalizations.of(context).fixedAddTitle,
          style: const TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _categoryAutocomplete(
              label: AppLocalizations.of(context).fixedCategoryLabel,
              initialValue: '',
              onChanged: (value) => category = value,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: amountController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: AppLocalizations.of(context).commonAmount,
                labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                prefixText: '${_getCurrencySymbol()} ',
                prefixStyle: const TextStyle(color: Color(0xFF4ECDC4)),
                enabledBorder: const UnderlineInputBorder(
                  borderSide: BorderSide(color: Color(0xFF4ECDC4)),
                ),
                focusedBorder: const UnderlineInputBorder(
                  borderSide: BorderSide(color: Color(0xFF4ECDC4), width: 2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: descriptionController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText:
                    AppLocalizations.of(context).commonDescriptionOptional,
                labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                enabledBorder: const UnderlineInputBorder(
                  borderSide: BorderSide(color: Color(0xFF4ECDC4)),
                ),
                focusedBorder: const UnderlineInputBorder(
                  borderSide: BorderSide(color: Color(0xFF4ECDC4), width: 2),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              AppLocalizations.of(context).commonCancel,
              style: const TextStyle(color: Color(0xFF9CA3AF)),
            ),
          ),
          TextButton(
            onPressed: () {
              final trimmed = category.trim();
              final amount = parseAmount(amountController.text);

              if (trimmed.isNotEmpty &&
                  !isAutoCategory(trimmed) &&
                  amount != null &&
                  amount > 0) {
                // Convert from selected currency to EUR
                final settings = AppSettingsService();
                final amountInEur = settings.convertToEur(amount);
                final desc = descriptionController.text.trim();

                setState(() {
                  _expenses[trimmed] = amountInEur;
                  if (desc.isEmpty) {
                    _descriptions.remove(trimmed);
                  } else {
                    _descriptions[trimmed] = desc;
                  }
                  _hasChanges = true;
                });
                Navigator.pop(context);
              }
            },
            child: Text(
              AppLocalizations.of(context).commonAdd,
              style: const TextStyle(color: Color(0xFF4ECDC4)),
            ),
          ),
        ],
      ),
    );
  }

  void _editExpense(String category, double amount) {
    if (_refuseAutoRow(category)) return;
    var newName = category;
    final amountController = TextEditingController();
    final descriptionController =
        TextEditingController(text: _descriptions[category] ?? '');

    // Convert from EUR to selected currency for display
    final settings = AppSettingsService();
    final amountInCurrency = settings.convertFromEur(amount);
    amountController.text = amountInCurrency.toStringAsFixed(2);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E2432),
        title: Text(
          AppLocalizations.of(context).fixedEditTitle,
          style: const TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _categoryAutocomplete(
              label: AppLocalizations.of(context).commonName,
              initialValue: category,
              onChanged: (value) => newName = value,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: amountController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: AppLocalizations.of(context).commonAmount,
                labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                prefixText: '${_getCurrencySymbol()} ',
                prefixStyle: const TextStyle(color: Color(0xFF4ECDC4)),
                enabledBorder: const UnderlineInputBorder(
                  borderSide: BorderSide(color: Color(0xFF4ECDC4)),
                ),
                focusedBorder: const UnderlineInputBorder(
                  borderSide: BorderSide(color: Color(0xFF4ECDC4), width: 2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: descriptionController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText:
                    AppLocalizations.of(context).commonDescriptionOptional,
                labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                enabledBorder: const UnderlineInputBorder(
                  borderSide: BorderSide(color: Color(0xFF4ECDC4)),
                ),
                focusedBorder: const UnderlineInputBorder(
                  borderSide: BorderSide(color: Color(0xFF4ECDC4), width: 2),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              AppLocalizations.of(context).commonCancel,
              style: const TextStyle(color: Color(0xFF9CA3AF)),
            ),
          ),
          TextButton(
            onPressed: () {
              final trimmed = newName.trim();
              final newAmount = parseAmount(amountController.text);

              if (trimmed.isNotEmpty &&
                  !isAutoCategory(trimmed) &&
                  newAmount != null &&
                  newAmount > 0) {
                // Convert from selected currency to EUR
                final amountInEur = settings.convertToEur(newAmount);
                final desc = descriptionController.text.trim();

                setState(() {
                  // Remove old entry if name changed
                  if (trimmed != category) {
                    _expenses.remove(category);
                    _descriptions.remove(category);
                  }
                  _expenses[trimmed] = amountInEur;
                  if (desc.isEmpty) {
                    _descriptions.remove(trimmed);
                  } else {
                    _descriptions[trimmed] = desc;
                  }
                  _hasChanges = true;
                });
                Navigator.pop(context);
              }
            },
            child: Text(
              AppLocalizations.of(context).commonSave,
              style: const TextStyle(color: Color(0xFF4ECDC4)),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteExpense(String category) async {
    if (_refuseAutoRow(category)) return;
    // The dialog only answers yes/no: its own context is gone once it
    // closes, so the delete itself must use this page's context.
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF1E2432),
        title: Text(
          AppLocalizations.of(context).fixedDeleteTitle,
          style: const TextStyle(color: Colors.white),
        ),
        content: Text(
          AppLocalizations.of(context).fixedDeleteConfirm(category),
          style: const TextStyle(color: Color(0xFF9CA3AF)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              AppLocalizations.of(context).commonCancel,
              style: const TextStyle(color: Color(0xFF9CA3AF)),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              AppLocalizations.of(context).commonDelete,
              style: const TextStyle(color: Color(0xFF4ECDC4)),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    // Remove locally (the list updates at once), then write the remaining
    // rows in one call. Unsaved edits of other rows are written with it.
    final backupExpenses = Map<String, double>.from(_expenses);
    final backupDescriptions = Map<String, String>.from(_descriptions);
    final provider = context.read<FinanceDataProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final deleteFailedText =
        AppLocalizations.of(context).fixedDeleteFailed(category);
    setState(() {
      _expenses.remove(category);
      _descriptions.remove(category);
      _hasChanges = false;
    });

    final ok = await _sheetsService.updateFixedExpensesInFinances(_expenses,
        descriptions: _descriptions);
    if (ok) {
      await AppSettingsService().markFixedExpensesModified();
      provider.invalidateFixedExpenses();
      provider.loadAnalyticsData(forceRefresh: true);
      await provider.loadFixedExpenses(forceRefresh: true);
      if (mounted) _loadFromProvider();
      return;
    }

    if (!mounted) return;
    setState(() {
      _expenses
        ..clear()
        ..addAll(backupExpenses);
      _descriptions
        ..clear()
        ..addAll(backupDescriptions);
    });
    messenger.showSnackBar(
      SnackBar(
        content: Text(deleteFailedText),
        backgroundColor: const Color(0xFFFF6B6B),
      ),
    );
  }

  String _formatNumber(double number) {
    final settings = AppSettingsService();
    return settings.formatCurrency(number);
  }

  String _getCurrencySymbol() {
    final settings = AppSettingsService();
    return settings.currency.symbol;
  }

  List<MapEntry<String, double>> _getSortedExpenses() {
    final entries = _expenses.entries.toList();

    switch (_sortOrder) {
      case SortOrder.nameAsc:
        entries
            .sort((a, b) => a.key.toLowerCase().compareTo(b.key.toLowerCase()));
        break;
      case SortOrder.nameDesc:
        entries
            .sort((a, b) => b.key.toLowerCase().compareTo(a.key.toLowerCase()));
        break;
      case SortOrder.valueAsc:
        entries.sort((a, b) => a.value.compareTo(b.value));
        break;
      case SortOrder.valueDesc:
        entries.sort((a, b) => b.value.compareTo(a.value));
        break;
    }

    return entries;
  }

  void _showSortMenu() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E2432),
        title: Text(
          AppLocalizations.of(context).commonSortBy,
          style: const TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildSortOption(
                AppLocalizations.of(context).sortNameAsc, SortOrder.nameAsc),
            _buildSortOption(
                AppLocalizations.of(context).sortNameDesc, SortOrder.nameDesc),
            _buildSortOption(
                AppLocalizations.of(context).sortValueAsc, SortOrder.valueAsc),
            _buildSortOption(AppLocalizations.of(context).sortValueDesc,
                SortOrder.valueDesc),
          ],
        ),
      ),
    );
  }

  Widget _buildSortOption(String label, SortOrder order) {
    final isSelected = _sortOrder == order;
    return InkWell(
      onTap: () {
        setState(() {
          _sortOrder = order;
        });
        Navigator.pop(context);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF4ECDC4).withValues(alpha: 0.2)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: isSelected
              ? Border.all(color: const Color(0xFF4ECDC4), width: 1)
              : null,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: isSelected ? const Color(0xFF4ECDC4) : Colors.white,
                  fontSize: 14,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ),
            if (isSelected)
              const Icon(
                Icons.check,
                color: Color(0xFF4ECDC4),
                size: 20,
              ),
          ],
        ),
      ),
    );
  }

  /// Static header actions for the embedded (segmented) view. Conditional
  /// save lives in an in-body [UnsavedChangesBanner].
  @override
  List<Widget> buildSegmentActions(BuildContext context) {
    return [
      IconButton(
        icon: const Icon(Icons.category_outlined, color: Colors.white),
        tooltip: AppLocalizations.of(context).categoriesTitle,
        onPressed: _openCategories,
      ),
      IconButton(
        icon: const Icon(Icons.sort, color: Colors.white),
        tooltip: AppLocalizations.of(context).commonSort,
        onPressed: _showSortMenu,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        if (_hasChanges) {
          final shouldPop = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              backgroundColor: const Color(0xFF1E2432),
              title: Text(
                AppLocalizations.of(context).commonUnsavedTitle,
                style: const TextStyle(color: Colors.white),
              ),
              content: Text(
                AppLocalizations.of(context).commonUnsavedBody,
                style: const TextStyle(color: Color(0xFF9CA3AF)),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(
                    AppLocalizations.of(context).commonCancel,
                    style: const TextStyle(color: Color(0xFF9CA3AF)),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(
                    AppLocalizations.of(context).commonDiscard,
                    style: const TextStyle(color: Color(0xFFFF6B6B)),
                  ),
                ),
              ],
            ),
          );
          return shouldPop ?? false;
        }
        return true;
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF14161F),
        appBar: widget.embedded
            ? null
            : AppBar(
                backgroundColor: const Color(0xFF14161F),
                elevation: 0,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () {
                    if (_hasChanges) {
                      showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          backgroundColor: const Color(0xFF1E2432),
                          title: Text(
                            AppLocalizations.of(context).commonUnsavedTitle,
                            style: const TextStyle(color: Colors.white),
                          ),
                          content: Text(
                            AppLocalizations.of(context).commonUnsavedBody,
                            style: const TextStyle(color: Color(0xFF9CA3AF)),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: Text(
                                AppLocalizations.of(context).commonCancel,
                                style:
                                    const TextStyle(color: Color(0xFF9CA3AF)),
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                Navigator.pop(context, true);
                                Navigator.pop(context);
                              },
                              child: Text(
                                AppLocalizations.of(context).commonDiscard,
                                style:
                                    const TextStyle(color: Color(0xFFFF6B6B)),
                              ),
                            ),
                          ],
                        ),
                      );
                    } else {
                      Navigator.pop(context);
                    }
                  },
                ),
                title: Text(
                  AppLocalizations.of(context).fixedExpensesTitle,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                actions: [
                  if (!_isLoading && _errorMessage == null)
                    IconButton(
                      icon: const Icon(Icons.sort, color: Colors.white),
                      tooltip: AppLocalizations.of(context).commonSort,
                      onPressed: _showSortMenu,
                    ),
                  const SettingsButton(),
                  if (_hasChanges)
                    TextButton(
                      onPressed: _saveExpenses,
                      child: Text(
                        AppLocalizations.of(context).commonSave,
                        style: const TextStyle(
                          color: Color(0xFF4ECDC4),
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
        body: Column(
          children: [
            if (widget.embedded && _hasChanges)
              UnsavedChangesBanner(onSave: _saveExpenses),
            if (!_isLoading && _errorMessage == null) ...[
              DomainSummaryHeader(
                totalLabel: AppLocalizations.of(context).labelThisMonth,
                total: _expenses.values.fold<double>(0.0, (sum, v) => sum + v),
                accent: const Color(0xFF4ECDC4),
                lastModified: AppSettingsService().fixedExpensesLastModified,
              ),
            ],
            Expanded(
              child: ListenableBuilder(
                listenable: AppSettingsService(),
                builder: (context, child) {
                  return _isLoading
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: Color(0xFF4ECDC4),
                          ),
                        )
                      : _errorMessage != null
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24.0),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.error_outline,
                                      color: Color(0xFFFF6B6B),
                                      size: 64,
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      _errorMessage!,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 24),
                                    ElevatedButton(
                                      onPressed: _loadExpenses,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            const Color(0xFF4ECDC4),
                                        foregroundColor: Colors.white,
                                      ),
                                      child: Text(AppLocalizations.of(context)
                                          .commonRetry),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : Column(children: [
                              Expanded(
                                child: _expenses.isEmpty
                                    ? Center(
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              Icons.receipt_long,
                                              color: const Color(0xFF9CA3AF)
                                                  .withValues(alpha: 0.5),
                                              size: 64,
                                            ),
                                            const SizedBox(height: 16),
                                            Text(
                                              AppLocalizations.of(context)
                                                  .fixedEmptyTitle,
                                              style: TextStyle(
                                                color: const Color(0xFF9CA3AF)
                                                    .withValues(alpha: 0.7),
                                                fontSize: 16,
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              AppLocalizations.of(context)
                                                  .fixedEmptyHint,
                                              style: TextStyle(
                                                color: const Color(0xFF9CA3AF)
                                                    .withValues(alpha: 0.5),
                                                fontSize: 14,
                                              ),
                                            ),
                                          ],
                                        ),
                                      )
                                    : ListView.builder(
                                        // Room for the add button
                                        padding:
                                            const EdgeInsets.only(bottom: 88),
                                        itemCount: _expenses.length + 1,
                                        itemBuilder: (context, index) {
                                          if (index == 0) return _listHeader();
                                          final sortedEntries =
                                              _getSortedExpenses();
                                          final entry =
                                              sortedEntries[index - 1];
                                          final category = entry.key;
                                          final amount = entry.value;

                                          return Container(
                                            margin: const EdgeInsets.fromLTRB(
                                                16, 0, 16, 12),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF1E2432),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: ListTile(
                                              contentPadding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 16,
                                                vertical: 8,
                                              ),
                                              title: Text(
                                                category,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                              subtitle: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    _formatNumber(amount),
                                                    style: const TextStyle(
                                                      color: Color(0xFF4ECDC4),
                                                      fontSize: 18,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                  if ((_descriptions[
                                                              category] ??
                                                          '')
                                                      .isNotEmpty)
                                                    Padding(
                                                      padding:
                                                          const EdgeInsets.only(
                                                              top: 2),
                                                      child: Text(
                                                        _descriptions[
                                                            category]!,
                                                        style: const TextStyle(
                                                          color:
                                                              Color(0xFF9CA3AF),
                                                          fontSize: 12,
                                                        ),
                                                      ),
                                                    ),
                                                ],
                                              ),
                                              trailing: isAutoCategory(category)
                                                  ? null
                                                  : Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        IconButton(
                                                          icon: const Icon(
                                                            Icons.edit,
                                                            color: Color(
                                                                0xFF4ECDC4),
                                                          ),
                                                          onPressed: () =>
                                                              _editExpense(
                                                                  category,
                                                                  amount),
                                                        ),
                                                        IconButton(
                                                          icon: const Icon(
                                                            Icons.delete,
                                                            color: Color(
                                                                0xFF4ECDC4),
                                                          ),
                                                          onPressed: () =>
                                                              _deleteExpense(
                                                                  category),
                                                        ),
                                                      ],
                                                    ),
                                            ),
                                          );
                                        },
                                      ),
                              )
                            ]);
                },
              ),
            ),
          ],
        ),
        floatingActionButton: _isLoading || _errorMessage != null
            ? null
            : FloatingActionButton(
                onPressed: _addExpense,
                child: const Icon(Icons.add),
              ),
      ),
    );
  }
}
