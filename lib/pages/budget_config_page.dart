import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import '../providers/finance_data_provider.dart';
import '../services/finance_repository.dart';
import '../services/app_settings_service.dart';
import 'incomes_page.dart';
import 'monthly_update_page.dart';
import 'segmented_domain_page.dart';

class BudgetConfigPage extends StatefulWidget {
  final double? plannedLife;
  final double actualLife;

  /// When true, renders without its own AppBar so it can sit inside a
  /// [SegmentedDomainPage] tab; the Monthly Update action moves to a slim
  /// in-body toolbar (Save already lives in the body).
  final bool embedded;

  const BudgetConfigPage({
    super.key,
    this.plannedLife,
    required this.actualLife,
    this.embedded = false,
  });

  @override
  State<BudgetConfigPage> createState() => _BudgetConfigPageState();
}

class _BudgetConfigPageState extends State<BudgetConfigPage>
    implements SegmentActionHost {
  final FinanceRepository _sheetsService = FinanceRepository();
  final AppSettingsService _settings = AppSettingsService();

  bool _isLoading = true;
  bool _isSaving = false;
  String? _errorMessage;

  // Input mode: true = percentage, false = amount
  bool _savingsInPercent = true;
  bool _investmentsInPercent = true;

  // Values
  double _incomes = 0.0;
  double _savingsPercent = 0.0;
  double _savings = 0.0;
  double _investmentsPercent = 0.0;
  double _investments = 0.0;
  double _expenses = 0.0;
  double _expensesPercent = 0.0;
  double _life = 0.0;
  double _lifePercent = 0.0;

  // Text controllers
  final TextEditingController _savingsPercentController =
      TextEditingController();
  final TextEditingController _savingsAmountController =
      TextEditingController();
  final TextEditingController _investmentsPercentController =
      TextEditingController();
  final TextEditingController _investmentsAmountController =
      TextEditingController();

  late final FinanceDataProvider _provider;

  /// Plan this page was filled from.
  Map<String, dynamic>? _shown;

  bool get _edited =>
      _shown != null &&
      (_savingsPercent != (_shown!['savingsPercent'] ?? 0.0) ||
          _investmentsPercent != (_shown!['investmentsPercent'] ?? 0.0));

  /// A new month or income shows up here unless the user is editing.
  void _onProviderChanged() {
    final plan = _provider.budgetPlanData;
    if (!mounted || _isLoading || _isSaving || _edited) return;
    if (plan == null || identical(plan, _shown)) return;
    _loadFromProvider();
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
  }

  @override
  void dispose() {
    _provider.removeListener(_onProviderChanged);
    _savingsPercentController.dispose();
    _savingsAmountController.dispose();
    _investmentsPercentController.dispose();
    _investmentsAmountController.dispose();
    super.dispose();
  }

  void _loadFromProvider() {
    final provider = context.read<FinanceDataProvider>();
    final planData = provider.budgetPlanData;

    _shown = planData;
    if (planData != null) {
      setState(() {
        _incomes = planData['incomes'] as double? ?? 0.0;
        _savingsPercent = planData['savingsPercent'] as double? ?? 0.0;
        _savings = planData['savings'] as double? ?? 0.0;
        _investmentsPercent = planData['investmentsPercent'] as double? ?? 0.0;
        _investments = planData['investments'] as double? ?? 0.0;
        _expenses = planData['expenses'] as double? ?? 0.0;
        _expensesPercent = planData['expensesPercent'] as double? ?? 0.0;
        _life = planData['life'] as double? ?? 0.0;
        _lifePercent = planData['lifePercent'] as double? ?? 0.0;

        _savingsPercentController.text = _savingsPercent.toStringAsFixed(1);
        _savingsAmountController.text = _savings.toStringAsFixed(2);
        _investmentsPercentController.text =
            _investmentsPercent.toStringAsFixed(1);
        _investmentsAmountController.text = _investments.toStringAsFixed(2);

        _isLoading = false;
      });
    } else {
      // If no cached data, load it
      _loadPlanData();
    }
  }

  Future<void> _loadPlanData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final provider = context.read<FinanceDataProvider>();
      await provider.loadBudgetPlan(forceRefresh: true);

      final planData = provider.budgetPlanData;

      if (planData == null) {
        setState(() {
          _errorMessage = 'Could not load plan data';
          _isLoading = false;
        });
        return;
      }

      double? incomes = planData['incomes'] as double?;
      _shown = planData;

      setState(() {
        _incomes = incomes ?? 0.0;
        _savingsPercent = planData['savingsPercent'] as double? ?? 0.0;
        _savings = planData['savings'] as double? ?? 0.0;
        _investmentsPercent = planData['investmentsPercent'] as double? ?? 0.0;
        _investments = planData['investments'] as double? ?? 0.0;
        _expenses = planData['expenses'] as double? ?? 0.0;
        _expensesPercent = planData['expensesPercent'] as double? ?? 0.0;
        _life = planData['life'] as double? ?? 0.0;
        _lifePercent = planData['lifePercent'] as double? ?? 0.0;

        _savingsPercentController.text = _savingsPercent.toStringAsFixed(1);
        _savingsAmountController.text = _savings.toStringAsFixed(2);
        _investmentsPercentController.text =
            _investmentsPercent.toStringAsFixed(1);
        _investmentsAmountController.text = _investments.toStringAsFixed(2);

        _isLoading = false;
      });
    } catch (error) {
      setState(() {
        _errorMessage = 'Error loading plan data: $error';
        _isLoading = false;
      });
    }
  }

  void _recalculate() {
    setState(() {
      // Calculate Life
      _life = _incomes - (_savings + _investments + _expenses);
      _lifePercent = _incomes > 0 ? (_life / _incomes) * 100 : 0.0;
    });
  }

  void _onSavingsPercentChanged(String value) {
    final percent = double.tryParse(value);
    if (percent != null && _incomes > 0) {
      setState(() {
        _savingsPercent = percent;
        _savings = (_incomes * percent / 100);
        _savingsAmountController.text = _savings.toStringAsFixed(2);
      });
      _recalculate();
    }
  }

  void _onSavingsAmountChanged(String value) {
    final amount = double.tryParse(value);
    if (amount != null && _incomes > 0) {
      setState(() {
        _savings = amount;
        _savingsPercent = (amount / _incomes) * 100;
        _savingsPercentController.text = _savingsPercent.toStringAsFixed(1);
      });
      _recalculate();
    }
  }

  void _onInvestmentsPercentChanged(String value) {
    final percent = double.tryParse(value);
    if (percent != null && _incomes > 0) {
      setState(() {
        _investmentsPercent = percent;
        _investments = (_incomes * percent / 100);
        _investmentsAmountController.text = _investments.toStringAsFixed(2);
      });
      _recalculate();
    }
  }

  void _onInvestmentsAmountChanged(String value) {
    final amount = double.tryParse(value);
    if (amount != null && _incomes > 0) {
      setState(() {
        _investments = amount;
        _investmentsPercent = (amount / _incomes) * 100;
        _investmentsPercentController.text =
            _investmentsPercent.toStringAsFixed(1);
      });
      _recalculate();
    }
  }

  Future<void> _savePlan() async {
    // Prevent duplicate saves
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    // Capture the parent ScaffoldMessenger and provider before popping, so we
    // don't touch a possibly-defunct BuildContext after the await below.
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final provider = context.read<FinanceDataProvider>();

    // Show "Saving..." snackbar and close page immediately
    if (mounted) {
      scaffoldMessenger.showSnackBar(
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
              Text('Saving budget plan...'),
            ],
          ),
          backgroundColor: Color(0xFF4ECDC4),
          duration: Duration(seconds: 30), // Long duration while saving
        ),
      );
      // Only pop when this page was pushed as its own route. When embedded in
      // the Budget tab there is no route to pop — popping would tear down
      // MainNavigation and leave a black screen.
      if (!widget.embedded) Navigator.pop(context);
    }

    // Save in background without blocking UI
    try {
      // Get plan structure from provider cache to avoid extra API calls
      final planData = provider.budgetPlanData;

      final success = await _sheetsService.updateCurrentMonthPlan(
        savingsPercent: _savingsPercent,
        savings: _savings,
        investmentsPercent: _investmentsPercent,
        investments: _investments,
        planStructure: planData, // Pass cached structure to avoid refetching
      );

      if (success) {
        // Hide "Saving..." and show "Saved" snackbar IMMEDIATELY
        scaffoldMessenger.hideCurrentSnackBar();
        scaffoldMessenger.showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white, size: 20),
                SizedBox(width: 12),
                Text('Budget plan saved successfully!'),
              ],
            ),
            backgroundColor: Color(0xFF4ECDC4),
            duration: Duration(seconds: 2),
          ),
        );

        // Invalidate cache and reload data. The provider was captured before
        // the pop, so it stays valid whether or not this page is still mounted.
        provider.invalidateBudgetPlan();
        // Reload budget and analytics data in background to reflect changes
        provider.loadBudgetPlan(forceRefresh: true);
        provider.loadAnalyticsData(
            forceRefresh: true); // Reload analytics for immediate reflection
      } else {
        // Rollback on failure
        scaffoldMessenger.hideCurrentSnackBar();
        scaffoldMessenger.showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.error_outline, color: Colors.white, size: 20),
                SizedBox(width: 12),
                Text('Failed to save budget plan'),
              ],
            ),
            backgroundColor: Color(0xFFFF6B6B),
            duration: Duration(seconds: 4),
          ),
        );
      }
    } catch (error) {
      // Rollback on error
      scaffoldMessenger.hideCurrentSnackBar();
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white, size: 20),
              const SizedBox(width: 12),
              Expanded(child: Text('Error: $error')),
            ],
          ),
          backgroundColor: const Color(0xFFFF6B6B),
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF14161F),
      appBar: widget.embedded
          ? null
          : AppBar(
              backgroundColor: const Color(0xFF14161F),
              elevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
              title: const Text(
                'Budget Configuration',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              actions: [
                if (!_isLoading && !_isSaving)
                  IconButton(
                    icon: const Icon(Icons.calendar_month,
                        color: Color(0xFFFFB84D)),
                    tooltip: 'Monthly Update',
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const MonthlyUpdatePage(),
                        ),
                      );
                    },
                  ),
                if (!_isLoading && !_isSaving)
                  IconButton(
                    icon: const Icon(Icons.save, color: Color(0xFF4ECDC4)),
                    onPressed: _savePlan,
                  ),
              ],
            ),
      body: _buildBudgetBody(),
    );
  }

  /// Static header actions for the embedded (segmented) view: edit income and
  /// open the monthly update flow. Save stays in the body.
  @override
  List<Widget> buildSegmentActions(BuildContext context) {
    return [
      IconButton(
        icon: const Icon(Icons.payments_outlined, color: Color(0xFF4ECDC4)),
        tooltip: 'Edit income',
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const IncomesPage()),
          );
          if (mounted) _loadPlanData();
        },
      ),
      IconButton(
        icon: const Icon(Icons.calendar_month, color: Color(0xFFFFB84D)),
        tooltip: 'Monthly Update',
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const MonthlyUpdatePage()),
          );
        },
      ),
    ];
  }

  Widget _buildBudgetBody() {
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
                        onPressed: _loadPlanData,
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
                    _buildPieChart(),
                    const SizedBox(height: 24),
                    _buildIncomesInfo(),
                    const SizedBox(height: 24),
                    _buildSavingsConfig(),
                    const SizedBox(height: 20),
                    _buildInvestmentsConfig(),
                    const SizedBox(height: 24),
                    _buildReadOnlyInfo(),
                    const SizedBox(height: 24),
                    _buildSaveButton(),
                  ],
                ),
              );
  }

  Widget _buildPieChart() {
    final total = _savings + _investments + _expenses + _life;

    if (total == 0) {
      return const SizedBox.shrink();
    }

    return Container(
      height: 280,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2432),
        borderRadius: BorderRadius.circular(16),
      ),
      child: PieChart(
        PieChartData(
          sectionsSpace: 2,
          centerSpaceRadius: 70,
          sections: [
            PieChartSectionData(
              color: const Color(0xFF4ECDC4),
              value: _savings,
              title: '${_savingsPercent.toStringAsFixed(1)}%',
              radius: 60,
              titleStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            PieChartSectionData(
              color: const Color(0xFFB084CC),
              value: _investments,
              title: '${_investmentsPercent.toStringAsFixed(1)}%',
              radius: 60,
              titleStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            PieChartSectionData(
              color: const Color(0xFFFF6B6B),
              value: _expenses,
              title: '${_expensesPercent.toStringAsFixed(1)}%',
              radius: 60,
              titleStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            PieChartSectionData(
              color: const Color(0xFFFFB84D),
              value: _life,
              title: '${_lifePercent.toStringAsFixed(1)}%',
              radius: 60,
              titleStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIncomesInfo() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2432),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Monthly Incomes',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            _settings.formatCurrency(_incomes),
            style: const TextStyle(
              color: Color(0xFF4ECDC4),
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSavingsConfig() {
    return _buildConfigSection(
      title: 'Savings',
      color: const Color(0xFF4ECDC4),
      isPercent: _savingsInPercent,
      onToggle: (value) => setState(() => _savingsInPercent = value),
      percentController: _savingsPercentController,
      amountController: _savingsAmountController,
      onPercentChanged: _onSavingsPercentChanged,
      onAmountChanged: _onSavingsAmountChanged,
    );
  }

  Widget _buildInvestmentsConfig() {
    return _buildConfigSection(
      title: 'Investments',
      color: const Color(0xFFB084CC),
      isPercent: _investmentsInPercent,
      onToggle: (value) => setState(() => _investmentsInPercent = value),
      percentController: _investmentsPercentController,
      amountController: _investmentsAmountController,
      onPercentChanged: _onInvestmentsPercentChanged,
      onAmountChanged: _onInvestmentsAmountChanged,
    );
  }

  Widget _buildConfigSection({
    required String title,
    required Color color,
    required bool isPercent,
    required ValueChanged<bool> onToggle,
    required TextEditingController percentController,
    required TextEditingController amountController,
    required ValueChanged<String> onPercentChanged,
    required ValueChanged<String> onAmountChanged,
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
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => onToggle(true),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: isPercent
                          ? color.withValues(alpha: 0.2)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isPercent
                            ? color
                            : Colors.white.withValues(alpha: 0.2),
                        width: 1,
                      ),
                    ),
                    child: Text(
                      'Percentage',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: isPercent
                            ? color
                            : Colors.white.withValues(alpha: 0.5),
                        fontSize: 14,
                        fontWeight:
                            isPercent ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: () => onToggle(false),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: !isPercent
                          ? color.withValues(alpha: 0.2)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: !isPercent
                            ? color
                            : Colors.white.withValues(alpha: 0.2),
                        width: 1,
                      ),
                    ),
                    child: Text(
                      'Amount',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: !isPercent
                            ? color
                            : Colors.white.withValues(alpha: 0.5),
                        fontSize: 14,
                        fontWeight:
                            !isPercent ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (isPercent)
            TextField(
              controller: percentController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(color: Colors.white, fontSize: 16),
              decoration: InputDecoration(
                labelText: 'Percentage',
                labelStyle:
                    TextStyle(color: Colors.white.withValues(alpha: 0.6)),
                suffixText: '%',
                suffixStyle: TextStyle(color: color),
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
                  borderSide: BorderSide(color: color),
                ),
              ),
              onChanged: onPercentChanged,
            )
          else
            TextField(
              controller: amountController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(color: Colors.white, fontSize: 16),
              decoration: InputDecoration(
                labelText: 'Amount',
                labelStyle:
                    TextStyle(color: Colors.white.withValues(alpha: 0.6)),
                prefixText: '€ ',
                prefixStyle: TextStyle(color: color),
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
                  borderSide: BorderSide(color: color),
                ),
              ),
              onChanged: onAmountChanged,
            ),
        ],
      ),
    );
  }

  Widget _buildReadOnlyInfo() {
    return Column(
      children: [
        _buildReadOnlyRow(
          'Expenses',
          _expenses,
          _expensesPercent,
          const Color(0xFFFF6B6B),
        ),
        const SizedBox(height: 12),
        _buildReadOnlyRow(
          'Life',
          _life,
          _lifePercent,
          const Color(0xFFFFB84D),
        ),
      ],
    );
  }

  Widget _buildReadOnlyRow(
      String label, double amount, double percent, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2432),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _settings.formatCurrency(amount),
                style: TextStyle(
                  color: color,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '${percent.toStringAsFixed(1)}%',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isSaving ? null : _savePlan,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF4ECDC4),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: _isSaving
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : const Text(
                'Save Budget Plan',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
    );
  }
}
