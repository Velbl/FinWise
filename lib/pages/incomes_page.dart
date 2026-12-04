import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/finance_data_provider.dart';
import '../services/finance_repository.dart';
import '../services/app_settings_service.dart';
import '../l10n/app_localizations.dart';
import '../utils/amount_input.dart';
import '../widgets/monthly_income_sheet.dart';
import '../widgets/settings_button.dart';

class IncomesPage extends StatefulWidget {
  const IncomesPage({super.key});

  @override
  State<IncomesPage> createState() => _IncomesPageState();
}

class _IncomesPageState extends State<IncomesPage> {
  final FinanceRepository _sheetsService = FinanceRepository();
  bool _isUpdating = false;

  static const _bg = Color(0xFF14161F);
  static const _card = Color(0xFF1E2432);
  static const _field = Color(0xFF2A3142);
  static const _mint = Color(0xFF4ECDC4);
  static const _red = Color(0xFFFF6B6B);
  static const _muted = Color(0xFF9CA3AF);

  /// Persist a new absolute income (value already in EUR).
  Future<void> _saveIncomeEur(double newIncomeEur, String successMsg) async {
    setState(() => _isUpdating = true);
    final provider = context.read<FinanceDataProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final t = AppLocalizations.of(context);
    try {
      final ok = await _sheetsService.updateLatestIncome(newIncomeEur);
      if (ok) {
        provider.invalidateIncome();
        await provider.loadBudgetPlan(forceRefresh: true);
      }
      messenger.showSnackBar(SnackBar(
        content: Text(ok ? successMsg : t.incomeUpdateFailed),
        backgroundColor: ok ? _mint : _red,
      ));
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(t.commonError('$e')), backgroundColor: _red),
      );
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  /// Adjust income by a delta (positive = add, negative = remove) given in
  /// the selected display currency.
  Future<void> _adjustIncome(double deltaInCurrency) {
    final provider = context.read<FinanceDataProvider>();
    final current = provider.currentIncome ?? 0;
    final eur = AppSettingsService().convertToEur(deltaInCurrency);
    final next = (current + eur).clamp(0.0, double.infinity);
    final t = AppLocalizations.of(context);
    return _saveIncomeEur(
        next, deltaInCurrency >= 0 ? t.incomeAdded : t.incomeRemoved);
  }

  // ---------------------------------------------------------------------
  // Modern amount entry as a rounded bottom sheet with a filled field.
  // ---------------------------------------------------------------------
  Future<void> _showAmountSheet({
    required String title,
    required String actionLabel,
    required Color accent,
    required ValueChanged<double> onSubmit,
  }) async {
    final controller = TextEditingController();
    final symbol = AppSettingsService().currency.symbol;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: _card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 12,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _muted.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                autofocus: true,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                style: const TextStyle(color: Colors.white, fontSize: 20),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: _field,
                  prefixText: '$symbol ',
                  prefixStyle: TextStyle(color: accent, fontSize: 20),
                  hintText: '0.00',
                  hintStyle: const TextStyle(color: _muted),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: accent, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () {
                    final amount = parseAmount(controller.text);
                    if (amount == null || amount < 0) return;
                    Navigator.pop(sheetContext);
                    onSubmit(amount);
                  },
                  child: Text(
                    actionLabel,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _card,
        elevation: 0,
        title: Text(
          AppLocalizations.of(context).incomeTitle,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: const [SettingsButton()],
      ),
      body: Consumer<FinanceDataProvider>(
        builder: (context, provider, child) {
          return ListenableBuilder(
            listenable: AppSettingsService(),
            builder: (context, _) {
              final isLoading = provider.isLoadingNetworthData || _isUpdating;
              final currentIncome = provider.currentIncome ?? 0;
              if (isLoading) {
                return const Center(
                  child: CircularProgressIndicator(color: _mint),
                );
              }
              return SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildHeroCard(currentIncome),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: _buildActionButton(
                            label: AppLocalizations.of(context).commonAdd,
                            icon: Icons.add,
                            filled: true,
                            accent: _mint,
                            onTap: () => _showAmountSheet(
                              title:
                                  AppLocalizations.of(context).incomeAddTitle,
                              actionLabel:
                                  AppLocalizations.of(context).commonAdd,
                              accent: _mint,
                              onSubmit: (v) => _adjustIncome(v),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildActionButton(
                            label: AppLocalizations.of(context).commonRemove,
                            icon: Icons.remove,
                            filled: false,
                            accent: _red,
                            onTap: () => _showAmountSheet(
                              title: AppLocalizations.of(context)
                                  .incomeRemoveTitle,
                              actionLabel:
                                  AppLocalizations.of(context).commonRemove,
                              accent: _red,
                              onSubmit: (v) => _adjustIncome(-v),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _buildMonthlyIncomeTile(),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildHeroCard(double currentIncomeEur) {
    final t = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t.incomeThisMonth,
            style: const TextStyle(
              color: _muted,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            AppSettingsService().formatCurrency(currentIncomeEur),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 40,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            t.incomeThisMonthHint,
            style: const TextStyle(color: _muted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthlyIncomeTile() {
    final t = AppLocalizations.of(context);
    return ListTile(
      tileColor: _card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      leading: const Icon(Icons.event_repeat, color: _mint),
      title: Text(
        t.incomeMonthly,
        style: const TextStyle(color: Colors.white),
      ),
      subtitle: Text(
        t.incomeMonthlyHint,
        style: const TextStyle(color: _muted, fontSize: 12),
      ),
      trailing: const Icon(Icons.edit, color: _mint, size: 18),
      onTap: () => showMonthlyIncomeSheet(context),
    );
  }

  Widget _buildActionButton({
    required String label,
    required IconData icon,
    required bool filled,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return Material(
      color: filled ? accent : Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: filled ? null : Border.all(color: accent, width: 1.2),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: filled ? Colors.white : accent, size: 20),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: filled ? Colors.white : accent,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
