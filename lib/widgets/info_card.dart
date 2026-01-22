import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/app_settings_service.dart';
import '../models/analytics_data.dart';

// Helper function to format numbers using settings service
String formatNumber(double number) {
  final settings = AppSettingsService();
  return settings.formatCurrency(number);
}

class InfoCard extends StatelessWidget {
  final String title;
  final Widget content;
  final double? height;

  const InfoCard({
    super.key,
    required this.title,
    required this.content,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2432),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: Colors.white.withOpacity(0.6),
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: Center(child: content),
          ),
        ],
      ),
    );
  }
}

class SpendingVsIncomeCard extends StatelessWidget {
  final double? plannedAmount;
  final double actualAmount;

  const SpendingVsIncomeCard({
    super.key,
    this.plannedAmount,
    required this.actualAmount,
  });

  @override
  Widget build(BuildContext context) {
    // Calculate bar heights - max height 50, proportional to amounts
    final maxAmount = plannedAmount != null
        ? (plannedAmount! > actualAmount ? plannedAmount! : actualAmount)
        : actualAmount;

    final plannedHeight = plannedAmount != null && maxAmount > 0
        ? (plannedAmount! / maxAmount * 50).clamp(20.0, 50.0)
        : 0.0;

    final actualHeight = maxAmount > 0
        ? (actualAmount / maxAmount * 50).clamp(20.0, 50.0)
        : 20.0;

    return Stack(
      children: [
        // Bars centered
        Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (plannedAmount != null) ...[
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 20,
                      height: plannedHeight,
                      decoration: BoxDecoration(
                        color: const Color(0xFF4ECDC4),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Plan',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.5),
                        fontSize: 9,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 8),
              ],
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 20,
                    height: actualHeight,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF6B6B).withValues(alpha: 0.8),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Actual',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.5),
                      fontSize: 9,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        // Actual expenses value on top right
        Positioned(
          top: 0,
          right: 0,
          child: Text(
            '€${formatNumber(actualAmount)}',
            style: const TextStyle(
              color: Color(0xFFFF6B6B),
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class BiggestExpenseCard extends StatelessWidget {
  final String category;
  final double amount;

  const BiggestExpenseCard({
    super.key,
    required this.category,
    required this.amount,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          category,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
          overflow: TextOverflow.ellipsis,
          maxLines: 1,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        Text(
          '€${formatNumber(amount)}',
          style: TextStyle(
            color: Colors.white.withOpacity(0.7),
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class GoalProgressCard extends StatelessWidget {
  final double progress;

  const GoalProgressCard({
    super.key,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    // If progress >= 1.0, goal is met (green), otherwise red
    final isGoalMet = progress >= 1.0;
    final progressColor = isGoalMet ? const Color(0xFF4ECDC4) : const Color(0xFFFF6B6B);
    final displayProgress = progress.clamp(0.0, 1.0);

    return Center(
      child: SizedBox(
        width: 80,
        height: 80,
        child: Stack(
          children: [
            SizedBox(
              width: 80,
              height: 80,
              child: CircularProgressIndicator(
                value: displayProgress,
                strokeWidth: 8,
                backgroundColor: Colors.white.withValues(alpha: 0.1),
                valueColor: AlwaysStoppedAnimation<Color>(progressColor),
              ),
            ),
            Center(
              child: Text(
                '${(progress * 100).toInt()}%',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class BudgetCard extends StatelessWidget {
  final double? plannedLife;
  final double actualLife;

  const BudgetCard({
    super.key,
    this.plannedLife,
    required this.actualLife,
  });

  @override
  Widget build(BuildContext context) {
    if (plannedLife == null || plannedLife == 0) {
      return const Center(
        child: Text(
          'No budget data',
          style: TextStyle(
            color: Color(0xFF9CA3AF),
            fontSize: 12,
          ),
        ),
      );
    }

    // Calculate percentage: actual / planned * 100
    final percentage = (actualLife / plannedLife!) * 100;

    // Determine color based on percentage
    Color pieColor;
    if (percentage >= 100) {
      pieColor = const Color(0xFFFF6B6B); // Coral - over budget
    } else if (percentage >= 90) {
      pieColor = const Color(0xFFFFB84D); // Yellow - warning
    } else {
      pieColor = const Color(0xFF4ECDC4); // Mint - good
    }

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 58,
          height: 58,
          child: CustomPaint(
            painter: PieChartPainter(
              percentage: percentage.clamp(0, 100),
              color: pieColor,
            ),
            child: Center(
              child: Text(
                '${percentage.toInt()}%',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${formatNumber(actualLife)} / ${formatNumber(plannedLife!)}',
          style: const TextStyle(
            color: Color(0xFF9CA3AF),
            fontSize: 9,
            fontWeight: FontWeight.w500,
          ),
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class PieChartPainter extends CustomPainter {
  final double percentage;
  final Color color;

  PieChartPainter({required this.percentage, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Background circle (gray)
    final backgroundPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.1)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(center, radius, backgroundPaint);

    // Percentage arc (colored)
    final arcPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final sweepAngle = (percentage / 100) * 2 * 3.14159; // Convert to radians

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -3.14159 / 2, // Start from top (-90 degrees)
      sweepAngle,
      true,
      arcPaint,
    );

    // Inner white circle to create donut effect
    final innerPaint = Paint()
      ..color = const Color(0xFF1E2432)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(center, radius * 0.65, innerPaint);
  }

  @override
  bool shouldRepaint(PieChartPainter oldDelegate) {
    return oldDelegate.percentage != percentage || oldDelegate.color != color;
  }
}

class NetWorthTrendCard extends StatelessWidget {
  final Widget chart;
  final double amount;

  const NetWorthTrendCard({
    super.key,
    required this.chart,
    required this.amount,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: chart,
        ),
        const SizedBox(height: 8),
        Text(
          formatNumber(amount),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class AssetAllocationCard extends StatelessWidget {
  final double savings;
  final double portfolio;
  final double assets;

  const AssetAllocationCard({
    super.key,
    required this.savings,
    required this.portfolio,
    required this.assets,
  });

  @override
  Widget build(BuildContext context) {
    final total = savings + portfolio + assets;

    if (total == 0) {
      return const Center(
        child: Text(
          'No allocation data',
          style: TextStyle(
            color: Color(0xFF9CA3AF),
            fontSize: 12,
          ),
        ),
      );
    }

    final savingsPercent = (savings / total * 100);
    final portfolioPercent = (portfolio / total * 100);
    final assetsPercent = (assets / total * 100);

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 58,
          height: 58,
          child: CustomPaint(
            painter: AssetAllocationPainter(
              savingsPercent: savingsPercent,
              portfolioPercent: portfolioPercent,
              assetsPercent: assetsPercent,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildLegendItem(const Color(0xFF4A9FFF), savingsPercent),
            const SizedBox(width: 4),
            _buildLegendItem(const Color(0xFFB084CC), portfolioPercent),
            const SizedBox(width: 4),
            _buildLegendItem(const Color(0xFFFF8C42), assetsPercent),
          ],
        ),
      ],
    );
  }

  Widget _buildLegendItem(Color color, double percent) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 2),
        Text(
          '${percent.toInt()}%',
          style: const TextStyle(
            color: Color(0xFF9CA3AF),
            fontSize: 8,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class AssetAllocationPainter extends CustomPainter {
  final double savingsPercent;
  final double portfolioPercent;
  final double assetsPercent;

  AssetAllocationPainter({
    required this.savingsPercent,
    required this.portfolioPercent,
    required this.assetsPercent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Convert percentages to radians
    final savingsAngle = (savingsPercent / 100) * 2 * 3.14159;
    final portfolioAngle = (portfolioPercent / 100) * 2 * 3.14159;
    final assetsAngle = (assetsPercent / 100) * 2 * 3.14159;

    double startAngle = -3.14159 / 2; // Start from top

    // Draw Savings segment (blue)
    final savingsPaint = Paint()
      ..color = const Color(0xFF4A9FFF)
      ..style = PaintingStyle.fill;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      savingsAngle,
      true,
      savingsPaint,
    );
    startAngle += savingsAngle;

    // Draw Portfolio segment (purple)
    final portfolioPaint = Paint()
      ..color = const Color(0xFFB084CC)
      ..style = PaintingStyle.fill;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      portfolioAngle,
      true,
      portfolioPaint,
    );
    startAngle += portfolioAngle;

    // Draw Assets segment (orange)
    final assetsPaint = Paint()
      ..color = const Color(0xFFFF8C42)
      ..style = PaintingStyle.fill;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      assetsAngle,
      true,
      assetsPaint,
    );
  }

  @override
  bool shouldRepaint(AssetAllocationPainter oldDelegate) {
    return oldDelegate.savingsPercent != savingsPercent ||
        oldDelegate.portfolioPercent != portfolioPercent ||
        oldDelegate.assetsPercent != assetsPercent;
  }
}

class PortfolioCard extends StatelessWidget {
  final double? totalInvested;
  final double? totalBalance;
  final double? profitPercent;
  final List<ChartPoint>? portfolioHistory;

  const PortfolioCard({
    super.key,
    this.totalInvested,
    this.totalBalance,
    this.profitPercent,
    this.portfolioHistory,
  });

  @override
  Widget build(BuildContext context) {
    // Show placeholder if no data
    if (totalBalance == null || totalBalance == 0) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.account_balance_wallet,
              color: Color(0xFFB084CC),
              size: 32,
            ),
            SizedBox(height: 8),
            Text(
              'No portfolio data',
              style: TextStyle(
                color: Color(0xFF9CA3AF),
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }

    final profit = profitPercent ?? 0.0;
    final isPositive = profit >= 0;
    // Calculate profit amount
    final profitAmount = (totalBalance ?? 0) - (totalInvested ?? 0);
    // Net Worth green for positive, Life expenses red for negative (for profit indicator)
    final profitColor = isPositive ? const Color(0xFF4ECDC4) : const Color(0xFFFF6B6B);
    // Purple for the trendline (matching app theme)
    const portfolioLineColor = Color(0xFFB084CC);

    // Check if we have enough history data for sparkline
    final hasHistory = portfolioHistory != null && portfolioHistory!.length >= 2;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Sparkline chart or profit indicator
        if (hasHistory)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: _buildSparkline(portfolioLineColor),
            ),
          )
        else
          const SizedBox(height: 8),
        // Profit amount and percentage
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isPositive ? Icons.trending_up : Icons.trending_down,
                color: profitColor,
                size: 12,
              ),
              const SizedBox(width: 2),
              Text(
                '${isPositive ? '+' : ''}${formatNumber(profitAmount)}',
                style: TextStyle(
                  color: profitColor,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 3),
              Text(
                '(${isPositive ? '+' : ''}${profit.toStringAsFixed(1)}%)',
                style: TextStyle(
                  color: profitColor.withValues(alpha: 0.7),
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSparkline(Color lineColor) {
    if (portfolioHistory == null || portfolioHistory!.length < 2) {
      return const SizedBox.shrink();
    }

    final data = portfolioHistory!;
    final minY = data.map((e) => e.y).reduce((a, b) => a < b ? a : b);
    final maxY = data.map((e) => e.y).reduce((a, b) => a > b ? a : b);

    // Add small padding to prevent flat line when all values are same
    final yPadding = (maxY - minY) * 0.1;
    final adjustedMinY = minY - (yPadding > 0 ? yPadding : minY * 0.05);
    final adjustedMaxY = maxY + (yPadding > 0 ? yPadding : maxY * 0.05);

    return LineChart(
      LineChartData(
        gridData: const FlGridData(show: false),
        titlesData: const FlTitlesData(show: false),
        borderData: FlBorderData(show: false),
        minX: data.first.x,
        maxX: data.last.x,
        minY: adjustedMinY,
        maxY: adjustedMaxY,
        lineBarsData: [
          LineChartBarData(
            spots: data.map((point) => FlSpot(point.x, point.y)).toList(),
            isCurved: true,
            color: lineColor,
            barWidth: 2,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [
                  lineColor.withValues(alpha: 0.3),
                  lineColor.withValues(alpha: 0.0),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ],
        lineTouchData: const LineTouchData(enabled: false),
      ),
    );
  }
}
