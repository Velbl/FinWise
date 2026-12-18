import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../widgets/settings_button.dart';

/// Placeholder for the Assets tab until the assets ledger lands (phase 4).
class AssetsPage extends StatelessWidget {
  const AssetsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: const Color(0xFF14161F),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E2432),
        elevation: 0,
        title: Text(t.navAssets,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w600)),
        actions: const [SettingsButton()],
      ),
      body: Center(
        child: Text(t.assetsPlaceholder,
            style: const TextStyle(color: Color(0xFF9CA3AF))),
      ),
    );
  }
}
