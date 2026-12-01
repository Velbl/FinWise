import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../services/finance_repository.dart';
import '../services/migration_service.dart';
import '../services/sheet_schema.dart';
import '../services/sheet_upgrade_service.dart';
import 'login_page.dart';

/// Shown instead of the app when the user's spreadsheet isn't on the current
/// schema: offers the verified migration for v2026.2 sheets, or explains that
/// the sheet isn't recognised. The only ways out are a usable sheet or
/// signing out, because no other screen can read the data.
class SheetUpgradePage extends StatefulWidget {
  final SheetCompatibility compatibility;

  const SheetUpgradePage({super.key, required this.compatibility});

  @override
  State<SheetUpgradePage> createState() => _SheetUpgradePageState();
}

class _SheetUpgradePageState extends State<SheetUpgradePage> {
  static const _mint = Color(0xFF4ECDC4);

  bool _busy = false;
  MigrationReport? _report;

  bool get _isOutdated => widget.compatibility == SheetCompatibility.outdated;

  bool get _canUpgrade =>
      _isOutdated || widget.compatibility == SheetCompatibility.legacy;

  Future<void> _upgrade() async {
    setState(() {
      _busy = true;
      _report = null;
    });
    final report = _isOutdated
        ? await SheetUpgradeService().upgrade()
        : await MigrationService().migrate();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _report = report;
    });
  }

  /// Back through login, which re-runs discovery and the compatibility check.
  void _recheck() {
    FinanceRepository().client.invalidate();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const LoginPage()),
    );
  }

  Future<void> _signOut() async {
    final messenger = ScaffoldMessenger.of(context);
    final failed = AppLocalizations.of(context).signOutFailed;
    try {
      await FinanceRepository().signOut();
    } catch (e) {
      debugPrint('Sign out failed: $e');
      messenger.showSnackBar(
        SnackBar(content: Text(failed), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final report = _report;
    final migrated = report?.success ?? false;

    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        backgroundColor: const Color(0xFF14161F),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    migrated
                        ? Icons.check_circle_outline
                        : _canUpgrade
                            ? Icons.upgrade
                            : Icons.help_outline,
                    size: 64,
                    color: _mint,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    migrated
                        ? t.upgradeDoneTitle
                        : _canUpgrade
                            ? t.upgradeTitle
                            : t.upgradeUnrecognizedTitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    migrated
                        ? (_isOutdated
                            ? t.upgradeInPlaceDoneBody
                            : t.upgradeDoneBody)
                        : _isOutdated
                            ? t.upgradeInPlaceBody
                            : _canUpgrade
                                ? t.upgradeBody
                                : t.upgradeUnrecognizedBody,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFF9CA3AF),
                      fontSize: 15,
                      height: 1.4,
                    ),
                  ),
                  if (report != null) ...[
                    const SizedBox(height: 24),
                    if (!migrated) ...[
                      Text(
                        _isOutdated ? t.upgradeInPlaceFailed : t.upgradeFailed,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Color(0xFFFF6B6B)),
                      ),
                      const SizedBox(height: 12),
                    ],
                    _buildReport(report),
                  ],
                  const SizedBox(height: 32),
                  if (_busy)
                    ..._buildProgress(t)
                  else
                    ..._buildActions(t, migrated),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildReport(MigrationReport report) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2432),
        borderRadius: BorderRadius.circular(12),
      ),
      child: SelectableText(
        report.render(),
        style: const TextStyle(
          color: Colors.white70,
          fontSize: 12,
          fontFamily: 'monospace',
        ),
      ),
    );
  }

  List<Widget> _buildProgress(AppLocalizations t) => [
        const Center(child: CircularProgressIndicator(color: _mint)),
        const SizedBox(height: 16),
        Text(
          t.upgradeInProgress,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Color(0xFF9CA3AF)),
        ),
      ];

  List<Widget> _buildActions(AppLocalizations t, bool migrated) {
    final String label;
    final VoidCallback action;
    if (migrated) {
      label = t.commonContinue;
      action = _recheck;
    } else if (_canUpgrade) {
      label = _report == null ? t.upgradeAction : t.commonRetry;
      action = _upgrade;
    } else {
      label = t.commonRetry;
      action = _recheck;
    }

    return [
      ElevatedButton(
        onPressed: action,
        style: ElevatedButton.styleFrom(
          backgroundColor: _mint,
          foregroundColor: const Color(0xFF14161F),
          padding: const EdgeInsets.symmetric(vertical: 16),
        ),
        child: Text(label),
      ),
      if (!migrated) ...[
        const SizedBox(height: 8),
        TextButton(
          onPressed: _signOut,
          child: Text(
            t.settingsSignOut,
            style: const TextStyle(color: Color(0xFF9CA3AF)),
          ),
        ),
      ],
    ];
  }
}
