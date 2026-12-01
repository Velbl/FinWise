import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../services/app_settings_service.dart';
import '../services/finance_repository.dart';
import '../services/template_service.dart';
import 'monthly_income_sheet.dart';

/// Settings button widget for top-right corner
class SettingsButton extends StatelessWidget {
  const SettingsButton({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = AppSettingsService();
    final t = AppLocalizations.of(context);

    return PopupMenuButton<String>(
      icon: const Icon(
        Icons.settings,
        color: Colors.white,
        size: 24,
      ),
      color: const Color(0xFF1E2432),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      offset: const Offset(0, 50),
      itemBuilder: (context) => [
        // Currency selector
        PopupMenuItem<String>(
          enabled: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                t.settingsCurrency,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              ...Currency.values.map((currency) {
                final isSelected = settings.currency == currency;
                return InkWell(
                  onTap: () {
                    settings.setCurrency(currency);
                    Navigator.pop(context);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 12,
                    ),
                    margin: const EdgeInsets.only(bottom: 4),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFF4ECDC4).withValues(alpha: 0.15)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      border: isSelected
                          ? Border.all(
                              color: const Color(0xFF4ECDC4),
                              width: 1,
                            )
                          : null,
                    ),
                    child: Row(
                      children: [
                        Text(
                          currency.symbol == currency.code
                              ? currency.code
                              : '${currency.symbol} ${currency.code}',
                          style: TextStyle(
                            color: isSelected
                                ? const Color(0xFF4ECDC4)
                                : Colors.white,
                            fontSize: 14,
                            fontWeight:
                                isSelected ? FontWeight.w600 : FontWeight.w400,
                          ),
                        ),
                        if (isSelected) ...[
                          const Spacer(),
                          const Icon(
                            Icons.check,
                            color: Color(0xFF4ECDC4),
                            size: 18,
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }),
              const Divider(
                color: Colors.white24,
                height: 24,
                thickness: 1,
              ),
            ],
          ),
        ),
        // Language selector
        PopupMenuItem<String>(
          enabled: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                t.settingsLanguage,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              ...AppSettingsService.supportedLanguages.entries.map((entry) {
                final isSelected = settings.languageCode == entry.key;
                return InkWell(
                  onTap: () {
                    settings.setLanguage(entry.key);
                    Navigator.pop(context);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 12,
                    ),
                    margin: const EdgeInsets.only(bottom: 4),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFF4ECDC4).withValues(alpha: 0.15)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      border: isSelected
                          ? Border.all(color: const Color(0xFF4ECDC4), width: 1)
                          : null,
                    ),
                    child: Row(
                      children: [
                        Text(
                          entry.value,
                          style: TextStyle(
                            color: isSelected
                                ? const Color(0xFF4ECDC4)
                                : Colors.white,
                            fontSize: 14,
                            fontWeight:
                                isSelected ? FontWeight.w600 : FontWeight.w400,
                          ),
                        ),
                        if (isSelected) ...[
                          const Spacer(),
                          const Icon(Icons.check,
                              color: Color(0xFF4ECDC4), size: 18),
                        ],
                      ],
                    ),
                  ),
                );
              }),
              const Divider(color: Colors.white24, height: 24, thickness: 1),
            ],
          ),
        ),
        // Hide values toggle
        PopupMenuItem<String>(
          enabled: false,
          child: InkWell(
            onTap: () {
              settings.toggleHideValues();
              Navigator.pop(context);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(
                vertical: 8,
                horizontal: 12,
              ),
              decoration: BoxDecoration(
                color: settings.hideValues
                    ? const Color(0xFF4ECDC4).withValues(alpha: 0.15)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
                border: settings.hideValues
                    ? Border.all(
                        color: const Color(0xFF4ECDC4),
                        width: 1,
                      )
                    : null,
              ),
              child: Row(
                children: [
                  Icon(
                    settings.hideValues
                        ? Icons.visibility_off
                        : Icons.visibility,
                    color: settings.hideValues
                        ? const Color(0xFF4ECDC4)
                        : Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    settings.hideValues
                        ? t.settingsShowValues
                        : t.settingsHideValues,
                    style: TextStyle(
                      color: settings.hideValues
                          ? const Color(0xFF4ECDC4)
                          : Colors.white,
                      fontSize: 14,
                      fontWeight: settings.hideValues
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        PopupMenuItem<String>(
          enabled: false,
          child: InkWell(
            onTap: () {
              Navigator.pop(context);
              showMonthlyIncomeSheet(context);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(
                vertical: 8,
                horizontal: 12,
              ),
              child: Row(
                children: [
                  const Icon(Icons.payments_outlined,
                      color: Colors.white, size: 20),
                  const SizedBox(width: 12),
                  Text(
                    t.incomeMonthly,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                  ),
                ],
              ),
            ),
          ),
        ),
        PopupMenuItem<String>(
          enabled: false,
          child: InkWell(
            onTap: () {
              Navigator.pop(context);
              _confirmSignOut(context);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(
                vertical: 8,
                horizontal: 12,
              ),
              child: Row(
                children: [
                  const Icon(Icons.logout, color: Colors.white, size: 20),
                  const SizedBox(width: 12),
                  Text(
                    t.settingsSignOut,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                  ),
                ],
              ),
            ),
          ),
        ),
        // Dev-only: generate a v2026.3 preview spreadsheet (Phase 1 of the
        // redesign). Removed from release builds by kDebugMode.
        if (kDebugMode)
          PopupMenuItem<String>(
            enabled: false,
            child: InkWell(
              onTap: () {
                Navigator.pop(context);
                _generatePreviewTemplate(context);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 8,
                  horizontal: 12,
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.science_outlined,
                      color: Color(0xFFFFB84D),
                      size: 20,
                    ),
                    SizedBox(width: 12),
                    Text(
                      'Generate v2026.3 template (dev)',
                      style: TextStyle(
                        color: Color(0xFFFFB84D),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        // Dev-only: inject the dashboard charts into the live v3 sheet.
        if (kDebugMode)
          PopupMenuItem<String>(
            enabled: false,
            child: InkWell(
              onTap: () {
                Navigator.pop(context);
                _addDashboardCharts(context);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 8,
                  horizontal: 12,
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.insert_chart_outlined,
                      color: Color(0xFFFFB84D),
                      size: 20,
                    ),
                    SizedBox(width: 12),
                    Text(
                      'Add dashboard charts (dev)',
                      style: TextStyle(
                        color: Color(0xFFFFB84D),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        // Dev-only: rewrite the Net Worth H formula so an existing sheet
        // nets out loans (matches the app + Dashboard hero).
        if (kDebugMode)
          PopupMenuItem<String>(
            enabled: false,
            child: InkWell(
              onTap: () {
                Navigator.pop(context);
                _rewriteNetWorthFormula(context);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 8,
                  horizontal: 12,
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.functions,
                      color: Color(0xFFFFB84D),
                      size: 20,
                    ),
                    SizedBox(width: 12),
                    Text(
                      'Rewrite net worth formula (dev)',
                      style: TextStyle(
                        color: Color(0xFFFFB84D),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        // Dev-only: upgrade an already-v2026.3 sheet to the contributions
        // model (adds Contributions sheet, widens Fixed Expenses, switches
        // Portfolio Units/Invested to ledger formulas, seeds the ledger).
        if (kDebugMode)
          PopupMenuItem<String>(
            enabled: false,
            child: InkWell(
              onTap: () {
                Navigator.pop(context);
                _upgradeContributions(context);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 8,
                  horizontal: 12,
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.upgrade,
                      color: Color(0xFFFFB84D),
                      size: 20,
                    ),
                    SizedBox(width: 12),
                    Text(
                      'Upgrade sheet to contributions (dev)',
                      style: TextStyle(
                        color: Color(0xFFFFB84D),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF1E2432),
        content: Text(
          t.signOutConfirm,
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(t.commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              t.settingsSignOut,
              style: const TextStyle(color: Color(0xFF4ECDC4)),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await FinanceRepository().signOut();
    } catch (e) {
      debugPrint('Sign out failed: $e');
      messenger.showSnackBar(
        SnackBar(content: Text(t.signOutFailed), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _addDashboardCharts(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Adding dashboard charts… (run this only once — '
            'repeating it duplicates the charts)'),
        duration: Duration(seconds: 30),
      ),
    );

    try {
      final ok = await TemplateService().addDashboardChartsToActiveSheet();
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(ok
              ? 'Dashboard charts added — check the Dashboard sheet.'
              : 'Could not add charts (is the active sheet v2026.3?).'),
          backgroundColor: ok ? const Color(0xFF4ECDC4) : Colors.red,
          duration: const Duration(seconds: 6),
        ),
      );
    } catch (e) {
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text('Adding charts failed: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 8),
        ),
      );
    }
  }

  Future<void> _rewriteNetWorthFormula(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Rewriting the Net Worth column to net out loans…'),
        duration: Duration(seconds: 30),
      ),
    );

    try {
      final ok = await TemplateService().rewriteNetWorthFormulaOnActiveSheet();
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(ok
              ? 'Net Worth column updated — pull to refresh the app to '
                  'see the new value.'
              : 'Could not update (is the active sheet v2026.3?).'),
          backgroundColor: ok ? const Color(0xFF4ECDC4) : Colors.red,
          duration: const Duration(seconds: 6),
        ),
      );
    } catch (e) {
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text('Rewriting the formula failed: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 8),
        ),
      );
    }
  }

  Future<void> _upgradeContributions(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      const SnackBar(
        content:
            Text('Upgrading sheet: adding Contributions ledger & seeding…'),
        duration: Duration(seconds: 40),
      ),
    );

    try {
      final ok = await TemplateService().upgradeActiveSheetToContributions();
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(ok
              ? 'Sheet upgraded — Contributions ledger added and seeded. '
                  'Pull to refresh the app.'
              : 'Could not upgrade (is the active sheet v2026.3?).'),
          backgroundColor: ok ? const Color(0xFF4ECDC4) : Colors.red,
          duration: const Duration(seconds: 6),
        ),
      );
    } catch (e) {
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text('Upgrade failed: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 8),
        ),
      );
    }
  }

  Future<void> _generatePreviewTemplate(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Generating v2026.3 preview spreadsheet…'),
        duration: Duration(seconds: 30),
      ),
    );

    try {
      final id = await TemplateService().generateTemplate();
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text('Created: docs.google.com/spreadsheets/d/$id'),
          backgroundColor: const Color(0xFF4ECDC4),
          duration: const Duration(seconds: 10),
        ),
      );
    } catch (e) {
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text('Template generation failed: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 8),
        ),
      );
    }
  }
}
