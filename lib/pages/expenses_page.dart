import 'package:flutter/material.dart';
import '../services/google_sheets_service.dart';
import '../services/app_settings_service.dart';
import '../widgets/bottom_nav_bar.dart';
import 'fixed_expenses_config_page.dart';
import 'loan_calculator_page.dart';

class ExpensesPage extends StatefulWidget {
  const ExpensesPage({super.key});

  @override
  State<ExpensesPage> createState() => _ExpensesPageState();
}

class _ExpensesPageState extends State<ExpensesPage> {
  final GoogleSheetsService _sheetsService = GoogleSheetsService();
  final TextEditingController _amountController = TextEditingController();
  double _currentLifeExpenses = 0;
  double _currentFixedExpenses = 0;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadExpenses();
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _loadExpenses() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Load Life expenses
      final networthData = await _sheetsService.fetchNetworthData();

      if (networthData != null && networthData.isNotEmpty) {
        _currentLifeExpenses = networthData.last.life;
      }

      // Load Fixed expenses
      final fixedExpenses = await _sheetsService.fetchFixedExpenses();

      if (fixedExpenses != null) {
        _currentFixedExpenses = fixedExpenses.values.fold(0.0, (sum, amount) => sum + amount);
      }

      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Error loading data: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _updateLifeExpenses(double amountInSelectedCurrency) async {
    setState(() {
      _isLoading = true;
    });

    // Convert from selected currency to EUR before saving
    final settings = AppSettingsService();
    final amountInEur = settings.convertToEur(amountInSelectedCurrency);

    final newExpenses = _currentLifeExpenses + amountInEur;

    try {
      final success = await _sheetsService.updateLifeExpensesTotal(newExpenses);

      if (success) {
        // Reload data to get updated values from spreadsheet
        await _loadExpenses();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                amountInEur > 0 ? 'Life expense added successfully' : 'Life expense removed successfully',
              ),
              backgroundColor: const Color(0xFF4ECDC4),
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
              content: Text('Failed to update life expenses'),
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

    _amountController.clear();
  }

  void _showAddLifeExpenseDialog() {
    final currencySymbol = _getCurrencySymbol();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E2432),
        title: const Text(
          'Add Life Expense',
          style: TextStyle(color: Colors.white),
        ),
        content: TextField(
          controller: _amountController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: const TextStyle(color: Colors.white),
          autofocus: true,
          decoration: InputDecoration(
            hintText: 'Enter amount',
            hintStyle: const TextStyle(color: Color(0xFF9CA3AF)),
            prefixText: '$currencySymbol ',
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
              final amount = double.tryParse(_amountController.text);
              if (amount != null && amount > 0) {
                Navigator.pop(context);
                _updateLifeExpenses(amount);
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

  String _formatNumber(double number) {
    final settings = AppSettingsService();
    return settings.formatCurrency(number);
  }

  String _getCurrencySymbol() {
    final settings = AppSettingsService();
    return settings.currency.symbol;
  }

  void _onNavBarTap(int index) {
    // Handle navigation - currently just close the page on other tab taps
    if (index != 1) {
      Navigator.pop(context);
    }
  }

  Widget _buildExpenseCard({
    required String title,
    required String subtitle,
    required double amount,
    required Color color,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: const Color(0xFF1E2432),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
              Icon(
                icon,
                color: color,
                size: 48,
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: const TextStyle(
                  color: Color(0xFF9CA3AF),
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                _formatNumber(amount),
                style: TextStyle(
                  color: color,
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                style: const TextStyle(
                  color: Color(0xFF9CA3AF),
                  fontSize: 12,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Tap to manage',
                    style: TextStyle(
                      color: color.withValues(alpha: 0.7),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.arrow_forward,
                    color: color.withValues(alpha: 0.7),
                    size: 16,
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF14161F),
      appBar: AppBar(
        backgroundColor: const Color(0xFF14161F),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Expenses',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Column(
        children: [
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
                                      backgroundColor: const Color(0xFF4ECDC4),
                                      foregroundColor: Colors.white,
                                    ),
                                    child: const Text('Retry'),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : SingleChildScrollView(
                            child: SafeArea(
                              bottom: false,
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 80),
                                child: Column(
                                  children: [
                                    // Life Expenses Card (Top)
                                    _buildExpenseCard(
                                      title: 'Life Expenses',
                                      subtitle: 'Variable day-to-day costs',
                                      amount: _currentLifeExpenses,
                                      color: const Color(0xFFFF6B6B),
                                      icon: Icons.shopping_cart,
                                      onTap: _showAddLifeExpenseDialog,
                                    ),

                                    // Fixed Expenses Card (Middle)
                                    _buildExpenseCard(
                                      title: 'Fixed Expenses',
                                      subtitle: 'Rent, bills, and recurring costs',
                                      amount: _currentFixedExpenses,
                                      color: const Color(0xFF4ECDC4),
                                      icon: Icons.receipt_long,
                                      onTap: () async {
                                        await Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) => const FixedExpensesConfigPage(),
                                          ),
                                        );
                                        // Reload data when returning from configuration page
                                        _loadExpenses();
                                      },
                                    ),

                                    // Loans Card (Bottom)
                                    _buildExpenseCard(
                                      title: 'Loans',
                                      subtitle: 'Calculate apartment & other loans',
                                      amount: 0,
                                      color: const Color(0xFFFFA500),
                                      icon: Icons.calculate,
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) => const LoanCalculatorPage(),
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
              },
            ),
          ),
          BottomNavBar(
            currentIndex: 1, // Expenses tab
            onTap: _onNavBarTap,
          ),
        ],
      ),
    );
  }
}
