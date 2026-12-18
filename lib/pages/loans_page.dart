import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../providers/finance_data_provider.dart';
import '../services/finance_repository.dart';
import '../services/app_settings_service.dart';
import '../models/loan.dart';
import '../utils/amount_input.dart';
import '../widgets/loan_start_date_field.dart';
import '../widgets/loan_term_fields.dart';
import '../widgets/settings_button.dart';
import '../widgets/unsaved_changes_banner.dart';
import 'loan_detail_page.dart';
import 'loan_calculator_page.dart';
import 'segmented_domain_page.dart';

enum SortOrder {
  nameAsc,
  nameDesc,
  outstandingAsc,
  outstandingDesc,
}

class LoansPage extends StatefulWidget {
  /// When true, renders without its own AppBar so it can sit inside a
  /// [SegmentedDomainPage]; the AppBar actions (calculator, sort, save) move
  /// to a slim in-body toolbar.
  final bool embedded;

  const LoansPage({super.key, this.embedded = false});

  @override
  State<LoansPage> createState() => _LoansPageState();
}

class _LoansPageState extends State<LoansPage> implements SegmentActionHost {
  final FinanceRepository _sheetsService = FinanceRepository();
  List<Loan> _loans = [];
  bool _isLoading = true;
  bool _hasChanges = false;
  String? _errorMessage;
  SortOrder _sortOrder = SortOrder.nameAsc;

  FinanceDataProvider? _provider;
  List<Loan>? _syncedLoans;

