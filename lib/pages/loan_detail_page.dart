import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/finance_data_provider.dart';
import '../services/finance_repository.dart';
import '../services/app_settings_service.dart';
import '../models/loan.dart';
import '../utils/month_date.dart';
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
        provider.invalidateLoans();
        await provider.loadLoans(forceRefresh: true);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(successMessage ?? 'Loan saved successfully'),
              backgroundColor: const Color(0xFF4ECDC4),
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to save loan'),
              backgroundColor: Color(0xFFFF6B6B),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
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
    final monthsController = TextEditingController(
      text: _loan.targetDate != null ? '${_loan.monthsUntilTarget}' : '',
    );
    final rateController = TextEditingController(
      text: _loan.interestRate.toStringAsFixed(2),
    );
    final totalPaidController = TextEditingController(
      text: settings.convertFromEur(_loan.totalPaymentsMade).toStringAsFixed(2),
    );
    DateTime? selectedDate = _loan.targetDate;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF1E2432),
          title: Text(
            'Edit ${_loan.name}',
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
                        'Monthly Payment: ${_getCurrencySymbol()}${settings.convertFromEur(_loan.monthlyPayment).toStringAsFixed(2)}',
                        style: const TextStyle(
                            color: Color(0xFF9CA3AF), fontSize: 14),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Outstanding: ${_getCurrencySymbol()}${settings.convertFromEur(_loan.outstandingBalance).toStringAsFixed(2)}',
                        style: const TextStyle(
                            color: Color(0xFF9CA3AF), fontSize: 14),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Months Left: ${_loan.monthsUntilTarget}',
                        style: const TextStyle(
                            color: Color(0xFF9CA3AF), fontSize: 14),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Completed: ${_loan.completionPercentage}%',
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
                  decoration: const InputDecoration(
                    labelText: 'Loan Name',
                    labelStyle: TextStyle(color: Color(0xFF9CA3AF)),
                    enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF9B59B6)),
                    ),
                    focusedBorder: UnderlineInputBorder(
                      borderSide:
                          BorderSide(color: Color(0xFF9B59B6), width: 2),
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
                    labelText: 'Principal Amount',
                    labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                    prefixText: '${_getCurrencySymbol()} ',
                    prefixStyle: const TextStyle(color: Color(0xFF9B59B6)),
                    enabledBorder: const UnderlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF9B59B6)),
                    ),
                    focusedBorder: const UnderlineInputBorder(
                      borderSide:
                          BorderSide(color: Color(0xFF9B59B6), width: 2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: monthsController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Months left to pay off',
                    hintText: 'e.g., 18',
                    hintStyle:
                        TextStyle(color: Color(0xFF6B7280), fontSize: 12),
                    labelStyle: TextStyle(color: Color(0xFF9CA3AF)),
                    suffixText: 'months',
                    suffixStyle: TextStyle(color: Color(0xFF9B59B6)),
                    enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF9B59B6)),
                    ),
                    focusedBorder: UnderlineInputBorder(
                      borderSide:
                          BorderSide(color: Color(0xFF9B59B6), width: 2),
                    ),
                  ),
                  onChanged: (value) {
                    final months = int.tryParse(value.trim());
                    setDialogState(() {
                      selectedDate = (months != null && months > 0)
                          ? dateFromMonths(months)
                          : null;
                    });
                  },
                ),
                if (selectedDate != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Payoff target: ${monthYearLabel(selectedDate!)}',
                        style: const TextStyle(
                          color: Color(0xFF9CA3AF),
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                TextField(
                  controller: rateController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Interest Rate (%)',
                    labelStyle: TextStyle(color: Color(0xFF9CA3AF)),
                    suffixText: '%',
                    suffixStyle: TextStyle(color: Color(0xFF9B59B6)),
                    enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF9B59B6)),
                    ),
                    focusedBorder: UnderlineInputBorder(
                      borderSide:
                          BorderSide(color: Color(0xFF9B59B6), width: 2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: totalPaidController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Total Paid',
                    hintText: 'Amount paid so far (update monthly)',
                    hintStyle:
                        const TextStyle(color: Color(0xFF6B7280), fontSize: 12),
                    labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                    prefixText: '${_getCurrencySymbol()} ',
                    prefixStyle: const TextStyle(color: Color(0xFF9B59B6)),
                    enabledBorder: const UnderlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF9B59B6)),
                    ),
                    focusedBorder: const UnderlineInputBorder(
                      borderSide:
                          BorderSide(color: Color(0xFF9B59B6), width: 2),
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
                final principal =
                    double.tryParse(principalController.text.trim());
                final rate = double.tryParse(rateController.text.trim());
                final totalPaid =
                    double.tryParse(totalPaidController.text.trim());

                if (name.isNotEmpty &&
                    principal != null &&
                    principal > 0 &&
                    totalPaid != null &&
                    totalPaid >= 0) {
                  final principalInEur = settings.convertToEur(principal);
                  final totalPaidInEur = settings.convertToEur(totalPaid);

                  setState(() {
                    _loan = _loan.copyWith(
                      name: name,
                      principalAmount: principalInEur,
                      targetDate: selectedDate,
                      interestRate: rate ?? 0,
                      totalPaymentsMade: totalPaidInEur,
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
              child: const Text(
                'Save',
                style: TextStyle(color: Color(0xFF9B59B6)),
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
        title: const Text(
          'Add Payment',
          style: TextStyle(color: Colors.white),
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
                      'Total Paid: ${_getCurrencySymbol()}${settings.convertFromEur(_loan.totalPaymentsMade).toStringAsFixed(2)}',
                      style: const TextStyle(
                          color: Color(0xFF9CA3AF), fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Outstanding: ${_getCurrencySymbol()}${settings.convertFromEur(_loan.outstandingBalance).toStringAsFixed(2)}',
                      style: const TextStyle(
                          color: Color(0xFF9CA3AF), fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Monthly Payment: ${_getCurrencySymbol()}${settings.convertFromEur(_loan.monthlyPayment).toStringAsFixed(2)}',
                      style: const TextStyle(
                          color: Color(0xFF9B59B6),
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
                  labelText: 'Payment Amount',
                  hintText: 'Enter your monthly payment',
                  hintStyle:
                      const TextStyle(color: Color(0xFF6B7280), fontSize: 12),
                  labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                  prefixText: '${_getCurrencySymbol()} ',
                  prefixStyle: const TextStyle(color: Color(0xFF9B59B6)),
                  enabledBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(color: Color(0xFF9B59B6)),
                  ),
                  focusedBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(color: Color(0xFF9B59B6), width: 2),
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
            child: const Text(
              'Add',
              style: TextStyle(color: Color(0xFF9B59B6)),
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
        title: const Text(
          'Remove Payment',
          style: TextStyle(color: Colors.white),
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
                      'Total Paid: ${_getCurrencySymbol()}${settings.convertFromEur(_loan.totalPaymentsMade).toStringAsFixed(2)}',
                      style: const TextStyle(
                          color: Color(0xFF9CA3AF), fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Outstanding: ${_getCurrencySymbol()}${settings.convertFromEur(_loan.outstandingBalance).toStringAsFixed(2)}',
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
                  labelText: 'Amount to Remove',
                  hintText: 'Enter amount to subtract',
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
            child: const Text(
              'Cancel',
              style: TextStyle(color: Color(0xFF9CA3AF)),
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
                    successMessage: 'Payment removed successfully');
              }
            },
            child: const Text(
              'Remove',
              style: TextStyle(color: Color(0xFFFF6B6B)),
            ),
          ),
        ],
      ),
    );
  }

  void _deleteLoan() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E2432),
        title: const Text(
          'Delete Loan',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'Are you sure you want to delete "${_loan.name}"?\n\nThis will remove the entire row from the spreadsheet.',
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

              setState(() {
                _isSaving = true;
              });

              try {
                final success = await _sheetsService.deleteLoan(_loan);

                if (success) {
                  // Remove the matching fixed expense entry (fire-and-forget)
                  _sheetsService.removeLoanFixedExpense(_loan.name);
                }

                if (success && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Loan deleted successfully'),
                      backgroundColor: Color(0xFF4ECDC4),
                    ),
                  );

                  final provider = context.read<FinanceDataProvider>();
                  provider.invalidateLoans();
                  provider.invalidateFixedExpenses();

                  Navigator.pop(context, true);
                } else if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Failed to delete loan'),
                      backgroundColor: Color(0xFFFF6B6B),
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error: $e'),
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
            child: const Text(
              'Delete',
              style: TextStyle(color: Color(0xFFFF6B6B)),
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
    final settings = AppSettingsService();

    return ListenableBuilder(
      listenable: AppSettingsService(),
      builder: (context, child) {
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
            actions: [
              IconButton(
                icon: const Icon(Icons.more_vert, color: Colors.white),
                tooltip: 'Manage',
                onPressed: _showLoanActionsSheet,
              ),
              const SettingsButton(),
            ],
          ),
          body: _isSaving
              ? const Center(
                  child: CircularProgressIndicator(color: Color(0xFF9B59B6)),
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
                                    progressColor: const Color(0xFF9B59B6),
                                    backgroundColor: const Color(0xFF2A2F3D),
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
                        '${_formatNumber(settings.convertFromEur(_loan.totalPaymentsMade))} paid',
                        style: const TextStyle(
                          color: Color(0xFF4ECDC4),
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'of ${_formatNumber(settings.convertFromEur(_loan.principalAmount))} principal',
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
                              'Outstanding',
                              _formatNumber(settings
                                  .convertFromEur(_loan.outstandingBalance)),
                            ),
                          ),
                          Expanded(
                            child: _buildInfoColumn(
                              'Monthly Payment',
                              _formatNumber(settings
                                  .convertFromEur(_loan.monthlyPayment)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: _buildInfoColumn(
                              'Target Date',
                              _loan.targetDate != null
                                  ? DateFormat('MMM d, y')
                                      .format(_loan.targetDate!)
                                  : 'Not set',
                            ),
                          ),
                          Expanded(
                            child: _buildInfoColumn(
                              'Months Left',
                              '${_loan.monthsUntilTarget}',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: _buildInfoColumn(
                              'Interest Rate',
                              '${_loan.interestRate.toStringAsFixed(2)}%',
                            ),
                          ),
                          Expanded(
                            child: _buildInfoColumn(
                              'Total Paid',
                              _formatNumber(settings
                                  .convertFromEur(_loan.totalPaymentsMade)),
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

  /// Single entry point for managing this loan, mirroring the Portfolio
  /// actions sheet: record/withdraw a payment, edit, or delete.
  void _showLoanActionsSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF1E2432),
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
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _loan.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const Divider(color: Colors.white12, height: 1),
              action(
                icon: Icons.add,
                color: const Color(0xFF9B59B6),
                label: 'Add payment',
                subtitle: 'Record a payment toward this loan',
                onTap: _showAddPaymentDialog,
              ),
              action(
                icon: Icons.remove,
                color: const Color(0xFFFF6B6B),
                label: 'Remove payment',
                subtitle: 'Reverse a payment on this loan',
                onTap: _showRemovePaymentDialog,
              ),
              action(
                icon: Icons.edit,
                color: Colors.white70,
                label: 'Edit',
                subtitle: 'Change name, principal, rate or term',
                onTap: _showEditLoanDialog,
              ),
              action(
                icon: Icons.delete_outline,
                color: const Color(0xFFFF6B6B),
                label: 'Delete',
                subtitle: 'Remove this loan from the sheet',
                onTap: _deleteLoan,
              ),
            ],
          ),
        );
      },
    );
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
