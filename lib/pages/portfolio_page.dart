import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../providers/finance_data_provider.dart';
import '../models/portfolio_data.dart';
import '../models/analytics_data.dart';
import '../services/finance_repository.dart';
import '../l10n/app_localizations.dart';
import '../services/app_settings_service.dart';
import '../services/domain/ledger.dart';
import '../services/domain/sheet_values.dart' show parsePeriod;
import '../utils/amount_input.dart';
import '../widgets/settings_button.dart';
import 'compounding_page.dart';
import 'contributions_page.dart';
import 'segmented_domain_page.dart';

class PortfolioPage extends StatefulWidget {
  /// When true, renders without its own AppBar so it can sit inside a
  /// [SegmentedDomainPage] tab. The AppBar actions are dropped: Compounding
  /// is the sibling segment, refresh is covered globally; the add FAB stays.
  final bool embedded;

  const PortfolioPage({super.key, this.embedded = false});

  @override
  State<PortfolioPage> createState() => _PortfolioPageState();
}

class _PortfolioPageState extends State<PortfolioPage>
    implements SegmentActionHost {
  final FinanceRepository _sheetsService = FinanceRepository();
  PortfolioData? _portfolioData;
  double _investedThisMonth = 0.0;
  bool _isLoading = true;
  String? _errorMessage;
  TimePeriod _selectedPeriod = TimePeriod.sixMonths;
  int?
      _selectedChartIndex; // Track selected point on chart for hover interaction

  // Colors from the design system
  static const Color _portfolioColor =
      Color(0xFFB084CC); // Purple for portfolio
  static const Color _profitGreenColor =
      Color(0xFF4ECDC4); // Net worth green (matching Analytics)
  static const Color _lossRedColor =
      Color(0xFFFF6B6B); // Life expenses red (matching Analytics)
  static const Color _investedBlueColor =
      Color(0xFF4A9FFF); // Savings blue for invested line
  static const Color _backgroundColor = Color(0xFF14161F);
  static const Color _cardColor = Color(0xFF1E2432);

  @override
  void initState() {
    super.initState();
    _loadPortfolioData();
    // Load networth data and investment history for the trend chart
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<FinanceDataProvider>();
      provider.loadNetworthData();
      provider.loadInvestmentHistory();
    });
  }

  @override
  List<Widget> buildSegmentActions(BuildContext context) => [
        IconButton(
          icon: const Icon(Icons.receipt_long, color: Colors.white),
          tooltip: AppLocalizations.of(context).ledgerTitle,
          onPressed: _openLedger,
        ),
      ];

  Future<void> _openLedger() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => const ContributionsPage()),
    );
    // An import may have changed units and holdings.
    if (mounted) await _loadPortfolioData();
  }

  Future<void> _loadPortfolioData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final portfolioData = await _sheetsService.fetchPortfolioInvestments();
      final investedThisMonth =
          await _sheetsService.fetchContributionsThisMonth();

      if (portfolioData != null) {
        setState(() {
          _portfolioData = portfolioData;
          _investedThisMonth = investedThisMonth;
          _isLoading = false;
        });
      } else {
        setState(() {
          _portfolioData = PortfolioData(
            investments: [],
            summary: PortfolioSummary(
              totalInvested: 0.0,
              totalBalance: 0.0,
              profitPercent: 0.0,
            ),
          );
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error loading portfolio: $e';
        _isLoading = false;
      });
    }
  }

  String _formatCurrency(double number) {
    final settings = AppSettingsService();
    return settings.formatCurrency(number);
  }

  String _getCurrencySymbol() {
    final settings = AppSettingsService();
    return settings.currency.symbol;
  }

  /// Add a holding and record the position you already hold, precisely. With
  /// a ticker: validated symbol + (units & price | total & units) + optional
  /// commission seeds an opening ledger lot. Without a ticker (manual asset):
  /// current value + cost basis.
  void _showAddInvestmentDialog() {
    final nameCtrl = TextEditingController();
    final tickerCtrl = TextEditingController();
    final unitsCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final totalCtrl = TextEditingController();
    final commissionCtrl = TextEditingController();
    final valueCtrl = TextEditingController(); // manual: current value
    final costCtrl = TextEditingController(); // manual: cost basis
    var date = DateTime.now();
    var byUnitsPrice = true;
    var busy = false;
    String? error;

    double? parse(TextEditingController c) => parseAmount(c.text);
    String two(int n) => n.toString().padLeft(2, '0');

    InputDecoration deco(String label, {String? hint, String? prefix}) =>
        InputDecoration(
          labelText: label,
          hintText: hint,
          hintStyle: const TextStyle(color: Color(0xFF6B7280), fontSize: 12),
          labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
          prefixText: prefix,
          prefixStyle: const TextStyle(color: _portfolioColor),
          enabledBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: _portfolioColor)),
          focusedBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: _portfolioColor, width: 2)),
        );

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final sym = _getCurrencySymbol();
          final hasTicker = tickerCtrl.text.trim().isNotEmpty;

          Widget modeChip(String label, bool value) => InkWell(
                onTap: () => setDialogState(() => byUnitsPrice = value),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: byUnitsPrice == value
                        ? _portfolioColor.withValues(alpha: 0.2)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: byUnitsPrice == value
                            ? _portfolioColor
                            : _cardColor),
                  ),
                  child: Text(label,
                      style: TextStyle(
                          color: byUnitsPrice == value
                              ? _portfolioColor
                              : const Color(0xFF9CA3AF),
                          fontSize: 12)),
                ),
              );

          return AlertDialog(
            backgroundColor: _cardColor,
            title: const Text('Add Investment',
                style: TextStyle(color: Colors.white)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: nameCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: deco('Investment Name', hint: 'e.g., S&P 500'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: tickerCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration:
                        deco('Ticker (optional)', hint: 'e.g., NASDAQ:VOO'),
                    onChanged: (_) => setDialogState(() {}),
                  ),
                  const SizedBox(height: 12),
                  // Date row.
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: date,
                        firstDate: DateTime(2000),
                        lastDate: DateTime.now(),
                        builder: (context, child) => Theme(
                          data: Theme.of(context).copyWith(
                            colorScheme: const ColorScheme.dark(
                                primary: _portfolioColor, surface: _cardColor),
                          ),
                          child: child!,
                        ),
                      );
                      if (picked != null) setDialogState(() => date = picked);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today,
                              color: _portfolioColor, size: 16),
                          const SizedBox(width: 8),
                          Text(
                            'As of: ${date.year}-${two(date.month)}-${two(date.day)}',
                            style: const TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Text(
                    AppLocalizations.of(context).ledgerOpenMonthHint,
                    style:
                        const TextStyle(color: Color(0xFF9CA3AF), fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  if (hasTicker) ...[
                    Row(children: [
                      modeChip('Units & price', true),
                      const SizedBox(width: 8),
                      modeChip('Total & units', false),
                    ]),
                    const SizedBox(height: 8),
                    if (byUnitsPrice) ...[
                      TextField(
                        controller: unitsCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        style: const TextStyle(color: Colors.white),
                        decoration: deco('Units held'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: priceCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        style: const TextStyle(color: Colors.white),
                        decoration:
                            deco('Average price per unit', prefix: '$sym '),
                      ),
                    ] else ...[
                      TextField(
                        controller: totalCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        style: const TextStyle(color: Colors.white),
                        decoration: deco('Total cost (net)', prefix: '$sym '),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: unitsCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        style: const TextStyle(color: Colors.white),
                        decoration: deco('Units held'),
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextField(
                      controller: commissionCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      style: const TextStyle(color: Colors.white),
                      decoration:
                          deco('Commission / fees (optional)', prefix: '$sym '),
                    ),
                  ] else ...[
                    TextField(
                      controller: valueCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      style: const TextStyle(color: Colors.white),
                      decoration: deco('Current value', prefix: '$sym '),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: costCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      style: const TextStyle(color: Colors.white),
                      decoration: deco('Amount invested (cost basis)',
                          hint: 'defaults to current value', prefix: '$sym '),
                    ),
                  ],
                  if (error != null) ...[
                    const SizedBox(height: 12),
                    Text(error!,
                        style: const TextStyle(
                            color: Color(0xFFFF6B6B), fontSize: 12)),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: busy ? null : () => Navigator.pop(context),
                child: const Text('Cancel',
                    style: TextStyle(color: Color(0xFF9CA3AF))),
              ),
              TextButton(
                onPressed: busy
                    ? null
                    : () async {
                        final name = nameCtrl.text.trim();
                        final ticker = tickerCtrl.text.trim();
                        if (name.isEmpty) {
                          setDialogState(() => error = 'Enter a name.');
                          return;
                        }
                        setDialogState(() {
                          busy = true;
                          error = null;
                        });
                        final ok = await _createHolding(
                          name: name,
                          ticker: ticker,
                          date: date,
                          byUnitsPrice: byUnitsPrice,
                          units: parse(unitsCtrl),
                          price: parse(priceCtrl),
                          total: parse(totalCtrl),
                          commission: parse(commissionCtrl) ?? 0,
                          manualValue: parse(valueCtrl),
                          manualCost: parse(costCtrl),
                        );
                        if (ok == null) {
                          setDialogState(() {
                            busy = false;
                            error = ticker.isNotEmpty
                                ? 'Could not price "$ticker", or missing '
                                    'units/price. Check the entry.'
                                : 'Enter a current value.';
                          });
                          return;
                        }
                        if (!mounted) return;
                        Navigator.pop(context);
                      },
                child: busy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(_portfolioColor)),
                      )
                    : const Text('Add',
                        style: TextStyle(color: _portfolioColor)),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Creates the holding row + opening ledger lot. Returns null on validation
  /// failure (bad ticker / missing figures); true on success.
  Future<bool?> _createHolding({
    required String name,
    required String ticker,
    required DateTime date,
    required bool byUnitsPrice,
    double? units,
    double? price,
    double? total,
    required double commission,
    double? manualValue,
    double? manualCost,
  }) async {
    final settings = AppSettingsService();
    final messenger = ScaffoldMessenger.of(context);
    var recorded = true;

    if (ticker.isNotEmpty) {
      final livePrice = await _sheetsService.resolveTickerPrice(ticker);
      if (livePrice == null) return null;
      double? u;
      double? netDisplay;
      if (byUnitsPrice) {
        if (units != null && units > 0 && price != null && price > 0) {
          u = units;
          netDisplay = units * price;
        }
      } else {
        if (total != null && total > 0 && units != null && units > 0) {
          u = units;
          netDisplay = total;
        }
      }
      if (u == null || netDisplay == null) return null;

      final created = await _sheetsService.addInvestment(
          PortfolioInvestment(name: name, balance: 0, ticker: ticker));
      if (!created) return _addFailed(messenger);
      final netEur = settings.convertToEur(netDisplay);
      final commissionEur = settings.convertToEur(commission);
      recorded = await _sheetsService.appendLedgerEntry(LedgerTrade(
        holding: name,
        amount: netEur + commissionEur,
        units: u,
        price: netEur / u,
        commission: commissionEur,
        date: date,
        currency: settings.currency.code,
        originalPrice: netDisplay / u,
        originalCommission: commission,
      ));
    } else {
      if (manualValue == null || manualValue < 0) return null;
      final valueEur = settings.convertToEur(manualValue);
      final costEur = settings.convertToEur(manualCost ?? manualValue);
      final created = await _sheetsService
          .addInvestment(PortfolioInvestment(name: name, balance: valueEur));
      if (!created) return _addFailed(messenger);
      if (costEur > 0) {
        recorded = await _sheetsService.appendLedgerEntry(LedgerTrade(
          holding: name,
          amount: costEur,
          units: 0,
          date: date,
        ));
      }
    }

    if (mounted) {
      final provider = context.read<FinanceDataProvider>();
      provider.invalidatePortfolio();
      await _loadPortfolioData();
      if (!recorded) return _addFailed(messenger);
      messenger.showSnackBar(const SnackBar(
        content: Text('Investment added'),
        backgroundColor: _portfolioColor,
      ));
    }
    return true;
  }

  bool _addFailed(ScaffoldMessengerState messenger) {
    if (mounted) {
      messenger.showSnackBar(SnackBar(
        content: Text(AppLocalizations.of(context).ledgerAddFailed),
        backgroundColor: _lossRedColor,
      ));
    }
    return false;
  }

  void _showEditInvestmentDialog(PortfolioInvestment investment) {
    final nameController = TextEditingController(text: investment.name);
    final balanceController =
        TextEditingController(text: investment.balance.toString());
    final oldName = investment.name;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: _cardColor,
          title: const Text(
            'Edit Investment',
            style: TextStyle(color: Colors.white),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Investment Name',
                    labelStyle: TextStyle(color: Color(0xFF9CA3AF)),
                    enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: _portfolioColor),
                    ),
                    focusedBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: _portfolioColor, width: 2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: balanceController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Current Balance',
                    labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                    prefixText: '${_getCurrencySymbol()} ',
                    prefixStyle: const TextStyle(color: _portfolioColor),
                    enabledBorder: const UnderlineInputBorder(
                      borderSide: BorderSide(color: _portfolioColor),
                    ),
                    focusedBorder: const UnderlineInputBorder(
                      borderSide: BorderSide(color: _portfolioColor, width: 2),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'Cancel',
                style: TextStyle(color: Color(0xFF9CA3AF)),
              ),
            ),
            TextButton(
              onPressed: () async {
                final name = nameController.text.trim();
                final balance = double.tryParse(balanceController.text.trim());

                if (name.isNotEmpty && balance != null && balance >= 0) {
                  Navigator.pop(context);

                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Row(
                          children: [
                            SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            ),
                            SizedBox(width: 12),
                            Text('Updating investment...'),
                          ],
                        ),
                        backgroundColor: _portfolioColor,
                        duration: Duration(seconds: 30),
                      ),
                    );
                  }

                  final updatedInvestment = PortfolioInvestment(
                    name: name,
                    balance: balance,
                  );

                  final success = await _sheetsService.updateInvestment(
                      oldName, updatedInvestment);

                  if (success && mounted) {
                    final provider = context.read<FinanceDataProvider>();
                    provider.invalidatePortfolio();
                    await _loadPortfolioData();

                    ScaffoldMessenger.of(context).hideCurrentSnackBar();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Investment updated successfully'),
                        backgroundColor: _portfolioColor,
                      ),
                    );
                  } else if (mounted) {
                    ScaffoldMessenger.of(context).hideCurrentSnackBar();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Failed to update investment'),
                        backgroundColor: Color(0xFFFF6B6B),
                      ),
                    );
                  }
                }
              },
              child: const Text(
                'Save',
                style: TextStyle(color: _portfolioColor),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteConfirmationDialog(PortfolioInvestment investment) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _cardColor,
        title: const Text(
          'Delete Investment',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'Are you sure you want to delete "${investment.name}"?',
          style: const TextStyle(color: Color(0xFF9CA3AF)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Color(0xFF9CA3AF)),
            ),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);

              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Row(
                      children: [
                        SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        ),
                        SizedBox(width: 12),
                        Text('Deleting investment...'),
                      ],
                    ),
                    backgroundColor: Color(0xFFFF6B6B),
                    duration: Duration(seconds: 30),
                  ),
                );
              }

              final success = await _sheetsService.deleteInvestment(investment);

              if (success && mounted) {
                final provider = context.read<FinanceDataProvider>();
                provider.invalidatePortfolio();
                await _loadPortfolioData();

                ScaffoldMessenger.of(context).hideCurrentSnackBar();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Investment deleted successfully'),
                    backgroundColor: _portfolioColor,
                  ),
                );
              } else if (mounted) {
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Failed to delete investment'),
                    backgroundColor: Color(0xFFFF6B6B),
                  ),
                );
              }
            },
            child: const Text(
              'Delete',
              style: TextStyle(color: Color(0xFFFF6B6B)),
            ),
          ),
        ],
      ),
    );
  }

  /// Record a buy (or sell, [isBuy] = false) with the exact figures a broker
  /// statement gives — date, units, and either price/unit or total. The other
  /// of price/total is computed. Stored to the ledger as a signed Amount +
  /// Units row, so price/unit is recoverable for tax reporting.
  void _showTransactionDialog(PortfolioInvestment investment,
      {required bool isBuy}) {
    final accent = isBuy ? _portfolioColor : const Color(0xFFFF6B6B);
    final manual = !investment.hasTicker;
    var date = DateTime.now();
    var byUnitsPrice = true; // true: units × price/unit; false: total ÷ units
    final unitsCtrl = TextEditingController();
    final priceCtrl = TextEditingController(
      text: (investment.livePrice != null && investment.livePrice! > 0)
          ? investment.livePrice!.toStringAsFixed(2)
          : '',
    );
    final totalCtrl = TextEditingController();
    final commissionCtrl = TextEditingController();
    String? error;

    double? parse(TextEditingController c) => parseAmount(c.text);

    InputDecoration deco(String label, {String? prefix, String? suffix}) =>
        InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
          prefixText: prefix,
          prefixStyle: TextStyle(color: accent),
          suffixText: suffix,
          suffixStyle: TextStyle(color: accent),
          enabledBorder:
              UnderlineInputBorder(borderSide: BorderSide(color: accent)),
          focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: accent, width: 2)),
        );

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final units = parse(unitsCtrl);
          final price = parse(priceCtrl);
          final total = parse(totalCtrl);
          final sym = _getCurrencySymbol();
          // Derived figure shown back to the user.
          String derived = '';
          if (!manual) {
            if (byUnitsPrice && units != null && price != null) {
              derived = 'Total: ${_formatCurrency(units * price)}';
            } else if (!byUnitsPrice &&
                total != null &&
                units != null &&
                units != 0) {
              derived = 'Price/unit: $sym${(total / units).toStringAsFixed(4)}';
            }
          }

          Widget modeChip(String label, bool value) => InkWell(
                onTap: () => setDialogState(() => byUnitsPrice = value),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: byUnitsPrice == value
                        ? accent.withValues(alpha: 0.2)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: byUnitsPrice == value ? accent : _cardColor),
                  ),
                  child: Text(label,
                      style: TextStyle(
                          color: byUnitsPrice == value
                              ? accent
                              : const Color(0xFF9CA3AF),
                          fontSize: 12)),
                ),
              );

          return AlertDialog(
            backgroundColor: _cardColor,
            title: Text(
                isBuy ? 'Buy ${investment.name}' : 'Sell ${investment.name}',
                style: const TextStyle(color: Colors.white)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Date row.
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: date,
                        firstDate: DateTime(2000),
                        lastDate: DateTime.now(),
                        builder: (context, child) => Theme(
                          data: Theme.of(context).copyWith(
                            colorScheme: ColorScheme.dark(
                                primary: accent, surface: _cardColor),
                          ),
                          child: child!,
                        ),
                      );
                      if (picked != null) setDialogState(() => date = picked);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          Icon(Icons.calendar_today, color: accent, size: 16),
                          const SizedBox(width: 8),
                          Text(
                            'Date: ${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
                            style: const TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (manual)
                    TextField(
                      controller: totalCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      style: const TextStyle(color: Colors.white),
                      decoration: deco('Amount', prefix: '$sym '),
                    )
                  else ...[
                    Row(
                      children: [
                        modeChip('Units & price', true),
                        const SizedBox(width: 8),
                        modeChip('Total & units', false),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (byUnitsPrice) ...[
                      TextField(
                        controller: unitsCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        style: const TextStyle(color: Colors.white),
                        decoration: deco('Number of units'),
                        onChanged: (_) => setDialogState(() {}),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: priceCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        style: const TextStyle(color: Colors.white),
                        decoration: deco('Price per unit', prefix: '$sym '),
                        onChanged: (_) => setDialogState(() {}),
                      ),
                    ] else ...[
                      TextField(
                        controller: totalCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        style: const TextStyle(color: Colors.white),
                        decoration: deco('Total amount', prefix: '$sym '),
                        onChanged: (_) => setDialogState(() {}),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: unitsCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        style: const TextStyle(color: Colors.white),
                        decoration: deco('Number of units'),
                        onChanged: (_) => setDialogState(() {}),
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextField(
                      controller: commissionCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      style: const TextStyle(color: Colors.white),
                      decoration:
                          deco('Commission / fees (optional)', prefix: '$sym '),
                      onChanged: (_) => setDialogState(() {}),
                    ),
                    if (derived.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(derived,
                          style: TextStyle(color: accent, fontSize: 12)),
                    ],
                  ],
                  if (error != null) ...[
                    const SizedBox(height: 10),
                    Text(error!,
                        style: const TextStyle(
                            color: Color(0xFFFF6B6B), fontSize: 12)),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel',
                    style: TextStyle(color: Color(0xFF9CA3AF))),
              ),
              TextButton(
                onPressed: () {
                  double? finalUnits;
                  double? finalTotal;
                  if (manual) {
                    finalUnits = 0;
                    finalTotal = total;
                  } else if (byUnitsPrice) {
                    if (units != null && price != null) {
                      finalUnits = units;
                      finalTotal = units * price;
                    }
                  } else {
                    if (total != null && units != null && units != 0) {
                      finalUnits = units;
                      finalTotal = total;
                    }
                  }
                  if (finalTotal == null ||
                      finalTotal <= 0 ||
                      finalUnits == null ||
                      (!manual && finalUnits <= 0)) {
                    setDialogState(() => error =
                        'Enter the units and price (or total) for this trade.');
                    return;
                  }
                  Navigator.pop(context);
                  _submitTransaction(investment,
                      date: date,
                      units: finalUnits,
                      netDisplay: finalTotal,
                      commissionDisplay: parse(commissionCtrl) ?? 0,
                      isBuy: isBuy);
                },
                child: Text(isBuy ? 'Buy' : 'Sell',
                    style: TextStyle(color: accent)),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _submitTransaction(
    PortfolioInvestment investment, {
    required DateTime date,
    required double units,
    required double netDisplay, // units × price, before commission
    required double commissionDisplay,
    required bool isBuy,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(SnackBar(
      content: Text(isBuy ? 'Recording purchase…' : 'Recording sale…'),
      backgroundColor: isBuy ? _portfolioColor : const Color(0xFFFF6B6B),
      duration: const Duration(seconds: 30),
    ));
    try {
      final settings = AppSettingsService();
      final netEur = settings.convertToEur(netDisplay);
      final commissionEur = settings.convertToEur(commissionDisplay);
      final priceEur = units != 0 ? netEur / units : 0.0;
      // Buy: cash out = net + commission (cost basis). Sell: cash in =
      // net − commission (proceeds), stored negative to reduce the position.
      final amountEur =
          isBuy ? netEur + commissionEur : -(netEur - commissionEur);
      final ok = await _sheetsService.appendLedgerEntry(LedgerTrade(
        holding: investment.name,
        amount: amountEur,
        units: isBuy ? units : -units,
        price: priceEur,
        commission: commissionEur,
        date: date,
        currency: units != 0 ? settings.currency.code : '',
        originalPrice: units != 0 ? netDisplay / units : 0,
        originalCommission: commissionDisplay,
      ));
      if (!mounted) return;
      messenger.hideCurrentSnackBar();
      if (!ok) {
        messenger.showSnackBar(const SnackBar(
          content: Text('Failed to record — is the sheet upgraded?'),
          backgroundColor: Color(0xFFFF6B6B),
        ));
        return;
      }
      final provider = context.read<FinanceDataProvider>();
      provider.invalidatePortfolio();
      await _loadPortfolioData();
      messenger.showSnackBar(SnackBar(
        content: Text(isBuy
            ? 'Bought ${units}u of ${investment.name}'
            : 'Sold ${units}u of ${investment.name}'),
        backgroundColor: _portfolioColor,
      ));
    } catch (e) {
      if (!mounted) return;
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(SnackBar(
        content: Text('Failed: $e'),
        backgroundColor: const Color(0xFFFF6B6B),
      ));
    }
  }

  Widget _buildLoadingScreen() {
    return Container(
      color: _backgroundColor,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: _cardColor,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.account_balance_wallet,
                size: 48,
                color: _portfolioColor,
              ),
            ),
            const SizedBox(height: 32),
            const Text(
              'FinWise',
              style: TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Loading your portfolio...',
              style: TextStyle(
                color: Color(0xFF9CA3AF),
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 32),
            const SizedBox(
              width: 40,
              height: 40,
              child: CircularProgressIndicator(
                color: _portfolioColor,
                strokeWidth: 3,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCard() {
    if (_portfolioData == null) return const SizedBox.shrink();

    final summary = _portfolioData!.summary;
    final profitColor = summary.isPositive ? _profitGreenColor : _lossRedColor;
    final profitIcon =
        summary.isPositive ? Icons.trending_up : Icons.trending_down;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _portfolioColor.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          // Total Balance (main value)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.account_balance_wallet,
                color: _portfolioColor,
                size: 24,
              ),
              const SizedBox(width: 8),
              Text(
                'Total Balance',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _formatCurrency(summary.totalBalance),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Divider
          Container(
            height: 1,
            color: Colors.white.withValues(alpha: 0.1),
          ),
          const SizedBox(height: 16),
          // Total Invested and Profit row
          Row(
            children: [
              // Total Invested
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      'Total Invested',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.5),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _formatCurrency(summary.totalInvested),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Vertical divider
              Container(
                width: 1,
                height: 40,
                color: Colors.white.withValues(alpha: 0.1),
              ),
              // Profit
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      'Profit',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.5),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            profitIcon,
                            color: profitColor,
                            size: 14,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '${summary.isPositive ? '+' : ''}${_formatCurrency(summary.totalBalance - summary.totalInvested)}',
                            style: TextStyle(
                              color: profitColor,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '(${summary.profitPercent >= 0 ? '+' : ''}${summary.profitPercent.toStringAsFixed(1)}%)',
                            style: TextStyle(
                              color: profitColor.withValues(alpha: 0.7),
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          // Contributions logged this calendar month — the idempotency cue so
          // the user always knows whether they've already invested.
          const SizedBox(height: 16),
          Container(height: 1, color: Colors.white.withValues(alpha: 0.1)),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.event_available,
                  color: _portfolioColor, size: 16),
              const SizedBox(width: 8),
              Text(
                _investedThisMonth.abs() < 0.005
                    ? 'No contributions yet this month'
                    : 'Invested this month: ${_formatCurrency(_investedThisMonth)}',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTrendChart(
      List<ChartPoint> balanceHistory, List<ChartPoint> investedHistory) {
    if (balanceHistory.isEmpty) {
      return const SizedBox.shrink();
    }

    // Determine which index to display values for (selected or last)
    final displayIndex = _selectedChartIndex ?? (balanceHistory.length - 1);
    final displayBalance = balanceHistory[displayIndex].y;
    final displayInvested =
        investedHistory.isNotEmpty && displayIndex < investedHistory.length
            ? investedHistory[displayIndex].y
            : 0.0;
    final displayLabel = balanceHistory[displayIndex].label ?? '';

    // Calculate profit based on displayed balance vs invested
    final profitAmount = displayBalance - displayInvested;
    final profitPercent =
        displayInvested > 0 ? (profitAmount / displayInvested * 100) : 0.0;
    final isPositive = profitPercent >= 0;
    final profitColor = isPositive ? _profitGreenColor : _lossRedColor;

    // Calculate min/max Y for both lines
    final allBalanceValues = balanceHistory.map((e) => e.y);
    final allInvestedValues =
        investedHistory.isNotEmpty ? investedHistory.map((e) => e.y) : [0.0];
    final allValues = [...allBalanceValues, ...allInvestedValues];
    final minY = allValues.reduce((a, b) => a < b ? a : b);
    final maxY = allValues.reduce((a, b) => a > b ? a : b);
    final yPadding = (maxY - minY) * 0.1;
    final adjustedMinY = minY - (yPadding > 0 ? yPadding : minY * 0.05);
    final adjustedMaxY = maxY + (yPadding > 0 ? yPadding : maxY * 0.05);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _portfolioColor.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with balance, invested and profit amounts
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Title with time indicator
              Row(
                children: [
                  Text(
                    'Portfolio Trend',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 12,
                    ),
                  ),
                  if (displayLabel.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: _portfolioColor.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        displayLabel,
                        style: const TextStyle(
                          color: _portfolioColor,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 4),
              // Total Balance (purple line indicator)
              Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: _portfolioColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    _formatCurrency(displayBalance),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              // Total Invested (blue)
              Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: _investedBlueColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    _formatCurrency(displayInvested),
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              // Profit indicator with amount and percentage
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: profitColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isPositive ? Icons.trending_up : Icons.trending_down,
                      color: profitColor,
                      size: 12,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      '${isPositive ? '+' : ''}${_formatCurrency(profitAmount)}',
                      style: TextStyle(
                        color: profitColor,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 3),
                    Text(
                      '(${isPositive ? '+' : ''}${profitPercent.toStringAsFixed(1)}%)',
                      style: TextStyle(
                        color: profitColor.withValues(alpha: 0.7),
                        fontSize: 9,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Dual line chart
          SizedBox(
            height: 120,
            child: LineChart(
              LineChartData(
                gridData: const FlGridData(show: false),
                titlesData: const FlTitlesData(show: false),
                borderData: FlBorderData(show: false),
                minX: balanceHistory.first.x,
                maxX: balanceHistory.last.x,
                minY: adjustedMinY,
                maxY: adjustedMaxY,
                lineBarsData: [
                  // Total Balance line (purple - app theme color)
                  LineChartBarData(
                    spots: balanceHistory.map((p) => FlSpot(p.x, p.y)).toList(),
                    isCurved: true,
                    color: _portfolioColor,
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        colors: [
                          _portfolioColor.withValues(alpha: 0.2),
                          _portfolioColor.withValues(alpha: 0.0),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                  // Total Invested line (blue)
                  if (investedHistory.isNotEmpty)
                    LineChartBarData(
                      spots:
                          investedHistory.map((p) => FlSpot(p.x, p.y)).toList(),
                      isCurved: true,
                      color: _investedBlueColor,
                      barWidth: 2,
                      isStrokeCapRound: true,
                      dotData: const FlDotData(show: false),
                      dashArray: [5, 3], // Dashed line to differentiate
                    ),
                ],
                lineTouchData: LineTouchData(
                  enabled: true,
                  handleBuiltInTouches: true,
                  touchTooltipData: LineTouchTooltipData(
                    tooltipBgColor: Colors.transparent,
                    tooltipPadding: EdgeInsets.zero,
                    getTooltipItems: (touchedSpots) {
                      // Return empty tooltips - we update the header instead
                      return touchedSpots.map((spot) => null).toList();
                    },
                  ),
                  touchCallback:
                      (FlTouchEvent event, LineTouchResponse? response) {
                    if (response == null ||
                        response.lineBarSpots == null ||
                        response.lineBarSpots!.isEmpty) {
                      if (event is FlTapUpEvent ||
                          event is FlPanEndEvent ||
                          event is FlLongPressEnd) {
                        // Reset to latest values when touch ends
                        setState(() {
                          _selectedChartIndex = null;
                        });
                      }
                      return;
                    }

                    final spot = response.lineBarSpots!.first;
                    final index = spot.x.toInt();

                    if (index >= 0 && index < balanceHistory.length) {
                      setState(() {
                        _selectedChartIndex = index;
                      });
                    }
                  },
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Legend
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildLegendItem('Balance', _portfolioColor),
              const SizedBox(width: 16),
              _buildLegendItem('Invested', _investedBlueColor, isDashed: true),
            ],
          ),
          const SizedBox(height: 12),
          // Period selector
          _buildPeriodSelector(),
        ],
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color, {bool isDashed = false}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isDashed)
          SizedBox(
            width: 16,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(width: 4, height: 2, color: color),
                Container(width: 4, height: 2, color: color),
                Container(width: 4, height: 2, color: color),
              ],
            ),
          )
        else
          Container(width: 16, height: 2, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: 10,
          ),
        ),
      ],
    );
  }

  Widget _buildPeriodSelector() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: TimePeriod.values.map((period) {
        final isSelected = period == _selectedPeriod;
        return GestureDetector(
          onTap: () {
            setState(() {
              _selectedPeriod = period;
              _selectedChartIndex =
                  null; // Reset selected point when period changes
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: isSelected
                  ? _portfolioColor.withValues(alpha: 0.2)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
              border: isSelected
                  ? Border.all(color: _portfolioColor, width: 1)
                  : null,
            ),
            child: Text(
              period.label,
              style: TextStyle(
                color: isSelected
                    ? _portfolioColor
                    : Colors.white.withValues(alpha: 0.5),
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  List<ChartPoint> _getFilteredPortfolioHistory(List<ChartPoint> allHistory) {
    if (_selectedPeriod == TimePeriod.all || allHistory.isEmpty) {
      return allHistory;
    }

    final monthsToFilter = _selectedPeriod.monthsToFilter;
    if (monthsToFilter == null) return allHistory;

    final dataPointsNeeded = monthsToFilter + 1;
    if (allHistory.length <= dataPointsNeeded) {
      return allHistory;
    }

    final filteredData =
        allHistory.sublist(allHistory.length - dataPointsNeeded);
    // Re-index the filtered data
    return filteredData.asMap().entries.map((entry) {
      return ChartPoint(
        entry.key.toDouble(),
        entry.value.y,
        label: entry.value.label,
      );
    }).toList();
  }

  Widget _buildInvestmentCard(PortfolioInvestment investment) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _portfolioColor.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _showInvestmentActionsSheet(investment),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header row with name and balance
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: _portfolioColor.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: Text(
                          investment.name.isNotEmpty
                              ? investment.name[0].toUpperCase()
                              : '?',
                          style: const TextStyle(
                            color: _portfolioColor,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            investment.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _formatCurrency(investment.balance),
                            style: const TextStyle(
                              color: _portfolioColor,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right,
                        color: Colors.white38, size: 22),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Single entry point for managing one position: edit, contribute to, draw
  /// down, or delete. Replaces the per-card edit/delete icons and Add/Remove
  /// buttons with one tap target for a consistent app-wide CRUD pattern.
  void _showInvestmentActionsSheet(PortfolioInvestment investment) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: _cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) {
        Widget action({
          required IconData icon,
          required Color color,
          required String label,
          required String subtitle,
          required VoidCallback onTap,
        }) {
          return ListTile(
            leading: Icon(icon, color: color),
            title: Text(label, style: const TextStyle(color: Colors.white)),
            subtitle: Text(subtitle,
                style: const TextStyle(color: Colors.white54, fontSize: 12)),
            onTap: () {
              Navigator.pop(sheetContext);
              onTap();
            },
          );
        }

        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        investment.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      _formatCurrency(investment.balance),
                      style: const TextStyle(
                        color: _portfolioColor,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(color: Colors.white12, height: 1),
              action(
                icon: Icons.add,
                color: _portfolioColor,
                label: 'Buy / add to position',
                subtitle: 'Record a purchase (date, units, price)',
                onTap: () => _showTransactionDialog(investment, isBuy: true),
              ),
              action(
                icon: Icons.remove,
                color: const Color(0xFFFF6B6B),
                label: 'Sell / withdraw',
                subtitle: 'Record a sale (date, units, price)',
                onTap: () => _showTransactionDialog(investment, isBuy: false),
              ),
              action(
                icon: Icons.edit,
                color: Colors.white70,
                label: 'Edit name',
                subtitle: 'Rename this holding',
                onTap: () => _showEditInvestmentDialog(investment),
              ),
              action(
                icon: Icons.delete_outline,
                color: const Color(0xFFFF6B6B),
                label: 'Delete',
                subtitle: 'Remove this holding from the sheet',
                onTap: () => _showDeleteConfirmationDialog(investment),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppSettingsService(),
      builder: (context, child) {
        return Scaffold(
          backgroundColor: _backgroundColor,
          appBar: widget.embedded
              ? null
              : AppBar(
                  backgroundColor: _cardColor,
                  elevation: 0,
                  iconTheme: const IconThemeData(color: Colors.white),
                  title: const Text(
                    'Portfolio',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  actions: [
                    ...buildSegmentActions(context),
                    // Compounding feature icon
                    IconButton(
                      icon:
                          const Icon(Icons.auto_graph, color: _portfolioColor),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const CompoundingPage(),
                          ),
                        );
                      },
                      tooltip: 'Compounding',
                    ),
                    IconButton(
                      icon: const Icon(Icons.refresh, color: Colors.white),
                      onPressed: () async {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Row(
                              children: [
                                SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.white),
                                  ),
                                ),
                                SizedBox(width: 12),
                                Text('Refreshing from Excel...'),
                              ],
                            ),
                            backgroundColor: _portfolioColor,
                            duration: Duration(seconds: 30),
                          ),
                        );

                        final provider = context.read<FinanceDataProvider>();
                        provider.invalidatePortfolio();
                        await _loadPortfolioData();

                        if (context.mounted) {
                          ScaffoldMessenger.of(context).hideCurrentSnackBar();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Row(
                                children: [
                                  Icon(Icons.check_circle,
                                      color: Colors.white, size: 20),
                                  SizedBox(width: 12),
                                  Text('Data refreshed from Excel'),
                                ],
                              ),
                              backgroundColor: _portfolioColor,
                              duration: Duration(seconds: 2),
                            ),
                          );
                        }
                      },
                    ),
                    const SettingsButton(),
                  ],
                ),
          floatingActionButton: FloatingActionButton(
            onPressed: _showAddInvestmentDialog,
            backgroundColor: _portfolioColor,
            child: const Icon(Icons.add, color: Colors.white),
          ),
          floatingActionButtonLocation:
              FloatingActionButtonLocation.centerFloat,
          body: _isLoading
              ? _buildLoadingScreen()
              : _errorMessage != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.error_outline,
                              color: Color(0xFFFF6B6B),
                              size: 64,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _errorMessage!,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 24),
                            ElevatedButton(
                              onPressed: _loadPortfolioData,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _portfolioColor,
                                foregroundColor: Colors.white,
                              ),
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : _portfolioData == null ||
                          _portfolioData!.investments.isEmpty
                      ? const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.account_balance_wallet_outlined,
                                size: 64,
                                color: Color(0xFF9CA3AF),
                              ),
                              SizedBox(height: 16),
                              Text(
                                'No investments yet',
                                style: TextStyle(
                                  color: Color(0xFF9CA3AF),
                                  fontSize: 18,
                                ),
                              ),
                              SizedBox(height: 8),
                              Text(
                                'Tap + to add an investment',
                                style: TextStyle(
                                  color: Color(0xFF6B7280),
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        )
                      : Consumer<FinanceDataProvider>(
                          builder: (context, provider, child) {
                            // Build portfolio balance history from networth data
                            final networthData = provider.networthData ?? [];
                            final investmentHistoryMap =
                                provider.investmentHistory ?? {};

                            final allBalanceHistory =
                                networthData.asMap().entries.map((entry) {
                              return ChartPoint(
                                entry.key.toDouble(),
                                entry.value.portfolio,
                                label: entry.value.period,
                              );
                            }).toList();

                            // Invested up to the end of each of those months
                            final allInvestedHistory =
                                networthData.asMap().entries.map((entry) {
                              final period = entry.value.period;
                              return ChartPoint(
                                entry.key.toDouble(),
                                investedThrough(
                                    investmentHistoryMap, parsePeriod(period)),
                                label: period,
                              );
                            }).toList();

                            final filteredBalanceHistory =
                                _getFilteredPortfolioHistory(allBalanceHistory);
                            final filteredInvestedHistory =
                                _getFilteredPortfolioHistory(
                                    allInvestedHistory);

                            return CustomScrollView(
                              slivers: [
                                // Trend chart (only if we have history data)
                                if (filteredBalanceHistory.length >= 2)
                                  SliverToBoxAdapter(
                                    child: _buildTrendChart(
                                        filteredBalanceHistory,
                                        filteredInvestedHistory),
                                  ),
                                // Summary card
                                SliverToBoxAdapter(
                                  child: Padding(
                                    padding: EdgeInsets.only(
                                        top: filteredBalanceHistory.length >= 2
                                            ? 8
                                            : 16),
                                    child: _buildSummaryCard(),
                                  ),
                                ),
                                // Section header
                                SliverToBoxAdapter(
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                        16, 8, 16, 12),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.pie_chart_outline,
                                          color: _portfolioColor,
                                          size: 18,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          'Investments (${_portfolioData!.investments.length})',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                // Investment list
                                SliverPadding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16),
                                  sliver: SliverList(
                                    delegate: SliverChildBuilderDelegate(
                                      (context, index) => _buildInvestmentCard(
                                          _portfolioData!.investments[index]),
                                      childCount:
                                          _portfolioData!.investments.length,
                                    ),
                                  ),
                                ),
                                // Bottom padding for FAB
                                const SliverToBoxAdapter(
                                  child: SizedBox(height: 80),
                                ),
                              ],
                            );
                          },
                        ),
        );
      },
    );
  }
}
