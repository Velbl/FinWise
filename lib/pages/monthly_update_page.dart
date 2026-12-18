import 'package:flutter/material.dart';
import '../utils/month_date.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../providers/finance_data_provider.dart';
import '../services/app_settings_service.dart';
import '../services/domain/month_close.dart';
import '../services/finance_repository.dart';
import '../utils/amount_input.dart';

/// Reviews and closes the open month: freezes its Net Worth row, starts the
/// next month in Net Worth and Budget, and removes the closed month's
/// Spending Log entries.
class MonthlyUpdatePage extends StatefulWidget {
  const MonthlyUpdatePage({super.key});

  @override
  State<MonthlyUpdatePage> createState() => _MonthlyUpdatePageState();
}

class _MonthlyUpdatePageState extends State<MonthlyUpdatePage> {
  static const _bg = Color(0xFF14161F);
  static const _card = Color(0xFF1E2432);
  static const _mint = Color(0xFF4ECDC4);
  static const _red = Color(0xFFFF6B6B);
  static const _amber = Color(0xFFFFB84D);
  static const _muted = Color(0xFF9CA3AF);

  final FinanceRepository _repository = FinanceRepository();
  final _assets = TextEditingController();
  final _portfolio = TextEditingController();
  final _savings = TextEditingController();

  MonthClosePlan? _plan;
  bool _isProcessing = false;
  bool _correctSavings = false;
  String? _error;

