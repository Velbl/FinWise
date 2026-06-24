import 'package:intl/intl.dart';
import 'package:flutter/material.dart';
import '../models/spending_entry.dart';
import '../services/app_settings_service.dart';

/// A single Spending Log transaction rendered as a card: amount on the right,
/// category + description + date on the left. Shared by the Spending page list
/// and the per-category drill-down so they read identically.
class SpendingEntryTile extends StatelessWidget {
  final SpendingEntry entry;
  final Color accent;

  /// When non-null, a trailing delete button is shown.
  final VoidCallback? onDelete;

  /// Hide the category line (e.g. on the per-category page where it's redundant).
  final bool showCategory;

  const SpendingEntryTile({
    super.key,
    required this.entry,
    required this.accent,
    this.onDelete,
    this.showCategory = true,
  });

  @override
  Widget build(BuildContext context) {
    final dateText =
        entry.date != null ? DateFormat('MMM d, y').format(entry.date!) : '';
    final subtitleParts = <String>[
      if (entry.description.trim().isNotEmpty) entry.description.trim(),
      if (dateText.isNotEmpty) dateText,
    ];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2432),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        title: Text(
          showCategory && entry.category.isNotEmpty
              ? entry.category
              : (subtitleParts.isNotEmpty ? subtitleParts.first : 'Expense'),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
        subtitle: subtitleParts.isEmpty
            ? null
            : Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  showCategory
                      ? subtitleParts.join(' · ')
                      : subtitleParts.skip(1).join(' · '),
                  style: const TextStyle(
                    color: Color(0xFF9CA3AF),
                    fontSize: 12,
                  ),
                ),
              ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              AppSettingsService().formatCurrency(entry.amount),
              style: TextStyle(
                color: accent,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (onDelete != null)
              IconButton(
                icon: Icon(Icons.delete_outline, color: accent),
                tooltip: 'Delete entry',
                onPressed: onDelete,
              ),
          ],
        ),
      ),
    );
  }
}
