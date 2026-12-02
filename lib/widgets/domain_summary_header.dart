import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../services/app_settings_service.dart';

/// A compact summary card for list pages: a prominent total on the left and
/// (optionally) the last-modified timestamp on the right. Shared by Spending
/// Log and Fixed Expenses so the two read as siblings.
class DomainSummaryHeader extends StatelessWidget {
  /// Label above the total, e.g. "This Month" or "Total".
  final String totalLabel;

  /// Total amount in EUR (formatted through [AppSettingsService]).
  final double total;

  final Color accent;

  /// Optional last-modified text; the right block is hidden when null/empty.
  final String? lastModified;

  /// Optional plan (EUR). When set, a "of X planned · Y left" line is shown
  /// and the total turns red only once it goes over the plan.
  final double? plan;

  const DomainSummaryHeader({
    super.key,
    required this.totalLabel,
    required this.total,
    required this.accent,
    this.lastModified,
    this.plan,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppSettingsService(),
      builder: (context, _) {
        final hasTimestamp = lastModified != null && lastModified!.isNotEmpty;
        return Container(
          margin: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: const Color(0xFF1E2432),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: accent.withValues(alpha: 0.35)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      totalLabel,
                      style: const TextStyle(
                        color: Color(0xFF9CA3AF),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppSettingsService().formatCurrency(total),
                      style: TextStyle(
                        color: plan == null
                            ? accent
                            : (total > plan! ? accent : Colors.white),
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (plan != null && plan! > 0) ...[
                      const SizedBox(height: 4),
                      Text(
                        total > plan!
                            ? AppLocalizations.of(context).spendingOverPlan(
                                AppSettingsService().formatCurrency(plan!),
                                AppSettingsService()
                                    .formatCurrency(total - plan!))
                            : AppLocalizations.of(context).spendingPlanned(
                                AppSettingsService().formatCurrency(plan!),
                                AppSettingsService()
                                    .formatCurrency(plan! - total)),
                        style: const TextStyle(
                            color: Color(0xFF9CA3AF), fontSize: 12),
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: (total / plan!).clamp(0.0, 1.0),
                          minHeight: 6,
                          backgroundColor: const Color(0xFF2A3142),
                          valueColor: AlwaysStoppedAnimation<Color>(
                              total > plan! ? accent : const Color(0xFF4ECDC4)),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (hasTimestamp) ...[
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.access_time,
                            color: Color(0xFF9CA3AF), size: 13),
                        const SizedBox(width: 4),
                        Text(
                          AppLocalizations.of(context).labelLastModified,
                          style: const TextStyle(
                            color: Color(0xFF9CA3AF),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      lastModified!,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
