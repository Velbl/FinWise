import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fl_chart/fl_chart.dart';
import '../l10n/app_localizations.dart';
import '../models/compounding_data.dart';
import '../services/finance_repository.dart';
import '../services/app_settings_service.dart';
import 'segmented_domain_page.dart';

class CompoundingPage extends StatefulWidget {
  /// When true, renders inside a [SegmentedDomainPage] tab: the AppBar
  /// collapses to just its TabBar (Plan/Actual) — no back button or title —
  /// sitting under the container's segmented header. The what-if calculator
  /// is a header action that opens [CompoundingCalculatorPage].
  final bool embedded;

  const CompoundingPage({super.key, this.embedded = false});

  @override
  State<CompoundingPage> createState() => _CompoundingPageState();
}

class _CompoundingPageState extends State<CompoundingPage>
    with SingleTickerProviderStateMixin
    implements SegmentActionHost {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _openCalculator() => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const CompoundingCalculatorPage()),
      );

  Widget _calculatorButton(BuildContext context) => IconButton(
        icon: const Icon(Icons.calculate_outlined, color: Colors.white),
        tooltip: AppLocalizations.of(context).projCalculator,
        onPressed: _openCalculator,
      );

  @override
  List<Widget> buildSegmentActions(BuildContext context) =>
      [_calculatorButton(context)];

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: const Color(0xFF14161F),
      appBar: AppBar(
        backgroundColor: const Color(0xFF14161F),
        elevation: 0,
        toolbarHeight: widget.embedded ? 0 : kToolbarHeight,
        automaticallyImplyLeading: false,
        leading: widget.embedded
            ? null
            : IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
        title: widget.embedded
            ? null
            : Text(
                t.segProjection,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
        actions: widget.embedded ? null : [_calculatorButton(context)],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFFB084CC),
          labelColor: const Color(0xFFB084CC),
          unselectedLabelColor: Colors.white54,
          tabs: [
            Tab(text: t.projPlan),
            Tab(text: t.projActual),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          _PlanTab(),
          _PerformanceTab(),
        ],
      ),
    );
  }
}

/// The what-if compounding calculator (stores nothing), opened from the
/// Projection header.
class CompoundingCalculatorPage extends StatelessWidget {
  const CompoundingCalculatorPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF14161F),
      appBar: AppBar(
        backgroundColor: const Color(0xFF14161F),
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(AppLocalizations.of(context).projCalculator),
      ),
      body: const _CalculatorTab(),
    );
  }
}

// =============================================================================
// CALCULATOR TAB
// =============================================================================

class _CalculatorTab extends StatefulWidget {
  const _CalculatorTab();

  @override
  State<_CalculatorTab> createState() => _CalculatorTabState();
}

class _CalculatorTabState extends State<_CalculatorTab> {
  final _initialInvestmentController = TextEditingController(text: '10000');
  final _monthlyContributionController = TextEditingController(text: '500');
  final _expectedReturnController = TextEditingController(text: '7');
  final _yearsController = TextEditingController(text: '20');

  CompoundingCalculatorResult? _result;
  int? _selectedYearIndex;

  @override
  void initState() {
    super.initState();
    _calculate();
  }

  @override
  void dispose() {
    _initialInvestmentController.dispose();
    _monthlyContributionController.dispose();
    _expectedReturnController.dispose();
    _yearsController.dispose();
    super.dispose();
  }

  void _calculate() {
    final initialInvestment = double.tryParse(
            _initialInvestmentController.text.replaceAll(',', '')) ??
        0;
    final monthlyContribution = double.tryParse(
            _monthlyContributionController.text.replaceAll(',', '')) ??
        0;
    final expectedReturn =
        double.tryParse(_expectedReturnController.text.replaceAll(',', '.')) ??
            0;
    final years = int.tryParse(_yearsController.text) ?? 0;

    if (years > 0) {
      final input = CompoundingCalculatorInput(
        initialInvestment: initialInvestment,
        monthlyContribution: monthlyContribution,
        expectedReturn: expectedReturn,
        years: years,
      );

      setState(() {
        _result = input.calculate();
        _selectedYearIndex = null;
      });
    }
  }

