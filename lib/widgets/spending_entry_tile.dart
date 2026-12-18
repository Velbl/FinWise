import '../utils/month_date.dart';
import 'package:intl/intl.dart';
import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../utils/category_label.dart';
import '../models/spending_entry.dart';
import '../services/app_settings_service.dart';
import '../theme/fw_theme.dart';

/// A single Spending Log transaction rendered as a card: amount on the right,
/// category + description + date on the left. Shared by the Spending page list
/// and the per-category drill-down so they read identically.
///
/// Amounts are neutral (white): every row is an expense, so red adds noise.
/// Deleting is a swipe to the left, not a button on every row.
class SpendingEntryTile extends StatelessWidget {
  final SpendingEntry entry;

  /// Kept for callers; no longer colors the amount.
  final Color accent;

  /// When non-null, the row can be swiped away to delete it.
  final VoidCallback? onDelete;

  /// When non-null, tapping the row calls it (used to change the category).
  final VoidCallback? onTap;

  /// Hide the category line (e.g. on the per-category page where it's redundant).
  final bool showCategory;

  const SpendingEntryTile({
    super.key,
    required this.entry,
    required this.accent,
    this.onDelete,
    this.onTap,
    this.showCategory = true,
  });

  @override
  Widget build(BuildContext context) {
    final dateText = entry.date != null
        ? DateFormat.yMMMd(
                dateLocale(Localizations.localeOf(context).toString()))
            .format(entry.date!)
        : '';
    final name = entry.description.trim();
    final subtitleParts = <String>[
      if (showCategory && entry.category.isNotEmpty)
        categoryLabel(AppLocalizations.of(context), entry.category),
      if (dateText.isNotEmpty) dateText,
    ];

    final card = Container(
      decoration: BoxDecoration(
        color: FwColors.surface,
        borderRadius: BorderRadius.circular(FwRadius.medium),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
        title: Text(
          name.isNotEmpty
              ? name
              : (entry.category.isNotEmpty
                  ? categoryLabel(AppLocalizations.of(context), entry.category)
                  : AppLocalizations.of(context).spendingExpenseFallback),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: subtitleParts.isEmpty
            ? null
            : Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  subtitleParts.join(' · '),
                  style: const TextStyle(
                    color: FwColors.textMuted,
                    fontSize: 12,
                  ),
                ),
              ),
        trailing: Text(
          AppSettingsService().formatCurrency(entry.amount),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: onDelete == null
          ? card
          : Dismissible(
              key: ObjectKey(entry),
              direction: DismissDirection.endToStart,
              onDismissed: (_) => onDelete!(),
              background: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 20),
                decoration: BoxDecoration(
                  color: FwColors.negative.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(FwRadius.medium),
                ),
                child:
                    const Icon(Icons.delete_outline, color: FwColors.negative),
              ),
              child: card,
            ),
    );
  }
}
