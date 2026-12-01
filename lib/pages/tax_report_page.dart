import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/app_localizations.dart';
import '../services/domain/sheet_values.dart';
import '../services/finance_repository.dart';
import '../services/google_drive_service.dart';
import '../services/tax/capital_gains.dart';
import '../services/tax/gains_excel.dart';
import '../services/tax/ibkr_import.dart';
import '../services/tax/nbs_rates.dart';
import '../services/tax/ppdg3r_xml.dart';
import '../services/tax/tax_profile.dart';

/// Capital gains of a half-year and the PPDG-3R documents for it.
class TaxReportPage extends StatefulWidget {
  const TaxReportPage({super.key});

  @override
  State<TaxReportPage> createState() => _TaxReportPageState();
}

class _TaxReportPageState extends State<TaxReportPage> {
  static const _bg = Color(0xFF14161F);
  static const _card = Color(0xFF1E2432);
  static const _mint = Color(0xFF4ECDC4);
  static const _red = Color(0xFFFF6B6B);
  static const _amber = Color(0xFFFFB84D);
  static const _muted = Color(0xFF9CA3AF);

  final _rates = NbsRates();
  final _money = NumberFormat('#,##0.00');
  HalfYear _period = HalfYear.lastFinished(DateTime.now());
  GainsReport? _report;
  bool _busy = false;
  String? _error;

  Future<void> _calculate() async {
    final t = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
      _report = null;
    });
    String? error;
    GainsReport? report;
    try {
      final ledger = await FinanceRepository().fetchLedger();
      final portfolio = await FinanceRepository().fetchPortfolioInvestments();
      if (ledger == null || portfolio == null) {
        error = t.ledgerFailed;
      } else {
        report = await buildGainsReport(
          ledger: ledger,
          period: _period,
          rates: _rates,
          symbols: {
            for (final holding in portfolio.investments)
              if (holding.hasTicker)
                holding.name.toLowerCase(): bareTicker(holding.ticker!),
          },
        );
      }
    } on RateUnavailableException catch (e) {
      error = t.taxRateMissing(e.currency, dateOut(e.date));
    } catch (e) {
      debugPrint('TaxReportPage: calculation failed: $e');
      error = t.taxRatesFailed;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
      _report = report;
    });
  }

  Future<void> _exportXml(GainsReport report) async {
    final t = AppLocalizations.of(context);
    final store = TaxProfileStore();
    final current = await store.load();
    if (!mounted) return;
    final profile = await showDialog<TaxProfile>(
      context: context,
      builder: (_) => _ProfileDialog(initial: current),
    );
    if (profile == null || !mounted) return;
    try {
      await store.save(profile);
    } catch (e) {
      // Without secure storage the data has to be typed next time.
      debugPrint('TaxReportPage: profile not saved: ${e.runtimeType}');
    }
    await _upload(
      t,
      utf8.encode(buildPpdg3rXml(
          report: report, profile: profile, today: DateTime.now())),
      ppdg3rFileName(report.period),
      'application/xml',
    );
  }

  Future<void> _exportExcel(GainsReport report) => _upload(
        AppLocalizations.of(context),
        buildGainsExcel(report),
        ppdg3rFileName(report.period).replaceAll('.xml', '.xlsx'),
        GoogleDriveService.excelMimeType,
      );

  Future<void> _upload(
    AppLocalizations t,
    List<int> bytes,
    String fileName,
    String mimeType,
  ) async {
    setState(() => _busy = true);
    var saved = false;
    try {
      saved = await GoogleDriveService().uploadFile(
            fileBytes: Uint8List.fromList(bytes),
            fileName: fileName,
            mimeType: mimeType,
            folder: GoogleDriveService.taxFolder,
          ) !=
          null;
    } catch (e) {
      debugPrint('TaxReportPage: upload failed: ${e.runtimeType}');
    }
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(saved
          ? t.taxSaved(fileName, GoogleDriveService.taxFolder)
          : t.taxSaveFailed),
      backgroundColor: saved ? _mint : _red,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final now = DateTime.now();
    final report = _report;
    final running = !now.isAfter(_period.end);
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _card,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(t.taxTitle,
            style: const TextStyle(color: Colors.white, fontSize: 20)),
      ),
      body: _busy
          ? const Center(child: CircularProgressIndicator(color: _mint))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(t.taxDisclaimer, style: const TextStyle(color: _amber)),
                const SizedBox(height: 12),
                DropdownButton<HalfYear>(
                  value: _period,
                  isExpanded: true,
                  dropdownColor: _card,
                  style: const TextStyle(color: Colors.white),
                  items: [
                    for (var year = now.year; year > now.year - 6; year--)
                      for (final half in const [2, 1])
                        if (year < now.year || half == 1 || now.month > 6)
                          DropdownMenuItem(
                            value: HalfYear(year, half),
                            child: Text('$year H$half'),
                          ),
                  ],
                  onChanged: (value) => setState(() {
                    _period = value!;
                    _report = null;
                    _error = null;
                  }),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  style: FilledButton.styleFrom(
                      backgroundColor: _mint, foregroundColor: _bg),
                  onPressed: _calculate,
                  child: Text(t.taxCalculate),
                ),
                if (_error != null) _note(_error!, _red),
                if (report != null) ..._result(t, report, running),
              ],
            ),
    );
  }

  List<Widget> _result(AppLocalizations t, GainsReport report, bool running) {
    final canFile = report.canFile && !running;
    return [
      for (final problem in report.problems)
        _note(
          problem.dates.isEmpty
              ? t.taxNoPurchase(
                  problem.sale, problem.missingUnits.toStringAsFixed(4))
              : t.taxNoOriginal(problem.sale, problem.dates.join(', ')),
          _red,
        ),
      if (report.problems.isNotEmpty) _note(t.taxProblems, _red),
      if (report.excluded.isNotEmpty)
        _note('${t.taxExcluded}\n${report.excluded.join('\n')}', _amber),
      if (running) _note(t.taxRunning, _amber),
      const SizedBox(height: 12),
      if (report.entries.isEmpty)
        Text(t.taxNoSales, style: const TextStyle(color: _muted))
      else ...[
        for (final entry in report.entries)
          Card(
            color: _card,
            child: ListTile(
              title: Text(
                '${entry.symbol} × ${entry.units.toStringAsFixed(2)}',
                style: const TextStyle(color: Colors.white),
              ),
              subtitle: Text(
                '${dateOut(entry.purchaseDate)} → '
                '${dateOut(entry.saleDate)}'
                '${entry.exempt ? '  ·  ${t.taxExempt}' : ''}',
                style: const TextStyle(color: _muted, fontSize: 12),
              ),
              trailing: Text(
                '${_money.format(entry.gain)} RSD',
                style: TextStyle(color: entry.gain < 0 ? _red : _mint),
              ),
            ),
          ),
        _total(t.taxGain, report.totalGain),
        _total(t.taxLoss, report.totalLoss),
        _total(t.taxBase, report.base),
        _total(t.taxDue, report.tax),
        _note(t.taxDeadline(dateOut(report.period.dueDate)), _muted),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: canFile ? () => _exportXml(report) : null,
          child: Text(t.taxXml),
        ),
        OutlinedButton(
          onPressed:
              report.problems.isEmpty ? () => _exportExcel(report) : null,
          child: Text(t.taxExcel),
        ),
      ],
    ];
  }

  Widget _total(String label, double value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(color: _muted)),
            Text('${_money.format(value)} RSD',
                style: const TextStyle(color: Colors.white)),
          ],
        ),
      );

  Widget _note(String text, Color color) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Text(text, style: TextStyle(color: color, fontSize: 12)),
      );
}

