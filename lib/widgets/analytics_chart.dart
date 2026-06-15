import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../models/analytics_data.dart';
import '../services/app_settings_service.dart';

// Helper function to format numbers with euro symbol
String _formatEuro(double number) {
  final formatter = NumberFormat('#,##0', 'de_DE');
  return '€${formatter.format(number)}';
}

class AnalyticsChart extends StatefulWidget {
  final List<ChartPoint> data;
  final Color lineColor;
  final bool showAnimation;
  final Function(int?)? onTouchCallback; // Callback when a point is touched
  final int? selectedIndex; // External selected index to display

  const AnalyticsChart({
    super.key,
    required this.data,
    this.lineColor = const Color(0xFF4A9FFF),
    this.showAnimation = true,
    this.onTouchCallback,
    this.selectedIndex,
  });

  @override
  State<AnalyticsChart> createState() => _AnalyticsChartState();
}

class _AnalyticsChartState extends State<AnalyticsChart>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;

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
    if (widget.showAnimation) {
      _animationController.forward();
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return LineChart(
          LineChartData(
            gridData: FlGridData(
              show: false,
            ),
            titlesData: FlTitlesData(
              show: false,
            ),
            borderData: FlBorderData(show: false),
            minX: widget.data.first.x,
            maxX: widget.data.last.x,
            minY: widget.data.map((e) => e.y).reduce((a, b) => a < b ? a : b) *
                0.9,
            maxY: widget.data.map((e) => e.y).reduce((a, b) => a > b ? a : b) *
                1.1,
            lineBarsData: [
              LineChartBarData(
                spots: widget.data
                    .map((point) => FlSpot(point.x, point.y * _animation.value))
                    .toList(),
                isCurved: true,
                color: widget.lineColor,
                barWidth: 3,
                isStrokeCapRound: true,
                dotData: FlDotData(show: false),
                belowBarData: BarAreaData(
                  show: true,
                  gradient: LinearGradient(
                    colors: [
                      widget.lineColor.withValues(alpha: 0.2),
                      widget.lineColor.withValues(alpha: 0.0),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ],
            extraLinesData: ExtraLinesData(
              verticalLines: widget.selectedIndex != null
                  ? [
                      VerticalLine(
                        x: widget.selectedIndex!.toDouble(),
                        color: widget.lineColor.withValues(alpha: 0.5),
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
                  return touchedBarSpots.map((barSpot) {
                    final index = barSpot.x.toInt();
                    final amount =
                        barSpot.y / _animation.value; // Get original value
                    final period = index < widget.data.length
                        ? widget.data[index].label ?? ''
                        : '';
                    final hideValues = AppSettingsService().hideValues;
                    final displayValue =
                        hideValues ? '****' : _formatEuro(amount);

                    return LineTooltipItem(
                      displayValue,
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
                  }).toList();
                },
              ),
              touchCallback:
                  (FlTouchEvent event, LineTouchResponse? touchResponse) {
                if (widget.onTouchCallback != null) {
                  if (touchResponse != null &&
                      touchResponse.lineBarSpots != null &&
                      touchResponse.lineBarSpots!.isNotEmpty) {
                    final index = touchResponse.lineBarSpots!.first.x.toInt();
                    widget.onTouchCallback?.call(index);
                  }
                  // Don't clear selection when touch ends - keep it persistent
                }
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

class MiniLineChart extends StatelessWidget {
  final List<ChartPoint> data;
  final Color lineColor;

  const MiniLineChart({
    super.key,
    required this.data,
    this.lineColor = const Color(0xFF4A9FFF),
  });

  @override
  Widget build(BuildContext context) {
    return LineChart(
      LineChartData(
        gridData: FlGridData(show: false),
        titlesData: FlTitlesData(show: false),
        borderData: FlBorderData(show: false),
        minX: data.first.x,
        maxX: data.last.x,
        minY: data.map((e) => e.y).reduce((a, b) => a < b ? a : b) * 0.95,
        maxY: data.map((e) => e.y).reduce((a, b) => a > b ? a : b) * 1.05,
        lineBarsData: [
          LineChartBarData(
            spots: data.map((point) => FlSpot(point.x, point.y)).toList(),
            isCurved: true,
            color: lineColor,
            barWidth: 2,
            isStrokeCapRound: true,
            dotData: FlDotData(show: false),
          ),
        ],
        lineTouchData: LineTouchData(enabled: false),
      ),
    );
  }
}
