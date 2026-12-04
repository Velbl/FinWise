import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';

/// A slim in-body banner shown at the top of an embedded segment page when it
/// has unsaved edits. Replaces the per-page AppBar "Save" action (which can't
/// live in the shared [SegmentedDomainPage] header because it must appear and
/// disappear reactively with the page's own state).
class UnsavedChangesBanner extends StatelessWidget {
  final VoidCallback onSave;
  final Color accent;

  const UnsavedChangesBanner({
    super.key,
    required this.onSave,
    this.accent = const Color(0xFF4ECDC4),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: accent.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Icon(Icons.edit_note, color: accent, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              AppLocalizations.of(context).commonUnsavedBanner,
              style: const TextStyle(color: Colors.white, fontSize: 13),
            ),
          ),
          TextButton(
            onPressed: onSave,
            style: TextButton.styleFrom(
              foregroundColor: accent,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              visualDensity: VisualDensity.compact,
            ),
            child: Text(
              AppLocalizations.of(context).commonSave,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
