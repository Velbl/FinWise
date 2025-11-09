import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/analytics_data.dart';
import '../models/networth_data.dart';
import '../widgets/analytics_chart.dart';
import '../widgets/multi_line_chart.dart';

class StatisticsPage extends StatefulWidget {
  final AnalyticsData analyticsData;
  final String? initialMetric; // Optional initial metric to display

  const StatisticsPage({
    super.key,
    required this.analyticsData,
    this.initialMetric,
  });

  @override
  State<StatisticsPage> createState() => _StatisticsPageState();
}

// Helper function to format numbers with euro symbol
String formatNumber(double number) {
  final formatter = NumberFormat('#,##0', 'de_DE');
  return '€${formatter.format(number)}';
}

class _StatisticsPageState extends State<StatisticsPage> {
  TimePeriod _selectedPeriod = TimePeriod.oneMonth;
  late String _selectedMetric; // all, incomes, savings, portfolio, assets, expenses, life, networth
  int? _selectedDataIndex; // Track which data point is selected

  @override
  void initState() {
    super.initState();
    _selectedMetric = widget.initialMetric ?? 'all';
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
    'portfolio': Color(0xFFFFB84D),
    'assets': Color(0xFF9B59B6),
    'expenses': Color(0xFFFF6B6B),
    'life': Color(0xFFE74C3C),
    'networth': Color(0xFF2ECC71),
  };

  List<ChartPoint> _getChartData() {
    final data = widget.analyticsData.rawData;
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
    if (widget.analyticsData.rawData.isEmpty) return 0;
    final latestData = widget.analyticsData.rawData.last;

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

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final horizontalPadding = screenWidth > 600 ? 40.0 : 16.0;
    final chartData = _getChartData();
    final currentValue = _getCurrentValue();
    final currentPeriod = widget.analyticsData.currentPeriod ?? '';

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
      body: SafeArea(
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
      ),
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
                  data: widget.analyticsData.rawData,
                  selectedIndex: _selectedDataIndex,
                  onTouchCallback: (index) {
                    setState(() {
                      _selectedDataIndex = index;
                    });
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
                  },
                ),
              if (_selectedMetric != 'all')
                Positioned(
                top: 0,
                left: 0,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatNumber(currentValue),
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: balanceFontSize,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _metricLabels[_selectedMetric] ?? '',
                      style: const TextStyle(
                        color: Color(0xFF9CA3AF),
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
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
      final dataIndex = _selectedDataIndex ?? widget.analyticsData.rawData.length - 1;
      final data = widget.analyticsData.rawData[dataIndex];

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
      decoration: BoxDecoration(
        color: const Color(0xFF1E2432),
        borderRadius: BorderRadius.circular(20),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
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
          ...widget.analyticsData.rawData.asMap().entries.toList().reversed.map((entry) {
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

            return Container(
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
            );
          }).toList(),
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