  @override
  void initState() {
    super.initState();
    _provider = context.read<FinanceDataProvider>()
      ..addListener(_onProviderChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadFromProvider();
    });
  }

  @override
  void dispose() {
    _provider?.removeListener(_onProviderChanged);
    super.dispose();
  }

  /// Takes over new loans from the provider (after a write on this page, in a
  /// detail page or anywhere else), unless there are unsaved edits.
  void _onProviderChanged() {
    final loans = _provider?.loans;
    if (!mounted || loans == null || identical(loans, _syncedLoans)) return;
    if (_hasChanges) return;
    _syncedLoans = loans;
    setState(() {
      _loans = List.from(loans);
      _isLoading = false;
      _errorMessage = null;
    });
  }

  Future<void> _loadFromProvider() async {
    final provider = context.read<FinanceDataProvider>();
    await provider.loadLoans(forceRefresh: false);

    if (mounted && provider.loans != null) {
      _syncedLoans = provider.loans;
      setState(() {
        _loans = List.from(provider.loans!);
        _isLoading = false;
      });
    } else if (mounted) {
      setState(() {
        _errorMessage = AppLocalizations.of(context).loansLoadError;
        _isLoading = false;
      });
    }
  }

  Future<void> _loadLoans() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final provider = context.read<FinanceDataProvider>();
    await provider.loadLoans(forceRefresh: true);

    if (mounted && provider.loans != null) {
      _syncedLoans = provider.loans;
      setState(() {
        _loans = List.from(provider.loans!);
        _isLoading = false;
      });
    } else if (mounted) {
      setState(() {
        _errorMessage = AppLocalizations.of(context).loansLoadError;
        _isLoading = false;
      });
    }
  }

  Future<void> _saveLoans() async {
    if (!_hasChanges) return;

    final backupLoans = List<Loan>.from(_loans);

    setState(() {
      _hasChanges = false;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
              const SizedBox(width: 12),
              Text(AppLocalizations.of(context).loansSaving),
            ],
          ),
          backgroundColor: const Color(0xFFFF6B6B),
          duration: const Duration(seconds: 30),
        ),
      );
    }

    try {
      final success = await _sheetsService.updateLoans(_loans);

      if (!success) {
        throw Exception('Failed to save loans');
      }

      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();

        final provider = context.read<FinanceDataProvider>();
        await provider.invalidateLoans();
      }
    } catch (e) {
      setState(() {
        _loans.clear();
        _loans.addAll(backupLoans);
        _hasChanges = true;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white, size: 20),
                const SizedBox(width: 12),
                Expanded(
                    child: Text(
                        AppLocalizations.of(context).commonSaveFailed('$e'))),
              ],
            ),
            backgroundColor: const Color(0xFFFF6B6B),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  Future<void> _addLoan() async {
    final nameController = TextEditingController();
    final principalController = TextEditingController();
    final principalPaidController = TextEditingController();
    final interestPaidController = TextEditingController();
    final interestRateController = TextEditingController();
    var term = const LoanTerm();
    DateTime? startDate;

    // Fills the paid fields from the start month; the user can still edit them.
    void estimatePaid(double? principalEur) {
      final start = startDate;
      final pay = term.installment;
      if (start == null || principalEur == null || pay == null) return;
      final isOffer = term.mode == LoanTermMode.offer;
      final entered = parseAmount(interestRateController.text);
      final months = term.months;
      final rate = !isOffer
          ? null
          : entered != null && entered > 0
              ? entered
              : months != null
                  ? impliedAnnualRate(principalEur, pay, months)
                  : null;
      final estimate = estimateLoanPaid(
        principal: principalEur,
        installment: pay,
        ratePercent: rate,
        start: start,
      );
      final settings = AppSettingsService();
      principalPaidController.text =
          settings.convertFromEur(estimate.principal).toStringAsFixed(2);
      interestPaidController.text = isOffer
          ? settings.convertFromEur(estimate.interest).toStringAsFixed(2)
          : '';
    }

    // The dialog only builds the loan; the write uses this page's context
    // (the dialog's is gone once it closes).
    final newLoan = await showDialog<Loan>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          final principal = parseAmount(principalController.text);
          final principalInEur = principal != null && principal > 0
              ? AppSettingsService().convertToEur(principal)
              : null;
          final name = nameController.text.trim();
          final canAdd =
              name.isNotEmpty && principalInEur != null && term.isComplete;

          return AlertDialog(
            backgroundColor: const Color(0xFF1E2432),
            title: Text(
              AppLocalizations.of(context).loanAddNew,
              style: const TextStyle(color: Colors.white),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    style: const TextStyle(color: Colors.white),
                    onChanged: (_) => setDialogState(() {}),
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(context).loanName,
                      hintText: AppLocalizations.of(context).loanNameHint,
                      hintStyle: const TextStyle(
                          color: Color(0xFF6B7280), fontSize: 12),
                      labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                      enabledBorder: const UnderlineInputBorder(
                        borderSide: BorderSide(color: Color(0xFFFF6B6B)),
                      ),
                      focusedBorder: const UnderlineInputBorder(
                        borderSide:
                            BorderSide(color: Color(0xFFFF6B6B), width: 2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: principalController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    style: const TextStyle(color: Colors.white),
                    onChanged: (_) => setDialogState(() {}),
                    decoration: InputDecoration(
                      labelText:
                          AppLocalizations.of(context).loanPrincipalTotal,
                      hintText: AppLocalizations.of(context).loanPrincipalHint,
                      hintStyle: const TextStyle(
                          color: Color(0xFF6B7280), fontSize: 12),
                      labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                      prefixText: '${_getCurrencySymbol()} ',
                      prefixStyle: const TextStyle(color: Color(0xFFFF6B6B)),
                      enabledBorder: const UnderlineInputBorder(
                        borderSide: BorderSide(color: Color(0xFFFF6B6B)),
                      ),
                      focusedBorder: const UnderlineInputBorder(
                        borderSide:
                            BorderSide(color: Color(0xFFFF6B6B), width: 2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  LoanTermFields(
                    outstanding: principalInEur ?? 0,
                    onChanged: (value) => setDialogState(() => term = value),
                  ),
                  if (term.mode == LoanTermMode.offer ||
                      term.mode == LoanTermMode.saving) ...[
                    const SizedBox(height: 16),
                    LoanStartDateField(
                      value: startDate,
                      onChanged: (value) => setDialogState(() {
                        startDate = value;
                        estimatePaid(principalInEur);
                      }),
                    ),
                  ],
                  const SizedBox(height: 16),
                  TextField(
                    key: const Key('loanAddPrincipalPaid'),
                    controller: principalPaidController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(context).loanTotalPaid,
                      labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                      prefixText: '${_getCurrencySymbol()} ',
                    ),
                  ),
                  if (term.mode == LoanTermMode.offer) ...[
                    const SizedBox(height: 16),
                    TextField(
                      key: const Key('loanAddInterestPaid'),
                      controller: interestPaidController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        labelText:
                            AppLocalizations.of(context).loanInterestPaid,
                        labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                        prefixText: '${_getCurrencySymbol()} ',
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      key: const Key('loanAddInterestRate'),
                      controller: interestRateController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        labelText:
                            AppLocalizations.of(context).loanInterestRate,
                        labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                        suffixText: '%',
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: Text(
                  AppLocalizations.of(context).commonCancel,
                  style: const TextStyle(color: Color(0xFF9CA3AF)),
                ),
              ),
              TextButton(
                onPressed: !canAdd
                    ? null
                    : () {
                        final settings = AppSettingsService();
                        final paid = parseAmount(principalPaidController.text);
                        final paidEur = paid != null && paid > 0
                            ? settings
                                .convertToEur(paid)
                                .clamp(0.0, principalInEur)
                            : 0.0;
                        // Interest applies to option A only.
                        final isOffer = term.mode == LoanTermMode.offer;
                        final interest = isOffer
                            ? parseAmount(interestPaidController.text)
                            : null;
                        final rate = isOffer
                            ? parseAmount(interestRateController.text)
                            : null;
                        Navigator.pop(
                          dialogContext,
                          Loan(
                            id: '${name}_${DateTime.now().millisecondsSinceEpoch}',
                            name: name,
                            principalAmount: principalInEur,
                            targetDate: term.targetDate,
                            installment: term.installment,
                            termMonths: term.months,
                            startDate: term.mode == LoanTermMode.endDate
                                ? null
                                : startDate,
                            monthlyPayment: term.installment ?? 0.0,
                            outstandingBalance: principalInEur - paidEur,
                            totalPaymentsMade: paidEur,
                            interestPaid: interest != null && interest > 0
                                ? settings.convertToEur(interest)
                                : null,
                            interestRate:
                                rate != null && rate > 0 ? rate : null,
                          ),
                        );
                      },
                child: Text(
                  AppLocalizations.of(context).commonAdd,
                  style: TextStyle(
                    color: canAdd
                        ? const Color(0xFFFF6B6B)
                        : const Color(0xFF6B7280),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
    nameController.dispose();
    principalController.dispose();
    principalPaidController.dispose();
    interestPaidController.dispose();
    interestRateController.dispose();
    if (newLoan == null || !mounted) return;

    final provider = context.read<FinanceDataProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final addFailedText = AppLocalizations.of(context).loanAddFailed;
    final success = await _sheetsService.addLoan(newLoan);
    if (success) {
      await provider.invalidateLoans();
    } else {
      messenger.showSnackBar(
        SnackBar(
          content: Text(addFailedText),
          backgroundColor: const Color(0xFFFF6B6B),
        ),
      );
    }
  }

  void _showSortDialog() {
    showDialog(
      context: context,
      builder: (context) {
        final t = AppLocalizations.of(context);
        return AlertDialog(
          backgroundColor: const Color(0xFF1E2432),
          title: Text(
            t.loansSortTitle,
            style: const TextStyle(color: Colors.white),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildSortOption(t.sortNameAsc, SortOrder.nameAsc),
              _buildSortOption(t.sortNameDesc, SortOrder.nameDesc),
              _buildSortOption(t.sortOutstandingAsc, SortOrder.outstandingAsc),
              _buildSortOption(
                  t.sortOutstandingDesc, SortOrder.outstandingDesc),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSortOption(String title, SortOrder order) {
    return ListTile(
      title: Text(
        title,
        style: const TextStyle(color: Colors.white),
      ),
      trailing: _sortOrder == order
          ? const Icon(Icons.check, color: Color(0xFFFF6B6B))
          : null,
      onTap: () {
        setState(() {
          _sortOrder = order;
        });
        Navigator.pop(context);
      },
    );
  }

  String _formatNumber(double number) {
    final settings = AppSettingsService();
    return settings.formatCurrency(number);
  }

  String _getCurrencySymbol() {
    final settings = AppSettingsService();
    return settings.currency.symbol;
  }

  List<Loan> _getSortedLoans() {
    final sortedLoans = List<Loan>.from(_loans);

    switch (_sortOrder) {
      case SortOrder.nameAsc:
        sortedLoans.sort((a, b) => a.name.compareTo(b.name));
        break;
      case SortOrder.nameDesc:
        sortedLoans.sort((a, b) => b.name.compareTo(a.name));
        break;
      case SortOrder.outstandingAsc:
        sortedLoans.sort(
            (a, b) => a.outstandingBalance.compareTo(b.outstandingBalance));
        break;
      case SortOrder.outstandingDesc:
        sortedLoans.sort(
            (a, b) => b.outstandingBalance.compareTo(a.outstandingBalance));
        break;
    }

    return sortedLoans;
  }

  Future<void> _navigateToDetail(Loan loan) async {
    // The detail page writes through the provider (also on delete); the
    // listener updates the list.
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => LoanDetailPage(
          loan: loan,
          allLoans: _loans,
        ),
      ),
    );
  }

  /// Slim action row shown in embedded mode (calculator, sort, conditional
  /// save) replacing the AppBar actions the container header doesn't host.
  /// Static header actions for the embedded (segmented) view. Conditional
  /// save lives in an in-body [UnsavedChangesBanner].
  @override
  List<Widget> buildSegmentActions(BuildContext context) {
    return [
      IconButton(
        icon: const Icon(Icons.calculate_outlined, color: Colors.white),
        tooltip: AppLocalizations.of(context).loanCalculator,
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const LoanCalculatorPage(),
            ),
          );
        },
      ),
      IconButton(
        icon: const Icon(Icons.sort, color: Colors.white),
        tooltip: AppLocalizations.of(context).commonSort,
        onPressed: _showSortDialog,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppSettingsService(),
      builder: (context, child) {
        final sortedLoans = _getSortedLoans();

        return Scaffold(
          backgroundColor: const Color(0xFF14161F),
          appBar: widget.embedded
              ? null
              : AppBar(
                  backgroundColor: const Color(0xFF1E2432),
                  elevation: 0,
                  leading: IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                  title: Text(
                    AppLocalizations.of(context).navLoans,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  actions: [
                    IconButton(
                      icon: const Icon(Icons.refresh, color: Colors.white),
                      onPressed: () async {
                        final provider = context.read<FinanceDataProvider>();
                        await provider.invalidateLoans();

                        if (context.mounted) {
                          ScaffoldMessenger.of(context).hideCurrentSnackBar();
                        }
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.calculate_outlined,
                          color: Colors.white),
                      tooltip: AppLocalizations.of(context).loanCalculator,
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const LoanCalculatorPage(),
                          ),
                        );
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.sort, color: Colors.white),
                      onPressed: _showSortDialog,
                    ),
                    if (_hasChanges)
                      IconButton(
                        icon: const Icon(Icons.save, color: Color(0xFFFF6B6B)),
                        onPressed: _saveLoans,
                      ),
                    const SettingsButton(),
                  ],
                ),
          body: Column(
            children: [
              if (widget.embedded && _hasChanges)
                UnsavedChangesBanner(
                    onSave: _saveLoans, accent: const Color(0xFFFF6B6B)),
              Expanded(
                child: _isLoading
                    ? const Center(
                        child:
                            CircularProgressIndicator(color: Color(0xFFFF6B6B)),
                      )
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
                                    onPressed: _loadLoans,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFFFF6B6B),
                                      foregroundColor: Colors.white,
                                    ),
                                    child: Text(AppLocalizations.of(context)
                                        .commonRetry),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : sortedLoans.isEmpty
                            ? Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.account_balance,
                                      size: 64,
                                      color: Color(0xFF9CA3AF),
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      AppLocalizations.of(context)
                                          .loansEmptyTitle,
                                      style: const TextStyle(
                                        color: Color(0xFF9CA3AF),
                                        fontSize: 18,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      AppLocalizations.of(context)
                                          .loansEmptyHint,
                                      style: const TextStyle(
                                        color: Color(0xFF6B7280),
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : Column(
                                children: [
                                  // Totals summary card
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                        16, 16, 16, 0),
                                    child: Builder(builder: (context) {
                                      final settings = AppSettingsService();
                                      final totalOutstanding =
                                          sortedLoans.fold<double>(
                                              0.0,
                                              (s, l) =>
                                                  s + l.outstandingBalance);
                                      final totalMonthly =
                                          sortedLoans.fold<double>(0.0,
                                              (s, l) => s + l.monthlyPayment);
                                      return Container(
                                        padding: const EdgeInsets.all(16),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF1E2432),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          border: Border.all(
                                            color: const Color(0xFFFF6B6B)
                                                .withOpacity(0.4),
                                            width: 1,
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    AppLocalizations.of(context)
                                                        .loansTotalOutstanding,
                                                    style: const TextStyle(
                                                      color: Color(0xFF9CA3AF),
                                                      fontSize: 12,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    settings.formatCurrency(
                                                        totalOutstanding),
                                                    style: const TextStyle(
                                                      color: Color(0xFFFF6B6B),
                                                      fontSize: 18,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.end,
                                                children: [
                                                  Text(
                                                    AppLocalizations.of(context)
                                                        .loansMonthlyPayments,
                                                    style: const TextStyle(
                                                      color: Color(0xFF9CA3AF),
                                                      fontSize: 12,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    settings.formatCurrency(
                                                        totalMonthly),
                                                    style: const TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 18,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }),
                                  ),
                                  // Loans list
                                  Expanded(
                                    child: ListView.builder(
                                      padding: const EdgeInsets.all(16),
                                      itemCount: sortedLoans.length,
                                      itemBuilder: (context, index) {
                                        final loan = sortedLoans[index];

                                        return Container(
                                          margin:
                                              const EdgeInsets.only(bottom: 12),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF1E2432),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            border: Border.all(
                                              color: const Color(0xFFFF6B6B)
                                                  .withOpacity(0.3),
                                              width: 1,
                                            ),
                                          ),
                                          child: ListTile(
                                            contentPadding:
                                                const EdgeInsets.symmetric(
                                              horizontal: 16,
                                              vertical: 8,
                                            ),
                                            onTap: () =>
                                                _navigateToDetail(loan),
                                            leading: SizedBox(
                                              width: 50,
                                              height: 50,
                                              child: Stack(
                                                alignment: Alignment.center,
                                                children: [
                                                  CircularProgressIndicator(
                                                    value:
                                                        loan.completionPercentage /
                                                            100.0,
                                                    backgroundColor:
                                                        const Color(0xFF2A3142),
                                                    color:
                                                        const Color(0xFFFF6B6B),
                                                    strokeWidth: 4,
                                                  ),
                                                  Text(
                                                    '${loan.completionPercentage}%',
                                                    style: const TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            title: Text(
                                              loan.name,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 16,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                            subtitle: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                const SizedBox(height: 4),
                                                Text(
                                                  AppLocalizations.of(context)
                                                      .detailOutstandingAmt(
                                                          _formatNumber(loan
                                                              .outstandingBalance)),
                                                  style: const TextStyle(
                                                    color: Color(0xFFFF6B6B),
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  AppLocalizations.of(context)
                                                      .lcPrincipalAmount(
                                                          _formatNumber(loan
                                                              .principalAmount)),
                                                  style: const TextStyle(
                                                    color: Color(0xFF9CA3AF),
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            trailing: const Icon(
                                              Icons.chevron_right,
                                              color: Color(0xFFFF6B6B),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: _addLoan,
            child: const Icon(Icons.add),
          ),
        );
      },
    );
  }
}
