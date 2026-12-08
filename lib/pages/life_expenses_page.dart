import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/spending_entry.dart';
import '../providers/finance_data_provider.dart';
import '../services/finance_repository.dart';
import '../services/app_settings_service.dart';
import '../services/domain/categories_service.dart';
import '../theme/fw_theme.dart';
import '../utils/category_label.dart';
import '../widgets/add_spending_sheet.dart';
import '../widgets/category_bar_chart.dart';
import '../widgets/domain_summary_header.dart';
import '../widgets/settings_button.dart';
import '../widgets/spending_entry_tile.dart';
import 'categories_page.dart';
import 'category_entries_page.dart';
import '../widgets/unsaved_changes_banner.dart';
import 'segmented_domain_page.dart';

class LifeExpensesPage extends StatefulWidget {
  /// When true, renders without its own AppBar so it can sit inside a
  /// [SegmentedDomainPage] tab; sort + conditional save move to a slim
  /// in-body toolbar.
  final bool embedded;

  const LifeExpensesPage({super.key, this.embedded = false});

  @override
  State<LifeExpensesPage> createState() => _LifeExpensesPageState();
}

enum SortOrder {
  nameAsc,
  nameDesc,
  valueAsc,
  valueDesc,
  recentlyUpdated,
  oldestUpdated,
}

