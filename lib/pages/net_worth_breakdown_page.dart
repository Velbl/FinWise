import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../l10n/app_localizations.dart';
import '../services/app_settings_service.dart';
import '../models/analytics_data.dart';
import 'statistics_page.dart';

class NetWorthBreakdownPage extends StatefulWidget {
  final double savings;
  final double portfolio;
  final double assets;
  final AnalyticsData analyticsData;
  final TimePeriod selectedPeriod;

  const NetWorthBreakdownPage({
    super.key,
    required this.savings,
    required this.portfolio,
    required this.assets,
    required this.analyticsData,
    required this.selectedPeriod,
  });

  @override
  State<NetWorthBreakdownPage> createState() => _NetWorthBreakdownPageState();
}

class _NetWorthBreakdownPageState extends State<NetWorthBreakdownPage> {
  int _touchedIndex = -1;

  String _formatNumber(double number) {
    final settings = AppSettingsService();
    return settings.formatCurrency(number);
  }

  void _navigateToStatistics(String metric) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StatisticsPage(
          analyticsData: widget.analyticsData,
          initialMetric: metric,
          selectedPeriod: widget.selectedPeriod,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.savings + widget.portfolio + widget.assets;

    if (total == 0) {
      return Scaffold(
        backgroundColor: const Color(0xFF14161F),
        appBar: AppBar(
          backgroundColor: const Color(0xFF14161F),
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            AppLocalizations.of(context).nwBreakdownTitle,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        body: Center(
          child: Text(
            AppLocalizations.of(context).nwNoAllocation,
            style: const TextStyle(
              color: Color(0xFF9CA3AF),
              fontSize: 16,
            ),
          ),
        ),
      );
    }

    final savingsPercent = (widget.savings / total * 100);
    final portfolioPercent = (widget.portfolio / total * 100);
    final assetsPercent = (widget.assets / total * 100);

    return Scaffold(
      backgroundColor: const Color(0xFF14161F),
      appBar: AppBar(
        backgroundColor: const Color(0xFF14161F),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          AppLocalizations.of(context).nwBreakdownTitle,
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
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Total Net Worth
                Center(
                  child: Column(
                    children: [
                      Text(
                        AppLocalizations.of(context).nwTotalNetWorth,
                        style: const TextStyle(
                          color: Color(0xFF9CA3AF),
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _formatNumber(total),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Interactive Pie Chart
                Center(
                  child: SizedBox(
                    height: 220,
                    child: PieChart(
                      PieChartData(
                        pieTouchData: PieTouchData(
                          touchCallback:
                              (FlTouchEvent event, pieTouchResponse) {
                            setState(() {
                              if (!event.isInterestedForInteractions ||
                                  pieTouchResponse == null ||
                                  pieTouchResponse.touchedSection == null) {
                                _touchedIndex = -1;
                                return;
                              }
                              _touchedIndex = pieTouchResponse
                                  .touchedSection!.touchedSectionIndex;
                            });
                          },
                        ),
                        borderData: FlBorderData(show: false),
                        sectionsSpace: 3,
                        centerSpaceRadius: 45,
                        sections: [
                          // Savings section
                          PieChartSectionData(
                            color: const Color(0xFF4A9FFF),
                            value: widget.savings,
                            title: '${savingsPercent.toStringAsFixed(1)}%',
                            radius: _touchedIndex == 0 ? 95 : 80,
                            titleStyle: TextStyle(
                              fontSize: _touchedIndex == 0 ? 15 : 13,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                            badgeWidget: _touchedIndex == 0
                                ? Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF1E2432),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: const Color(0xFF4A9FFF),
                                        width: 2,
                                      ),
                                    ),
                                    child: Text(
                                      _formatNumber(widget.savings),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  )
                                : null,
                            badgePositionPercentageOffset: 1.3,
                          ),
                          // Portfolio section
                          PieChartSectionData(
                            color: const Color(0xFFB084CC),
                            value: widget.portfolio,
                            title: '${portfolioPercent.toStringAsFixed(1)}%',
                            radius: _touchedIndex == 1 ? 95 : 80,
                            titleStyle: TextStyle(
                              fontSize: _touchedIndex == 1 ? 15 : 13,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                            badgeWidget: _touchedIndex == 1
                                ? Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF1E2432),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: const Color(0xFFB084CC),
                                        width: 2,
                                      ),
                                    ),
                                    child: Text(
                                      _formatNumber(widget.portfolio),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  )
                                : null,
                            badgePositionPercentageOffset: 1.3,
                          ),
                          // Assets section
                          PieChartSectionData(
                            color: const Color(0xFFFF8C42),
                            value: widget.assets,
                            title: '${assetsPercent.toStringAsFixed(1)}%',
                            radius: _touchedIndex == 2 ? 95 : 80,
                            titleStyle: TextStyle(
                              fontSize: _touchedIndex == 2 ? 15 : 13,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                            badgeWidget: _touchedIndex == 2
                                ? Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF1E2432),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: const Color(0xFFFF8C42),
                                        width: 2,
                                      ),
                                    ),
                                    child: Text(
                                      _formatNumber(widget.assets),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  )
                                : null,
                            badgePositionPercentageOffset: 1.3,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Legend with clickable cards
                _buildLegendCard(
                  AppLocalizations.of(context).budgetSavings,
                  widget.savings,
                  savingsPercent,
                  const Color(0xFF4A9FFF),
                  0,
                  'savings',
                ),
                const SizedBox(height: 12),
                _buildLegendCard(
                  AppLocalizations.of(context).nwPortfolio,
                  widget.portfolio,
                  portfolioPercent,
                  const Color(0xFFB084CC),
                  1,
                  'portfolio',
                ),
                const SizedBox(height: 12),
                _buildLegendCard(
                  AppLocalizations.of(context).nwAssets,
                  widget.assets,
                  assetsPercent,
                  const Color(0xFFFF8C42),
                  2,
                  'assets',
                ),
                const SizedBox(height: 16),

                // Instruction text
                Center(
                  child: Text(
                    AppLocalizations.of(context).nwTapHint,
                    style: const TextStyle(
                      color: Color(0xFF9CA3AF),
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildLegendCard(
    String label,
    double value,
    double percentage,
    Color color,
    int index,
    String metric,
  ) {
    final isSelected = _touchedIndex == index;

    return GestureDetector(
      onTap: () => _navigateToStatistics(metric),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF1E2432),
          borderRadius: BorderRadius.circular(12),
          border: isSelected
              ? Border.all(color: color, width: 2)
              : Border.all(color: Colors.transparent, width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      color: isSelected ? color : Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _formatNumber(value),
                    style: TextStyle(
                      color:
                          isSelected ? Colors.white : const Color(0xFF9CA3AF),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '${percentage.toStringAsFixed(1)}%',
              style: TextStyle(
                color: color,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              Icons.arrow_forward_ios,
              color: color.withValues(alpha: 0.5),
              size: 14,
            ),
          ],
        ),
      ),
    );
  }
}
