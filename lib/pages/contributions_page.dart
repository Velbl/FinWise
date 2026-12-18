import 'package:flutter/material.dart';
import '../utils/month_date.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../providers/finance_data_provider.dart';
import '../services/app_settings_service.dart';
import '../services/domain/ledger.dart';
import '../services/finance_repository.dart';
import 'ibkr_import_page.dart';
import 'tax_report_page.dart';

/// The Contributions ledger: every purchase and sale, with the profit of each
/// sale.
class ContributionsPage extends StatefulWidget {
  const ContributionsPage({super.key});

  @override
  State<ContributionsPage> createState() => _ContributionsPageState();
}

class _ContributionsPageState extends State<ContributionsPage> {
  static const _bg = Color(0xFF14161F);
  static const _card = Color(0xFF1E2432);
  static const _mint = Color(0xFF4ECDC4);
  static const _red = Color(0xFFFF6B6B);
  static const _amber = Color(0xFFFFB84D);
  static const _muted = Color(0xFF9CA3AF);

  List<LedgerTrade>? _trades;
  Map<LedgerTrade, SaleMatch> _sales = const {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final repository = FinanceRepository();
    // Brings older sheets the SELL highlight; a failure doesn't block reading.
    final repaired = await repository.repairContributionsTable() &&
        await repository.sortLedger();
    final trades = await repository.fetchLedger();
    if (!mounted) return;
    // The repair restores deleted rows and sorts the ledger, which changes
    // Units and Invested, so Portfolio and Net Worth are read again.
    context.read<FinanceDataProvider>().invalidatePortfolio();
    if (!repaired) {
      final t = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
            t.ledgerRepairFailed(repository.contributionsRepairError ?? '')),
        backgroundColor: _amber,
        duration: const Duration(seconds: 10),
      ));
    }
    setState(() {
      _loading = false;
      _trades = trades == null
          ? null
          : (List.of(trades)..sort((a, b) => b.date.compareTo(a.date)));
      _sales = Map.identity()
        ..addEntries([
          for (final match in matchSales(trades ?? const []))
            MapEntry(match.sale, match),
        ]);
    });
  }

  Future<void> _openImport() async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const IbkrImportPage()),
    );
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _card,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          t.ledgerTitle,
          style: const TextStyle(color: Colors.white, fontSize: 20),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.upload_file, color: Colors.white),
            tooltip: t.ibkrTitle,
            onPressed: _openImport,
          ),
          IconButton(
            icon: const Icon(Icons.request_quote, color: Colors.white),
            tooltip: t.taxTitle,
            onPressed: () => Navigator.push<void>(
              context,
              MaterialPageRoute(builder: (_) => const TaxReportPage()),
            ),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _mint))
          : ListenableBuilder(
              listenable: AppSettingsService(),
              builder: (context, _) => _buildBody(t),
            ),
    );
  }

  Widget _buildBody(AppLocalizations t) {
    final trades = _trades;
    if (trades == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(t.ledgerFailed, style: const TextStyle(color: _red)),
            TextButton(onPressed: _load, child: Text(t.commonRetry)),
          ],
        ),
      );
    }
    if (trades.isEmpty) {
      return Center(
        child: Text(t.ledgerEmpty, style: const TextStyle(color: _muted)),
      );
    }
    return RefreshIndicator(
      color: _mint,
      backgroundColor: _card,
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: trades.length + 1,
        itemBuilder: (context, index) =>
            index == 0 ? _buildSummary(t) : _buildTrade(t, trades[index - 1]),
      ),
    );
  }

  Widget _buildSummary(AppLocalizations t) {
    final year = DateTime.now().year;
    double total(Iterable<SaleMatch> sales) =>
        sales.fold(0, (sum, sale) => sum + (sale.profit ?? 0));
    final all = total(_sales.values);
    final thisYear =
        total(_sales.values.where((sale) => sale.sale.date.year == year));
    final commissions = (_trades ?? const <LedgerTrade>[])
        .fold<double>(0, (sum, trade) => sum + trade.commission);
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: _figure(t.ledgerProfitYear('$year'), thisYear)),
              Expanded(child: _figure(t.ledgerProfitAll, all)),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            t.ledgerCommissionsTotal(
                AppSettingsService().formatCurrency(commissions)),
            style: const TextStyle(color: _muted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _figure(String label, double value) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: _muted, fontSize: 12)),
          const SizedBox(height: 4),
          Text(
            AppSettingsService().formatCurrency(value),
            style: TextStyle(
              color: value < 0 ? _red : _mint,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      );

  Widget _buildTrade(AppLocalizations t, LedgerTrade trade) {
    final format = AppSettingsService().formatCurrency;
    final color = trade.isSale ? _red : _mint;
    final details = [
      DateFormat.yMMMd(dateLocale(t.localeName)).format(trade.date),
      if (trade.units != 0) '${_units(trade.units.abs())} × ${_price(trade)}',
      if (trade.commission.abs() >= 0.005)
        t.ledgerCommission(format(trade.commission)),
    ];
    return Card(
      color: _card,
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            trade.isSale ? 'SELL' : 'BUY',
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(trade.holding, style: const TextStyle(color: Colors.white)),
        subtitle: Text(
          details.join('  ·  '),
          style: const TextStyle(color: _muted, fontSize: 12),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              format(trade.amount.abs()),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (trade.isSale) _profit(t, trade),
          ],
        ),
      ),
    );
  }

  Widget _profit(AppLocalizations t, LedgerTrade sale) {
    final profit = _sales[sale]?.profit;
    if (profit == null) {
      return Tooltip(
        message: t.ledgerNoPurchaseHint,
        child: Text(
          t.ledgerNoPurchase,
          style: const TextStyle(color: _amber, fontSize: 12),
        ),
      );
    }
    final text = AppSettingsService().formatCurrency(profit);
    return Text(
      profit > 0 ? '+$text' : text,
      style: TextStyle(color: profit < 0 ? _red : _mint, fontSize: 12),
    );
  }

  String _units(double units) => NumberFormat('0.######').format(units);

  String _price(LedgerTrade trade) => trade.hasOriginal
      ? '${trade.originalPrice.toStringAsFixed(2)} ${trade.currency}'
      : AppSettingsService().formatCurrency(trade.price);
}
