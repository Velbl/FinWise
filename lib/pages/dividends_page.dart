import 'dart:convert';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/app_localizations.dart';
import '../services/domain/sheet_values.dart';
import '../services/google_drive_service.dart';
import '../services/tax/ibkr_dividends.dart';
import '../services/tax/nbs_rates.dart';
import '../services/tax/ppopo_xml.dart';
import '../services/tax/serbian_calendar.dart';
import '../utils/csv_files.dart';
import '../widgets/tax_profile_dialog.dart';

/// Dividends of IBKR statements and a PP OPO return for each.
class DividendsPage extends StatefulWidget {
  const DividendsPage({super.key});

  @override
  State<DividendsPage> createState() => _DividendsPageState();
}

class _DividendsPageState extends State<DividendsPage> {
  static const _bg = Color(0xFF14161F);
  static const _card = Color(0xFF1E2432);
  static const _mint = Color(0xFF4ECDC4);
  static const _red = Color(0xFFFF6B6B);
  static const _amber = Color(0xFFFFB84D);
  static const _muted = Color(0xFF9CA3AF);

  final _rates = NbsRates();
  final _money = NumberFormat('#,##0.00');
  DividendStatement? _statement;
  List<DividendTax> _dividends = const [];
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
    DividendStatement? statement;
    final dividends = <DividendTax>[];
    try {
      statement = parseIbkrDividends([
        for (final file in files)
          utf8.decode(await file.readAsBytes(), allowMalformed: true),
      ]);
      if (!statement.recognized) {
        error = t.dividendsNotRecognized;
      } else {
        for (final payment in statement.payments) {
          dividends.add(await convertDividend(payment, _rates));
        }
      }
    } on RateUnavailableException catch (e) {
      error = t.taxRateMissing(e.currency, dateOut(e.date));
    } catch (e) {
      debugPrint('DividendsPage: reading failed: ${e.runtimeType}');
      error = statement == null ? t.dividendsNotRecognized : t.taxRatesFailed;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
      _statement = error == null ? statement : null;
      _dividends = dividends;
    });
  }

  Future<void> _export(List<DividendTax> dividends) async {
    final t = AppLocalizations.of(context);
    final profile = await askTaxProfile(context);
    if (profile == null || !mounted) return;
    setState(() => _busy = true);
    var done = 0;
    try {
      for (final dividend in dividends) {
        final xml = buildPpopoXml(
            dividend: dividend, profile: profile, today: DateTime.now());
        final id = await GoogleDriveService().uploadFile(
          fileBytes: Uint8List.fromList(utf8.encode(xml)),
          fileName: ppopoFileName(dividend.payment),
          mimeType: 'application/xml',
          folder: GoogleDriveService.taxFolder,
        );
        if (id == null) break;
        done++;
      }
    } catch (e) {
      debugPrint('DividendsPage: upload failed: ${e.runtimeType}');
    }
    if (!mounted) return;
    setState(() => _busy = false);
    final complete = done == dividends.length;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(complete
          ? t.dividendsSaved(done, GoogleDriveService.taxFolder)
          : t.dividendsSavedPart(done, dividends.length)),
      backgroundColor: complete ? _mint : _red,
    ));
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
        title: Text(t.dividendsTitle,
            style: const TextStyle(color: Colors.white, fontSize: 20)),
      ),
      body: _busy
          ? const Center(child: CircularProgressIndicator(color: _mint))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(t.dividendsDisclaimer,
                    style: const TextStyle(color: _amber)),
                const SizedBox(height: 12),
                Text(t.dividendsIntro, style: const TextStyle(color: _muted)),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _pick,
                  icon: const Icon(Icons.upload_file, color: _mint),
                  label: Text(t.ibkrPick, style: const TextStyle(color: _mint)),
                ),
                if (_error != null) _note(_error!, _red),
                if (statement != null) ..._result(t, statement),
              ],
            ),
    );
  }

  List<Widget> _result(AppLocalizations t, DividendStatement statement) {
    final total = _dividends.fold<double>(0, (sum, d) => sum + d.due);
    return [
      if (statement.unreadable.isNotEmpty)
        _note(
            [t.dividendsUnreadable, ...statement.unreadable].join('\n'), _red),
      if (statement.uncredited.isNotEmpty)
        _note([t.dividendsUncredited, ...statement.uncredited].join('\n'),
            _amber),
      const SizedBox(height: 12),
      if (_dividends.isEmpty)
        Text(t.dividendsNone, style: const TextStyle(color: _muted))
      else ...[
        for (final dividend in _dividends) _dividend(t, dividend),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            '${t.dividendsDueTotal}: ${_money.format(total)} RSD',
            style: const TextStyle(color: Colors.white),
          ),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
              backgroundColor: _mint, foregroundColor: _bg),
          onPressed: () => _export(_dividends),
          child: Text(t.dividendsXmlAll(_dividends.length)),
        ),
      ],
    ];
  }

  Widget _dividend(AppLocalizations t, DividendTax dividend) {
    final payment = dividend.payment;
    final deadline = dateOut(payment.dueDate);
    final late = filingType(DateTime.now(), payment.dueDate) == '3';
    String amount(double value) =>
        '${_money.format(value)} ${payment.currency}';
    return Card(
      color: _card,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${payment.symbol}  ·  ${dateOut(payment.date)}',
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.bold),
            ),
            Text(
              [
                amount(payment.gross),
                if (payment.withheld > 0)
                  t.dividendsForeign(amount(payment.withheld)),
              ].join('  ·  '),
              style: const TextStyle(color: _muted, fontSize: 12),
            ),
            Text(
              t.dividendsDue(_money.format(dividend.due)),
              style: const TextStyle(color: Colors.white),
            ),
            Text(
              late ? t.dividendsLate(deadline) : t.taxDeadline(deadline),
              style: TextStyle(color: late ? _red : _muted, fontSize: 12),
            ),
            if (dividend.estimated)
              _note(t.dividendsEstimated(payment.currency), _amber),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => _export([dividend]),
                child:
                    Text(t.dividendsXml, style: const TextStyle(color: _mint)),
              ),
            ),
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
