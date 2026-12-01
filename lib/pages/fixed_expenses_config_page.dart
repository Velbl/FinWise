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
          _errorMessage = 'No expenses data found';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error loading expenses: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _saveExpenses() async {
    // Optimistic update: Update UI immediately
    final backupExpenses = Map<String, double>.from(_expenses);

    setState(() {
      _hasChanges = false;
    });

    // Show "Saving..." snackbar immediately
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
              SizedBox(width: 12),
              Text('Saving fixed expenses...'),
            ],
          ),
          backgroundColor: Color(0xFF4ECDC4),
          duration: Duration(seconds: 30), // Long duration while saving
        ),
      );
    }

    // Save in background without blocking UI
    try {
      final success = await _sheetsService.updateFixedExpensesInFinances(
          _expenses,
          descriptions: _descriptions);

      if (success) {
        // Record the local last-modified date for the "This Month" header.
        await AppSettingsService().markFixedExpensesModified();
        // Hide "Saving..." and show "Saved" snackbar IMMEDIATELY
        if (mounted) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.white, size: 20),
                  SizedBox(width: 12),
                  Text('Fixed expenses saved successfully'),
                ],
              ),
              backgroundColor: Color(0xFF4ECDC4),
              duration: Duration(seconds: 2),
            ),
          );

          // Invalidate cache and reload data
          final provider = context.read<FinanceDataProvider>();
          provider.invalidateFixedExpenses();
          // Reload fixed expenses and analytics in background to reflect changes
          provider.loadFixedExpenses(forceRefresh: true);
          provider.loadAnalyticsData(
              forceRefresh: true); // Reload analytics for immediate reflection
        }
      } else {
        // Rollback on failure
        setState(() {
          _expenses.clear();
          _expenses.addAll(backupExpenses);
          _hasChanges = true;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Row(
                children: [
                  Icon(Icons.error_outline, color: Colors.white, size: 20),
                  SizedBox(width: 12),
                  Text('Failed to save fixed expenses'),
                ],
              ),
              backgroundColor: Color(0xFFFF6B6B),
              duration: Duration(seconds: 4),
            ),
          );
        }
      }
    } catch (e) {
      // Rollback on error
      setState(() {
        _expenses.clear();
        _expenses.addAll(backupExpenses);
        _hasChanges = true;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white, size: 20),
                const SizedBox(width: 12),
                Expanded(child: Text('Error: $e')),
              ],
            ),
            backgroundColor: const Color(0xFFFF6B6B),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  void _addExpense() {
    var category = '';
    final amountController = TextEditingController();
    final descriptionController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E2432),
        title: const Text(
          'Add Fixed Expense',
          style: TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _categoryAutocomplete(
              label: 'Category (e.g., Rent, Bills)',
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
                labelText: 'Amount',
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
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
                labelStyle: TextStyle(color: Color(0xFF9CA3AF)),
                enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: Color(0xFF4ECDC4)),
                ),
                focusedBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: Color(0xFF4ECDC4), width: 2),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Color(0xFF9CA3AF)),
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
            child: const Text(
              'Add',
              style: TextStyle(color: Color(0xFF4ECDC4)),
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
        title: const Text(
          'Edit Fixed Expense',
          style: TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _categoryAutocomplete(
              label: 'Name',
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
                labelText: 'Amount',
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
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
                labelStyle: TextStyle(color: Color(0xFF9CA3AF)),
                enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: Color(0xFF4ECDC4)),
                ),
                focusedBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: Color(0xFF4ECDC4), width: 2),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Color(0xFF9CA3AF)),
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
            child: const Text(
              'Save',
              style: TextStyle(color: Color(0xFF4ECDC4)),
            ),
          ),
        ],
      ),
    );
  }

  void _deleteExpense(String category) {
    if (_refuseAutoRow(category)) return;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E2432),
        title: const Text(
          'Delete Expense',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'Are you sure you want to delete "$category"?',
          style: const TextStyle(color: Color(0xFF9CA3AF)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Color(0xFF9CA3AF)),
            ),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);

              // Backup and remove locally
              final backupExpenses = Map<String, double>.from(_expenses);
              setState(() {
                _expenses.remove(category);
                _descriptions.remove(category);
                _hasChanges =
                    false; // Mark as no changes since we're saving immediately
              });

              // Show "Deleting..." snackbar
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Row(
                      children: [
                        SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        ),
                        SizedBox(width: 12),
                        Text('Deleting expense...'),
                      ],
                    ),
                    backgroundColor: Color(0xFF4ECDC4),
                    duration: Duration(seconds: 30),
                  ),
                );
              }

              // Delete row from sheet directly, then sync remaining rows
              try {
                final deleteOk =
                    await _sheetsService.deleteFixedExpenseRow(category);
                if (!deleteOk) {
                  // Fallback: full rewrite without the deleted entry
                  final batchOk = await _sheetsService
                      .updateFixedExpensesInFinances(_expenses,
                          descriptions: _descriptions);
                  if (!batchOk) throw Exception('Failed to delete expense');
                }
                await AppSettingsService().markFixedExpensesModified();

                // Show success message
                if (mounted) {
                  ScaffoldMessenger.of(context).hideCurrentSnackBar();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Row(
                        children: [
                          Icon(Icons.check_circle,
                              color: Colors.white, size: 20),
                          SizedBox(width: 12),
                          Text('Expense deleted successfully'),
                        ],
                      ),
                      backgroundColor: Color(0xFF4ECDC4),
                      duration: Duration(seconds: 2),
                    ),
                  );

                  // Invalidate cache and reload data
                  final provider = context.read<FinanceDataProvider>();
                  provider.invalidateFixedExpenses();
                  await provider.loadFixedExpenses(forceRefresh: true);
                  provider.loadAnalyticsData(forceRefresh: true);

                  // Update local state from provider
                  if (mounted) {
                    _loadFromProvider();
                  }
                }
              } catch (e) {
                // Rollback on error
                setState(() {
                  _expenses.clear();
                  _expenses.addAll(backupExpenses);
                  _hasChanges = false;
                });

                // Show error message
                if (mounted) {
                  ScaffoldMessenger.of(context).hideCurrentSnackBar();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Row(
                        children: [
                          const Icon(Icons.error_outline,
                              color: Colors.white, size: 20),
                          const SizedBox(width: 12),
                          Expanded(child: Text('Failed to delete: $e')),
                        ],
                      ),
                      backgroundColor: const Color(0xFFFF6B6B),
                      duration: const Duration(seconds: 4),
                    ),
                  );
                }
              }
            },
            child: const Text(
              'Delete',
              style: TextStyle(color: Color(0xFF4ECDC4)),
            ),
          ),
        ],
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
        title: const Text(
          'Sort By',
          style: TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildSortOption('Name (A-Z)', SortOrder.nameAsc),
            _buildSortOption('Name (Z-A)', SortOrder.nameDesc),
            _buildSortOption('Value (Low to High)', SortOrder.valueAsc),
            _buildSortOption('Value (High to Low)', SortOrder.valueDesc),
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
        tooltip: 'Sort',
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
              title: const Text(
                'Unsaved Changes',
                style: TextStyle(color: Colors.white),
              ),
              content: const Text(
                'You have unsaved changes. Do you want to discard them?',
                style: TextStyle(color: Color(0xFF9CA3AF)),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: Color(0xFF9CA3AF)),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text(
                    'Discard',
                    style: TextStyle(color: Color(0xFFFF6B6B)),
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
                          title: const Text(
                            'Unsaved Changes',
                            style: TextStyle(color: Colors.white),
                          ),
                          content: const Text(
                            'You have unsaved changes. Do you want to discard them?',
                            style: TextStyle(color: Color(0xFF9CA3AF)),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: const Text(
                                'Cancel',
                                style: TextStyle(color: Color(0xFF9CA3AF)),
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                Navigator.pop(context, true);
                                Navigator.pop(context);
                              },
                              child: const Text(
                                'Discard',
                                style: TextStyle(color: Color(0xFFFF6B6B)),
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
                title: const Text(
                  'Fixed Expenses',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                actions: [
                  if (!_isLoading && _errorMessage == null)
                    IconButton(
                      icon: const Icon(Icons.sort, color: Colors.white),
                      tooltip: 'Sort',
                      onPressed: _showSortMenu,
                    ),
                  const SettingsButton(),
                  if (_hasChanges)
                    TextButton(
                      onPressed: _saveExpenses,
                      child: const Text(
                        'Save',
                        style: TextStyle(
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
                                      child: const Text('Retry'),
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
                backgroundColor: const Color(0xFF4ECDC4),
                child: const Icon(Icons.add),
              ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      ),
    );
  }
}
