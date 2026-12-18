import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/asset.dart';
import '../models/loan.dart';
import '../providers/finance_data_provider.dart';
import '../services/app_settings_service.dart';
import '../services/domain/assets_service.dart' show kAssetCapacity;
import '../services/finance_repository.dart';
import '../utils/amount_input.dart';
import '../widgets/holding_card.dart';
import '../widgets/settings_button.dart';

/// What the user owns (a flat, a car). Net worth counts each asset's value
/// minus the loan linked to it. Modelled on the Portfolio page, without a
/// ledger.
class AssetsPage extends StatefulWidget {
  const AssetsPage({super.key});

  @override
  State<AssetsPage> createState() => _AssetsPageState();
}

class _AssetsPageState extends State<AssetsPage> {
  final FinanceRepository _repo = FinanceRepository();
  bool _loading = true;
  bool _failed = false;

  static const _bg = Color(0xFF14161F);
  static const _card = Color(0xFF1E2432);
  static const _accent = Color(0xFFB084CC);
  static const _red = Color(0xFFFF6B6B);
  static const _green = Color(0xFF4ECDC4);
  static const _muted = Color(0xFF9CA3AF);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load({bool force = false}) async {
    final provider = context.read<FinanceDataProvider>();
    setState(() {
      _loading = true;
      _failed = false;
    });
    await Future.wait([
      provider.loadAssets(forceRefresh: force),
      provider.loadLoans(forceRefresh: force),
    ]);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _failed = provider.assets == null;
    });
  }

  String _money(double value) => AppSettingsService().formatCurrency(value);

  /// Writes through the repository, then reloads what the sheet derives.
  Future<void> _write(Future<bool> Function() action) async {
    final provider = context.read<FinanceDataProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final t = AppLocalizations.of(context);
    setState(() => _loading = true);
    var ok = false;
    try {
      ok = await action();
    } catch (e) {
      debugPrint('AssetsPage: $e');
    }
    await provider.invalidateAssets();
    await _load();
    if (!ok) {
      messenger.showSnackBar(SnackBar(
        content: Text(t.assetsSaveFailed),
        backgroundColor: _red,
      ));
    }
  }

  Future<void> _edit([Asset? asset]) async {
    final provider = context.read<FinanceDataProvider>();
    final t = AppLocalizations.of(context);
    if (asset == null && (provider.assets?.length ?? 0) >= kAssetCapacity) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(t.assetsFull),
        backgroundColor: _red,
      ));
      return;
    }
    final form = await showDialog<Asset>(
      context: context,
      builder: (_) => _AssetDialog(asset: asset, loans: provider.loans ?? []),
    );
    if (form == null || !mounted) return;
    await _write(() =>
        asset == null ? _repo.addAsset(form) : _repo.updateAsset(asset, form));
  }

  Future<void> _delete(Asset asset) async {
    final t = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _card,
        title: Text(t.assetsDeleteTitle,
            style: const TextStyle(color: Colors.white)),
        content: Text(asset.name, style: const TextStyle(color: _muted)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(t.commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(t.commonDelete, style: const TextStyle(color: _red)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _write(() => _repo.deleteAsset(asset));
  }

  void _showActions(Asset asset) {
    final t = AppLocalizations.of(context);
    showHoldingActionsSheet(
      context,
      accent: _accent,
      title: asset.name,
      headline: _money(asset.potential),
      actions: [
        HoldingAction(
          icon: Icons.edit,
          color: Colors.white70,
          label: t.commonEdit,
          subtitle: t.assetsEditHint,
          onTap: () => _edit(asset),
        ),
        HoldingAction(
          icon: Icons.delete_outline,
          color: _red,
          label: t.commonDelete,
          subtitle: t.assetsDeleteHint,
          onTap: () => _delete(asset),
        ),
      ],
    );
  }

  void _showPotentialInfo() {
    final t = AppLocalizations.of(context);
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _card,
        title: Text(t.assetsPotentialInfoTitle,
            style: const TextStyle(color: Colors.white)),
        content: Text('${t.assetsPotentialInfo}\n\n${t.assetsNetWorthNote}',
            style: const TextStyle(color: _muted)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(t.commonCancel),
          ),
        ],
      ),
    );
  }

  Widget _line(String label, String value, {Color color = Colors.white}) =>
      Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Row(
          children: [
            Expanded(
              child: Text(label,
                  style: const TextStyle(color: _muted, fontSize: 12)),
            ),
            Text(value,
                style: TextStyle(
                    color: color, fontSize: 13, fontWeight: FontWeight.w500)),
          ],
        ),
      );

  Widget _assetCard(Asset asset, List<Loan> loans) {
    final t = AppLocalizations.of(context);
    Loan? loan;
    for (final l in loans) {
      if (l.name == asset.linkedLoan) loan = l;
    }
    // The profit counts the interest paid on the linked loan; say so when
    // the loan has none entered.
    final exclInterest = loan != null && (loan.interestPaid ?? 0) <= 0;
    return HoldingCard(
      accent: _accent,
      title: asset.name,
      headlineLabel: t.assetsPotential,
      headline: _money(asset.potential),
      onTap: () => _showActions(asset),
      details: [
        const SizedBox(height: 8),
        _line(t.assetsValueNow, _money(asset.valueNow)),
        if (asset.hasLoan)
          _line(t.assetsLoanOutstanding, '-${_money(asset.loanOutstanding)}',
              color: _red),
        if (asset.sellingCostPercent > 0)
          _line(t.assetsSellingCosts, '-${_money(asset.sellingCosts)}'),
        if (asset.paid > 0)
          _line(
            exclInterest ? t.assetsProfitExclInterest : t.assetsProfit,
            _money(asset.profit),
            color: asset.profit >= 0 ? _green : _red,
          ),
      ],
    );
  }

  Widget _summary(List<Asset> assets) {
    final t = AppLocalizations.of(context);
    final value = assets.fold<double>(0, (s, a) => s + a.valueNow);
    final loans = assets.fold<double>(0, (s, a) => s + a.loanOutstanding);
    final potential = assets.fold<double>(0, (s, a) => s + a.potential);
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _accent.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(t.assetsTotalPotential,
                  style: const TextStyle(color: _muted, fontSize: 13)),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.info_outline, color: _muted, size: 18),
                onPressed: _showPotentialInfo,
              ),
            ],
          ),
          Text(_money(potential),
              style: const TextStyle(
                  color: _accent, fontSize: 28, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          _line(t.assetsTotalValue, _money(value)),
          _line(t.assetsLoansLinked, '-${_money(loans)}', color: _red),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final provider = context.watch<FinanceDataProvider>();
    final assets = provider.assets ?? const <Asset>[];
    final loans = provider.loans ?? const <Loan>[];
    return ListenableBuilder(
      listenable: AppSettingsService(),
      builder: (context, _) => Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          backgroundColor: _card,
          elevation: 0,
          title: Text(t.navAssets,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w600)),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh, color: Colors.white),
              onPressed: () => _load(force: true),
            ),
            const SettingsButton(),
          ],
        ),
        floatingActionButton: _failed
            ? null
            : FloatingActionButton(
                onPressed: _loading ? null : () => _edit(),
                tooltip: t.assetsAdd,
                child: const Icon(Icons.add),
              ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _failed
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(t.assetsLoadError,
                            style: const TextStyle(color: Colors.white)),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: () => _load(force: true),
                          child: Text(t.commonRetry),
                        ),
                      ],
                    ),
                  )
                : assets.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(t.assetsEmpty,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: _muted)),
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                        children: [
                          _summary(assets),
                          for (final asset in assets) _assetCard(asset, loans),
                        ],
                      ),
      ),
    );
  }
}