class _ProfileDialog extends StatefulWidget {
  final TaxProfile initial;
  const _ProfileDialog({required this.initial});

  @override
  State<_ProfileDialog> createState() => _ProfileDialogState();
}

class _ProfileDialogState extends State<_ProfileDialog> {
  late final _jmbg = TextEditingController(text: widget.initial.jmbg);
  late final _name = TextEditingController(text: widget.initial.name);
  late final _address = TextEditingController(text: widget.initial.address);
  late final _city =
      TextEditingController(text: widget.initial.municipalityCode);
  late final _phone = TextEditingController(text: widget.initial.phone);
  late final _email = TextEditingController(text: widget.initial.email);
  bool _incomplete = false;

  @override
  void dispose() {
    for (final field in [_jmbg, _name, _address, _city, _phone, _email]) {
      field.dispose();
    }
    super.dispose();
  }

  void _submit() {
    final profile = TaxProfile(
      jmbg: _jmbg.text.trim(),
      name: _name.text.trim(),
      address: _address.text.trim(),
      municipalityCode: _city.text.trim(),
      phone: _phone.text.trim(),
      email: _email.text.trim(),
    );
    if (!profile.isComplete) {
      setState(() => _incomplete = true);
      return;
    }
    Navigator.pop(context, profile);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    Widget field(TextEditingController controller, String label) => TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            labelText: label,
            labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
          ),
        );
    return AlertDialog(
      backgroundColor: const Color(0xFF1E2432),
      title: Text(t.taxProfile, style: const TextStyle(color: Colors.white)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              t.taxProfileNote(GoogleDriveService.taxFolder),
              style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 12),
            ),
            field(_jmbg, 'JMBG'),
            field(_name, t.taxName),
            field(_address, t.taxAddress),
            field(_city, t.taxCity),
            field(_phone, t.taxPhone),
            field(_email, 'Email'),
            if (_incomplete)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  t.taxProfileIncomplete,
                  style:
                      const TextStyle(color: Color(0xFFFF6B6B), fontSize: 12),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(t.commonCancel),
        ),
        TextButton(onPressed: _submit, child: Text(t.taxXml)),
      ],
    );
  }
}
