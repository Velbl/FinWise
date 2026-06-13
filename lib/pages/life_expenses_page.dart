import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/finance_data_provider.dart';
import '../services/finance_repository.dart';
import '../services/app_settings_service.dart';
import '../widgets/settings_button.dart';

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

class _LifeExpensesPageState extends State<LifeExpensesPage> {
  final FinanceRepository _sheetsService = FinanceRepository();
  final Map<String, double> _expenses = {};
  final Map<String, DateTime?> _expenseTimestamps = {};
  bool _isLoading = true;
  String? _errorMessage;
  bool _hasChanges = false;
  String? _lastModified;
  SortOrder _sortOrder = SortOrder.nameAsc;

  /// Spending categories from the sheet's Settings list (v2026.3 only).
  /// Empty on the legacy schema, which keeps the old free-text add flow.
  List<String> _categories = const [];

  @override
  void initState() {
    super.initState();
    // Load from Provider cache (data already preloaded)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadFromProvider();
    });
    _sheetsService.fetchSpendingCategories().then((categories) {
      if (mounted) setState(() => _categories = categories);
    });
  }

  void _loadFromProvider() {
    final provider = context.read<FinanceDataProvider>();
    final cachedExpenses = provider.lifeExpensesTable;
    final cachedTimestamp = provider.lifeExpensesLastModified;

    final cachedTimestamps = provider.lifeExpensesTimestamps;

    if (cachedExpenses != null) {
      setState(() {
        _expenses.clear();
        _expenses.addAll(cachedExpenses);
        _expenseTimestamps.clear();
        if (cachedTimestamps != null) {
          _expenseTimestamps.addAll(cachedTimestamps);
        }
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
              final amount = double.tryParse(amountController.text.trim());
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

  void _editExpense(String name, double amount) {
    final nameController = TextEditingController();
    final amountController = TextEditingController();

    // Set initial values
    nameController.text = name;

    // Convert from EUR to selected currency for display
    final settings = AppSettingsService();
    final amountInCurrency = settings.convertFromEur(amount);
    amountController.text = amountInCurrency.toStringAsFixed(2);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E2432),
        title: const Text(
          'Edit Life Expense',
          style: TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Name',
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
              final newName = nameController.text.trim();
              final newAmount = double.tryParse(amountController.text.trim());

              if (newName.isNotEmpty && newAmount != null && newAmount > 0) {
                // Convert from selected currency to EUR
                final amountInEur = settings.convertToEur(newAmount);

                setState(() {
                  if (newName != name) {
                    _expenses.remove(name);
                    _expenseTimestamps.remove(name);
                  }
                  _expenses[newName] = amountInEur;
                  _expenseTimestamps[newName] = DateTime.now();
                  _hasChanges = true;
                });
                Navigator.pop(context);
              }
            },
            child: const Text(
              'Save',
              style: TextStyle(color: Color(0xFFFF6B6B)),
            ),
          ),
        ],
      ),
    );
  }

  void _deleteExpense(String name) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E2432),
        title: const Text(
          'Delete Expense',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'Are you sure you want to delete "$name"?',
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
              final backupTimestamps =
                  Map<String, DateTime?>.from(_expenseTimestamps);
              setState(() {
                _expenses.remove(name);
                _expenseTimestamps.remove(name);
                _hasChanges = false;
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
                    backgroundColor: Color(0xFFFF6B6B),
                    duration: Duration(seconds: 30),
                  ),
                );
              }

              // Delete row from sheet directly, then do a batch-sync of remaining rows
              try {
                final deleteOk =
                    await _sheetsService.deleteLifeExpenseRow(name);
                if (!deleteOk) {
                  // Fallback: batch-rewrite without the deleted entry
                  final batchOk =
                      await _sheetsService.updateLifeExpensesTableBatch(
                    _expenses,
                    timestamps: _expenseTimestamps,
                  );
                  if (!batchOk) throw Exception('Failed to delete expense');
                }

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
                  provider.invalidateLifeExpenses();
                  await provider.loadLifeExpensesTable(forceRefresh: true);
                  provider.loadAnalyticsData(forceRefresh: true);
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
                  _expenseTimestamps.clear();
                  _expenseTimestamps.addAll(backupTimestamps);
                  _hasChanges = false;
                });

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
              style: TextStyle(color: Color(0xFFFF6B6B)),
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
      case SortOrder.recentlyUpdated:
        entries.sort((a, b) {
          final ta = _expenseTimestamps[a.key];
          final tb = _expenseTimestamps[b.key];
          if (ta == null && tb == null) return 0;
          if (ta == null) return 1;
          if (tb == null) return -1;
          return tb.compareTo(ta); // newest first
        });
        break;
      case SortOrder.oldestUpdated:
        entries.sort((a, b) {
          final ta = _expenseTimestamps[a.key];
          final tb = _expenseTimestamps[b.key];
          if (ta == null && tb == null) return 0;
          if (ta == null) return 1;
          if (tb == null) return -1;
          return ta.compareTo(tb); // oldest first
        });
        break;
    }

    return entries;
  }

  String _formatRelativeTime(DateTime? dt) {
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${(diff.inDays / 7).floor()}w ago';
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

  /// Slim action row shown in embedded mode (sort + conditional save),
  /// replacing the AppBar actions the container header doesn't host.
  Widget _buildEmbeddedToolbar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          if (!_isLoading && _errorMessage == null)
            IconButton(
              icon: const Icon(Icons.sort, color: Colors.white),
              tooltip: 'Sort',
              onPressed: _showSortMenu,
            ),
          if (_hasChanges)
            IconButton(
              icon: const Icon(Icons.save, color: Color(0xFF4ECDC4)),
              tooltip: 'Save changes',
              onPressed: _saveExpenses,
            ),
        ],
      ),
    );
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
            if (widget.embedded) _buildEmbeddedToolbar(),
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
                                // Timestamp card at the top
                                if (_lastModified != null)
                                  Container(
                                    margin: const EdgeInsets.all(16),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 12),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF1E2432),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: const Color(0xFFFF6B6B)
                                            .withValues(alpha: 0.3),
                                        width: 1,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.access_time,
                                          color: Color(0xFFFF6B6B),
                                          size: 20,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              const Text(
                                                'Last Modified',
                                                style: TextStyle(
                                                  color: Color(0xFF9CA3AF),
                                                  fontSize: 12,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                _lastModified!,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                // Expenses list
                                Expanded(
                                  child: _expenses.isEmpty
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
                                                'No life expenses yet',
                                                style: TextStyle(
                                                  color: const Color(0xFF9CA3AF)
                                                      .withValues(alpha: 0.7),
                                                  fontSize: 16,
                                                ),
                                              ),
                                              const SizedBox(height: 8),
                                              Text(
                                                'Tap + to add your first expense',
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
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 16),
                                          itemCount: _expenses.length,
                                          itemBuilder: (context, index) {
                                            final sortedEntries =
                                                _getSortedExpenses();
                                            final entry = sortedEntries[index];
                                            final name = entry.key;
                                            final amount = entry.value;

                                            final relativeTime =
                                                _formatRelativeTime(
                                                    _expenseTimestamps[name]);
                                            return Container(
                                              margin: const EdgeInsets.only(
                                                  bottom: 12),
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
                                                  name,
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
                                                        color:
                                                            Color(0xFFFF6B6B),
                                                        fontSize: 18,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                    if (relativeTime.isNotEmpty)
                                                      Text(
                                                        relativeTime,
                                                        style: const TextStyle(
                                                          color:
                                                              Color(0xFF9CA3AF),
                                                          fontSize: 11,
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                                trailing: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    IconButton(
                                                      icon: const Icon(
                                                        Icons.edit,
                                                        color:
                                                            Color(0xFFFF6B6B),
                                                      ),
                                                      onPressed: () =>
                                                          _editExpense(
                                                              name, amount),
                                                    ),
                                                    IconButton(
                                                      icon: const Icon(
                                                        Icons.delete,
                                                        color:
                                                            Color(0xFFFF6B6B),
                                                      ),
                                                      onPressed: () =>
                                                          _deleteExpense(name),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            );
                                          },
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
