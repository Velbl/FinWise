import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../providers/finance_data_provider.dart';
import '../services/finance_repository.dart';

class MonthlyUpdatePage extends StatefulWidget {
  const MonthlyUpdatePage({super.key});

  @override
  State<MonthlyUpdatePage> createState() => _MonthlyUpdatePageState();
}

class _MonthlyUpdatePageState extends State<MonthlyUpdatePage> {
  final FinanceRepository _sheetsService = FinanceRepository();

  bool _isLoading = true;
  bool _isProcessing = false;
  String? _errorMessage;

  // Current month values (defaults)
  double _currentSavings = 0.0;
  double _currentAssets = 0.0;
  double _currentPortfolio = 0.0;
  double _currentLifeExpenses = 0.0;
  double _currentFixedExpenses = 0.0;
  String _currentPeriod = '';

  // Text controllers for input
  final TextEditingController _savingsController = TextEditingController();
  final TextEditingController _assetsController = TextEditingController();
  final TextEditingController _portfolioController = TextEditingController();
  final TextEditingController _lifeExpensesController = TextEditingController();
  final TextEditingController _fixedExpensesController =
      TextEditingController();

  @override
  void initState() {
    super.initState();
    // Load from Provider cache (data preloaded if available)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadFromProvider();
    });
  }

  @override
  void dispose() {
    _savingsController.dispose();
    _assetsController.dispose();
    _portfolioController.dispose();
    _lifeExpensesController.dispose();
    _fixedExpensesController.dispose();
    super.dispose();
  }

  void _loadFromProvider() {
    final provider = context.read<FinanceDataProvider>();
    final cachedData = provider.monthlyUpdateData;

    if (cachedData != null) {
      // Seed life expenses from live table sum if available
      final liveLifeTotal = _computeLiveLifeTotal(provider);
      // Seed portfolio from live portfolio data if available
      final livePortfolio = provider.portfolioData?.summary.totalBalance;

      setState(() {
        _currentPeriod = cachedData['period'] as String? ?? '';
        _currentSavings = cachedData['savings'] as double? ?? 0.0;
        _currentAssets = cachedData['assets'] as double? ?? 0.0;
        _currentPortfolio =
            livePortfolio ?? (cachedData['portfolio'] as double? ?? 0.0);
        _currentLifeExpenses =
            liveLifeTotal ?? (cachedData['life'] as double? ?? 0.0);
        _currentFixedExpenses = cachedData['expenses'] as double? ?? 0.0;

        _savingsController.text = _currentSavings.toStringAsFixed(2);
        _assetsController.text = _currentAssets.toStringAsFixed(2);
        _portfolioController.text = _currentPortfolio.toStringAsFixed(2);
        _lifeExpensesController.text = _currentLifeExpenses.toStringAsFixed(2);
        _fixedExpensesController.text =
            _currentFixedExpenses.toStringAsFixed(2);

        _isLoading = false;
      });
    } else {
      // If no cached data, load it
      _loadCurrentMonthData();
    }
  }

  /// Compute the sum of the live life expenses table (in EUR).
  /// Returns null if the table hasn't been loaded yet.
  double? _computeLiveLifeTotal(FinanceDataProvider provider) {
    final table = provider.lifeExpensesTable;
    if (table == null || table.isEmpty) return null;
    return table.values.fold<double>(0.0, (sum, v) => sum + v);
  }

  Future<void> _loadCurrentMonthData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final provider = context.read<FinanceDataProvider>();
      await provider.loadMonthlyUpdateData(forceRefresh: true);

      // Fetch current month networth data
      final networthData = provider.monthlyUpdateData;

      if (networthData == null) {
        setState(() {
          _errorMessage = 'Could not load current month data';
          _isLoading = false;
        });
        return;
      }

      final provider2 = context.read<FinanceDataProvider>();
      final liveLifeTotal = _computeLiveLifeTotal(provider2);
      final livePortfolio = provider2.portfolioData?.summary.totalBalance;

      setState(() {
        _currentPeriod = networthData['period'] as String? ?? '';
        _currentSavings = networthData['savings'] as double? ?? 0.0;
        _currentAssets = networthData['assets'] as double? ?? 0.0;
        _currentPortfolio =
            livePortfolio ?? (networthData['portfolio'] as double? ?? 0.0);
        _currentLifeExpenses =
            liveLifeTotal ?? (networthData['life'] as double? ?? 0.0);
        _currentFixedExpenses = networthData['expenses'] as double? ?? 0.0;

        _savingsController.text = _currentSavings.toStringAsFixed(2);
        _assetsController.text = _currentAssets.toStringAsFixed(2);
        _portfolioController.text = _currentPortfolio.toStringAsFixed(2);
        _lifeExpensesController.text = _currentLifeExpenses.toStringAsFixed(2);
        _fixedExpensesController.text =
            _currentFixedExpenses.toStringAsFixed(2);

        _isLoading = false;
      });
    } catch (error) {
      setState(() {
        _errorMessage = 'Error loading current month data: $error';
        _isLoading = false;
      });
    }
  }

  Future<void> _processMonthlyUpdate() async {
    setState(() {
      _isProcessing = true;
      _errorMessage = null;
    });

    // Capture ScaffoldMessenger before any navigation
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    try {
      // Parse input values
      final savings =
          double.tryParse(_savingsController.text) ?? _currentSavings;
      final assets = double.tryParse(_assetsController.text) ?? _currentAssets;
      final portfolio =
          double.tryParse(_portfolioController.text) ?? _currentPortfolio;
      final lifeExpenses =
          double.tryParse(_lifeExpensesController.text) ?? _currentLifeExpenses;
      final fixedExpenses = double.tryParse(_fixedExpensesController.text) ??
          _currentFixedExpenses;

      // Step 1: Calculate differences (don't update the sheet yet)
      final differences = await _sheetsService.calculateNetworthDifferences(
        savings: savings,
        assets: assets,
        portfolio: portfolio,
        lifeExpenses: lifeExpenses,
        fixedExpenses: fixedExpenses,
      );

      if (differences == null) {
        setState(() {
          _errorMessage = 'Failed to calculate differences';
          _isProcessing = false;
        });
        return;
      }

      // Step 2: Add new month row (copies clean formulas from current row, resets L2)
      // Calculate next month period (assuming format like "2024-01", "2024-02", etc.)
      print('Current period before calculation: $_currentPeriod');
      final nextMonthPeriod = _calculateNextMonthPeriod(_currentPeriod);
      print('Next month period calculated: $nextMonthPeriod');

      final addRowSuccess =
          await _sheetsService.addNewMonthColumn(nextMonthPeriod);

      if (!addRowSuccess) {
        setState(() {
          _errorMessage = 'Failed to add new month row';
          _isProcessing = false;
        });
        return;
      }

      // Step 3: Freeze previous month with manual adjustments visible
      // For edited columns: =original+difference (e.g., =5000+300)
      // For non-edited columns: just the value (e.g., 5000)
      final clearSuccess =
          await _sheetsService.clearNetworthReferences(differences);

      if (!clearSuccess) {
        setState(() {
          _errorMessage = 'Failed to freeze previous month values';
          _isProcessing = false;
        });
        return;
      }

      // Step 4: Update Performance table (adds new row with formulas)
      await _sheetsService.updatePerformanceTable(nextMonthPeriod);

      // Step 5: Clear Life Expenses table for fresh start next month
      await _sheetsService.clearLifeExpensesTable();

      // Invalidate all caches and reload data since monthly update affects everything
      if (mounted) {
        final provider = context.read<FinanceDataProvider>();
        provider.clearAllCache(); // Clear everything to force fresh load
        // Reload all data in background to reflect changes
        provider.loadNetworthData(forceRefresh: true);
        provider.loadBudgetPlan(forceRefresh: true);
        provider.loadLifeExpensesTable(forceRefresh: true);
        provider.loadFixedExpenses(forceRefresh: true);
      }

      // Success!
      scaffoldMessenger.showSnackBar(
        const SnackBar(
          content: Text('Monthly update completed successfully!'),
          backgroundColor: Color(0xFF4ECDC4),
          duration: Duration(seconds: 3),
        ),
      );

      if (mounted) {
        Navigator.pop(context);
      }
    } catch (error) {
      setState(() {
        _errorMessage = 'Error processing monthly update: $error';
        _isProcessing = false;
      });
    }
  }

  String _calculateNextMonthPeriod(String currentPeriod) {
    try {
      print('_calculateNextMonthPeriod called with: "$currentPeriod"');

      // Try to parse period in various formats
      DateTime? current;

      // Try "MMM d, yyyy" format (e.g., "Dec 1, 2025")
      try {
        current = DateFormat('MMM d, yyyy').parse(currentPeriod);
        print('Successfully parsed as "MMM d, yyyy": $current');
      } catch (e) {
        print('Failed to parse as "MMM d, yyyy": $e');
        // Try "yyyy-MM" format
        final parts = currentPeriod.split('-');
        if (parts.length == 2) {
          final year = int.tryParse(parts[0]);
          final month = int.tryParse(parts[1]);
          if (year != null && month != null) {
            current = DateTime(year, month, 1);
            print('Successfully parsed as "yyyy-MM": $current');
          }
        }
      }

      if (current != null) {
        // Add one month
        DateTime next = DateTime(current.year, current.month + 1, 1);
        final result = DateFormat('MMM d, yyyy').format(next);
        print('Calculated next month: $current -> $next -> "$result"');
        return result;
      }

      // Fallback: use current date + 1 month
      print('Could not parse period, using current date as fallback');
      final now = DateTime.now();
      final next = DateTime(now.year, now.month + 1, 1);
      return DateFormat('MMM d, yyyy').format(next);
    } catch (e) {
      // Fallback: use current date
      print('Exception in _calculateNextMonthPeriod: $e');
      final now = DateTime.now();
      return DateFormat('MMM d, yyyy').format(now);
    }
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
          'Monthly Finance Update',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: _isLoading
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
                          onPressed: _loadCurrentMonthData,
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
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildInfoCard(),
                      const SizedBox(height: 24),
                      _buildInputSection(),
                      const SizedBox(height: 24),
                      _buildUpdateButton(),
                    ],
                  ),
                ),
    );
  }

  Widget _buildInfoCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2432),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFF4ECDC4).withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.info_outline,
                color: Color(0xFF4ECDC4),
                size: 24,
              ),
              const SizedBox(width: 12),
              Text(
                'Current Month: $_currentPeriod',
                style: const TextStyle(
                  color: Color(0xFF4ECDC4),
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Update your monthly finance statistics below. Default values are from the current active month in your spreadsheet.',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 14,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Update Values',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        _buildInputField(
          label: 'Savings',
          controller: _savingsController,
          color: const Color(0xFF4ECDC4),
          icon: Icons.savings_outlined,
        ),
        const SizedBox(height: 16),
        _buildInputField(
          label: 'Assets',
          controller: _assetsController,
          color: const Color(0xFFB084CC),
          icon: Icons.account_balance_outlined,
        ),
        const SizedBox(height: 16),
        _buildInputField(
          label: 'Portfolio',
          controller: _portfolioController,
          color: const Color(0xFF4ECDC4),
          icon: Icons.trending_up_outlined,
        ),
        const SizedBox(height: 16),
        _buildInputField(
          label: 'Life Expenses',
          controller: _lifeExpensesController,
          color: const Color(0xFFFFB84D),
          icon: Icons.shopping_cart_outlined,
        ),
        const SizedBox(height: 16),
        _buildInputField(
          label: 'Fixed Expenses',
          controller: _fixedExpensesController,
          color: const Color(0xFFFF6B6B),
          icon: Icons.receipt_long_outlined,
        ),
      ],
    );
  }

  Widget _buildInputField({
    required String label,
    required TextEditingController controller,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2432),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(color: Colors.white, fontSize: 16),
            decoration: InputDecoration(
              prefixText: '€ ',
              prefixStyle: TextStyle(color: color, fontSize: 16),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide:
                    BorderSide(color: Colors.white.withValues(alpha: 0.2)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide:
                    BorderSide(color: Colors.white.withValues(alpha: 0.2)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: color, width: 2),
              ),
              filled: true,
              fillColor: const Color(0xFF14161F),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUpdateButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isProcessing ? null : _processMonthlyUpdate,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF4ECDC4),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          disabledBackgroundColor:
              const Color(0xFF4ECDC4).withValues(alpha: 0.5),
        ),
        child: _isProcessing
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : const Text(
                'Process Monthly Update',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
    );
  }
}
