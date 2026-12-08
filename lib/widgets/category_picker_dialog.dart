import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../theme/fw_theme.dart';
import '../utils/category_label.dart';

/// Lets the user pick a category; returns its name, or null when cancelled.
/// The [current] category is marked with a check.
Future<String?> showCategoryPickerDialog(
  BuildContext context, {
  required List<String> categories,
  required String current,
}) {
  return showDialog<String>(
    context: context,
    builder: (dialogContext) {
      final t = AppLocalizations.of(dialogContext);
      return SimpleDialog(
        backgroundColor: FwColors.surface,
        title: Text(t.spendingChangeCategory,
            style: const TextStyle(color: Colors.white)),
        children: [
          for (final name in {...categories, current})
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, name),
              child: Row(
                children: [
                  Expanded(
                    child: Text(categoryLabel(t, name),
                        style: const TextStyle(color: Colors.white)),
                  ),
                  if (name == current)
                    const Icon(Icons.check, color: FwColors.textMuted),
                ],
              ),
            ),
        ],
      );
    },
  );
}
