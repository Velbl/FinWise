import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../utils/category_label.dart';
import '../services/app_settings_service.dart';

/// A ranked horizontal bar chart of amounts by category.
///
/// Categories are sorted from highest to lowest spend; each row shows the
/// category name, a proportional bar (longest = top spender), the share of the
/// total and the amount. Shared by the Spending Log and Fixed Expenses pages so
/// the two read as siblings. Feed it a `{category: amountInEur}` map; values are
/// formatted through [AppSettingsService] so they follow the user's currency.
/// Renders nothing when there is no positive spending.
class CategoryBarChart extends StatelessWidget {
  /// Category → amount in EUR. Non-positive and zero entries are ignored.
  final Map<String, double> data;

  /// Maximum number of ranked rows before the remainder is grouped into a
  /// trailing "Other" row (keeps the card compact on small screens).
  final int maxBars;

  /// Called with the category name when a (non-"Other") row is tapped. When
  /// null the rows are not interactive.
  final void Function(String category)? onCategoryTap;

  const CategoryBarChart({
    super.key,
    required this.data,
    this.maxBars = 6,
    this.onCategoryTap,
  });

  /// Palette reused across the app's category visualisations, brightest first
  /// so the top spender stands out.
  static const List<Color> _palette = [
    Color(0xFF4ECDC4), // mint
    Color(0xFF4A9FFF), // blue
    Color(0xFFB084CC), // purple
    Color(0xFFFF8C42), // orange
    Color(0xFFFFD93D), // yellow
    Color(0xFFFF6B6B), // red
    Color(0xFF6BCB77), // green
  ];

  /// Internal key of the aggregated tail bucket; shown as "Other".
  static const _otherKey = '\u0000other';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppSettingsService(),
      builder: (context, _) {
        final bars = _bars();
        if (bars.isEmpty) return const SizedBox.shrink();

        final total = bars.fold<double>(0, (sum, b) => sum + b.value);
        final maxValue = bars.first.value; // bars are sorted descending

        return Container(
          margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            color: const Color(0xFF1E2432),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppLocalizations.of(context).labelByCategory,
                style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 12),
              ),
              const SizedBox(height: 12),
              for (var i = 0; i < bars.length; i++)
                _BarRow(
                  color: _palette[i % _palette.length],
                  label: bars[i].key == _otherKey
                      ? AppLocalizations.of(context).commonOther
                      : categoryLabel(
                          AppLocalizations.of(context), bars[i].key),
                  amount: bars[i].value,
                  fraction: maxValue > 0 ? bars[i].value / maxValue : 0,
                  percent: total > 0 ? bars[i].value / total : 0,
                  // The aggregated "Other" bucket has no single category to
                  // drill into, so it stays non-interactive.
                  onTap: (onCategoryTap == null || bars[i].key == _otherKey)
                      ? null
                      : () => onCategoryTap!(bars[i].key),
                ),
            ],
          ),
        );
      },
    );
  }

  /// Positive entries, sorted descending, with the tail beyond [maxBars]
  /// folded into a trailing "Other" row.
  List<MapEntry<String, double>> _bars() {
    final entries = data.entries.where((e) => e.value > 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    if (entries.length <= maxBars) return entries;

    final head = entries.take(maxBars - 1).toList();
    final otherTotal =
        entries.skip(maxBars - 1).fold<double>(0, (sum, e) => sum + e.value);
    return [...head, MapEntry(_otherKey, otherTotal)];
  }
}

class _BarRow extends StatelessWidget {
  final Color color;
  final String label;
  final double amount;

  /// Bar length relative to the largest bar (0..1).
  final double fraction;

  /// Share of the grand total (0..1).
  final double percent;

  /// Tapping the row drills into the category; null leaves it inert.
  final VoidCallback? onTap;

  const _BarRow({
    required this.color,
    required this.label,
    required this.amount,
    required this.fraction,
    required this.percent,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${(percent * 100).round()}%',
                style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 12),
              ),
              const SizedBox(width: 8),
              Text(
                AppSettingsService().formatCurrency(amount),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (onTap != null) ...[
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right,
                    color: Color(0xFF9CA3AF), size: 18),
              ],
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: fraction.clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: const Color(0xFF14161F),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return row;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: row,
    );
  }
}
