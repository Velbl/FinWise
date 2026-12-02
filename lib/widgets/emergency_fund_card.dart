import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../models/goal.dart';
import '../services/app_settings_service.dart';

/// A dedicated card for the user's emergency fund, shown at the top of the
/// Goals page. Renders a setup call-to-action when no fund exists yet, or a
/// progress summary (saved vs target, % funded, months of expenses covered)
/// once it does.
class EmergencyFundCard extends StatelessWidget {
  /// The reserved emergency-fund goal, or null if not set up yet.
  final Goal? goal;

  /// Estimated essential monthly expenses (EUR) used to express the fund in
  /// "months of expenses covered". Zero/unknown hides that line.
  final double monthlyExpenses;

  /// Opens the setup dialog (no fund yet) — also used for "Edit target".
  final VoidCallback onSetup;

  /// Opens the fund detail (manage savings) when one exists.
  final VoidCallback onOpen;

  const EmergencyFundCard({
    super.key,
    required this.goal,
    required this.monthlyExpenses,
    required this.onSetup,
    required this.onOpen,
  });

  static const _accent = Color(0xFF4ECDC4);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppSettingsService(),
      builder: (context, _) {
        final t = AppLocalizations.of(context);
        return Container(
          margin: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                _accent.withValues(alpha: 0.16),
                const Color(0xFF1E2432),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _accent.withValues(alpha: 0.4)),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: goal == null ? onSetup : onOpen,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: goal == null ? _buildEmpty(t) : _buildFunded(goal!, t),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _header(AppLocalizations t, Widget? trailing) {
    return Row(
      children: [
        const Icon(Icons.shield_outlined, color: _accent, size: 22),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            t.emergencyTitle,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (trailing != null) trailing,
      ],
    );
  }

  Widget _buildEmpty(AppLocalizations t) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _header(t, null),
        const SizedBox(height: 8),
        Text(
          t.emergencyBody,
          style: const TextStyle(
              color: Color(0xFF9CA3AF), fontSize: 13, height: 1.3),
        ),
        const SizedBox(height: 14),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            onPressed: onSetup,
            style: FilledButton.styleFrom(
              backgroundColor: _accent,
              foregroundColor: const Color(0xFF14161F),
            ),
            icon: const Icon(Icons.add, size: 18),
            label: Text(t.emergencySetup),
          ),
        ),
      ],
    );
  }

  Widget _buildFunded(Goal goal, AppLocalizations t) {
    final settings = AppSettingsService();
    final progress = goal.progress;
    final fullyFunded = progress >= 1.0;
    final monthsCovered =
        monthlyExpenses > 0 ? goal.currentAmount / monthlyExpenses : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _header(
          t,
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: (fullyFunded ? _accent : const Color(0xFFFFB84D))
                  .withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              fullyFunded
                  ? t.emergencyFullyFunded
                  : '${goal.progressPercentage}%',
              style: TextStyle(
                color: fullyFunded ? _accent : const Color(0xFFFFB84D),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: 6,
          children: [
            Text(
              settings.formatCurrency(goal.currentAmount),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Text(
                'of ${settings.formatCurrency(goal.targetAmount)}',
                style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 13),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            backgroundColor: const Color(0xFF14161F),
            valueColor: const AlwaysStoppedAnimation<Color>(_accent),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 8,
              children: [
                if (monthsCovered != null)
                  Text(
                    t.emergencyMonthsCovered(monthsCovered.toStringAsFixed(1)),
                    style:
                        const TextStyle(color: Color(0xFF9CA3AF), fontSize: 12),
                  )
                else
                  const SizedBox.shrink(),
                Text(
                  fullyFunded
                      ? t.emergencyTargetReached
                      : t.emergencyToGo(
                          settings.formatCurrency(goal.remainingAmount)),
                  style: TextStyle(
                    color: fullyFunded ? _accent : const Color(0xFF9CA3AF),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            )),
      ],
    );
  }
}