  // Text the fields were filled with: an untouched field isn't an override.
  String _assetsInitial = '';
  String _portfolioInitial = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _assets.dispose();
    _portfolio.dispose();
    _savings.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _plan = null);
    final plan = await _repository.previewMonthClose();
    if (!mounted) return;
    final settings = AppSettingsService();
    String text(double eur) => settings.convertFromEur(eur).toStringAsFixed(2);
    setState(() {
      _plan = plan;
      _correctSavings = false;
      _assetsInitial = text(plan.assets);
      _portfolioInitial = text(plan.portfolio);
      _assets.text = _assetsInitial;
      _portfolio.text = _portfolioInitial;
      _savings.text = text(plan.savings);
    });
  }

  /// EUR value of an edited field; null when untouched.
  double? _override(TextEditingController field, String initial) {
    if (field.text.trim() == initial) return null;
    final value = parseAmount(field.text);
    return value == null ? null : AppSettingsService().convertToEur(value);
  }

  bool _valid(TextEditingController field) => parseAmount(field.text) != null;

  Future<void> _close() async {
    final plan = _plan!;
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final provider = context.read<FinanceDataProvider>();

    if (!_valid(_assets) ||
        !_valid(_portfolio) ||
        (_correctSavings && !_valid(_savings))) {
      setState(() => _error = t.monthCloseInvalidAmount);
      return;
    }
    final confirmed = await _confirm(plan);
    if (!confirmed || !mounted) return;

    setState(() {
      _isProcessing = true;
      _error = null;
    });
    final savings = _correctSavings
        ? AppSettingsService().convertToEur(parseAmount(_savings.text)!)
        : null;
    final failure = await _repository.closeMonth(
      _withSavings(plan, savings),
      savings: savings,
      portfolio: _override(_portfolio, _portfolioInitial),
      assets: _override(_assets, _assetsInitial),
    );

    // Everything depends on the open month.
    if (failure == null) {
      provider.clearAllCache();
      await provider.reloadMonth();
      messenger.showSnackBar(SnackBar(
        content: Text(t.monthCloseDone(_label(plan.month))),
        backgroundColor: _mint,
      ));
    }
    if (!mounted) return;
    setState(() {
      _isProcessing = false;
      if (failure != null) _error = _blockText(t, failure, '');
    });
    if (failure == null || failure == MonthCloseBlock.changed) {
      // Shows the next overdue month, or that everything is up to date.
      await _load();
    }
  }

  /// The reviewed plan with the correction applied, for the final comparison.
  MonthClosePlan _withSavings(MonthClosePlan plan, double? savings) =>
      savings == null
          ? plan
          : MonthClosePlan(
              month: plan.month,
              index: plan.index,
              income: plan.income,
              savings: savings,
              computedSavings: plan.computedSavings,
              portfolio: plan.portfolio,
              assets: plan.assets,
              fixed: plan.fixed,
              variable: plan.variable,
              loans: plan.loans,
              nextIncome: plan.nextIncome,
              budgetIndex: plan.budgetIndex,
              budgetPercents: plan.budgetPercents,
              keptEntries: plan.keptEntries,
              logRows: plan.logRows,
              deletedEntries: plan.deletedEntries,
              undatedEntries: plan.undatedEntries,
              olderEntries: plan.olderEntries,
            );

  Future<bool> _confirm(MonthClosePlan plan) async {
    final t = AppLocalizations.of(context);
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _card,
        title: Text(
          t.monthCloseConfirmTitle(_label(plan.month)),
          style: const TextStyle(color: Colors.white, fontSize: 18),
        ),
        content: Text(
          t.monthCloseConfirmBody(plan.deletedEntries),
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
              t.monthCloseAction(_label(plan.month)),
              style: const TextStyle(color: _mint),
            ),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  String _label(DateTime month) =>
      DateFormat.yMMM(dateLocale(Localizations.localeOf(context).toString()))
          .format(month);

  String _blockText(AppLocalizations t, MonthCloseBlock block, String detail) {
    switch (block) {
      case MonthCloseBlock.unreadable:
        return t.monthCloseUnreadable;
      case MonthCloseBlock.noMonth:
        return t.monthCloseNoMonth;
      case MonthCloseBlock.invalidPeriod:
        return t.monthCloseInvalidPeriod(detail);
      case MonthCloseBlock.invalidValue:
        return t.monthCloseInvalidValue(detail);
      case MonthCloseBlock.inProgress:
        return t.monthCloseInProgress;
      case MonthCloseBlock.tableFull:
        return t.monthCloseTableFull(detail);
      case MonthCloseBlock.changed:
        return t.monthCloseChanged;
      case MonthCloseBlock.writeFailed:
        return t.monthCloseWriteFailed;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final plan = _plan;
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          t.monthCloseTitle,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: plan == null
          ? const Center(child: CircularProgressIndicator(color: _mint))
          : plan.blocked != null
              ? _buildBlocked(t, plan)
              : _buildPreview(t, plan),
    );
  }

  Widget _buildBlocked(AppLocalizations t, MonthClosePlan plan) {
    final waiting = plan.blocked == MonthCloseBlock.inProgress;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              waiting ? Icons.event_available : Icons.error_outline,
              color: waiting ? _mint : _red,
              size: 64,
            ),
            const SizedBox(height: 16),
            if (waiting) ...[
              Text(
                _label(plan.month),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
            ],
            Text(
              _blockText(t, plan.blocked!, plan.detail),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 15),
            ),
            if (!waiting) ...[
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _load,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _mint,
                  foregroundColor: _bg,
                ),
                child: Text(t.commonRetry),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPreview(AppLocalizations t, MonthClosePlan plan) {
    final format = AppSettingsService().formatCurrency;
    final error = _error;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            t.monthCloseIntro(_label(plan.month), _label(plan.next)),
            style: const TextStyle(color: _muted, fontSize: 14, height: 1.4),
          ),
          const SizedBox(height: 16),
          _panel(_label(plan.month), [
            _line(t.monthCloseIncome, format(plan.income)),
            _line(t.monthCloseFixed, format(plan.fixed)),
            _line(t.monthCloseVariable, format(plan.variable)),
            _line(t.monthCloseSavings, format(plan.computedSavings)),
            _line(t.monthCloseLoans, format(plan.loans)),
          ]),
          const SizedBox(height: 12),
          _field(t.monthCloseAssets, _assets),
          const SizedBox(height: 12),
          _field(t.monthClosePortfolio, _portfolio),
          const SizedBox(height: 4),
          SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            value: _correctSavings,
            activeThumbColor: _mint,
            onChanged: _isProcessing
                ? null
                : (value) => setState(() => _correctSavings = value),
            title: Text(
              t.monthCloseCorrectSavings,
              style: const TextStyle(color: Colors.white, fontSize: 15),
            ),
            subtitle: Text(
              t.monthCloseCorrectSavingsHint,
              style: const TextStyle(color: _muted, fontSize: 12),
            ),
          ),
          if (_correctSavings) ...[
            const SizedBox(height: 8),
            _field(t.monthCloseSavings, _savings),
          ],
          const SizedBox(height: 16),
          _panel(_label(plan.next), [
            _line(t.monthCloseIncome, format(plan.nextIncome)),
            _line(
              t.monthCloseBudgetRow,
              plan.budgetIndex == null
                  ? t.monthCloseBudgetExists
                  : t.monthCloseBudgetCopied,
            ),
          ]),
          const SizedBox(height: 12),
          _panel(t.monthCloseLog, [
            _line(t.monthCloseLogDeleted, '${plan.deletedEntries}'),
            _line(t.monthCloseLogKept, '${plan.keptEntries.length}'),
          ]),
          if (plan.undatedEntries > 0)
            _warning(t.monthCloseUndated(plan.undatedEntries)),
          if (plan.olderEntries > 0)
            _warning(t.monthCloseOlder(plan.olderEntries)),
          if (error != null) ...[
            const SizedBox(height: 12),
            Text(error, style: const TextStyle(color: _red)),
          ],
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _isProcessing ? null : _close,
            style: ElevatedButton.styleFrom(
              backgroundColor: _mint,
              foregroundColor: _bg,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: _isProcessing
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    t.monthCloseAction(_label(plan.month)),
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold),
                  ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _panel(String title, List<Widget> lines) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: _mint,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            ...lines,
          ],
        ),
      );

  Widget _line(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(
              child: Text(label, style: const TextStyle(color: Colors.white70)),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );

  Widget _warning(String text) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.warning_amber, color: _amber, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(text, style: const TextStyle(color: _amber)),
            ),
          ],
        ),
      );

  Widget _field(String label, TextEditingController controller) => TextField(
        controller: controller,
        enabled: !_isProcessing,
        keyboardType:
            const TextInputType.numberWithOptions(decimal: true, signed: true),
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: _muted),
          suffixText: AppSettingsService().currency.symbol,
          suffixStyle: const TextStyle(color: _muted),
          filled: true,
          fillColor: _card,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
      );
}
