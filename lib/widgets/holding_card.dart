import 'package:flutter/material.dart';

/// Card of one holding (an investment, an asset): initial, name, headline
/// amount and optional detail lines. Tapping it opens the holding's actions.
class HoldingCard extends StatelessWidget {
  final Color accent;
  final String title;

  /// The headline amount, already formatted.
  final String headline;

  /// Small label above the headline (e.g. "Potential"); omitted when null.
  final String? headlineLabel;

  /// Extra lines below the header, e.g. [Text]s or rows of figures.
  final List<Widget> details;
  final VoidCallback onTap;

  const HoldingCard({
    super.key,
    required this.accent,
    required this.title,
    required this.headline,
    required this.onTap,
    this.headlineLabel,
    this.details = const [],
  });

  static const Color cardColor = Color(0xFF1E2432);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.3), width: 1),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: Text(
                          title.isNotEmpty ? title[0].toUpperCase() : '?',
                          style: TextStyle(
                            color: accent,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 4),
                          if (headlineLabel != null)
                            Text(
                              headlineLabel!,
                              style: const TextStyle(
                                  color: Colors.white54, fontSize: 11),
                            ),
                          Text(
                            headline,
                            style: TextStyle(
                              color: accent,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right,
                        color: Colors.white38, size: 22),
                  ],
                ),
                ...details,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One row of [showHoldingActionsSheet].
class HoldingAction {
  final IconData icon;
  final Color color;
  final String label;
  final String subtitle;
  final VoidCallback onTap;

  const HoldingAction({
    required this.icon,
    required this.color,
    required this.label,
    required this.subtitle,
    required this.onTap,
  });
}

/// Bottom sheet with the actions of one holding: a single tap target for
/// every create/edit/delete flow.
void showHoldingActionsSheet(
  BuildContext context, {
  required Color accent,
  required String title,
  required String headline,
  required List<HoldingAction> actions,
}) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: HoldingCard.cardColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  headline,
                  style: TextStyle(
                    color: accent,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const Divider(color: Colors.white12, height: 1),
          for (final action in actions)
            ListTile(
              leading: Icon(action.icon, color: action.color),
              title: Text(action.label,
                  style: const TextStyle(color: Colors.white)),
              subtitle: Text(action.subtitle,
                  style: const TextStyle(color: Colors.white54, fontSize: 12)),
              onTap: () {
                Navigator.pop(sheetContext);
                action.onTap();
              },
            ),
        ],
      ),
    ),
  );
}
