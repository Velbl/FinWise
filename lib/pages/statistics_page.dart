import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/analytics_data.dart';
import '../services/app_settings_service.dart';
import '../widgets/analytics_chart.dart';
import '../widgets/multi_line_chart.dart';

class StatisticsPage extends StatefulWidget {
  final AnalyticsData analyticsData;
  final String? initialMetric; // Optional initial metric to display
  final TimePeriod? selectedPeriod; // Optional period passed from Analytics page

  const StatisticsPage({
    super.key,
    required this.analyticsData,
    this.initialMetric,
    this.selectedPeriod,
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
  late String _selectedMetric; // all, incomes, savings, portfolio, assets, expenses, life, networth
  int? _selectedDataIndex; // Track which data point is selected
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
    if (_selectedMetric == 'all') return; // All Metrics doesn't have scrollable list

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
    final isVisible = itemTopPosition >= visibleTop && itemBottomPosition <= visibleBottom;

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

  final Map<String, String> _metricLabels = {
    'all': 'All Metrics',
    'incomes': 'Incomes',
    'savings': 'Savings',
    'portfolio': 'Portfolio',
    'assets': 'Assets',
    'expenses': 'Expenses',
    'life': 'Life',
    'networth': 'Net Worth',
  };

  final Map<String, Color> _metricColors = {
    'all': Color(0xFF4ECDC4), // Default color for "all"
    'incomes': Color(0xFF4ECDC4),
    'savings': Color(0xFF4A9FFF),
    'portfolio': Color(0xFFB084CC),
    'assets': Color(0xFFFF8C42),
    'expenses': Color(0xFFFF6B6B),
    'life': Color(0xFFE74C3C),
    'networth': Color(0xFF2ECC71),
  };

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
      appBar: AppBar(
        backgroundColor: const Color(0xFF14161F),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Net Worth Trend',
          style: TextStyle(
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
                  const SizedBox(height: 24),
                  _buildMainChart(currentValue, currentPeriod, chartData),
                  const SizedBox(height: 24),
                  _buildDataTable(),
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
    final changeColor = isPositive ? const Color(0xFF4ECDC4) : const Color(0xFFFF6B6B);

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
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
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

  Widget _buildMainChart(double currentValue, String currentPeriod, List<ChartPoint> chartData) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final baseHeight = MediaQuery.of(context).size.height * 0.25;
        final chartHeight = baseHeight.clamp(200.0, 300.0);
        final balanceFontSize = (constraints.maxWidth * 0.08).clamp(28.0, 36.0);

        return Container(
          height: chartHeight,
          decoration: BoxDecoration(
            color: const Color(0xFF1E2432),
            borderRadius: BorderRadius.circular(20),
          ),
          padding: const EdgeInsets.all(20),
          child: Stack(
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
                  lineColor: _metricColors[_selectedMetric] ?? const Color(0xFF4ECDC4),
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
              // Show value and change info for all metrics (including 'all')
              Positioned(
                top: 0,
                left: 0,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // For 'all' metrics, show Net Worth; for others, show current value
                    Text(
                      _selectedMetric == 'all'
                        ? formatNumber(_filteredAnalyticsData.netWorth)
                        : formatNumber(currentValue),
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: balanceFontSize,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    _buildChangeInfo(),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDataTable() {
    // For "All Metrics", show only the selected point (or latest if none selected)
    if (_selectedMetric == 'all') {
      final dataIndex = _selectedDataIndex ?? _filteredAnalyticsData.rawData.length - 1;
      final data = _filteredAnalyticsData.rawData[dataIndex];

      return Container(
        constraints: const BoxConstraints(
          minHeight: 320, // Fixed minimum height to prevent resizing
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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Data History',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  data.period,
                  style: const TextStyle(
                    color: Color(0xFF4ECDC4),
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildMetricRow('Incomes', data.incomes, _metricColors['incomes']!),
            _buildMetricRow('Savings', data.savings, _metricColors['savings']!),
            _buildMetricRow('Portfolio', data.portfolio, _metricColors['portfolio']!),
            _buildMetricRow('Assets', data.assets, _metricColors['assets']!),
            _buildMetricRow('Expenses', data.expenses, _metricColors['expenses']!),
            _buildMetricRow('Life', data.life, _metricColors['life']!),
            _buildMetricRow('Net Worth', data.networth, _metricColors['networth']!),
          ],
        ),
      );
    }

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
          const Text(
            'Data History',
            style: TextStyle(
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
                children: _filteredAnalyticsData.rawData.asMap().entries.toList().reversed.map((entry) {
            final index = entry.key;
            final data = entry.value;
            final isSelected = _selectedDataIndex == index;
            final lineColor = _metricColors[_selectedMetric] ?? const Color(0xFF4ECDC4);

            double value = 0;
            switch (_selectedMetric) {
              case 'all':
                value = data.networth; // Show net worth for "all" view
                break;
              case 'incomes':
                value = data.incomes;
                break;
              case 'savings':
                value = data.savings;
                break;
              case 'portfolio':
                value = data.portfolio;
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
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected ? lineColor.withValues(alpha: 0.15) : Colors.transparent,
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
                        color: isSelected ? lineColor : const Color(0xFF9CA3AF),
                        fontSize: 14,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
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

  Widget _buildMetricRow(String label, double value, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 4,
                height: 16,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                label,
                style: const TextStyle(
                  color: Color(0xFF9CA3AF),
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          Text(
            formatNumber(value),
            style: TextStyle(
              color: color,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
