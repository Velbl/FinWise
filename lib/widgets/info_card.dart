import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

// Helper function to format numbers with dot separators
String formatNumber(double number) {
  final formatter = NumberFormat('#,##0', 'de_DE');
  return formatter.format(number);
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
          '€${formatNumber(amount)}',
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
