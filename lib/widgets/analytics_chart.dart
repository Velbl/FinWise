import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/analytics_data.dart';

class AnalyticsChart extends StatefulWidget {
  final List<ChartPoint> data;
  final Color lineColor;
  final bool showAnimation;

  const AnalyticsChart({
    super.key,
    required this.data,
    this.lineColor = const Color(0xFF4A9FFF),
    this.showAnimation = true,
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
                      widget.lineColor.withOpacity(0.2),
                      widget.lineColor.withOpacity(0.0),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ],
            lineTouchData: LineTouchData(
              enabled: true,
              touchTooltipData: LineTouchTooltipData(
                tooltipBgColor: Colors.black87,
                tooltipRoundedRadius: 8,
                getTooltipItems: (List<LineBarSpot> touchedBarSpots) {
                  return touchedBarSpots.map((barSpot) {
                    return LineTooltipItem(
                      '\$${barSpot.y.toStringAsFixed(0)}',
                      const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    );
                  }).toList();
                },
              ),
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
