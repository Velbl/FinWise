import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../models/analytics_data.dart';
import '../services/app_settings_service.dart';
import '../utils/chart_range.dart';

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

  ChartRange get _range => fullRange(widget.data.map((e) => e.y));

  List<FlSpot> _trendSpots() {
    final avg = movingAverage(widget.data.map((e) => e.y).toList(),
        window: trendWindow(widget.data.length));
    return [
      for (var i = 0; i < avg.length; i++)
        FlSpot(widget.data[i].x, avg[i] * _animation.value),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return LineChart(
          LineChartData(
            gridData: const FlGridData(
              show: false,
            ),
            titlesData: const FlTitlesData(
              show: false,
            ),
            borderData: FlBorderData(show: false),
            minX: widget.data.first.x,
            maxX: widget.data.last.x,
            minY: _range.min,
            maxY: _range.max,
            clipData: const FlClipData.all(),
            lineBarsData: [
              // Raw data: every peak and dip stays visible.
              LineChartBarData(
                spots: widget.data
                    .map((point) => FlSpot(point.x, point.y * _animation.value))
                    .toList(),
                isCurved: true,
                preventCurveOverShooting: true,
                color: widget.lineColor.withValues(alpha: 0.45),
                barWidth: 1.5,
                isStrokeCapRound: true,
                dotData: const FlDotData(show: false),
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
              // Moving-average trendline.
              LineChartBarData(
                spots: _trendSpots(),
                isCurved: true,
                preventCurveOverShooting: true,
                color: widget.lineColor,
                barWidth: 3,
                isStrokeCapRound: true,
                dotData: const FlDotData(show: false),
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
                    if (barSpot.barIndex != 0) return null;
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