  String _formatCurrency(double value) {
    return AppSettingsService().formatCurrency(value);
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInputSection(),
          const SizedBox(height: 24),
          if (_result != null) ...[
            _buildResultSummary(),
            const SizedBox(height: 24),
            _buildChart(),
            const SizedBox(height: 24),
            _buildBreakdownTable(),
          ],
        ],
      ),
    );
  }

  Widget _buildInputSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2432),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppLocalizations.of(context).projParameters,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          _buildInputField(
            label: AppLocalizations.of(context).projInitialInvestment,
            controller: _initialInvestmentController,
            prefix: AppSettingsService().currency.symbol,
          ),
          const SizedBox(height: 12),
          _buildInputField(
            label: AppLocalizations.of(context).projMonthlyContribution,
            controller: _monthlyContributionController,
            prefix: AppSettingsService().currency.symbol,
          ),
          const SizedBox(height: 12),
          _buildInputField(
            label: AppLocalizations.of(context).projExpectedReturn,
            controller: _expectedReturnController,
            suffix: '%',
          ),
          const SizedBox(height: 12),
          _buildInputField(
            label: AppLocalizations.of(context).projInvestmentPeriod,
            controller: _yearsController,
            suffix: 'years',
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _calculate,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFB084CC),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                AppLocalizations.of(context).projCalculate,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputField({
    required String label,
    required TextEditingController controller,
    String? prefix,
    String? suffix,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
          ],
          decoration: InputDecoration(
            prefixText: prefix,
            prefixStyle: const TextStyle(color: Colors.white70),
            suffixText: suffix,
            suffixStyle: const TextStyle(color: Colors.white70),
            filled: true,
            fillColor: const Color(0xFF2A3142),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide.none,
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
          onChanged: (_) => _calculate(),
        ),
      ],
    );
  }

  Widget _buildResultSummary() {
    final result = _result!;
    final selectedYear = _selectedYearIndex != null
        ? result.yearlyBreakdown[_selectedYearIndex!]
        : result.yearlyBreakdown.last;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2432),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                AppLocalizations.of(context).projResults,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (_selectedYearIndex != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFB084CC).withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    AppLocalizations.of(context).projYear(selectedYear.year),
                    style: const TextStyle(
                      color: Color(0xFFB084CC),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildResultCard(
                  label: AppLocalizations.of(context).projTotalValue,
                  value: _formatCurrency(selectedYear.totalValue),
                  color: const Color(0xFFB084CC),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildResultCard(
                  label: AppLocalizations.of(context).projTotalPrincipal,
                  value: _formatCurrency(selectedYear.totalPrincipal),
                  color: const Color(0xFF4A9FFF),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildResultCard(
            label: AppLocalizations.of(context).projTotalInterestEarned,
            value: _formatCurrency(selectedYear.totalInterest),
            color: const Color(0xFF4ECDC4),
            subtitle: AppLocalizations.of(context).projReturnOnPrincipal(
                (selectedYear.totalInterest / selectedYear.totalPrincipal * 100)
                    .toStringAsFixed(1)),
          ),
        ],
      ),
    );
  }

  Widget _buildResultCard({
    required String label,
    required String value,
    required Color color,
    String? subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: color.withValues(alpha: 0.8),
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                color: color.withValues(alpha: 0.7),
                fontSize: 11,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildChart() {
    final result = _result!;
    final breakdown = result.yearlyBreakdown;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2432),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppLocalizations.of(context).projGrowth,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _buildLegendItem(AppLocalizations.of(context).projTotalValue,
                  const Color(0xFFB084CC)),
              const SizedBox(width: 16),
              _buildLegendItem('Principal', const Color(0xFF4A9FFF)),
              const SizedBox(width: 16),
              _buildLegendItem(AppLocalizations.of(context).projInterest,
                  const Color(0xFF4ECDC4)),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 250,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: breakdown.last.totalValue * 1.1,
                barTouchData: BarTouchData(
                  enabled: true,
                  touchCallback: (event, response) {
                    if (response != null &&
                        response.spot != null &&
                        event is FlTapUpEvent) {
                      setState(() {
                        _selectedYearIndex =
                            response.spot!.touchedBarGroupIndex;
                      });
                    }
                  },
                  touchTooltipData: BarTouchTooltipData(
                    tooltipBgColor: const Color(0xFF2A3142),
                    tooltipRoundedRadius: 8,
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final year = breakdown[groupIndex];
                      return BarTooltipItem(
                        '${AppLocalizations.of(context).projYear(year.year)}\n',
                        const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                        children: [
                          TextSpan(
                            text: _formatCurrency(year.totalValue),
                            style: const TextStyle(
                              color: Color(0xFFB084CC),
                              fontWeight: FontWeight.normal,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  show: true,
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        if (index >= 0 && index < breakdown.length) {
                          // Show every 5th year or first/last
                          if (index == 0 ||
                              index == breakdown.length - 1 ||
                              (breakdown[index].year % 5 == 0)) {
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                '${breakdown[index].year}',
                                style: const TextStyle(
                                  color: Colors.white54,
                                  fontSize: 10,
                                ),
                              ),
                            );
                          }
                        }
                        return const Text('');
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 60,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          _formatCompactNumber(value),
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 10,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: breakdown.last.totalValue / 5,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: Colors.white.withValues(alpha: 0.1),
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                barGroups: breakdown.asMap().entries.map((entry) {
                  final year = entry.value;
                  return BarChartGroupData(
                    x: entry.key,
                    barRods: [
                      BarChartRodData(
                        toY: year.totalValue,
                        width: breakdown.length > 20 ? 8 : 16,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4)),
                        rodStackItems: [
                          BarChartRodStackItem(
                            0,
                            year.totalPrincipal,
                            const Color(0xFF4A9FFF),
                          ),
                          BarChartRodStackItem(
                            year.totalPrincipal,
                            year.totalValue,
                            const Color(0xFF4ECDC4),
                          ),
                        ],
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  String _formatCompactNumber(double value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M';
    } else if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(0)}K';
    }
    return value.toStringAsFixed(0);
  }

  Widget _buildBreakdownTable() {
    final result = _result!;
    final breakdown = result.yearlyBreakdown;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2432),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppLocalizations.of(context).projBreakdown,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          // Header row
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF2A3142),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                SizedBox(
                    width: 40,
                    child: Text(AppLocalizations.of(context).commonYear,
                        style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                            fontWeight: FontWeight.w600))),
                Expanded(
                    child: Text(AppLocalizations.of(context).projPrincipal,
                        style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                            fontWeight: FontWeight.w600),
                        textAlign: TextAlign.right)),
                Expanded(
                    child: Text(AppLocalizations.of(context).projInterest,
                        style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                            fontWeight: FontWeight.w600),
                        textAlign: TextAlign.right)),
                Expanded(
                    child: Text(AppLocalizations.of(context).commonTotal,
                        style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                            fontWeight: FontWeight.w600),
                        textAlign: TextAlign.right)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          // Data rows - show all years
          ...breakdown.map((year) => _buildTableRow(year)),
        ],
      ),
    );
  }

  Widget _buildTableRow(CompoundingYearBreakdown year) {
    final isSelected = _selectedYearIndex != null &&
        _result!.yearlyBreakdown[_selectedYearIndex!].year == year.year;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedYearIndex =
              _result!.yearlyBreakdown.indexWhere((y) => y.year == year.year);
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFFB084CC).withValues(alpha: 0.15)
              : Colors.transparent,
          border: Border(
            bottom: BorderSide(
              color: Colors.white.withValues(alpha: 0.05),
            ),
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 40,
              child: Text(
                '${year.year}',
                style: TextStyle(
                  color: isSelected ? const Color(0xFFB084CC) : Colors.white,
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ),
            Expanded(
              child: Text(
                _formatCurrency(year.totalPrincipal),
                style: const TextStyle(color: Color(0xFF4A9FFF), fontSize: 12),
                textAlign: TextAlign.right,
              ),
            ),
            Expanded(
              child: Text(
                _formatCurrency(year.totalInterest),
                style: const TextStyle(color: Color(0xFF4ECDC4), fontSize: 12),
                textAlign: TextAlign.right,
              ),
            ),
            Expanded(
              child: Text(
                _formatCurrency(year.totalValue),
                style: TextStyle(
                  color: isSelected ? const Color(0xFFB084CC) : Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.right,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// PLAN TAB
// =============================================================================

class _PlanTab extends StatefulWidget {
  const _PlanTab();

  @override
  State<_PlanTab> createState() => _PlanTabState();
}

class _PlanTabState extends State<_PlanTab> {
  final FinanceRepository _sheetsService = FinanceRepository();
  List<CompoundingPlanYear>? _planYears;
  bool _isLoading = true;
  bool _isSaving = false;
  int? _selectedYearIndex;
  bool? _rebase;

  @override
  void initState() {
    super.initState();
    _loadPlanData();
  }

  Future<void> _loadPlanData() async {
    setState(() => _isLoading = true);
    final data = await _sheetsService.fetchCompoundingPlan();
    final rebase = await _sheetsService.fetchProjectionRebase();
    setState(() {
      _planYears = data ?? [];
      _rebase = rebase;
      _isLoading = false;
    });
  }

  Future<void> _setRebase(bool on) async {
    final ok = await _sheetsService.setProjectionRebase(on);
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).projRebaseFailed)),
      );
      return;
    }
    // The sheet's formulas recompute the projected values.
    await _loadPlanData();
  }

  Future<void> _savePlanData() async {
    if (_planYears == null) return;
    setState(() => _isSaving = true);
    await _sheetsService.updateCompoundingPlan(_planYears!);
    setState(() => _isSaving = false);
  }

  void _addYear() {
    if (_planYears == null) return;

    final lastYear = _planYears!.isNotEmpty ? _planYears!.last : null;
    final newCalendarYear =
        lastYear != null ? lastYear.calendarYear + 1 : DateTime.now().year;
    final newAge = lastYear != null ? lastYear.age + 1 : 30;

    // Calculate new values based on previous year
    final monthlyInvestment = lastYear?.monthlyInvestment ?? 500.0;
    final annualInvestment = monthlyInvestment * 12;
    final annualInterestRate = lastYear?.annualInterestRate ?? 7.0;
    final forecastedSalary = lastYear != null
        ? lastYear.forecastedAnnualGrossSalary * 1.05
        : 50000.0;

    // Calculate cumulative values
    final prevInvested = lastYear?.invested ?? 0.0;
    final prevPrincipal = lastYear?.principalAmount ?? 0.0;
    final invested = prevInvested + annualInvestment;
    final interestEarned =
        (prevPrincipal + annualInvestment) * (annualInterestRate / 100);
    final principalAmount = prevPrincipal + annualInvestment + interestEarned;
    final forecastedInterest = principalAmount - invested;

    setState(() {
      _planYears!.add(CompoundingPlanYear(
        calendarYear: newCalendarYear,
        jobDescription: lastYear?.jobDescription ?? '',
        age: newAge,
        forecastedAnnualGrossSalary: forecastedSalary,
        monthlyInvestment: monthlyInvestment,
        annualInvestment: annualInvestment,
        inflationRate: lastYear?.inflationRate ?? 3.0,
        annualInterestRate: annualInterestRate,
        annualROI: lastYear?.annualROI ?? 7.0,
        invested: invested,
        principalAmount: principalAmount,
        forecastedInterest: forecastedInterest,
      ));
    });
  }

  void _removeYear(int index) {
    if (_planYears == null || _planYears!.isEmpty) return;
    setState(() {
      _planYears!.removeAt(index);
      _recalculatePlan();
    });
  }

  void _recalculatePlan() {
    if (_planYears == null || _planYears!.isEmpty) return;

    double invested = 0;
    double principalAmount = 0;

    for (int i = 0; i < _planYears!.length; i++) {
      final year = _planYears![i];
      final annualInvestment = year.monthlyInvestment * 12;

      invested += annualInvestment;
      final interestEarned = (principalAmount + annualInvestment) *
          (year.annualInterestRate / 100);
      principalAmount = principalAmount + annualInvestment + interestEarned;
      final forecastedInterest = principalAmount - invested;

      _planYears![i] = year.copyWith(
        annualInvestment: annualInvestment,
        invested: invested,
        principalAmount: principalAmount,
        forecastedInterest: forecastedInterest,
      );
    }
  }

  String _formatCurrency(double value) {
    return AppSettingsService().formatCurrency(value);
  }

  /// Generate a fresh plan from high-level inputs and persist it. Replaces
  /// any existing plan years; the per-year compounding is filled in by
  /// [_recalculatePlan].
  Future<void> _generatePlan({
    required int startYear,
    required int startAge,
    required int years,
    required double monthly,
    required double returnPct,
    required double inflationPct,
  }) async {
    final list = <CompoundingPlanYear>[
      for (int i = 0; i < years; i++)
        CompoundingPlanYear(
          calendarYear: startYear + i,
          jobDescription: '',
          age: startAge + i,
          forecastedAnnualGrossSalary: 0,
          monthlyInvestment: monthly,
          annualInvestment: monthly * 12,
          inflationRate: inflationPct,
          annualInterestRate: returnPct,
          annualROI: returnPct - inflationPct,
          invested: 0,
          principalAmount: 0,
          forecastedInterest: 0,
        ),
    ];
    setState(() {
      _planYears = list;
      _recalculatePlan();
    });
    await _savePlanData();
    if (mounted) {}
  }

  Future<void> _showConfigurator() async {
    final now = DateTime.now();
    final existing = (_planYears != null && _planYears!.isNotEmpty)
        ? _planYears!.first
        : null;
    final yearCtl = TextEditingController(
        text: (existing?.calendarYear ?? now.year).toString());
    final ageCtl =
        TextEditingController(text: (existing?.age ?? 30).toString());
    final horizonCtl =
        TextEditingController(text: (_planYears?.length ?? 20).toString());
    final monthlyCtl = TextEditingController(
        text: (existing?.monthlyInvestment ?? 500).toStringAsFixed(0));
    final returnCtl = TextEditingController(
        text: (existing?.annualInterestRate ?? 7).toStringAsFixed(1));
    final inflationCtl = TextEditingController(
        text: (existing?.inflationRate ?? 2.5).toStringAsFixed(1));

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF1E2432),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 12,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                AppLocalizations.of(context).projConfigureTitle,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                AppLocalizations.of(context).projConfigureHint,
                style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 12),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                      child: _configField(
                          AppLocalizations.of(context).projStartYear, yearCtl,
                          suffix: '')),
                  const SizedBox(width: 12),
                  Expanded(
                      child: _configField(
                          AppLocalizations.of(context).projAge, ageCtl,
                          suffix: '')),
                ],
              ),
              const SizedBox(height: 12),
              _configField(
                  AppLocalizations.of(context).projYearsToProject, horizonCtl,
                  suffix: AppLocalizations.of(context).projYearsSuffix),
              const SizedBox(height: 12),
              _configField(AppLocalizations.of(context).projMonthlyContribution,
                  monthlyCtl,
                  prefix: '${AppSettingsService().currency.symbol} '),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                      child: _configField(
                          AppLocalizations.of(context).projReturn, returnCtl,
                          suffix: '%')),
                  const SizedBox(width: 12),
                  Expanded(
                      child: _configField(
                          AppLocalizations.of(context).projInflation,
                          inflationCtl,
                          suffix: '%')),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFB084CC),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () {
                    final startYear = int.tryParse(yearCtl.text.trim());
                    final startAge = int.tryParse(ageCtl.text.trim()) ?? 30;
                    final years = int.tryParse(horizonCtl.text.trim());
                    final monthly = double.tryParse(monthlyCtl.text.trim());
                    final ret = double.tryParse(returnCtl.text.trim());
                    final infl = double.tryParse(inflationCtl.text.trim()) ?? 0;
                    if (startYear == null ||
                        years == null ||
                        years < 1 ||
                        years > 80 ||
                        monthly == null ||
                        ret == null) {
                      return;
                    }
                    Navigator.pop(sheetContext);
                    _generatePlan(
                      startYear: startYear,
                      startAge: startAge,
                      years: years,
                      monthly: monthly,
                      returnPct: ret,
                      inflationPct: infl,
                    );
                  },
                  child: Text(
                    AppLocalizations.of(context).projGeneratePlan,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _configField(String label, TextEditingController controller,
      {String prefix = '', String suffix = ''}) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: const TextStyle(color: Colors.white, fontSize: 16),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
        prefixText: prefix.isEmpty ? null : prefix,
        suffixText: suffix.isEmpty ? null : suffix,
        prefixStyle: const TextStyle(color: Color(0xFFB084CC), fontSize: 16),
        suffixStyle: const TextStyle(color: Color(0xFF9CA3AF)),
        filled: true,
        fillColor: const Color(0xFF2A3142),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFB084CC), width: 1.5),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFFB084CC)),
      );
    }

    return Column(
      children: [
        if (_rebase != null)
          SwitchListTile(
            value: _rebase!,
            onChanged: _setRebase,
            activeThumbColor: const Color(0xFFB084CC),
            title: Text(
              AppLocalizations.of(context).projRebaseTitle,
              style: const TextStyle(color: Colors.white),
            ),
            subtitle: Text(
              AppLocalizations.of(context).projRebaseHint,
              style: const TextStyle(color: Colors.white60, fontSize: 12),
            ),
          ),
        if (_planYears != null && _planYears!.isNotEmpty)
          _buildPlanSummaryChart(),
        Expanded(
          child: _planYears == null || _planYears!.isEmpty
              ? _buildEmptyState()
              : _buildPlanList(),
        ),
        _buildBottomButtons(),
      ],
    );
  }

  Widget _buildPlanSummaryChart() {
    if (_planYears == null || _planYears!.isEmpty) {
      return const SizedBox.shrink();
    }

    final selectedIndex = _selectedYearIndex ?? _planYears!.length - 1;
    final selectedYear = _planYears![selectedIndex];
    final maxValue = _planYears!
        .map((y) => y.principalAmount)
        .reduce((a, b) => a > b ? a : b);

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2432),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                AppLocalizations.of(context).projPlanOverview,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFB084CC).withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  AppLocalizations.of(context)
                      .projYear(selectedYear.calendarYear),
                  style: const TextStyle(
                    color: Color(0xFFB084CC),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildSummaryLegendItem(AppLocalizations.of(context).projInvested,
                  const Color(0xFF4A9FFF)),
              const SizedBox(width: 12),
              _buildSummaryLegendItem(AppLocalizations.of(context).projInterest,
                  const Color(0xFF4ECDC4)),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 180,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: maxValue * 1.1,
                barTouchData: BarTouchData(
                  enabled: true,
                  touchCallback: (event, response) {
                    if (response != null &&
                        response.spot != null &&
                        event is FlTapUpEvent) {
                      setState(() {
                        _selectedYearIndex =
                            response.spot!.touchedBarGroupIndex;
                      });
                    }
                  },
                  touchTooltipData: BarTouchTooltipData(
                    tooltipBgColor: const Color(0xFF2A3142),
                    tooltipRoundedRadius: 8,
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final year = _planYears![groupIndex];
                      return BarTooltipItem(
                        '${year.calendarYear}\n',
                        const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                        children: [
                          TextSpan(
                            text: _formatCurrency(year.principalAmount),
                            style: const TextStyle(
                              color: Color(0xFFB084CC),
                              fontWeight: FontWeight.normal,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  show: true,
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        if (index >= 0 && index < _planYears!.length) {
                          // Show every year if few, otherwise show some
                          if (_planYears!.length <= 10 ||
                              index == 0 ||
                              index == _planYears!.length - 1 ||
                              index == selectedIndex) {
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                '${_planYears![index].calendarYear}',
                                style: TextStyle(
                                  color: index == selectedIndex
                                      ? const Color(0xFFB084CC)
                                      : Colors.white54,
                                  fontSize: 10,
                                  fontWeight: index == selectedIndex
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                              ),
                            );
                          }
                        }
                        return const Text('');
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 50,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          _formatCompactNumber(value),
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 10,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: maxValue / 4,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: Colors.white.withValues(alpha: 0.1),
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                barGroups: _planYears!.asMap().entries.map((entry) {
                  final year = entry.value;
                  final isSelected = entry.key == selectedIndex;
                  return BarChartGroupData(
                    x: entry.key,
                    barRods: [
                      BarChartRodData(
                        toY: year.principalAmount,
                        width: _planYears!.length > 15 ? 8 : 16,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4)),
                        rodStackItems: [
                          BarChartRodStackItem(
                            0,
                            year.invested,
                            isSelected
                                ? const Color(0xFF4A9FFF)
                                : const Color(0xFF4A9FFF)
                                    .withValues(alpha: 0.6),
                          ),
                          BarChartRodStackItem(
                            year.invested,
                            year.principalAmount,
                            isSelected
                                ? const Color(0xFF4ECDC4)
                                : const Color(0xFF4ECDC4)
                                    .withValues(alpha: 0.6),
                          ),
                        ],
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Summary values for selected year
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildSummaryValue(
                  AppLocalizations.of(context).projInvested,
                  _formatCurrency(selectedYear.invested),
                  const Color(0xFF4A9FFF)),
              _buildSummaryValue(
                  AppLocalizations.of(context).projTotalInterest,
                  _formatCurrency(selectedYear.forecastedInterest),
                  const Color(0xFF4ECDC4)),
              _buildSummaryValue(
                  AppLocalizations.of(context).projTotalValue,
                  _formatCurrency(selectedYear.principalAmount),
                  const Color(0xFFB084CC)),
            ],
          ),
        ],
      ),
    );
  }

  String _formatCompactNumber(double value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M';
    } else if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(0)}K';
    }
    return value.toStringAsFixed(0);
  }

  Widget _buildSummaryLegendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildSummaryValue(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white54, fontSize: 10),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.trending_up,
            size: 64,
            color: Colors.white.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          Text(
            AppLocalizations.of(context).projNoPlanTitle,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            AppLocalizations.of(context).projNoPlanHint,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.5),
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _showConfigurator,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFB084CC),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.tune, size: 20),
            label: Text(AppLocalizations.of(context).projConfigurePlan),
          ),
        ],
      ),
    );
  }

  Widget _buildPlanList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _planYears!.length,
      itemBuilder: (context, index) {
        final year = _planYears![index];
        return _buildYearCard(year, index);
      },
    );
  }

  Widget _buildYearCard(CompoundingPlanYear year, int index) {
    // Calculate annual interest for this year
    final prevForecastedInterest =
        index > 0 ? _planYears![index - 1].forecastedInterest : 0.0;
    final annualInterest = year.forecastedInterest - prevForecastedInterest;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2432),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${year.calendarYear}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF4ECDC4).withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${year.annualROI.toStringAsFixed(1)}% (${_formatCurrency(annualInterest)})',
                      style: const TextStyle(
                        color: Color(0xFF4ECDC4),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.delete,
                        color: Color(0xFFFF6B6B), size: 20),
                    onPressed: () => _removeYear(index),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildYearField(
                  AppLocalizations.of(context).projMonthly,
                  _formatCurrency(year.monthlyInvestment),
                  const Color(0xFF4A9FFF),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildYearField(
                  AppLocalizations.of(context).projTotalInvested,
                  _formatCurrency(year.invested),
                  Colors.white70,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildYearField(
                  AppLocalizations.of(context).projTotalInterest,
                  _formatCurrency(year.forecastedInterest),
                  const Color(0xFF4ECDC4),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildYearField(
                  AppLocalizations.of(context).projTotalValue,
                  _formatCurrency(year.principalAmount),
                  const Color(0xFFB084CC),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildYearField(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.white54,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildBottomButtons() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2432),
        border: Border(
          top: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
      ),
      child: Row(
        children: [
          // Quick configurator: generate the whole plan from a few inputs.
          IconButton(
            onPressed: _showConfigurator,
            tooltip: AppLocalizations.of(context).projConfigurePlan,
            icon: const Icon(Icons.tune, color: Color(0xFFB084CC)),
            style: IconButton.styleFrom(
              backgroundColor: const Color(0xFFB084CC).withValues(alpha: 0.15),
              padding: const EdgeInsets.all(12),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _addYear,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFB084CC),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.add, size: 20),
              label: Text(AppLocalizations.of(context).projAddYear),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _isSaving ? null : _savePlanData,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4ECDC4),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save, size: 20),
              label: Text(_isSaving
                  ? AppLocalizations.of(context).projSaving
                  : AppLocalizations.of(context).projSavePlan),
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// PERFORMANCE TAB
// =============================================================================

class _PerformanceTab extends StatefulWidget {
  const _PerformanceTab();

  @override
  State<_PerformanceTab> createState() => _PerformanceTabState();
}

class _PerformanceTabState extends State<_PerformanceTab> {
  final FinanceRepository _sheetsService = FinanceRepository();
  List<CompoundingPerformanceYear>? _performanceYears;
  List<CompoundingPlanYear>? _planYears;
  bool _isLoading = true;
  int? _selectedYearIndex;
  int? _selectedComparisonYear;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    await _sheetsService.backfillProjectionActuals();
    final perfData = await _sheetsService.fetchCompoundingPerformance();
    final planData = await _sheetsService.fetchCompoundingPlan();
    setState(() {
      _performanceYears = perfData ?? [];
      _planYears = planData ?? [];
      _isLoading = false;
    });
  }

  void _showAddPerformanceDialog() {
    final yearController =
        TextEditingController(text: DateTime.now().year.toString());
    final investedController = TextEditingController();
    final valueController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E2432),
        title: Text(
          AppLocalizations.of(context).projAddPerformanceYear,
          style: const TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: yearController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: AppLocalizations.of(context).commonYear,
                labelStyle: const TextStyle(color: Colors.white70),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: investedController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: AppLocalizations.of(context).projTotalInvested,
                labelStyle: const TextStyle(color: Colors.white70),
              ),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: valueController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: AppLocalizations.of(context).projTotalValue,
                labelStyle: const TextStyle(color: Colors.white70),
              ),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppLocalizations.of(context).commonCancel,
                style: const TextStyle(color: Colors.white70)),
          ),
          ElevatedButton(
            onPressed: () async {
              final year =
                  int.tryParse(yearController.text) ?? DateTime.now().year;
              final invested = double.tryParse(
                      investedController.text.replaceAll(',', '')) ??
                  0;
              final value =
                  double.tryParse(valueController.text.replaceAll(',', '')) ??
                      0;
              final interestEarned = value - invested;
              final actualReturn =
                  invested > 0 ? (interestEarned / invested) * 100 : 0.0;

              final perfYear = CompoundingPerformanceYear(
                calendarYear: year,
                jobDescription: '',
                age: 0,
                annualGrossSalary: 0,
                annualInvestment: 0,
                annualInflationRate: 0,
                annualInterestRate: 0,
                annualROI: actualReturn,
                annualInterestNominal: 0,
                annualInterestReal: interestEarned,
                totalInvested: invested,
                totalPrincipalAmount: value,
                totalInterestNominal: 0,
                totalInterestReal: interestEarned,
                totalROI: actualReturn,
              );

              Navigator.pop(context);
              await _sheetsService.addCompoundingPerformanceYear(perfYear);
              _loadData();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFB084CC),
            ),
            child: Text(AppLocalizations.of(context).commonAdd),
          ),
        ],
      ),
    );
  }

  void _deletePerformanceYear(int year) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E2432),
        title: Text(AppLocalizations.of(context).projDeleteYearTitle,
            style: const TextStyle(color: Colors.white)),
        content: Text(
          AppLocalizations.of(context).projDeleteYearConfirm(year),
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppLocalizations.of(context).commonCancel,
                style: const TextStyle(color: Colors.white70)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF6B6B),
            ),
            child: Text(AppLocalizations.of(context).commonDelete),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _sheetsService.deleteCompoundingPerformanceYear(year);
      _loadData();
    }
  }

  String _formatCurrency(double value) {
    return AppSettingsService().formatCurrency(value);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFFB084CC)),
      );
    }

    return Column(
      children: [
        Expanded(
          child: _performanceYears == null || _performanceYears!.isEmpty
              ? _buildEmptyState()
              : SingleChildScrollView(
                  child: Column(
                    children: [
                      _buildPerformanceSummaryChart(),
                      if (_planYears != null && _planYears!.isNotEmpty)
                        _buildComparisonChart(),
                      ..._performanceYears!.map((year) => Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 6),
                            child: _buildPerformanceCard(year),
                          )),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
        ),
        _buildAddButton(),
      ],
    );
  }

  Widget _buildPerformanceSummaryChart() {
    if (_performanceYears == null || _performanceYears!.isEmpty) {
      return const SizedBox.shrink();
    }

    final selectedIndex = _selectedYearIndex ?? _performanceYears!.length - 1;
    final selectedYear = _performanceYears![selectedIndex];
    final maxValue = _performanceYears!
        .map((y) => y.totalPrincipalAmount)
        .reduce((a, b) => a > b ? a : b);

    final isPositiveReturn = selectedYear.totalInterestNominal >= 0;
    final interestColor =
        isPositiveReturn ? const Color(0xFF4ECDC4) : const Color(0xFFFF6B6B);

    // Display the yearLabel if available
    final yearDisplay = selectedYear.yearLabel.isNotEmpty
        ? selectedYear.yearLabel
        : '${selectedYear.calendarYear}';

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2432),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                AppLocalizations.of(context).projPerformanceOverview,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFB084CC).withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  yearDisplay,
                  style: const TextStyle(
                    color: Color(0xFFB084CC),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildPerfSummaryLegendItem(
                  AppLocalizations.of(context).projInvested,
                  const Color(0xFF4A9FFF)),
              const SizedBox(width: 12),
              _buildPerfSummaryLegendItem(
                  AppLocalizations.of(context).projInterest,
                  const Color(0xFF4ECDC4)),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 180,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: maxValue * 1.1,
                barTouchData: BarTouchData(
                  enabled: true,
                  touchCallback: (event, response) {
                    if (response != null &&
                        response.spot != null &&
                        event is FlTapUpEvent) {
                      setState(() {
                        _selectedYearIndex =
                            response.spot!.touchedBarGroupIndex;
                      });
                    }
                  },
                  touchTooltipData: BarTouchTooltipData(
                    tooltipBgColor: const Color(0xFF2A3142),
                    tooltipRoundedRadius: 8,
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final year = _performanceYears![groupIndex];
                      final yearLabel = year.yearLabel.isNotEmpty
                          ? year.yearLabel
                          : '${year.calendarYear}';
                      return BarTooltipItem(
                        '$yearLabel\n',
                        const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                        children: [
                          TextSpan(
                            text: _formatCurrency(year.totalPrincipalAmount),
                            style: const TextStyle(
                              color: Color(0xFFB084CC),
                              fontWeight: FontWeight.normal,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  show: true,
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        if (index >= 0 && index < _performanceYears!.length) {
                          final year = _performanceYears![index];
                          // Show every year if few, otherwise show some
                          if (_performanceYears!.length <= 10 ||
                              index == 0 ||
                              index == _performanceYears!.length - 1 ||
                              index == selectedIndex) {
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                year.yearLabel.isNotEmpty
                                    ? year.yearLabel.substring(
                                        0,
                                        year.yearLabel.length > 5
                                            ? 5
                                            : year.yearLabel.length)
                                    : '${year.calendarYear}',
                                style: TextStyle(
                                  color: index == selectedIndex
                                      ? const Color(0xFFB084CC)
                                      : Colors.white54,
                                  fontSize: 10,
                                  fontWeight: index == selectedIndex
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                              ),
                            );
                          }
                        }
                        return const Text('');
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 50,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          _formatCompactNumber(value),
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 10,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: maxValue / 4,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: Colors.white.withValues(alpha: 0.1),
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                barGroups: _performanceYears!.asMap().entries.map((entry) {
                  final year = entry.value;
                  final isSelected = entry.key == selectedIndex;
                  // Handle negative interest - show invested as blue, then interest stacked on top
                  // If interest is negative, bar will be shorter (totalPrincipal < invested)
                  final interestIsPositive = year.totalInterestNominal >= 0;

                  return BarChartGroupData(
                    x: entry.key,
                    barRods: [
                      BarChartRodData(
                        toY: year.totalPrincipalAmount,
                        width: _performanceYears!.length > 15 ? 8 : 16,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4)),
                        rodStackItems: [
                          BarChartRodStackItem(
                            0,
                            year.totalInvested,
                            isSelected
                                ? const Color(0xFF4A9FFF)
                                : const Color(0xFF4A9FFF)
                                    .withValues(alpha: 0.6),
                          ),
                          if (interestIsPositive)
                            BarChartRodStackItem(
                              year.totalInvested,
                              year.totalPrincipalAmount,
                              isSelected
                                  ? const Color(0xFF4ECDC4)
                                  : const Color(0xFF4ECDC4)
                                      .withValues(alpha: 0.6),
                            ),
                        ],
                        // If interest is negative, show a red indicator
                        color: interestIsPositive
                            ? Colors.transparent
                            : (isSelected
                                ? const Color(0xFFFF6B6B)
                                : const Color(0xFFFF6B6B)
                                    .withValues(alpha: 0.6)),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Summary values for selected year
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildPerfSummaryValue(
                  AppLocalizations.of(context).projInvested,
                  _formatCurrency(selectedYear.totalInvested),
                  const Color(0xFF4A9FFF)),
              _buildPerfSummaryValue(
                  AppLocalizations.of(context).projTotalInterest,
                  _formatSignedCurrency(selectedYear.totalInterestNominal),
                  interestColor),
              _buildPerfSummaryValue(
                  AppLocalizations.of(context).projTotalValue,
                  _formatCurrency(selectedYear.totalPrincipalAmount),
                  const Color(0xFFB084CC)),
            ],
          ),
        ],
      ),
    );
  }

  String _formatCompactNumber(double value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M';
    } else if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(0)}K';
    }
    return value.toStringAsFixed(0);
  }

  Widget _buildPerfSummaryLegendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildPerfSummaryValue(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white54, fontSize: 10),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.bar_chart,
            size: 64,
            color: Colors.white.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          Text(
            AppLocalizations.of(context).projNoPerformanceTitle,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            AppLocalizations.of(context).projNoPerformanceHint,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.5),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComparisonChart() {
    // Find overlapping years between plan and performance
    final planYearSet = _planYears!.map((e) => e.calendarYear).toSet();
    final perfYearSet = _performanceYears!.map((e) => e.calendarYear).toSet();
    final overlappingYears = planYearSet.intersection(perfYearSet).toList()
      ..sort();

    if (overlappingYears.isEmpty) return const SizedBox.shrink();

    final selectedYear = _selectedComparisonYear ?? overlappingYears.last;
    final planYear =
        _planYears!.firstWhere((y) => y.calendarYear == selectedYear);
    final perfYear =
        _performanceYears!.firstWhere((y) => y.calendarYear == selectedYear);

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2432),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                AppLocalizations.of(context).projPlanVsPerformance,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFB084CC).withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  AppLocalizations.of(context).projYear(selectedYear),
                  style: const TextStyle(
                    color: Color(0xFFB084CC),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildLegendItem('Plan', const Color(0xFF4A9FFF)),
              const SizedBox(width: 16),
              _buildLegendItem('Actual', const Color(0xFF4ECDC4)),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 150,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: [planYear.principalAmount, perfYear.totalPrincipalAmount]
                        .reduce((a, b) => a > b ? a : b) *
                    1.2,
                barTouchData: BarTouchData(enabled: false),
                titlesData: FlTitlesData(
                  show: true,
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final labels = [
                          AppLocalizations.of(context).projInvested,
                          AppLocalizations.of(context).projInterest,
                          AppLocalizations.of(context).commonTotal
                        ];
                        if (value.toInt() >= 0 &&
                            value.toInt() < labels.length) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              labels[value.toInt()],
                              style: const TextStyle(
                                  color: Colors.white54, fontSize: 10),
                            ),
                          );
                        }
                        return const Text('');
                      },
                    ),
                  ),
                ),
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                barGroups: [
                  _buildComparisonBarGroup(
                      0, planYear.invested, perfYear.totalInvested),
                  _buildComparisonBarGroup(1, planYear.forecastedInterest,
                      perfYear.totalInterestNominal),
                  _buildComparisonBarGroup(2, planYear.principalAmount,
                      perfYear.totalPrincipalAmount),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Year selector
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: overlappingYears.map((year) {
                final isSelected = year == selectedYear;
                return GestureDetector(
                  onTap: () => setState(() => _selectedComparisonYear = year),
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFFB084CC)
                          : const Color(0xFF2A3142),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '$year',
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.white70,
                        fontSize: 12,
                        fontWeight:
                            isSelected ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),
          // Values comparison rows
          _buildComparisonValuesRow(
            AppLocalizations.of(context).projInvested,
            planYear.invested,
            perfYear.totalInvested,
          ),
          const SizedBox(height: 8),
          _buildComparisonValuesRow(
            AppLocalizations.of(context).projInterest,
            planYear.forecastedInterest,
            perfYear.totalInterestNominal,
          ),
          const SizedBox(height: 8),
          _buildComparisonValuesRow(
            AppLocalizations.of(context).commonTotal,
            planYear.principalAmount,
            perfYear.totalPrincipalAmount,
          ),
        ],
      ),
    );
  }

  Widget _buildComparisonValuesRow(
      String label, double planValue, double actualValue) {
    final diff = actualValue - planValue;
    final isPositive = diff >= 0;
    final diffColor =
        isPositive ? const Color(0xFF4ECDC4) : const Color(0xFFFF6B6B);

    return Row(
      children: [
        SizedBox(
          width: 60,
          child: Text(
            label,
            style: const TextStyle(color: Colors.white54, fontSize: 11),
          ),
        ),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              // Plan value
              Column(
                children: [
                  Text(AppLocalizations.of(context).projPlan,
                      style: const TextStyle(
                          color: Color(0xFF4A9FFF), fontSize: 9)),
                  Text(
                    _formatCurrency(planValue),
                    style: const TextStyle(
                        color: Color(0xFF4A9FFF),
                        fontSize: 11,
                        fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              // Actual value
              Column(
                children: [
                  Text(AppLocalizations.of(context).projActual,
                      style: const TextStyle(
                          color: Color(0xFF4ECDC4), fontSize: 9)),
                  Text(
                    _formatCurrency(actualValue),
                    style: const TextStyle(
                        color: Color(0xFF4ECDC4),
                        fontSize: 11,
                        fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              // Difference
              Column(
                children: [
                  Text(AppLocalizations.of(context).projDiff,
                      style:
                          const TextStyle(color: Colors.white54, fontSize: 9)),
                  Text(
                    '${isPositive ? '+' : ''}${_formatCurrency(diff)}',
                    style: TextStyle(
                        color: diffColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  BarChartGroupData _buildComparisonBarGroup(
      int x, double planValue, double actualValue) {
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: planValue,
          color: const Color(0xFF4A9FFF),
          width: 20,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
        ),
        BarChartRodData(
          toY: actualValue,
          color: const Color(0xFF4ECDC4),
          width: 20,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
        ),
      ],
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildPerformanceCard(CompoundingPerformanceYear year) {
    final isPositive = year.annualROI >= 0;
    final returnColor =
        isPositive ? const Color(0xFF4ECDC4) : const Color(0xFFFF6B6B);

    // Display the yearLabel if available, otherwise the calendarYear
    final yearDisplay =
        year.yearLabel.isNotEmpty ? year.yearLabel : '${year.calendarYear}';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2432),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                yearDisplay,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: returnColor.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isPositive ? Icons.trending_up : Icons.trending_down,
                          color: returnColor,
                          size: 14,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          // Show ROI percentage and annual interest value
                          '${isPositive ? '+' : ''}${year.annualROI.toStringAsFixed(1)}% (${_formatSignedCurrency(year.annualInterestNominal)})',
                          style: TextStyle(
                            color: returnColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.delete,
                        color: Color(0xFFFF6B6B), size: 20),
                    onPressed: () => _deletePerformanceYear(year.calendarYear),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildPerfField(
                  AppLocalizations.of(context).projTotalInvested,
                  _formatCurrency(year.totalInvested),
                  const Color(0xFF4A9FFF),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildPerfField(
                  AppLocalizations.of(context).projTotalValue,
                  _formatCurrency(year.totalPrincipalAmount),
                  const Color(0xFFB084CC),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _buildPerfField(
            AppLocalizations.of(context).projTotalInterest,
            _formatSignedCurrency(year.totalInterestNominal),
            year.totalInterestNominal >= 0
                ? const Color(0xFF4ECDC4)
                : const Color(0xFFFF6B6B),
          ),
        ],
      ),
    );
  }

  String _formatSignedCurrency(double value) {
    final formatted = _formatCurrency(value.abs());
    return value >= 0 ? '+$formatted' : '-$formatted';
  }

  Widget _buildPerfField(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white54, fontSize: 12),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildAddButton() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2432),
        border: Border(
          top: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
      ),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: _showAddPerformanceDialog,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFB084CC),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          icon: const Icon(Icons.add, size: 20),
          label: Text(AppLocalizations.of(context).projAddPerformanceYear),
        ),
      ),
    );
  }
}
