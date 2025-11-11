import 'package:flutter/material.dart';
import '../services/google_sheets_service.dart';
import '../services/app_settings_service.dart';

class FixedExpensesConfigPage extends StatefulWidget {
  const FixedExpensesConfigPage({super.key});

  @override
  State<FixedExpensesConfigPage> createState() => _FixedExpensesConfigPageState();
}

class _FixedExpensesConfigPageState extends State<FixedExpensesConfigPage> {
  final GoogleSheetsService _sheetsService = GoogleSheetsService();
  final Map<String, double> _expenses = {};
  bool _isLoading = true;
  String? _errorMessage;
  bool _hasChanges = false;

  @override
  void initState() {
    super.initState();
    _loadExpenses();
  }

  Future<void> _loadExpenses() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final expenses = await _sheetsService.fetchFixedExpenses();

      if (expenses != null) {
        setState(() {
          _expenses.clear();
          _expenses.addAll(expenses);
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
    setState(() {
      _isLoading = true;
    });

    try {
      final success = await _sheetsService.updateFixedExpenses(_expenses);

      if (success) {
        setState(() {
          _hasChanges = false;
          _isLoading = false;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Fixed expenses saved successfully'),
              backgroundColor: Color(0xFF4ECDC4),
            ),
          );
        }
      } else {
        setState(() {
          _isLoading = false;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to save fixed expenses'),
              backgroundColor: Color(0xFFFF6B6B),
            ),
          );
        }
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: const Color(0xFFFF6B6B),
          ),
        );
      }
    }
  }

  void _addExpense() {
    final categoryController = TextEditingController();
    final amountController = TextEditingController();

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
            TextField(
              controller: categoryController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Category (e.g., Rent, Bills)',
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
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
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
              final category = categoryController.text.trim();
              final amount = double.tryParse(amountController.text.trim());

              if (category.isNotEmpty && amount != null && amount > 0) {
                // Convert from selected currency to EUR
                final settings = AppSettingsService();
                final amountInEur = settings.convertToEur(amount);

                setState(() {
                  _expenses[category] = amountInEur;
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

  void _editExpense(String category, double amount) {
    final amountController = TextEditingController();

    // Convert from EUR to selected currency for display
    final settings = AppSettingsService();
    final amountInCurrency = settings.convertFromEur(amount);
    amountController.text = amountInCurrency.toStringAsFixed(2);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E2432),
        title: Text(
          'Edit $category',
          style: const TextStyle(color: Colors.white),
        ),
        content: TextField(
          controller: amountController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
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
              final newAmount = double.tryParse(amountController.text.trim());

              if (newAmount != null && newAmount > 0) {
                // Convert from selected currency to EUR
                final amountInEur = settings.convertToEur(newAmount);

                setState(() {
                  _expenses[category] = amountInEur;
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

  void _deleteExpense(String category) {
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
            onPressed: () {
              setState(() {
                _expenses.remove(category);
                _hasChanges = true;
              });
              Navigator.pop(context);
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

  double _getTotalExpenses() {
    return _expenses.values.fold(0.0, (sum, amount) => sum + amount);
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
        appBar: AppBar(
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
        body: ListenableBuilder(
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
                                  backgroundColor: const Color(0xFF4ECDC4),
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
                          // Total expenses display
                          Container(
                            margin: const EdgeInsets.all(16),
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1E2432),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              children: [
                                const Text(
                                  'Total Fixed Expenses',
                                  style: TextStyle(
                                    color: Color(0xFF9CA3AF),
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _formatNumber(_getTotalExpenses()),
                                  style: const TextStyle(
                                    color: Color(0xFFFF6B6B),
                                    fontSize: 32,
                                    fontWeight: FontWeight.bold,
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
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.receipt_long,
                                          color: const Color(0xFF9CA3AF).withValues(alpha: 0.5),
                                          size: 64,
                                        ),
                                        const SizedBox(height: 16),
                                        Text(
                                          'No fixed expenses yet',
                                          style: TextStyle(
                                            color: const Color(0xFF9CA3AF).withValues(alpha: 0.7),
                                            fontSize: 16,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'Tap + to add your first expense',
                                          style: TextStyle(
                                            color: const Color(0xFF9CA3AF).withValues(alpha: 0.5),
                                            fontSize: 14,
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                : ListView.builder(
                                    padding: const EdgeInsets.symmetric(horizontal: 16),
                                    itemCount: _expenses.length,
                                    itemBuilder: (context, index) {
                                      final entry = _expenses.entries.elementAt(index);
                                      final category = entry.key;
                                      final amount = entry.value;

                                      return Container(
                                        margin: const EdgeInsets.only(bottom: 12),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF1E2432),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: ListTile(
                                          contentPadding: const EdgeInsets.symmetric(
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
                                          subtitle: Text(
                                            _formatNumber(amount),
                                            style: const TextStyle(
                                              color: Color(0xFFFF6B6B),
                                              fontSize: 18,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          trailing: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              IconButton(
                                                icon: const Icon(
                                                  Icons.edit,
                                                  color: Color(0xFF4ECDC4),
                                                ),
                                                onPressed: () => _editExpense(category, amount),
                                              ),
                                              IconButton(
                                                icon: const Icon(
                                                  Icons.delete,
                                                  color: Color(0xFFFF6B6B),
                                                ),
                                                onPressed: () => _deleteExpense(category),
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
        floatingActionButton: _isLoading || _errorMessage != null
            ? null
            : FloatingActionButton(
                onPressed: _addExpense,
                backgroundColor: const Color(0xFFFF6B6B),
                child: const Icon(Icons.add),
              ),
      ),
    );
  }
}