class _AssetDialog extends StatefulWidget {
  final Asset? asset;
  final List<Loan> loans;
  const _AssetDialog({this.asset, required this.loans});

  @override
  State<_AssetDialog> createState() => _AssetDialogState();
}

class _AssetDialogState extends State<_AssetDialog> {
  late final TextEditingController _name;
  late final TextEditingController _paid;
  late final TextEditingController _value;
  late final TextEditingController _costs;
  late final TextEditingController _selling;
  String? _loan;

  static const _card = Color(0xFF1E2432);
  static const _field = Color(0xFF2A3142);
  static const _muted = Color(0xFF9CA3AF);

  @override
  void initState() {
    super.initState();
    final asset = widget.asset;
    final settings = AppSettingsService();
    String money(double? v) =>
        v == null ? '' : settings.convertFromEur(v).toStringAsFixed(2);
    _name = TextEditingController(text: asset?.name ?? '');
    _paid = TextEditingController(text: money(asset?.paid));
    _value = TextEditingController(text: money(asset?.valueNow));
    _costs = TextEditingController(text: money(asset?.purchaseCosts));
    _selling = TextEditingController(
        text: (asset?.sellingCostPercent ?? 0) > 0
            ? '${asset!.sellingCostPercent}'
            : '');
    _loan = asset?.linkedLoan;
  }

