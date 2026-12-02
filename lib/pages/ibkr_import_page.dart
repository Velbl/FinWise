import 'dart:convert';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../models/portfolio_data.dart';
import '../providers/finance_data_provider.dart';
import '../services/domain/ledger.dart';
import '../services/domain/sheet_values.dart';
import '../services/finance_repository.dart';
import '../services/tax/ibkr_csv.dart';
import '../services/tax/ibkr_import.dart';
import '../services/tax/nbs_rates.dart';
import '../utils/csv_files.dart';

/// Import trades from an IBKR Activity Statement: pick a file, review, write.
class IbkrImportPage extends StatefulWidget {
  const IbkrImportPage({super.key});

  @override
  State<IbkrImportPage> createState() => _IbkrImportPageState();
}

class _IbkrImportPageState extends State<IbkrImportPage> {
  static const _bg = Color(0xFF14161F);
  static const _card = Color(0xFF1E2432);
  static const _mint = Color(0xFF4ECDC4);
  static const _red = Color(0xFFFF6B6B);
  static const _amber = Color(0xFFFFB84D);
  static const _muted = Color(0xFF9CA3AF);

  IbkrStatement? _statement;
  List<LedgerTrade> _ledger = const [];
  Map<String, String> _tickers = const {};
  List<SymbolImport> _plan = const [];
  bool _busy = false;
  String? _error;

  Future<void> _pick() async {
    final t = AppLocalizations.of(context);
    final files = await openFiles(acceptedTypeGroups: const [csvFiles]);
    if (files.isEmpty || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
      _statement = null;
    });

