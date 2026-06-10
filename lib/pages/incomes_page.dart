import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/finance_data_provider.dart';
import '../services/google_sheets_service.dart';
import '../services/app_settings_service.dart';
import '../widgets/settings_button.dart';

class IncomesPage extends StatefulWidget {
  const IncomesPage({super.key});

  @override
  State<IncomesPage> createState() => _IncomesPageState();
}

class _IncomesPageState extends State<IncomesPage> {
  final GoogleSheetsService _sheetsService = GoogleSheetsService();
  final TextEditingController _amountController = TextEditingController();
  bool _isUpdating = false;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _updateIncome(double amountInSelectedCurrency) async {
    final provider = context.read<FinanceDataProvider>();
    final currentIncome = provider.currentIncome ?? 0;

    setState(() {
      _isUpdating = true;
    });

    // Convert from selected currency to EUR before saving
    final settings = AppSettingsService();
    final amountInEur = settings.convertToEur(amountInSelectedCurrency);

    final newIncome = currentIncome + amountInEur;

    try {
      final success = await _sheetsService.updateLatestIncome(newIncome);

      if (success) {
        // Invalidate cache and reload data
        provider.invalidateNetworthData();
        await provider.loadNetworthData(forceRefresh: true);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                amountInEur > 0 ? 'Income added successfully' : 'Income removed successfully',
              ),
              backgroundColor: const Color(0xFF4ECDC4),
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to update income'),
              backgroundColor: Color(0xFFFF6B6B),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: const Color(0xFFFF6B6B),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUpdating = false;
        });
      }
    }

    _amountController.clear();
  }

  void _showAddDialog() {
    final currencySymbol = _getCurrencySymbol();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E2432),
        title: const Text(
          'Add Income',
          style: TextStyle(color: Colors.white),
        ),
        content: TextField(
          controller: _amountController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'Enter amount',
            hintStyle: const TextStyle(color: Color(0xFF9CA3AF)),
            prefixText: '$currencySymbol ',
            prefixStyle: const TextStyle(color: Color(0xFF4ECDC4)),
            enabledBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: Color(0xFF4ECDC4)),
            ),
            focusedBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: Color(0xFF4ECDC4), width: 2),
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
                _updateIncome(amount);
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

  Future<void> _setIncome(double absoluteAmountInSelectedCurrency) async {
    final provider = context.read<FinanceDataProvider>();

    setState(() {
      _isUpdating = true;
    });

    final settings = AppSettingsService();
    final newIncomeEur = settings.convertToEur(absoluteAmountInSelectedCurrency);

    try {
      final success = await _sheetsService.updateLatestIncome(newIncomeEur);

      if (success) {
        provider.invalidateNetworthData();
        await provider.loadNetworthData(forceRefresh: true);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Income updated successfully'),
              backgroundColor: Color(0xFF4ECDC4),
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to update income'),
              backgroundColor: Color(0xFFFF6B6B),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: const Color(0xFFFF6B6B),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUpdating = false;
        });
      }
    }

    _amountController.clear();
  }

  void _showEditDialog(double currentIncomeEur) {
    final settings = AppSettingsService();
    final currencySymbol = settings.currency.symbol;
    final currentInCurrency = settings.convertFromEur(currentIncomeEur);
    _amountController.text = currentInCurrency.toStringAsFixed(2);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E2432),
        title: const Text(
          'Edit Total Income',
          style: TextStyle(color: Colors.white),
        ),
        content: TextField(
          controller: _amountController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'Enter total income',
            hintStyle: const TextStyle(color: Color(0xFF9CA3AF)),
            prefixText: '$currencySymbol ',
            prefixStyle: const TextStyle(color: Color(0xFF4ECDC4)),
            enabledBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: Color(0xFF4ECDC4)),
            ),
            focusedBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: Color(0xFF4ECDC4), width: 2),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              _amountController.clear();
              Navigator.pop(context);
            },
            child: const Text(
              'Cancel',
              style: TextStyle(color: Color(0xFF9CA3AF)),
            ),
          ),
          TextButton(
            onPressed: () {
              final amount = double.tryParse(_amountController.text);
              if (amount != null && amount >= 0) {
                Navigator.pop(context);
                _setIncome(amount);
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

  void _showRemoveDialog() {
    final currencySymbol = _getCurrencySymbol();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E2432),
        title: const Text(
          'Remove Income',
          style: TextStyle(color: Colors.white),
        ),
        content: TextField(
          controller: _amountController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: const TextStyle(color: Colors.white),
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
                _updateIncome(-amount);
              }
            },
            child: const Text(
              'Remove',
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

  Widget _buildLoadingScreen() {
    return Container(
      color: const Color(0xFF14161F),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: const Color(0xFF1E2432),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.account_balance_wallet,
                size: 48,
                color: Color(0xFF4ECDC4),
              ),
            ),
            const SizedBox(height: 32),
            const Text(
              'FinWise',
              style: TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Loading your income data...',
              style: TextStyle(
                color: Color(0xFF9CA3AF),
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 32),
            const SizedBox(
              width: 40,
              height: 40,
              child: CircularProgressIndicator(
                color: Color(0xFF4ECDC4),
                strokeWidth: 3,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<FinanceDataProvider>(
      builder: (context, provider, child) {
        final isLoading = provider.isLoadingNetworthData || _isUpdating;
        final currentIncome = provider.currentIncome ?? 0;

        return Container(
          color: const Color(0xFF14161F),
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Incomes',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.refresh, color: Colors.white),
                            onPressed: () async {
                              // Show loading snackbar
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
                                      Text('Refreshing from Excel...'),
                                    ],
                                  ),
                                  backgroundColor: Color(0xFF4ECDC4),
                                  duration: Duration(seconds: 30),
                                ),
                              );

                              // Force refresh from Excel
                              provider.invalidateNetworthData();
                              await provider.loadNetworthData(forceRefresh: true);

                              if (mounted) {
                                ScaffoldMessenger.of(context).hideCurrentSnackBar();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Row(
                                      children: [
                                        Icon(Icons.check_circle, color: Colors.white, size: 20),
                                        SizedBox(width: 12),
                                        Text('Data refreshed from Excel'),
                                      ],
                                    ),
                                    backgroundColor: Color(0xFF4ECDC4),
                                    duration: Duration(seconds: 2),
                                  ),
                                );
                              }
                            },
                          ),
                          ListenableBuilder(
                            listenable: AppSettingsService(),
                            builder: (context, child) => const SettingsButton(),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Content
                Expanded(
                  child: ListenableBuilder(
                    listenable: AppSettingsService(),
                    builder: (context, child) {
                      return isLoading
                          ? _buildLoadingScreen()
                          : Padding(
                              padding: const EdgeInsets.all(24.0),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Text(
                                    'Current Income',
                                    style: TextStyle(
                                      color: Color(0xFF9CA3AF),
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    _formatNumber(currentIncome),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 48,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 48),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: ElevatedButton.icon(
                                          onPressed: _showAddDialog,
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: const Color(0xFF4ECDC4),
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(vertical: 16),
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                          ),
                                          icon: const Icon(Icons.add),
                                          label: const Text(
                                            'Add',
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: ElevatedButton.icon(
                                          onPressed: () => _showEditDialog(currentIncome),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: const Color(0xFF2A3050),
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(vertical: 16),
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(12),
                                              side: const BorderSide(
                                                  color: Color(0xFF4ECDC4), width: 1),
                                            ),
                                          ),
                                          icon: const Icon(Icons.edit, color: Color(0xFF4ECDC4)),
                                          label: const Text(
                                            'Edit',
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: ElevatedButton.icon(
                                          onPressed: _showRemoveDialog,
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: const Color(0xFFFF6B6B),
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(vertical: 16),
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                          ),
                                          icon: const Icon(Icons.remove),
                                          label: const Text(
                                            'Remove Income',
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
