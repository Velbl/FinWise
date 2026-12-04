import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../models/analytics_data.dart';
import '../services/app_settings_service.dart';
import '../widgets/analytics_chart.dart';
import '../widgets/multi_line_chart.dart';

class StatisticsPage extends StatefulWidget {
  final AnalyticsData analyticsData;
  final String? initialMetric; // Optional initial metric to display
  final TimePeriod?
      selectedPeriod; // Optional period passed from Analytics page

  /// When true, renders without its own AppBar so it can sit inside a
  /// [SegmentedDomainPage] tab.
  final bool embedded;

  const StatisticsPage({
    super.key,
    required this.analyticsData,
    this.initialMetric,
    this.selectedPeriod,
    this.embedded = false,
  });

  @override
  State<StatisticsPage> createState() => _StatisticsPageState();
}

// Helper function to format numbers with settings service
String formatNumber(double number) {
  final settings = AppSettingsService();
  return settings.formatCurrency(number);
}

class _StatisticsPageState extends State<StatisticsPage> {
  late TimePeriod _selectedPeriod;
  late String
      _selectedMetric; // all, incomes, savings, portfolio, assets, expenses, life, networth
  int? _selectedDataIndex; // Track which data point is selected
  bool _savingsMonthlyView = false;
  bool _portfolioMonthlyView = false;
  int? _selectedYear;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _selectedPeriod = widget.selectedPeriod ?? TimePeriod.oneMonth;
    _selectedMetric = widget.initialMetric ?? 'all';
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  /// Scroll to the selected item in the Data History list
  /// Only scrolls if the item is not visible on screen
  void _scrollToSelectedItem(int selectedIndex) {
    if (_selectedMetric == 'all')
      return; // All Metrics doesn't have scrollable list

    if (!_scrollController.hasClients) return;

    // Calculate the position to scroll to
    // Each item has height of ~48px (10+12+10 padding + 16 text height)
    // Plus 12px margin bottom = ~60px total per item
    const itemHeight = 60.0;
    final dataLength = _filteredAnalyticsData.rawData.length;

    // Items are displayed in reversed order, so calculate reverse index
    final reverseIndex = dataLength - 1 - selectedIndex;

    // Calculate item position in the list
    final itemTopPosition = reverseIndex * itemHeight;
    final itemBottomPosition = itemTopPosition + itemHeight;

    // Get current scroll position and visible viewport
    final currentScrollPosition = _scrollController.offset;
    final viewportHeight = _scrollController.position.viewportDimension;
    final visibleTop = currentScrollPosition;
    final visibleBottom = currentScrollPosition + viewportHeight;

    // Check if item is already visible
    final isVisible =
        itemTopPosition >= visibleTop && itemBottomPosition <= visibleBottom;

    if (!isVisible) {
      // Item is not visible, scroll to make it the last visible item (at bottom)
      // Position it so the item's bottom is at the bottom of the viewport
      final targetScrollPosition = (itemBottomPosition - viewportHeight).clamp(
        0.0,
        _scrollController.position.maxScrollExtent,
      );

      _scrollController.animateTo(
        targetScrollPosition,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
    // If item is already visible, don't scroll
  }

  /// Get filtered analytics data based on selected time period
  AnalyticsData get _filteredAnalyticsData {
    return widget.analyticsData.filterByPeriod(_selectedPeriod);
  }

  Map<String, String> get _metricLabels {
    final t = AppLocalizations.of(context);
    return {
      'all': t.statAllMetrics,
      'incomes': t.statIncomes,
      'savings': t.budgetSavings,
      'portfolio': t.nwPortfolio,
      'assets': t.nwAssets,
      'expenses': t.budgetExpenses,
      'life': t.budgetLife,
      'networth': t.statNetWorth,
    };
  }

  final Map<String, Color> _metricColors = {
    'all': const Color(0xFF4ECDC4),
    'incomes': const Color(0xFF4ECDC4),
    'savings': const Color(0xFF4A9FFF),
    'portfolio': const Color(0xFFB084CC),
    'assets': const Color(0xFFFF8C42),
    'expenses': const Color(0xFFFF6B6B),
    'life': const Color(0xFFFF6B6B),
    'networth': const Color(0xFF2ECC71),
  };

  /// Month-over-month change for the period at [filteredIndex], computed
  /// against the FULL (unwindowed) dataset so even the first point in the
  /// visible window is a true delta — not the absolute balance, which would
  /// otherwise dominate the chart's Y-axis and make the "Monthly" line look
  /// like the "Total" one. Falls back to the absolute value only for the
  /// very first month on record (no prior month exists).
  double _monthlyDelta(int filteredIndex, double Function(dynamic d) select) {
    final data = _filteredAnalyticsData.rawData;
    final full = widget.analyticsData.rawData;
    final period = data[filteredIndex].period;
    final fullIdx = full.indexWhere((d) => d.period == period);
    if (fullIdx <= 0) return select(data[filteredIndex]);
    return select(full[fullIdx]) - select(full[fullIdx - 1]);
  }

  List<ChartPoint> _getChartData() {
    final data = _filteredAnalyticsData.rawData;
    final chartPoints = <ChartPoint>[];

    for (int i = 0; i < data.length; i++) {
      double value = 0;
      switch (_selectedMetric) {
        case 'incomes':
          value = data[i].incomes;
          break;
        case 'savings':
          // The trendline always shows the total (absolute) value; the
          // Monthly toggle only affects the Data History list below.
          value = data[i].savings;
          break;
        case 'portfolio':
          value = data[i].portfolio;
          break;
        case 'assets':
          value = data[i].assets;
          break;
        case 'expenses':
          value = data[i].expenses;
          break;
        case 'life':
          value = data[i].life;
          break;
        case 'networth':
          value = data[i].networth;
          break;
      }
      chartPoints.add(ChartPoint(i.toDouble(), value, label: data[i].period));
    }

    return chartPoints;
  }

  double _getCurrentValue() {
    if (_filteredAnalyticsData.rawData.isEmpty) return 0;
    final latestData = _filteredAnalyticsData.rawData.last;

    switch (_selectedMetric) {
      case 'incomes':
        return latestData.incomes;
      case 'savings':
        return latestData.savings;
      case 'portfolio':
        return latestData.portfolio;
      case 'assets':
        return latestData.assets;
      case 'expenses':
        return latestData.expenses;
      case 'life':
        return latestData.life;
      case 'networth':
        return latestData.networth;
      default:
        return 0;
    }
  }

  // Calculate change amount for the selected metric
  double _getChangeAmount() {
    final data = _filteredAnalyticsData.rawData;
    if (data.length < 2) return 0;

    final firstData = data.first;
    final lastData = data.last;

    switch (_selectedMetric) {
      case 'all':
        // For "all" metrics view, show net worth change
        return lastData.networth - firstData.networth;
      case 'incomes':
        return lastData.incomes - firstData.incomes;
      case 'savings':
        return lastData.savings - firstData.savings;
      case 'portfolio':
        return lastData.portfolio - firstData.portfolio;
      case 'assets':
        return lastData.assets - firstData.assets;
      case 'expenses':
        return lastData.expenses - firstData.expenses;
      case 'life':
        return lastData.life - firstData.life;
      case 'networth':
        return lastData.networth - firstData.networth;
      default:
        return 0;
    }
  }

  // Calculate change percentage for the selected metric
  double _getChangePercentage() {
    final data = _filteredAnalyticsData.rawData;
    if (data.length < 2) return 0;

    final firstData = data.first;
    double firstValue = 0;

    switch (_selectedMetric) {
      case 'all':
        // For "all" metrics view, show net worth change percentage
        firstValue = firstData.networth;
        break;
      case 'incomes':
        firstValue = firstData.incomes;
        break;
      case 'savings':
        firstValue = firstData.savings;
        break;
      case 'portfolio':
        firstValue = firstData.portfolio;
        break;
      case 'assets':
        firstValue = firstData.assets;
        break;
      case 'expenses':
        firstValue = firstData.expenses;
        break;
      case 'life':
        firstValue = firstData.life;
        break;
      case 'networth':
        firstValue = firstData.networth;
        break;
    }

    if (firstValue == 0) return 0;

    final changeAmount = _getChangeAmount();
    return (changeAmount / firstValue * 100);
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final horizontalPadding = screenWidth > 600 ? 40.0 : 16.0;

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
              title: Text(
                AppLocalizations.of(context).statNetWorthTrend,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
      body: ListenableBuilder(
        listenable: AppSettingsService(),
        builder: (context, child) {
          final chartData = _getChartData();
          final currentValue = _getCurrentValue();
          final currentPeriod = _filteredAnalyticsData.currentPeriod ?? '';

          return SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),
                  _buildPeriodSelector(),
                  const SizedBox(height: 16),
                  _buildMetricSelector(),
                  if (_selectedMetric == 'savings') ...[
                    const SizedBox(height: 12),
                    _buildSavingsToggle(),
                  ],
                  if (_selectedMetric == 'portfolio') ...[
                    const SizedBox(height: 12),
                    _buildPortfolioToggle(),
                  ],
                  const SizedBox(height: 24),
                  _buildMainChart(currentValue, currentPeriod, chartData),
                  const SizedBox(height: 16),
                  if (_selectedMetric == 'all') _buildYearlyAverages(),
                  if (_selectedMetric == 'all') const SizedBox(height: 16),
                  if (_selectedMetric == 'all') _buildAnnualSummary(),
                  if (_selectedMetric != 'all') _buildDataTable(),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildChangeInfo() {
    final changeAmount = _getChangeAmount();
    final changePercentage = _getChangePercentage();
    final isPositive = changeAmount >= 0;
    final changeColor =
        isPositive ? const Color(0xFF4ECDC4) : const Color(0xFFFF6B6B);

    return Row(
      children: [
        Text(
          '${isPositive ? '+' : ''}${formatNumber(changeAmount)} ',
          style: TextStyle(
            color: changeColor,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          '(${isPositive ? '+' : ''}${changePercentage.toStringAsFixed(0)}%)',
          style: TextStyle(
            color: changeColor.withValues(alpha: 0.7),
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildPeriodSelector() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: TimePeriod.values.map((period) {
        final isSelected = _selectedPeriod == period;
        return GestureDetector(
          onTap: () {
            setState(() {
              _selectedPeriod = period;
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected
                  ? const Color(0xFF4ECDC4)
                  : const Color(0xFF1E2432),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              period.label,
              style: TextStyle(
                color: isSelected ? Colors.white : const Color(0xFF9CA3AF),
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSavingsToggle() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _metricViewButton(
            'Total', !_savingsMonthlyView, const Color(0xFF4A9FFF), () {
          setState(() {
            _savingsMonthlyView = false;
            _selectedDataIndex = null;
          });
        }),
        const SizedBox(width: 8),
        _metricViewButton(
            'Monthly', _savingsMonthlyView, const Color(0xFF4A9FFF), () {
          setState(() {
            _savingsMonthlyView = true;
            _selectedDataIndex = null;
          });
        }),
      ],
    );
  }

  Widget _buildPortfolioToggle() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _metricViewButton(
            'Total', !_portfolioMonthlyView, const Color(0xFFB084CC), () {
          setState(() {
            _portfolioMonthlyView = false;
            _selectedDataIndex = null;
          });
        }),
        const SizedBox(width: 8),
        _metricViewButton(
            'Monthly', _portfolioMonthlyView, const Color(0xFFB084CC), () {
          setState(() {
            _portfolioMonthlyView = true;
            _selectedDataIndex = null;
          });
        }),
      ],
    );
  }

  Widget _metricViewButton(
      String label, bool isSelected, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? color : const Color(0xFF1E2432),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color, width: 1),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : const Color(0xFF9CA3AF),
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  /// Groups rawData by calendar year. Parses periods like "Jan 2024" → 2024.
  Map<int, List<int>> _groupDataByYear() {
    final result = <int, List<int>>{};
    final data = widget.analyticsData.rawData;
    for (int i = 0; i < data.length; i++) {
      final period = data[i].period;
      // Try to extract 4-digit year from period string
      final match = RegExp(r'\b(20\d{2})\b').firstMatch(period);
      if (match != null) {
        final year = int.parse(match.group(1)!);
        result.putIfAbsent(year, () => []).add(i);
      }
    }
    return result;
  }

  Widget _buildYearlyAverages() {
    final byYear = _groupDataByYear();
    if (byYear.isEmpty) return const SizedBox.shrink();

    final data = widget.analyticsData.rawData;
    final settings = AppSettingsService();

    final years = byYear.keys.toList()..sort((a, b) => b.compareTo(a));

    // Default to most recent year on first render
    final selectedYear =
        (_selectedYear != null && byYear.containsKey(_selectedYear))
            ? _selectedYear!
            : years.first;

    final indices = byYear[selectedYear]!;

    double avg(List<int> idxs, double Function(int i) f) {
      if (idxs.isEmpty) return 0;
      return idxs.map(f).fold<double>(0, (a, b) => a + b) / idxs.length;
    }

    double monthlyAvg(List<int> idxs, double Function(int i) raw) {
      final deltas = <double>[];
      for (int k = 1; k < idxs.length; k++) {
        deltas.add(raw(idxs[k]) - raw(idxs[k - 1]));
      }
      if (deltas.isEmpty) return raw(idxs.first);
      return deltas.fold<double>(0, (a, b) => a + b) / deltas.length;
    }

    final avgIncomes = avg(indices, (i) => data[i].incomes);
    final avgSavings = monthlyAvg(indices, (i) => data[i].savings);
    final avgLife = avg(indices, (i) => data[i].life);
    final avgExpenses = avg(indices, (i) => data[i].expenses);

    return ListenableBuilder(
      listenable: AppSettingsService(),
      builder: (context, _) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF1E2432),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  AppLocalizations.of(context).statYearlyAverages,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: SizedBox(
                    height: 32,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      shrinkWrap: true,
                      reverse: false,
                      itemCount: years.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 6),
                      itemBuilder: (context, index) {
                        final year = years[index];
                        final isSelected = year == selectedYear;
                        return GestureDetector(
                          onTap: () => setState(() => _selectedYear = year),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? const Color(0xFF4ECDC4)
                                      .withValues(alpha: 0.15)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isSelected
                                    ? const Color(0xFF4ECDC4)
                                    : const Color(0xFF3A3F50),
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '$year',
                              style: TextStyle(
                                color: isSelected
                                    ? const Color(0xFF4ECDC4)
                                    : const Color(0xFF9CA3AF),
                                fontSize: 13,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _avgRow(AppLocalizations.of(context).statIncomes,
                settings.formatCurrency(avgIncomes), const Color(0xFF4ECDC4)),
            _avgRow(AppLocalizations.of(context).statSavingsDelta,
                settings.formatCurrency(avgSavings), const Color(0xFF4A9FFF)),
            _avgRow(AppLocalizations.of(context).statLifeExpenses,
                settings.formatCurrency(avgLife), const Color(0xFFFF6B6B)),
            _avgRow(AppLocalizations.of(context).fixedExpensesTitle,
                settings.formatCurrency(avgExpenses), const Color(0xFFFF6B6B)),
          ],
        ),
      ),
    );
  }

  Widget _buildAnnualSummary() {
    final byYear = _groupDataByYear();
    if (byYear.isEmpty) return const SizedBox.shrink();

    final data = widget.analyticsData.rawData;
    final settings = AppSettingsService();

    final years = byYear.keys.toList()..sort((a, b) => b.compareTo(a));

    final selectedYear =
        (_selectedYear != null && byYear.containsKey(_selectedYear))
            ? _selectedYear!
            : years.first;

    // Use last data point of the year as the year-end balance
    final indices = byYear[selectedYear]!;
    final lastIdx = indices.last;
    final d = data[lastIdx];

    return ListenableBuilder(
      listenable: AppSettingsService(),
      builder: (context, _) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF1E2432),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  AppLocalizations.of(context).statAnnualSummary,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: SizedBox(
                    height: 32,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      shrinkWrap: true,
                      itemCount: years.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 6),
                      itemBuilder: (context, index) {
                        final year = years[index];
                        final isSelected = year == selectedYear;
                        return GestureDetector(
                          onTap: () => setState(() => _selectedYear = year),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? const Color(0xFF4ECDC4)
                                      .withValues(alpha: 0.15)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isSelected
                                    ? const Color(0xFF4ECDC4)
                                    : const Color(0xFF3A3F50),
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '$year',
                              style: TextStyle(
                                color: isSelected
                                    ? const Color(0xFF4ECDC4)
                                    : const Color(0xFF9CA3AF),
                                fontSize: 13,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _avgRow(AppLocalizations.of(context).budgetSavings,
                settings.formatCurrency(d.savings), const Color(0xFF4A9FFF)),
            _avgRow(AppLocalizations.of(context).nwPortfolio,
                settings.formatCurrency(d.portfolio), const Color(0xFFB084CC)),
            _avgRow(AppLocalizations.of(context).nwAssets,
                settings.formatCurrency(d.assets), const Color(0xFFFF8C42)),
            _avgRow(AppLocalizations.of(context).statNetWorth,
                settings.formatCurrency(d.networth), const Color(0xFF2ECC71)),
          ],
        ),
      ),
    );
  }

  Widget _avgRow(String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 4,
                height: 14,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 10),
              Text(label,
                  style:
                      const TextStyle(color: Color(0xFF9CA3AF), fontSize: 13)),
            ],
          ),
          Text(value,
              style: TextStyle(
                  color: color, fontSize: 13, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _buildMetricSelector() {
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: _metricLabels.entries.map((entry) {
          final isSelected = _selectedMetric == entry.key;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _selectedMetric = entry.key;
                });
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected
                      ? _metricColors[entry.key]
                      : const Color(0xFF1E2432),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  entry.value,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildMainChart(
      double currentValue, String currentPeriod, List<ChartPoint> chartData) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final baseHeight = MediaQuery.of(context).size.height * 0.25;
        final chartHeight = baseHeight.clamp(200.0, 300.0);
        final balanceFontSize = (constraints.maxWidth * 0.08).clamp(28.0, 36.0);

        return Container(
          decoration: BoxDecoration(
            color: const Color(0xFF1E2432),
            borderRadius: BorderRadius.circular(20),
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // For 'all' metrics, show Net Worth; for others, current value
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  _selectedMetric == 'all'
                      ? formatNumber(_filteredAnalyticsData.netWorth)
                      : formatNumber(currentValue),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: balanceFontSize,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              _buildChangeInfo(),
              const SizedBox(height: 16),
              SizedBox(
                height: chartHeight - 40,
                width: double.infinity,
                child: _buildMetricChart(chartData),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMetricChart(List<ChartPoint> chartData) {
    return Stack(
      children: [
        if (_selectedMetric == 'all')
          MultiLineChart(
            data: _filteredAnalyticsData.rawData,
            selectedIndex: _selectedDataIndex,
            onTouchCallback: (index) {
              setState(() {
                _selectedDataIndex = index;
              });
              if (index != null) {
                _scrollToSelectedItem(index);
              }
            },
          )
        else if (chartData.isNotEmpty)
          AnalyticsChart(
            data: chartData,
            lineColor:
                _metricColors[_selectedMetric] ?? const Color(0xFF4ECDC4),
            selectedIndex: _selectedDataIndex,
            onTouchCallback: (index) {
              setState(() {
                _selectedDataIndex = index;
              });
              if (index != null) {
                _scrollToSelectedItem(index);
              }
            },
          ),
      ],
    );
  }

  Widget _buildDataTable() {
    // For single metrics, show list with highlighting
    return Container(
      constraints: const BoxConstraints(
        maxHeight: 400, // Max height to make it scrollable
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2432),
        borderRadius: BorderRadius.circular(20),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            AppLocalizations.of(context).statDataHistory,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: SingleChildScrollView(
              controller: _scrollController,
              child: Column(
                children: _filteredAnalyticsData.rawData
                    .asMap()
                    .entries
                    .toList()
                    .reversed
                    .map((entry) {
                  final index = entry.key;
                  final data = entry.value;
                  final isSelected = _selectedDataIndex == index;
                  final lineColor =
                      _metricColors[_selectedMetric] ?? const Color(0xFF4ECDC4);

                  double value = 0;
                  switch (_selectedMetric) {
                    case 'all':
                      value = data.networth;
                      break;
                    case 'incomes':
                      value = data.incomes;
                      break;
                    case 'savings':
                      value = _savingsMonthlyView
                          ? _monthlyDelta(index, (d) => d.savings)
                          : data.savings;
                      break;
                    case 'portfolio':
                      value = _portfolioMonthlyView
                          ? _monthlyDelta(index, (d) => d.portfolio)
                          : data.portfolio;
                      break;
                    case 'assets':
                      value = data.assets;
                      break;
                    case 'expenses':
                      value = data.expenses;
                      break;
                    case 'life':
                      value = data.life;
                      break;
                    case 'networth':
                      value = data.networth;
                      break;
                  }

                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedDataIndex = index;
                      });
                      _scrollToSelectedItem(index);
                    },
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? lineColor.withValues(alpha: 0.15)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        border: isSelected
                            ? Border.all(color: lineColor, width: 1.5)
                            : null,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            data.period,
                            style: TextStyle(
                              color: isSelected
                                  ? lineColor
                                  : const Color(0xFF9CA3AF),
                              fontSize: 14,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                          ),
                          Text(
                            formatNumber(value),
                            style: TextStyle(
                              color: isSelected ? lineColor : Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
