import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:provider/provider.dart';
import '../utils/month_date.dart';
import 'package:intl/intl.dart';
import '../providers/finance_data_provider.dart';
import '../services/finance_repository.dart';
import '../services/app_settings_service.dart';
import '../l10n/app_localizations.dart';
import '../models/loan.dart';
import '../utils/amount_input.dart';
import '../widgets/detail_action_bar.dart';
import '../widgets/loan_start_date_field.dart';
import '../widgets/loan_term_fields.dart';
import '../widgets/loan_what_if_card.dart';
import '../widgets/settings_button.dart';

class LoanDetailPage extends StatefulWidget {
  final Loan loan;
  final List<Loan> allLoans;

  const LoanDetailPage({
    super.key,
    required this.loan,
    required this.allLoans,
  });

  @override
  State<LoanDetailPage> createState() => _LoanDetailPageState();
}

class _LoanDetailPageState extends State<LoanDetailPage> {
  final FinanceRepository _sheetsService = FinanceRepository();
  late Loan _loan;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loan = widget.loan;
  }

  Future<void> _saveLoans(List<Loan> updatedLoans,
      {String? successMessage}) async {
    setState(() {
      _isSaving = true;
    });

    try {
      final success = await _sheetsService.updateLoans(updatedLoans);

      if (success) {
        // Invalidate cache and reload data before showing success
        final provider = context.read<FinanceDataProvider>();
        await provider.invalidateLoans();

        if (mounted) {}
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(AppLocalizations.of(context).loanSaveFailed),
              backgroundColor: const Color(0xFFFF6B6B),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).commonError('$e')),
            backgroundColor: const Color(0xFFFF6B6B),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  void _showEditLoanDialog() {
    final settings = AppSettingsService();
    final nameController = TextEditingController(text: _loan.name);
    final principalController = TextEditingController(
      text: settings.convertFromEur(_loan.principalAmount).toStringAsFixed(2),
    );
    final totalPaidController = TextEditingController(
      text: settings.convertFromEur(_loan.totalPaymentsMade).toStringAsFixed(2),
    );
    final interestPaidController = TextEditingController(
      text: _loan.interestPaid == null
          ? ''
          : settings.convertFromEur(_loan.interestPaid!).toStringAsFixed(2),
    );
    final interestRateController = TextEditingController(
      text: _loan.interestRate?.toString() ?? '',
    );
    var term = LoanTerm(
      installment: _loan.installment,
      months: _loan.termMonths,
      targetDate: _loan.installment == null ? _loan.targetDate : null,
    );
    DateTime? startDate = _loan.startDate;

    // Fills the paid fields from the start month; they stay editable.
    void estimatePaid() {
      final start = startDate;
      final pay = term.installment;
      if (start == null || pay == null) return;
      final typed = parseAmount(principalController.text);
      final principalEur =
          typed != null && typed > 0 ? settings.convertToEur(typed) : null;
      if (principalEur == null) return;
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
      totalPaidController.text =
          settings.convertFromEur(estimate.principal).toStringAsFixed(2);
      interestPaidController.text = isOffer
          ? settings.convertFromEur(estimate.interest).toStringAsFixed(2)
          : '';
    }

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF1E2432),
          title: Text(
            AppLocalizations.of(context).detailEditTitle(_loan.name),
            style: const TextStyle(color: Colors.white),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF14161F),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppLocalizations.of(context).detailMonthlyPaymentAmt(
                            '${_getCurrencySymbol()}${settings.convertFromEur(_loan.monthlyPayment).toStringAsFixed(2)}'),
                        style: const TextStyle(
                            color: Color(0xFF9CA3AF), fontSize: 14),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppLocalizations.of(context).detailOutstandingAmt(
                            '${_getCurrencySymbol()}${settings.convertFromEur(_loan.outstandingBalance).toStringAsFixed(2)}'),
                        style: const TextStyle(
                            color: Color(0xFF9CA3AF), fontSize: 14),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppLocalizations.of(context)
                            .detailMonthsLeftN('${_loan.monthsUntilTarget}'),
                        style: const TextStyle(
                            color: Color(0xFF9CA3AF), fontSize: 14),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppLocalizations.of(context).detailCompletedPct(
                            '${_loan.completionPercentage}'),
                        style: const TextStyle(
                            color: Color(0xFF4ECDC4),
                            fontSize: 14,
                            fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: nameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: AppLocalizations.of(context).loanName,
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
                  decoration: InputDecoration(
                    labelText: AppLocalizations.of(context).loanPrincipal,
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
                const SizedBox(height: 16),
                LoanTermFields(
                  initial: _loan,
                  outstanding: _loan.outstandingBalance,
                  onChanged: (value) => setDialogState(() => term = value),
                ),
                if (term.mode == LoanTermMode.offer ||
                    term.mode == LoanTermMode.saving) ...[
                  const SizedBox(height: 16),
                  LoanStartDateField(
                    value: startDate,
                    onChanged: (value) => setDialogState(() {
                      startDate = value;
                      estimatePaid();
                    }),
                  ),
                ],
                const SizedBox(height: 16),
                TextField(
                  controller: totalPaidController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: AppLocalizations.of(context).loanTotalPaid,
                    hintText: AppLocalizations.of(context).loanTotalPaidHint,
                    hintStyle:
                        const TextStyle(color: Color(0xFF6B7280), fontSize: 12),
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
                if (term.mode == LoanTermMode.offer) ...[
                  const SizedBox(height: 16),
                  TextField(
                    controller: interestPaidController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(context).loanInterestPaid,
                      labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                      prefixText: '${_getCurrencySymbol()} ',
                      prefixStyle: const TextStyle(color: Color(0xFFFF6B6B)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: interestRateController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(context).loanInterestRate,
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
              onPressed: () => Navigator.pop(context),
              child: Text(
                AppLocalizations.of(context).commonCancel,
                style: const TextStyle(color: Color(0xFF9CA3AF)),
              ),
            ),
            TextButton(
              onPressed: () async {
                final name = nameController.text.trim();
                // Interest applies to option A only.
                final isOffer = term.mode == LoanTermMode.offer;
                final interestPaid =
                    isOffer ? parseAmount(interestPaidController.text) : null;
                final interestRate =
                    isOffer ? parseAmount(interestRateController.text) : null;
                final principal = parseAmount(principalController.text);
                final totalPaid = parseAmount(totalPaidController.text);

                if (name.isNotEmpty &&
                    principal != null &&
                    principal > 0 &&
                    totalPaid != null &&
                    totalPaid >= 0 &&
                    term.isComplete) {
                  final principalInEur = settings.convertToEur(principal);
                  final totalPaidInEur = settings.convertToEur(totalPaid);

                  // The term is either an installment or a payoff date.
                  setState(() {
                    _loan = _loan.copyWith(
                      name: name,
                      principalAmount: principalInEur,
                      targetDate: term.targetDate,
                      clearTargetDate: term.targetDate == null,
                      installment: term.installment,
                      clearInstallment: term.installment == null,
                      termMonths: term.months,
                      clearTermMonths: term.months == null,
                      startDate:
                          term.mode == LoanTermMode.endDate ? null : startDate,
                      clearStartDate: term.mode == LoanTermMode.endDate ||
                          startDate == null,
                      totalPaymentsMade: totalPaidInEur,
                      interestPaid: interestPaid != null && interestPaid > 0
                          ? settings.convertToEur(interestPaid)
                          : null,
                      clearInterestPaid:
                          interestPaid == null || interestPaid <= 0,
                      interestRate: interestRate != null && interestRate > 0
                          ? interestRate
                          : null,
                      clearInterestRate:
                          interestRate == null || interestRate <= 0,
                    );
                  });

                  final updatedLoans = widget.allLoans.map((l) {
                    if (l.id == _loan.id) {
                      return _loan;
                    }
                    return l;
                  }).toList();

                  Navigator.pop(context);
                  await _saveLoans(updatedLoans);
                }
              },
              child: Text(
                AppLocalizations.of(context).commonSave,
                style: const TextStyle(color: Color(0xFFFF6B6B)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddPaymentDialog() {
    final settings = AppSettingsService();
    final amountController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E2432),
        title: Text(
          AppLocalizations.of(context).loanAddPayment,
          style: const TextStyle(color: Colors.white),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF14161F),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppLocalizations.of(context).detailTotalPaidAmt(
                          '${_getCurrencySymbol()}${settings.convertFromEur(_loan.totalPaymentsMade).toStringAsFixed(2)}'),
                      style: const TextStyle(
                          color: Color(0xFF9CA3AF), fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppLocalizations.of(context).detailOutstandingAmt(
                          '${_getCurrencySymbol()}${settings.convertFromEur(_loan.outstandingBalance).toStringAsFixed(2)}'),
                      style: const TextStyle(
                          color: Color(0xFF9CA3AF), fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppLocalizations.of(context).detailMonthlyPaymentAmt(
                          '${_getCurrencySymbol()}${settings.convertFromEur(_loan.monthlyPayment).toStringAsFixed(2)}'),
                      style: const TextStyle(
                          color: Color(0xFFFF6B6B),
                          fontSize: 14,
                          fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: amountController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                autofocus: true,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: AppLocalizations.of(context).loanPaymentAmount,
                  hintText: AppLocalizations.of(context).loanPaymentHint,
                  hintStyle:
                      const TextStyle(color: Color(0xFF6B7280), fontSize: 12),
                  labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                  prefixText: '${_getCurrencySymbol()} ',
                  prefixStyle: const TextStyle(color: Color(0xFFFF6B6B)),
                  enabledBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(color: Color(0xFFFF6B6B)),
                  ),
                  focusedBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(color: Color(0xFFFF6B6B), width: 2),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              AppLocalizations.of(context).commonCancel,
              style: const TextStyle(color: Color(0xFF9CA3AF)),
            ),
          ),
          TextButton(
            onPressed: () async {
              final amount = double.tryParse(amountController.text.trim());

              if (amount != null && amount > 0) {
                final amountInEur = settings.convertToEur(amount);
                final newTotal = _loan.totalPaymentsMade + amountInEur;

                setState(() {
                  _loan = _loan.copyWith(totalPaymentsMade: newTotal);
                });

                final updatedLoans = widget.allLoans.map((l) {
                  if (l.id == _loan.id) {
                    return _loan;
                  }
                  return l;
                }).toList();

                Navigator.pop(context);
                await _saveLoans(updatedLoans);
              }
            },
            child: Text(
              AppLocalizations.of(context).commonAdd,
              style: const TextStyle(color: Color(0xFFFF6B6B)),
            ),
          ),
        ],
      ),
    );
  }

  void _showRemovePaymentDialog() {
    final settings = AppSettingsService();
    final amountController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E2432),
        title: Text(
          AppLocalizations.of(context).loanRemovePayment,
          style: const TextStyle(color: Colors.white),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF14161F),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppLocalizations.of(context).detailTotalPaidAmt(
                          '${_getCurrencySymbol()}${settings.convertFromEur(_loan.totalPaymentsMade).toStringAsFixed(2)}'),
                      style: const TextStyle(
                          color: Color(0xFF9CA3AF), fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppLocalizations.of(context).detailOutstandingAmt(
                          '${_getCurrencySymbol()}${settings.convertFromEur(_loan.outstandingBalance).toStringAsFixed(2)}'),
                      style: const TextStyle(
                          color: Color(0xFF9CA3AF), fontSize: 14),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: amountController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                autofocus: true,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: AppLocalizations.of(context).commonAmountToRemove,
                  hintText:
                      AppLocalizations.of(context).commonAmountToSubtractHint,
                  hintStyle:
                      const TextStyle(color: Color(0xFF6B7280), fontSize: 12),
                  labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                  prefixText: '${_getCurrencySymbol()} ',
                  prefixStyle: const TextStyle(color: Color(0xFFFF6B6B)),
                  enabledBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(color: Color(0xFFFF6B6B)),
                  ),
                  focusedBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(color: Color(0xFFFF6B6B), width: 2),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              AppLocalizations.of(context).commonCancel,
              style: const TextStyle(color: Color(0xFF9CA3AF)),
            ),
          ),
          TextButton(
            onPressed: () async {
              final amount = double.tryParse(amountController.text.trim());

              if (amount != null && amount > 0) {
                final amountInEur = settings.convertToEur(amount);
                final newTotal = (_loan.totalPaymentsMade - amountInEur)
                    .clamp(0.0, double.infinity);

                setState(() {
                  _loan = _loan.copyWith(totalPaymentsMade: newTotal);
                });

                final updatedLoans = widget.allLoans.map((l) {
                  if (l.id == _loan.id) {
                    return _loan;
                  }
                  return l;
                }).toList();

                Navigator.pop(context);
                await _saveLoans(updatedLoans,
                    successMessage:
                        AppLocalizations.of(context).loanPaymentRemoved);
              }
            },
            child: Text(
              AppLocalizations.of(context).commonRemove,
              style: const TextStyle(color: Color(0xFFFF6B6B)),
            ),
          ),
        ],
      ),
    );
  }

  void _deleteLoan() {
    showDialog(
      context: context,
      // `context` below is the page's: the dialog's is gone once it closes.
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF1E2432),
        title: Text(
          AppLocalizations.of(context).loanDeleteTitle,
          style: const TextStyle(color: Colors.white),
        ),
        content: Text(
          AppLocalizations.of(context).detailDeleteConfirm(_loan.name),
          style: const TextStyle(color: Color(0xFF9CA3AF)),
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
            onPressed: () async {
              Navigator.pop(dialogContext);

              setState(() {
                _isSaving = true;
              });

              try {
                final success = await _sheetsService.deleteLoan(_loan);

                if (success && mounted) {
                  final provider = context.read<FinanceDataProvider>();
                  await provider.invalidateLoans();
                  if (!mounted) return;

                  Navigator.pop(context, true);
                } else if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content:
                          Text(AppLocalizations.of(context).loanDeleteFailed),
                      backgroundColor: const Color(0xFFFF6B6B),
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content:
                          Text(AppLocalizations.of(context).commonError('$e')),
                      backgroundColor: const Color(0xFFFF6B6B),
                    ),
                  );
                }
              } finally {
                if (mounted) {
                  setState(() {
                    _isSaving = false;
                  });
                }
              }
            },
            child: Text(
              AppLocalizations.of(context).commonDelete,
              style: const TextStyle(color: Color(0xFFFF6B6B)),
            ),
          ),
        ],
      ),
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

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppSettingsService(),
      builder: (context, child) {
        final t = AppLocalizations.of(context);
        return Scaffold(
          backgroundColor: const Color(0xFF14161F),
          appBar: AppBar(
            backgroundColor: const Color(0xFF1E2432),
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              _loan.name,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            actions: const [
              SettingsButton(),
            ],
          ),
          bottomNavigationBar: _isSaving
              ? null
              : DetailActionBar(
                  primary: [
                    DetailAction(
                      icon: Icons.add,
                      label: t.commonAdd,
                      color: const Color(0xFFFF6B6B),
                      onTap: _showAddPaymentDialog,
                    ),
                    DetailAction(
                      icon: Icons.remove,
                      label: t.commonRemove,
                      color: const Color(0xFFFF6B6B),
                      onTap: _showRemovePaymentDialog,
                    ),
                    DetailAction(
                      icon: Icons.edit,
                      label: t.commonEdit,
                      color: Colors.white70,
                      onTap: _showEditLoanDialog,
                    ),
                  ],
                  destructive: DetailAction(
                    icon: Icons.delete_outline,
                    label: t.loanDeleteAction,
                    color: const Color(0xFFFF6B6B),
                    onTap: _deleteLoan,
                  ),
                ),
          body: _isSaving
              ? const Center(
                  child: CircularProgressIndicator(color: Color(0xFFFF6B6B)),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    children: [
                      const SizedBox(height: 20),
                      // Circular Progress Indicator
                      SizedBox(
                        width: 200,
                        height: 200,
                        child: Stack(
                          children: [
                            Center(
                              child: SizedBox(
                                width: 200,
                                height: 200,
                                child: CustomPaint(
                                  painter: CircularProgressPainter(
                                    progress:
                                        _loan.completionPercentage / 100.0,
                                    progressColor: const Color(0xFFFF6B6B),
                                    backgroundColor: const Color(0xFF2A3142),
                                  ),
                                ),
                              ),
                            ),
                            Center(
                              child: Text(
                                '${_loan.completionPercentage}%',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 48,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),

                      // Paid / Total Amount
                      Text(
                        '${_formatNumber(_loan.totalPaymentsMade)} paid',
                        style: const TextStyle(
                          color: Color(0xFF4ECDC4),
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'of ${_formatNumber(_loan.principalAmount)} principal',
                        style: const TextStyle(
                          color: Color(0xFF9CA3AF),
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 32),

                      // Loan Details Grid
                      Row(
                        children: [
                          Expanded(
                            child: _buildInfoColumn(
                              AppLocalizations.of(context).loanOutstanding,
                              _formatNumber(_loan.outstandingBalance),
                            ),
                          ),
                          Expanded(
                            child: _buildInfoColumn(
                              AppLocalizations.of(context).loanTotalPaid,
                              _formatNumber(_loan.totalPaymentsMade),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: _buildInfoColumn(
                              AppLocalizations.of(context)
                                  .loanSummaryInterestPaid,
                              _formatNumber(_loan.interestPaid ?? 0),
                            ),
                          ),
                          Expanded(
                            child: _buildInfoColumn(
                              AppLocalizations.of(context).loanMonthlyPayment,
                              _formatNumber(_loan.monthlyPayment),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: _buildInfoColumn(
                              AppLocalizations.of(context).loanPayoffDate,
                              _payoffLabel(),
                            ),
                          ),
                          Expanded(
                            child: _buildInfoColumn(
                              AppLocalizations.of(context).goalMonthsLeft,
                              '${_loan.monthsUntilTarget}',
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // What-if: model extra monthly payments on this loan.
                      LoanWhatIfCard(loan: _loan),
                    ],
                  ),
                ),
        );
      },
    );
  }

  /// The payoff month: the date the user set, or (with an installment)
  /// this month plus the months the sheet computed.
  String _payoffLabel() {
    final fmt =
        DateFormat.yMMM(dateLocale(Localizations.localeOf(context).toString()));
    if (_loan.targetDate != null) {
      return fmt.format(_loan.targetDate!);
    }
    if (_loan.installment != null && _loan.monthsLeft != null) {
      final now = DateTime.now();
      return '≈ ${fmt.format(DateTime(now.year, now.month + _loan.monthsLeft!))}';
    }
    return AppLocalizations.of(context).commonNotSet;
  }

  Widget _buildInfoColumn(String label, String value) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF9CA3AF),
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class CircularProgressPainter extends CustomPainter {
  final double progress;
  final Color progressColor;
  final Color backgroundColor;

  CircularProgressPainter({
    required this.progress,
    required this.progressColor,
    required this.backgroundColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    const strokeWidth = 12.0;

    final backgroundPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(center, radius - strokeWidth / 2, backgroundPaint);

    final progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    const startAngle = -math.pi / 2;
    final sweepAngle = 2 * math.pi * progress;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius - strokeWidth / 2),
      startAngle,
      sweepAngle,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(CircularProgressPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.progressColor != progressColor ||
        oldDelegate.backgroundColor != backgroundColor;
  }
}