class _LifeExpensesPageState extends State<LifeExpensesPage>
    implements SegmentActionHost {
  final FinanceRepository _sheetsService = FinanceRepository();
  final Map<String, double> _expenses = {};
  final Map<String, DateTime?> _expenseTimestamps = {};
  List<SpendingEntry> _entries = const [];
  bool _isLoading = true;
  String? _errorMessage;
  bool _hasChanges = false;
  SortOrder _sortOrder = SortOrder.recentlyUpdated;

  /// Spending categories from the sheet's Settings list. When it is empty or
  /// couldn't be read, adding falls back to free text.
  List<String> _categories = const [];

  late final FinanceDataProvider _provider;

  /// Provider data this page currently shows.
  Map<String, double>? _shown;

  /// Changes made elsewhere (month close, renamed categories) show up here
  /// unless the user has unsaved edits.
  void _onProviderChanged() {
    final data = _provider.lifeExpensesTable;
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
    // Load from Provider cache (data already preloaded)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadFromProvider();
    });
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    final categories =
        await _sheetsService.fetchCategories(CategoryKind.spending);
    if (mounted && categories != null) {
      setState(() => _categories = categories);
    }
  }

  Future<void> _openCategories() async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) =>
            const CategoriesPage(initialKind: CategoryKind.spending),
      ),
    );
    await _loadCategories();
  }

  void _loadFromProvider() {
    final provider = context.read<FinanceDataProvider>();
    final cachedExpenses = provider.lifeExpensesTable;

    final cachedTimestamps = provider.lifeExpensesTimestamps;

    _shown = cachedExpenses;
    if (cachedExpenses != null) {
      setState(() {
        _expenses.clear();
        _expenses.addAll(cachedExpenses);
        _expenseTimestamps.clear();
        if (cachedTimestamps != null) {
          _expenseTimestamps.addAll(cachedTimestamps);
        }
        _entries = provider.spendingEntries ?? const [];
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
      await provider.loadLifeExpensesTable(forceRefresh: true);

      final expenses = provider.lifeExpensesTable;

      if (expenses != null) {
        final timestamps = provider.lifeExpensesTimestamps;
        setState(() {
          _expenses.clear();
          _expenses.addAll(expenses);
          _expenseTimestamps.clear();
          if (timestamps != null) _expenseTimestamps.addAll(timestamps);
          _entries = provider.spendingEntries ?? const [];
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
    // Optimistic update: Update UI immediately
    final backupExpenses = Map<String, double>.from(_expenses);

    setState(() {
      _hasChanges = false;
    });

    // Show "Saving..." snackbar immediately
    if (mounted) {}

    // Save in background without blocking UI
    try {
      // OPTIMIZED: Use batch update - ONE API call instead of N+1 calls
      final success = await _sheetsService.updateLifeExpensesTableBatch(
        _expenses,
        timestamps: _expenseTimestamps,
      );

      if (!success) {
        throw Exception('Failed to save expenses');
      }

      // Hide "Saving..." and show "Saved" snackbar IMMEDIATELY
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();

        // Invalidate cache and reload data
        final provider = context.read<FinanceDataProvider>();
        await provider.invalidateLifeExpenses();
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
            content: Text(AppLocalizations.of(context).commonError('$e')),
            backgroundColor: const Color(0xFFFF6B6B),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  void _addExpense() {
    // v2026.3 sheets supply a category list: enter a real dated Spending Log
    // entry (Category + optional Description). Legacy sheets keep the old
    // free-text name/amount flow.
    if (_categories.isNotEmpty) {
      _addSpendingEntry();
    } else {
      _addExpenseLegacy();
    }
  }

  Future<void> _addSpendingEntry() async {
    await showAddSpendingSheet(context, categories: _categories);
    if (mounted) _loadFromProvider();
  }

  void _addExpenseLegacy() {
    final nameController = TextEditingController();
    final amountController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E2432),
        title: Text(
          AppLocalizations.of(context).lifeAddTitle,
          style: const TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: AppLocalizations.of(context).spendingNameLabel,
                labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                enabledBorder: const UnderlineInputBorder(
                  borderSide: BorderSide(color: Color(0xFFFF6B6B)),
                ),
                focusedBorder: const UnderlineInputBorder(
                  borderSide: BorderSide(color: Color(0xFFFF6B6B), width: 2),
                ),
              ),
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
                prefixStyle: const TextStyle(color: Color(0xFFFF6B6B)),
                enabledBorder: const UnderlineInputBorder(
                  borderSide: BorderSide(color: Color(0xFFFF6B6B)),
                ),
                focusedBorder: const UnderlineInputBorder(
                  borderSide: BorderSide(color: Color(0xFFFF6B6B), width: 2),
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
              final name = nameController.text.trim();
              final amount = double.tryParse(amountController.text.trim());

              if (name.isNotEmpty && amount != null && amount > 0) {
                // Convert from selected currency to EUR
                final settings = AppSettingsService();
                final amountInEur = settings.convertToEur(amount);

                setState(() {
                  _expenses[name] = amountInEur;
                  _expenseTimestamps[name] = DateTime.now();
                  _hasChanges = true;
                });
                Navigator.pop(context);
              }
            },
            child: Text(
              AppLocalizations.of(context).commonAdd,
              style: const TextStyle(color: Color(0xFFFF6B6B)),
            ),
          ),
        ],
      ),
    );
  }

  String _getCurrencySymbol() {
    final settings = AppSettingsService();
    return settings.currency.symbol;
  }

  /// The individual log entries sorted by the active [_sortOrder]. Name maps
  /// to category, value to amount, and the "updated" orders to the entry date.
  List<SpendingEntry> _getSortedEntries() {
    final entries = List<SpendingEntry>.from(_entries);
    switch (_sortOrder) {
      case SortOrder.nameAsc:
        entries.sort((a, b) =>
            a.category.toLowerCase().compareTo(b.category.toLowerCase()));
        break;
      case SortOrder.nameDesc:
        entries.sort((a, b) =>
            b.category.toLowerCase().compareTo(a.category.toLowerCase()));
        break;
      case SortOrder.valueAsc:
        entries.sort((a, b) => a.amount.compareTo(b.amount));
        break;
      case SortOrder.valueDesc:
        entries.sort((a, b) => b.amount.compareTo(a.amount));
        break;
      case SortOrder.recentlyUpdated:
        entries.sort(compareNewestFirst);
        break;
      case SortOrder.oldestUpdated:
        entries.sort(compareOldestFirst);
        break;
    }
    return entries;
  }

  void _openCategory(String category) {
    final entries = _entries.where((e) => e.category == category).toList();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CategoryEntriesPage(
          category: category,
          accent: const Color(0xFFFF6B6B),
          entries: entries,
          onDelete: _deleteEntry,
          onChangeCategory: _changeCategory,
        ),
      ),
    );
  }

  /// Let the user pick another category for [entry] and write it. Returns
  /// whether the entry was moved.
  Future<bool> _changeCategory(SpendingEntry entry) async {
    final provider = context.read<FinanceDataProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final t = AppLocalizations.of(context);
    final categories =
        await _sheetsService.fetchCategories(CategoryKind.spending);
    if (!mounted) return false;
    final options = categories ?? _categories;
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: const Color(0xFF1E2432),
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
              maxHeight: MediaQuery.of(sheetContext).size.height * 0.7),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(t.spendingMoveToCategory,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600)),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final name in options)
                      ListTile(
                        title: Text(categoryLabel(t, name),
                            style: TextStyle(
                                color: name == entry.category
                                    ? FwColors.accent
                                    : Colors.white)),
                        trailing: name == entry.category
                            ? const Icon(Icons.check, color: FwColors.accent)
                            : null,
                        onTap: () => Navigator.pop(sheetContext, name),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (picked == null || picked == entry.category) return false;
    final ok = await _sheetsService.changeSpendingEntryCategory(entry, picked);
    if (!ok) {
      messenger.showSnackBar(SnackBar(content: Text(t.spendingMoveFailed)));
      return false;
    }
    await provider.invalidateLifeExpenses();
    if (mounted) _loadFromProvider();
    return true;
  }

  Future<void> _deleteEntry(SpendingEntry entry) async {
    final messenger = ScaffoldMessenger.of(context);
    final provider = context.read<FinanceDataProvider>();
    setState(() => _entries = List.of(_entries)..remove(entry));
    try {
      final ok = await _sheetsService.deleteSpendingEntry(entry);
      if (!ok) throw Exception('Delete failed');
      await provider.invalidateLifeExpenses();
      if (!mounted) return;
      _loadFromProvider();
      final t = AppLocalizations.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(t.spendingDeleted),
          // Snackbars with an action persist by default; auto-dismiss instead.
          persist: false,
          duration: const Duration(seconds: 5),
          action: SnackBarAction(
            label: t.commonUndo,
            // Undo re-appends the same entry with its original date.
            onPressed: () async {
              final ok = await _sheetsService.addSpendingEntry(
                category: entry.category,
                description: entry.description,
                amount: entry.amount,
                date: entry.date,
              );
              if (!ok) return;
              await provider.invalidateLifeExpenses();
              if (mounted) _loadFromProvider();
            },
          ),
        ),
      );
    } catch (e) {
      // Reload to restore the true state on failure.
      await provider.invalidateLifeExpenses();
      if (mounted) {
        _loadFromProvider();
        messenger.showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).spendingDeleteFailed(e)),
            backgroundColor: const Color(0xFFFF6B6B),
          ),
        );
      }
    }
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
            _buildSortOption(AppLocalizations.of(context).sortUpdatedNewest,
                SortOrder.recentlyUpdated),
            _buildSortOption(AppLocalizations.of(context).sortUpdatedOldest,
                SortOrder.oldestUpdated),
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
                  AppLocalizations.of(context).navSpending,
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
                          : Column(
                              children: [
                                // Total + last-modified summary at the top
                                DomainSummaryHeader(
                                  totalLabel: AppLocalizations.of(context)
                                      .labelThisMonth,
                                  total: _expenses.values
                                      .fold<double>(0.0, (sum, v) => sum + v),
                                  accent: const Color(0xFFFF6B6B),
                                  plan: context
                                      .read<FinanceDataProvider>()
                                      .planLife,
                                ),
                                // Individual logged expenses for this month.
                                Expanded(
                                  child: _entries.isEmpty
                                      ? Center(
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Icon(
                                                Icons.shopping_cart,
                                                color: const Color(0xFF9CA3AF)
                                                    .withValues(alpha: 0.5),
                                                size: 64,
                                              ),
                                              const SizedBox(height: 16),
                                              Text(
                                                AppLocalizations.of(context)
                                                    .spendingEmptyTitle,
                                                style: TextStyle(
                                                  color: const Color(0xFF9CA3AF)
                                                      .withValues(alpha: 0.7),
                                                  fontSize: 16,
                                                ),
                                              ),
                                              const SizedBox(height: 8),
                                              Text(
                                                AppLocalizations.of(context)
                                                    .spendingEmptyHint,
                                                style: TextStyle(
                                                  color: const Color(0xFF9CA3AF)
                                                      .withValues(alpha: 0.5),
                                                  fontSize: 14,
                                                ),
                                              ),
                                            ],
                                          ),
                                        )
                                      : ListView(
                                          padding:
                                              const EdgeInsets.only(bottom: 96),
                                          children: [
                                            // Tap a category to drill in (F3).
                                            CategoryBarChart(
                                              data: _expenses,
                                              onCategoryTap: _openCategory,
                                            ),
                                            Padding(
                                              padding:
                                                  const EdgeInsets.fromLTRB(
                                                      20, 8, 16, 8),
                                              child: Text(
                                                AppLocalizations.of(context)
                                                    .spendingAllExpenses,
                                                style: const TextStyle(
                                                  color: Color(0xFF9CA3AF),
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                            for (final entry
                                                in _getSortedEntries())
                                              Padding(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                      horizontal: 16),
                                                  child: SpendingEntryTile(
                                                    entry: entry,
                                                    accent:
                                                        const Color(0xFFFF6B6B),
                                                    onDelete: () =>
                                                        _deleteEntry(entry),
                                                    onTap: () =>
                                                        _changeCategory(entry),
                                                  )),
                                          ],
                                        ),
                                ),
                              ],
                            );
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
