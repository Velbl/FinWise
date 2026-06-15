import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/networth_data.dart';
import '../services/app_settings_service.dart';

class NetworthChart extends StatelessWidget {
  final List<NetworthData> data;

  const NetworthChart({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return const Center(
        child: Text('No data available for chart'),
      );
    }

    final hideValues = AppSettingsService().hideValues;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(
            'Net Worth Over Time',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: true,
                  horizontalInterval: 1000,
                  verticalInterval: 1,
                ),
                titlesData: FlTitlesData(
                  show: true,
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      interval: 1,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        if (index >= 0 && index < data.length) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Text(
                              data[index].period,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          );
                        }
                        return const Text('');
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 1000,
                      reservedSize: 60,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          '€${NumberFormat.compact().format(value)}',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(
                  show: true,
                  border: Border.all(color: Colors.grey),
                ),
                minX: 0,
                maxX: (data.length - 1).toDouble(),
                minY: _getMinY(),
                maxY: _getMaxY(),
                lineBarsData: [
                  _createLineChartBarData(
                    'Incomes',
                    Colors.green,
                    (d) => d.incomes,
                    hideValues,
                  ),
                  _createLineChartBarData(
                    'Savings',
                    Colors.blue,
                    (d) => d.savings,
                    hideValues,
                  ),
                  _createLineChartBarData(
                    'Portfolio',
                    Colors.purple,
                    (d) => d.portfolio,
                    hideValues,
                  ),
                  _createLineChartBarData(
                    'Assets',
                    Colors.orange,
                    (d) => d.assets,
                    hideValues,
                  ),
                  _createLineChartBarData(
                    'Expenses',
                    Colors.red,
                    (d) => d.expenses,
                    hideValues,
                  ),
                  _createLineChartBarData(
                    'Life',
                    Colors.pink,
                    (d) => d.life,
                    hideValues,
                  ),
                  _createLineChartBarData(
                    'Networth',
                    Colors.teal,
                    (d) => d.networth,
                    hideValues,
                  ),
                ],
                lineTouchData: LineTouchData(
                  enabled: true,
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipItems: (List<LineBarSpot> touchedSpots) {
                      return touchedSpots.map((spot) {
                        final dataIndex = spot.x.toInt();
                        final period = data[dataIndex].period;
                        final value = spot.y;
                        final formatter = NumberFormat.currency(
                          symbol: '€',
                          decimalDigits: 0,
                        );

                        // Hide value if hideValues is enabled
                        final displayValue =
                            hideValues ? '****' : formatter.format(value);

                        return LineTooltipItem(
                          '$period\n$displayValue',
                          const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        );
                      }).toList();
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
        _buildLegend(context),
      ],
    );
  }

  LineChartBarData _createLineChartBarData(
    String label,
    Color color,
    double Function(NetworthData) valueExtractor,
    bool hideValues,
  ) {
    return LineChartBarData(
      spots: data.asMap().entries.map((entry) {
        return FlSpot(
          entry.key.toDouble(),
          valueExtractor(entry.value),
        );
      }).toList(),
      isCurved: true,
      color: color,
      barWidth: 3,
      isStrokeCapRound: true,
      dotData: FlDotData(
        show: !hideValues,
        getDotPainter: (spot, percent, barData, index) {
          return FlDotCirclePainter(
            radius: 4,
            color: color,
            strokeWidth: 2,
            strokeColor: Colors.white,
          );
        },
      ),
      belowBarData: BarAreaData(show: false),
    );
  }

  double _getMinY() {
    double min = double.infinity;
    for (final d in data) {
      final values = [
        d.incomes,
        d.savings,
        d.portfolio,
        d.assets,
        d.expenses,
        d.life,
        d.networth,
      ];
      final minValue = values.reduce((a, b) => a < b ? a : b);
      if (minValue < min) min = minValue;
    }
    return (min - 500).floorToDouble();
  }

  double _getMaxY() {
    double max = double.negativeInfinity;
    for (final d in data) {
      final values = [
        d.incomes,
        d.savings,
        d.portfolio,
        d.assets,
        d.expenses,
        d.life,
        d.networth,
      ];
      final maxValue = values.reduce((a, b) => a > b ? a : b);
      if (maxValue > max) max = maxValue;
    }
    return (max + 500).ceilToDouble();
  }

  Widget _buildLegend(BuildContext context) {
    final items = [
      _LegendItem('Incomes', Colors.green),
      _LegendItem('Savings', Colors.blue),
      _LegendItem('Portfolio', Colors.purple),
      _LegendItem('Assets', Colors.orange),
      _LegendItem('Expenses', Colors.red),
      _LegendItem('Life', Colors.pink),
      _LegendItem('Networth', Colors.teal),
    ];

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Wrap(
        spacing: 16,
        runSpacing: 8,
        children: items.map((item) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: item.color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                item.label,
                style: const TextStyle(fontSize: 12),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _LegendItem {
  final String label;
  final Color color;

  _LegendItem(this.label, this.color);
}