    String? error;
    IbkrStatement? statement;
    try {
      final statements = [
        for (final file in files)
          parseIbkrCsv(
              utf8.decode(await file.readAsBytes(), allowMalformed: true)),
      ];
      final names = [for (final file in files) file.name];
      statement = mergeIbkrStatements(statements,
          names: files.length > 1 ? names : null);
      final ledger = await FinanceRepository().fetchLedger();
      final portfolio = await FinanceRepository().fetchPortfolioInvestments();
      final unrecognized = [
        for (var i = 0; i < statements.length; i++)
          if (!statements[i].recognized) names[i],
      ];
      if (unrecognized.isNotEmpty) {
        error = files.length == 1
            ? t.ibkrNotRecognized
            : t.ibkrNotRecognizedFiles(unrecognized.join(', '));
      } else if (ledger == null || portfolio == null) {
        error = t.ledgerFailed;
      } else {
        _ledger = ledger;
        _tickers = {
          for (final holding in portfolio.investments)
            holding.name: holding.ticker ?? '',
        };
        _plan =
            planImport(statement: statement, ledger: ledger, tickers: _tickers);
        for (final item in _plan) {
          // Never drop or duplicate existing rows without being asked to.
          if (_conflicts(item)) item.holding = null;
        }
      }
    } catch (e) {
      debugPrint('IbkrImportPage: reading failed: $e');
      error = t.ibkrNotRecognized;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
      _statement = error == null ? statement : null;
    });
  }

  /// Existing rows that weren't imported would count the same units twice.
  bool _conflicts(SymbolImport item) =>
      item.holding != null &&
      item.trades.isNotEmpty &&
      manualRows(_ledger, item.holding!) > 0;

  Future<void> _import() async {
    final t = AppLocalizations.of(context);
    final provider = context.read<FinanceDataProvider>();
    final repository = FinanceRepository();
    setState(() {
      _busy = true;
      _error = null;
    });

    String? error;
    try {
      final chosen = _plan
          .where((item) => item.holding != null && item.trades.isNotEmpty)
          .toList();
      // Rates first: nothing is written unless every trade converts.
      final trades = await convertTrades(chosen, NbsRates());
      final known = {for (final name in _tickers.keys) name.toLowerCase()};
      for (final item in chosen) {
        final name = item.holding!;
        if (!known.add(name.toLowerCase())) continue;
        final price = await repository.resolveTickerPrice(item.symbol);
        final created = await repository.addInvestment(PortfolioInvestment(
          name: name,
          balance: 0,
          ticker: price == null ? null : item.symbol,
        ));
        if (!created) error = t.ibkrHoldingFailed(name);
        if (error != null) break;
        // A retry must not create the holding again.
        _tickers = {..._tickers, name: price == null ? '' : item.symbol};
      }
      if (error == null) {
        final ok = await repository.importTrades(
          trades,
          replacedHoldings: {
            for (final item in chosen)
              if (item.replaceExisting) item.holding!,
          },
        );
        if (!ok) error = t.ibkrWriteFailed;
      }
    } on RateUnavailableException catch (e) {
      error = t.taxRateMissing(e.currency, dateOut(e.date));
    } catch (e) {
      debugPrint('IbkrImportPage: import failed: $e');
      error = t.taxRatesFailed;
    }
    provider.invalidatePortfolio();
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _busy = false;
        _error = error;
      });
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context, true);
    messenger.showSnackBar(
      SnackBar(content: Text(t.ibkrDone), backgroundColor: _mint),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final statement = _statement;
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _card,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(t.ibkrTitle,
            style: const TextStyle(color: Colors.white, fontSize: 20)),
      ),
      body: _busy
          ? const Center(child: CircularProgressIndicator(color: _mint))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(t.ibkrIntro, style: const TextStyle(color: _muted)),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _pick,
                  icon: const Icon(Icons.upload_file, color: _mint),
                  label: Text(t.ibkrPick, style: const TextStyle(color: _mint)),
                ),
                if (_error != null) _note(_error!, _red),
                if (statement != null) ..._review(t, statement),
              ],
            ),
    );
  }

  List<Widget> _review(AppLocalizations t, IbkrStatement statement) {
    final count = _plan
        .where((item) => item.holding != null)
        .fold<int>(0, (sum, item) => sum + item.trades.length);
    return [
      if (statement.hasCorporateActions) _note(t.ibkrCorporate, _amber),
      if (statement.skipped.isNotEmpty)
        _note(
          [
            t.ibkrSkipped,
            for (final row in statement.skipped) _skipped(t, row),
          ].join('\n'),
          _amber,
        ),
      const SizedBox(height: 12),
      for (final item in _plan) _symbol(t, item),
      const SizedBox(height: 12),
      Text(t.ibkrSavingsNote, style: const TextStyle(color: _muted)),
      const SizedBox(height: 12),
      FilledButton(
        style: FilledButton.styleFrom(
            backgroundColor: _mint, foregroundColor: _bg),
        onPressed: count == 0 ? null : _import,
        child: Text(t.ibkrImport(count)),
      ),
    ];
  }

  String _skipped(AppLocalizations t, SkippedRow row) {
    switch (row.reason) {
      case SkipReason.unsupported:
        return t.ibkrUnsupported(row.row);
      case SkipReason.unreadable:
        return t.ibkrUnreadable(row.row);
      case SkipReason.cancelled:
        return t.ibkrCancelled(row.row);
    }
  }

  Widget _symbol(AppLocalizations t, SymbolImport item) {
    // A holding of the same name (any case) is never offered as a new one.
    final exists = _tickers.keys
        .any((name) => name.toLowerCase() == item.symbol.toLowerCase());
    final options = [
      if (!exists) item.symbol,
      ..._tickers.keys,
    ];
    final holding = item.holding;
    final rows = holding == null ? 0 : manualRows(_ledger, holding);
    return Card(
      color: _card,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              item.symbol,
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.bold),
            ),
            Text(
              t.ibkrCounts(item.trades.length, item.duplicates),
              style: const TextStyle(color: _muted, fontSize: 12),
            ),
            if (item.trades.isNotEmpty)
              DropdownButton<String?>(
                value: holding,
                isExpanded: true,
                dropdownColor: _card,
                style: const TextStyle(color: Colors.white),
                items: [
                  DropdownMenuItem<String?>(child: Text(t.ibkrSkip)),
                  for (final name in options)
                    DropdownMenuItem<String?>(
                      value: name,
                      child: Text(_tickers.containsKey(name)
                          ? name
                          : t.ibkrNewHolding(name)),
                    ),
                ],
                onChanged: (value) => setState(() {
                  item.holding = value;
                  item.replaceExisting =
                      value != null && manualRows(_ledger, value) > 0;
                }),
              ),
            if (item.trades.isNotEmpty && rows > 0)
              _note(t.ibkrReplaceNote(rows, holding!), _amber),
          ],
        ),
      ),
    );
  }

  Widget _note(String text, Color color) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Text(text, style: TextStyle(color: color, fontSize: 12)),
      );
}
