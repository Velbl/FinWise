import 'package:flutter/material.dart';

/// One action shown in a [DetailActionBar].
class DetailAction {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const DetailAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });
}

/// A bar pinned to the bottom of a detail screen exposing the record's
/// management actions directly (instead of hiding them behind a top "⋮" menu).
///
/// [primary] actions render as a row of equal-width buttons; [destructive]
/// renders as a separate, full-width row below so a Delete can't be fat-fingered
/// while reaching for a primary action.
class DetailActionBar extends StatelessWidget {
  final List<DetailAction> primary;
  final DetailAction destructive;

  const DetailActionBar({
    super.key,
    required this.primary,
    required this.destructive,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF1E2432),
        border: Border(top: BorderSide(color: Color(0xFF2A3142))),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  for (var i = 0; i < primary.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(child: _primaryButton(primary[i])),
                  ],
                ],
              ),
              const SizedBox(height: 4),
              SizedBox(
                width: double.infinity,
                child: TextButton.icon(
                  onPressed: destructive.onTap,
                  icon: Icon(destructive.icon,
                      size: 18, color: destructive.color),
                  label: Text(
                    destructive.label,
                    style: TextStyle(
                      color: destructive.color,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _primaryButton(DetailAction action) {
    return OutlinedButton(
      onPressed: action.onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: action.color,
        side: BorderSide(color: action.color.withValues(alpha: 0.5)),
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(action.icon, size: 20, color: action.color),
          const SizedBox(height: 4),
          Text(
            action.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
