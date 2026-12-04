import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../l10n/app_localizations.dart';
import '../models/networth_data.dart';
import '../services/app_settings_service.dart';

// Helper function to format numbers with euro symbol
String _formatEuro(double number) {
  final formatter = NumberFormat('#,##0', 'de_DE');
  return '€${formatter.format(number)}';
}

class MultiLineChart extends StatefulWidget {
  final List<NetworthData> data;
  final Function(int?)? onTouchCallback; // Callback when a point is touched
  final int? selectedIndex; // External selected index to display

  const MultiLineChart({
    super.key,
    required this.data,
    this.onTouchCallback,
    this.selectedIndex,
  });

  @override
  State<MultiLineChart> createState() => _MultiLineChartState();
}

class _MultiLineChartState extends State<MultiLineChart>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;

  // Colors for each metric
  final Map<String, Color> _metricColors = {
    'incomes': const Color(0xFF4ECDC4),
    'savings': const Color(0xFF4A9FFF),
    'portfolio': const Color(0xFFB084CC),
    'assets': const Color(0xFFFF8C42),
    'expenses': const Color(0xFFFF6B6B),
    'life': const Color(0xFFFF6B6B),
    'networth': const Color(0xFF2ECC71),
  };

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _animation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  List<FlSpot> _getSpots(String metric) {
    return widget.data.asMap().entries.map((entry) {
      final index = entry.key;
      final data = entry.value;
      double value = 0;

      switch (metric) {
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

      return FlSpot(index.toDouble(), value * _animation.value);
    }).toList();
  }

  double _getMaxY() {
    double max = 0;
    for (var data in widget.data) {
      final values = [
        data.incomes,
        data.savings,
        data.portfolio,
        data.assets,
        data.expenses,
        data.life,
        data.networth,
      ];
      final dataMax = values.reduce((a, b) => a > b ? a : b);
      if (dataMax > max) max = dataMax;
    }
    return max * 1.1;
  }

  double _getMinY() {
    double min = double.infinity;
    for (var data in widget.data) {
      final values = [
        data.incomes,
        data.savings,
        data.portfolio,
        data.assets,
        data.expenses,
        data.life,
        data.networth,
      ];
      final dataMin = values.reduce((a, b) => a < b ? a : b);
      if (dataMin < min) min = dataMin;
    }
    return min * 0.9;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.data.isEmpty) {
      return Center(child: Text(AppLocalizations.of(context).commonNoData));
    }

    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return LineChart(
          LineChartData(
            gridData: const FlGridData(show: false),
            titlesData: const FlTitlesData(show: false),
            borderData: FlBorderData(show: false),
            minX: 0,
            maxX: (widget.data.length - 1).toDouble(),
            minY: _getMinY(),
            maxY: _getMaxY(),
            lineBarsData: [
              // Incomes
              LineChartBarData(
                spots: _getSpots('incomes'),
                isCurved: true,
                color: _metricColors['incomes'],
                barWidth: 2,
                isStrokeCapRound: true,
                dotData: const FlDotData(show: false),
              ),
              // Savings
              LineChartBarData(
                spots: _getSpots('savings'),
                isCurved: true,
                color: _metricColors['savings'],
                barWidth: 2,
                isStrokeCapRound: true,
                dotData: const FlDotData(show: false),
              ),
              // Portfolio
              LineChartBarData(
                spots: _getSpots('portfolio'),
                isCurved: true,
                color: _metricColors['portfolio'],
                barWidth: 2,
                isStrokeCapRound: true,
                dotData: const FlDotData(show: false),
              ),
              // Assets
              LineChartBarData(
                spots: _getSpots('assets'),
                isCurved: true,
                color: _metricColors['assets'],
                barWidth: 2,
                isStrokeCapRound: true,
                dotData: const FlDotData(show: false),
              ),
              // Expenses
              LineChartBarData(
                spots: _getSpots('expenses'),
                isCurved: true,
                color: _metricColors['expenses'],
                barWidth: 2,
                isStrokeCapRound: true,
                dotData: const FlDotData(show: false),
              ),
              // Life
              LineChartBarData(
                spots: _getSpots('life'),
                isCurved: true,
                color: _metricColors['life'],
                barWidth: 2,
                isStrokeCapRound: true,
                dotData: const FlDotData(show: false),
              ),
              // Net Worth
              LineChartBarData(
                spots: _getSpots('networth'),
                isCurved: true,
                color: _metricColors['networth'],
                barWidth: 2.5,
                isStrokeCapRound: true,
                dotData: const FlDotData(show: false),
              ),
            ],
            extraLinesData: ExtraLinesData(
              verticalLines: widget.selectedIndex != null
                  ? [
                      VerticalLine(
                        x: widget.selectedIndex!.toDouble(),
                        color: const Color(0xFF4ECDC4).withValues(alpha: 0.5),
                        strokeWidth: 2,
                        dashArray: [5, 5],
                      ),
                    ]
                  : [],
            ),
            lineTouchData: LineTouchData(
              enabled: true,
              touchTooltipData: LineTouchTooltipData(
                tooltipBgColor: const Color(0xFF1E2432),
                tooltipRoundedRadius: 12,
                tooltipPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                tooltipMargin: 8,
                getTooltipItems: (List<LineBarSpot> touchedBarSpots) {
                  if (touchedBarSpots.isEmpty) return [];

                  final index = touchedBarSpots.first.x.toInt();
                  if (index >= widget.data.length) return [];

                  final data = widget.data[index];
                  final period = data.period;
                  final hideValues = AppSettingsService().hideValues;
                  final netWorthValue =
                      hideValues ? '****' : _formatEuro(data.networth);

                  // Return tooltip items for all touched spots (one per line)
                  return touchedBarSpots.map((spot) {
                    // Only show tooltip on the first line to avoid clutter
                    if (spot.barIndex == 0) {
                      return LineTooltipItem(
                        netWorthValue,
                        const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                        textAlign: TextAlign.center,
                        children: [
                          TextSpan(
                            text: '\n$period',
                            style: const TextStyle(
                              color: Color(0xFF9CA3AF),
                              fontWeight: FontWeight.w500,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      );
                    } else {
                      return const LineTooltipItem(
                        '',
                        TextStyle(fontSize: 0),
                      );
                    }
                  }).toList();
                },
              ),
              touchCallback:
                  (FlTouchEvent event, LineTouchResponse? touchResponse) {
                if (touchResponse != null &&
                    touchResponse.lineBarSpots != null &&
                    touchResponse.lineBarSpots!.isNotEmpty) {
                  final index = touchResponse.lineBarSpots!.first.x.toInt();
                  widget.onTouchCallback?.call(index);
                }
                // Don't clear selection when touch ends - keep it persistent
              },
              handleBuiltInTouches: true,
            ),
          ),
          duration: const Duration(milliseconds: 150),
        );
      },
    );
  }
}
