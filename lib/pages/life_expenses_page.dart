import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/spending_entry.dart';
import '../providers/finance_data_provider.dart';
import '../services/finance_repository.dart';
import '../services/app_settings_service.dart';
import '../services/domain/categories_service.dart';
import '../services/domain/spending_service.dart';
import '../utils/amount_input.dart';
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
  String? _lastModified;
  SortOrder _sortOrder = SortOrder.nameAsc;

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
    final cachedTimestamp = provider.lifeExpensesLastModified;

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
        _lastModified = cachedTimestamp;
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
      final timestamp = provider.lifeExpensesLastModified;

      if (expenses != null) {
        final timestamps = provider.lifeExpensesTimestamps;
        setState(() {
          _expenses.clear();
          _expenses.addAll(expenses);
          _expenseTimestamps.clear();
          if (timestamps != null) _expenseTimestamps.addAll(timestamps);
          _entries = provider.spendingEntries ?? const [];
          _lastModified = timestamp;
          _isLoading = false;
          _hasChanges = false;
        });
      } else {
        setState(() {
          _lastModified = timestamp;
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
              Text('Saving expenses...'),
            ],
          ),
          backgroundColor: Color(0xFF4ECDC4),
          duration: Duration(seconds: 30), // Long duration while saving
        ),
      );
    }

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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white, size: 20),
                SizedBox(width: 12),
                Text('Life expenses saved successfully'),
              ],
            ),
            backgroundColor: Color(0xFF4ECDC4),
            duration: Duration(seconds: 2),
          ),
        );

        // Invalidate cache and reload data
        final provider = context.read<FinanceDataProvider>();
        provider.invalidateLifeExpenses();
        // Reload life expenses and analytics in background to reflect changes
        await provider.loadLifeExpensesTable(forceRefresh: true);
        provider.loadAnalyticsData(
            forceRefresh: true); // Reload analytics for immediate reflection
        // Update local state with new timestamp from provider
        if (mounted) {
          setState(() {
            _lastModified = provider.lifeExpensesLastModified;
          });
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
    // v2026.3 sheets supply a category list: enter a real dated Spending Log
    // entry (Category + optional Description). Legacy sheets keep the old
    // free-text name/amount flow.
    if (_categories.isNotEmpty) {
      _addSpendingEntry();
    } else {
      _addExpenseLegacy();
    }
  }

  void _addSpendingEntry() {
    String? selectedCategory = _categories.first;
    final descriptionController = TextEditingController();
    final amountController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E2432),
        title: const Text(
          'Add Spending',
          style: TextStyle(color: Colors.white),
        ),
        content: StatefulBuilder(
          builder: (context, setDialogState) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: selectedCategory,
                isExpanded: true,
                dropdownColor: const Color(0xFF1E2432),
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Category',
                  labelStyle: TextStyle(color: Color(0xFF9CA3AF)),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: Color(0xFFFF6B6B)),
                  ),
                  focusedBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: Color(0xFFFF6B6B), width: 2),
                  ),
                ),
                items: [
                  for (final category in _categories)
                    DropdownMenuItem(value: category, child: Text(category)),
                ],
                onChanged: (value) =>
                    setDialogState(() => selectedCategory = value),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: descriptionController,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                  labelStyle: TextStyle(color: Color(0xFF9CA3AF)),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: Color(0xFFFF6B6B)),
                  ),
                  focusedBorder: UnderlineInputBorder(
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
                  labelText: 'Amount',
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
              final category = selectedCategory;
              final amount = parseAmount(amountController.text);
              if (category == null || amount == null || amount <= 0) return;
              Navigator.pop(context);
              _saveSpendingEntry(
                category: category,
                description: descriptionController.text.trim(),
                amount: AppSettingsService().convertToEur(amount),
              );
            },
            child: const Text(
              'Add',
              style: TextStyle(color: Color(0xFFFF6B6B)),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _saveSpendingEntry({
    required String category,
    required String description,
    required double amount,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    final logFull = AppLocalizations.of(context).spendingLogFull;
    messenger.showSnackBar(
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
            Text('Adding spending...'),
          ],
        ),
        duration: Duration(seconds: 30),
      ),
    );

    try {
      final ok = await _sheetsService.addSpendingEntry(
        category: category,
        description: description,
        amount: amount,
      );
      if (!ok) throw Exception('Failed to add spending entry');

      if (!mounted) return;
      final provider = context.read<FinanceDataProvider>();
      provider.invalidateLifeExpenses();
      await provider.loadLifeExpensesTable(forceRefresh: true);
      provider.loadAnalyticsData(forceRefresh: true);
      _loadFromProvider();

      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Spending added'),
          backgroundColor: Color(0xFF4ECDC4),
          duration: Duration(seconds: 2),
        ),
      );
    } on SpendingLogFullException {
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(logFull),
          backgroundColor: const Color(0xFFFF6B6B),
          duration: const Duration(seconds: 6),
        ),
      );
    } catch (e) {
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text('Failed to add: $e'),
          backgroundColor: const Color(0xFFFF6B6B),
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  void _addExpenseLegacy() {
    final nameController = TextEditingController();
    final amountController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E2432),
        title: const Text(
          'Add Life Expense',
          style: TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Name (e.g., Groceries, Lunch)',
                labelStyle: TextStyle(color: Color(0xFF9CA3AF)),
                enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: Color(0xFFFF6B6B)),
                ),
                focusedBorder: UnderlineInputBorder(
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
                labelText: 'Amount',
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
            child: const Text(
              'Cancel',
              style: TextStyle(color: Color(0xFF9CA3AF)),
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
            child: const Text(
              'Add',
              style: TextStyle(color: Color(0xFFFF6B6B)),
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
    int byDate(DateTime? a, DateTime? b) {
      if (a == null && b == null) return 0;
      if (a == null) return 1;
      if (b == null) return -1;
      return a.compareTo(b);
    }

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
        entries.sort((a, b) => byDate(b.date, a.date));
        break;
      case SortOrder.oldestUpdated:
        entries.sort((a, b) => byDate(a.date, b.date));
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
        ),
      ),
    );
  }

  Future<void> _deleteEntry(SpendingEntry entry) async {
    final messenger = ScaffoldMessenger.of(context);
    final provider = context.read<FinanceDataProvider>();
    setState(() => _entries = List.of(_entries)..remove(entry));
    try {
      final ok = await _sheetsService.deleteSpendingEntry(entry);
      if (!ok) throw Exception('Delete failed');
      provider.invalidateLifeExpenses();
      await provider.loadLifeExpensesTable(forceRefresh: true);
      if (mounted) _loadFromProvider();
    } catch (e) {
      // Reload to restore the true state on failure.
      provider.invalidateLifeExpenses();
      await provider.loadLifeExpensesTable(forceRefresh: true);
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
            _buildSortOption(
                'Recently Updated (Newest)', SortOrder.recentlyUpdated),
            _buildSortOption(
                'Recently Updated (Oldest)', SortOrder.oldestUpdated),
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
              ? const Color(0xFFFF6B6B).withValues(alpha: 0.2)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: isSelected
              ? Border.all(color: const Color(0xFFFF6B6B), width: 1)
              : null,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: isSelected ? const Color(0xFFFF6B6B) : Colors.white,
                  fontSize: 14,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ),
            if (isSelected)
              const Icon(
                Icons.check,
                color: Color(0xFFFF6B6B),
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
                  'Life Expenses',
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
                          : Column(
                              children: [
                                // Total + last-modified summary at the top
                                DomainSummaryHeader(
                                  totalLabel: AppLocalizations.of(context)
                                      .labelThisMonth,
                                  total: _expenses.values
                                      .fold<double>(0.0, (sum, v) => sum + v),
                                  accent: const Color(0xFFFF6B6B),
                                  lastModified: _lastModified,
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
                backgroundColor: const Color(0xFFFF6B6B),
                child: const Icon(Icons.add),
              ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      ),
    );
  }
}