  @override
  void dispose() {
    _name.dispose();
    _paid.dispose();
    _value.dispose();
    _costs.dispose();
    _selling.dispose();
    super.dispose();
  }

  InputDecoration _decoration(String label) => InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: _muted),
        filled: true,
        fillColor: _field,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      );

  Widget _amount(TextEditingController c, String label,
          {bool autofocus = false}) =>
      Padding(
        padding: const EdgeInsets.only(top: 12),
        child: TextField(
          controller: c,
          autofocus: autofocus,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: const TextStyle(color: Colors.white),
          decoration: _decoration(label),
        ),
      );

  void _submit() {
    final name = _name.text.trim();
    final settings = AppSettingsService();
    final value = parseAmount(_value.text);
    if (name.isEmpty || value == null || value < 0) return;
    double? eur(TextEditingController c) {
      final v = parseAmount(c.text);
      return v == null ? null : settings.convertToEur(v);
    }

    final selling = parseAmount(_selling.text) ?? 0;
    Navigator.pop(
      context,
      Asset.input(
        name: name,
        paid: eur(_paid) ?? 0,
        valueNow: settings.convertToEur(value),
        purchaseCosts: eur(_costs),
        sellingCostPercent: selling.clamp(0, 100).toDouble(),
        linkedLoan: _loan,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    // A link to a loan that no longer exists stays selectable.
    final names = {
      for (final loan in widget.loans) loan.name,
      if (_loan != null) _loan!,
    };
    return AlertDialog(
      backgroundColor: _card,
      title: Text(widget.asset == null ? t.assetsAdd : t.assetsEditTitle,
          style: const TextStyle(color: Colors.white)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _name,
              autofocus: widget.asset == null,
              style: const TextStyle(color: Colors.white),
              decoration: _decoration(t.commonName),
            ),
            _amount(_paid, t.assetsPaid),
            _amount(_value, t.assetsValueNow),
            _amount(_costs, t.assetsPurchaseCosts),
            _amount(_selling, t.assetsSellingCost),
            const SizedBox(height: 12),
            DropdownButtonFormField<String?>(
              initialValue: _loan,
              dropdownColor: _field,
              style: const TextStyle(color: Colors.white),
              decoration: _decoration(t.assetsLinkedLoan),
              items: [
                DropdownMenuItem<String?>(
                    value: null, child: Text(t.assetsNoLoan)),
                for (final name in names)
                  DropdownMenuItem<String?>(value: name, child: Text(name)),
              ],
              onChanged: (v) => setState(() => _loan = v),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(t.commonCancel),
        ),
        TextButton(onPressed: _submit, child: Text(t.commonSave)),
      ],
    );
  }
}
