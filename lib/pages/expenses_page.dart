import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/finance_data_provider.dart';
import '../services/app_settings_service.dart';
import '../widgets/settings_button.dart';
import 'fixed_expenses_config_page.dart';
import 'loan_calculator_page.dart';
import 'life_expenses_page.dart';
import 'loans_page.dart';

class ExpensesPage extends StatefulWidget {
  const ExpensesPage({super.key});

  @override
  State<ExpensesPage> createState() => _ExpensesPageState();
}

class _ExpensesPageState extends State<ExpensesPage> {

  String _formatNumber(double number) {
    final settings = AppSettingsService();
    return settings.formatCurrency(number);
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
              'Loading your expenses...',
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
    return Consumer<FinanceDataProvider>(
      builder: (context, provider, child) {
        final isLoading = provider.isLoadingNetworthData || provider.isLoadingFixedExpenses;
        final currentLifeExpenses = provider.currentLifeExpenses ?? 0;
        final currentFixedExpenses = provider.fixedExpenses?.values.fold(0.0, (sum, amount) => sum + amount) ?? 0;
        final totalOutstandingLoans = provider.loans?.fold(0.0, (sum, loan) => sum + loan.outstandingBalance) ?? 0;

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
                        'Expenses',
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
                              provider.invalidateFixedExpenses();
                              provider.invalidateLifeExpenses();
                              provider.invalidateLoans();
                              await Future.wait([
                                provider.loadFixedExpenses(forceRefresh: true),
                                provider.loadLifeExpensesTable(forceRefresh: true),
                                provider.loadLoans(forceRefresh: true),
                              ]);

                              if (context.mounted) {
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
                          : SingleChildScrollView(
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 20),
                                child: Column(
                                  children: [
                                    // Life Expenses Card (Top)
                                    _buildExpenseCard(
                                      title: 'Life Expenses',
                                      subtitle: 'Variable day-to-day costs',
                                      amount: currentLifeExpenses,
                                      color: const Color(0xFFFF6B6B),
                                      icon: Icons.shopping_cart,
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) => const LifeExpensesPage(),
                                          ),
                                        );
                                      },
                                    ),

                                    // Fixed Expenses Card (Middle)
                                    _buildExpenseCard(
                                      title: 'Fixed Expenses',
                                      subtitle: 'Rent, bills, and recurring costs',
                                      amount: currentFixedExpenses,
                                      color: const Color(0xFF4ECDC4),
                                      icon: Icons.receipt_long,
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) => const FixedExpensesConfigPage(),
                                          ),
                                        );
                                      },
                                    ),

                                    // Loans Card (Bottom)
                                    _buildExpenseCard(
                                      title: 'Loans',
                                      subtitle: 'Track outstanding loans',
                                      amount: totalOutstandingLoans,
                                      color: const Color(0xFF9B59B6),
                                      icon: Icons.account_balance,
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) => const LoansPage(),
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ),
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
