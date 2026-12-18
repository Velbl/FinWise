import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../utils/month_date.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../l10n/app_localizations.dart';
import '../models/loan_data.dart';
import '../services/app_settings_service.dart';
import '../services/loan_export_service.dart';
import '../services/google_drive_service.dart';

class LoanCalculatorPage extends StatefulWidget {
  const LoanCalculatorPage({super.key});

  @override
  State<LoanCalculatorPage> createState() => _LoanCalculatorPageState();
}

class _LoanCalculatorPageState extends State<LoanCalculatorPage>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _apartmentPriceController = TextEditingController(text: '300000');
  final _downPaymentController = TextEditingController(text: '20');
  final _interestRateController = TextEditingController(text: '3.5');
  final _variableRateController = TextEditingController(text: '4.0');
  final _termYearsController = TextEditingController(text: '30');
  final _extraPaymentController = TextEditingController(text: '0');
  final _fixedPeriodController = TextEditingController(text: '5');

  LoanComparison? _comparison;
  bool _isCalculated = false;
  bool _isExporting = false;
  List<EarlyPayment> _earlyPayments = [];
  InterestRateType _rateType = InterestRateType.fixed;
  bool _useYearsForFixedPeriod = true; // true = years, false = percentage
  bool _showMonthlyView = true; // true = monthly view, false = yearly view
  int _selectedGraphType =
      0; // 0 = Remaining Balance, 1 = Principal vs Interest
  int? _selectedPaymentIndex; // For graph-to-list interaction
  final ScrollController _amortizationScrollController = ScrollController();

  double get _loanAmount {
    final apartmentPrice = double.tryParse(_apartmentPriceController.text) ?? 0;
    final downPaymentPercent =
        double.tryParse(_downPaymentController.text) ?? 0;
    return LoanCalculator.calculateLoanAmount(
      apartmentPrice: apartmentPrice,
      downPaymentPercent: downPaymentPercent,
    );
  }

  double get _downPaymentAmount {
    final apartmentPrice = double.tryParse(_apartmentPriceController.text) ?? 0;
    final downPaymentPercent =
        double.tryParse(_downPaymentController.text) ?? 0;
    return LoanCalculator.calculateDownPayment(
      apartmentPrice: apartmentPrice,
      downPaymentPercent: downPaymentPercent,
    );
  }

  @override
  void dispose() {
    _apartmentPriceController.dispose();
    _downPaymentController.dispose();
    _interestRateController.dispose();
    _variableRateController.dispose();
    _termYearsController.dispose();
    _extraPaymentController.dispose();
    _fixedPeriodController.dispose();
    _amortizationScrollController.dispose();
    super.dispose();
  }

  void _calculateLoan() {
    if (_formKey.currentState!.validate()) {
      final loanAmount = _loanAmount;
      final interestRate = double.parse(_interestRateController.text);
      final termYears = int.parse(_termYearsController.text);
      final extraPayment = double.tryParse(_extraPaymentController.text) ?? 0;

      // Handle combined rate configuration
      CombinedInterestRateConfig? combinedConfig;
      if (_rateType == InterestRateType.combined) {
        final fixedRate = double.parse(_interestRateController.text);
        final variableRate = double.parse(_variableRateController.text);
        final fixedPeriodValue = double.parse(_fixedPeriodController.text);

        if (_useYearsForFixedPeriod) {
          combinedConfig = CombinedInterestRateConfig.fromYears(
            fixedRate: fixedRate,
            variableRate: variableRate,
            fixedPeriodYears: fixedPeriodValue,
          );
        } else {
          combinedConfig = CombinedInterestRateConfig.fromPercentage(
            fixedRate: fixedRate,
            variableRate: variableRate,
            fixedPeriodPercent: fixedPeriodValue,
            totalTermMonths: termYears * 12,
          );
        }
      }

      setState(() {
        _comparison = LoanCalculator.comparePaymentOptions(
          loanAmount: loanAmount,
          annualInterestRate: interestRate,
          termMonths: termYears * 12,
          monthlyExtraPayment: extraPayment,
          earlyPayments: _earlyPayments,
          combinedRateConfig: combinedConfig,
        );
        _isCalculated = true;
      });
    }
  }

  void _showEarlyPaymentDialog() {
    final termYears = int.tryParse(_termYearsController.text) ?? 30;
    final maxMonths = termYears * 12;

    showDialog(
      context: context,
      builder: (context) => _EarlyPaymentDialog(
        existingPayments: _earlyPayments,
        maxMonths: maxMonths,
        currencySymbol: _getCurrencySymbol(),
        onSave: (payments) {
          setState(() {
            _earlyPayments = payments;
            if (_isCalculated) {
              _calculateLoan(); // Recalculate if already calculated
            }
          });
        },
      ),
    );
  }

  String _formatCurrency(double amount) {
    final settings = AppSettingsService();
    return settings.formatCurrency(amount);
  }

  String _getCurrencySymbol() {
    final settings = AppSettingsService();
    return settings.currency.symbol;
  }

  String _formatMonthDisplay(int month) {
    // Calculate the date based on the current month
    final startDate = DateTime.now();
    final targetDate = DateTime(startDate.year, startDate.month + month - 1, 1);

    // Format as "index - Month Year" (e.g., "1 - August 2025")
    final monthName =
        DateFormat.MMMM(dateLocale(Localizations.localeOf(context).toString()))
            .format(targetDate);

    return '$month - $monthName ${targetDate.year}';
  }

  Future<String?> _showFileNameDialog(String extension) async {
    final defaultName =
        'Loan_Analysis_${DateFormat('yyyy-MM-dd_HH-mm-ss').format(DateTime.now())}';
    final controller = TextEditingController(text: defaultName);

    return showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1E2432),
          title: Text(
            AppLocalizations.of(context).lcExportTitle,
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppLocalizations.of(context).lcEnterFileName,
                style: const TextStyle(color: Colors.white70, fontSize: 14),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: controller,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: AppLocalizations.of(context).loanCalcFileName,
                  hintStyle: const TextStyle(color: Colors.white38),
                  suffixText: '.$extension',
                  suffixStyle: const TextStyle(color: Colors.white70),
                  filled: true,
                  fillColor: const Color(0xFF14161F),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: Color(0xFF4ECDC4)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: Color(0xFF4ECDC4)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide:
                        const BorderSide(color: Color(0xFF4ECDC4), width: 2),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(null),
              child: Text(
                AppLocalizations.of(context).commonCancel,
                style: const TextStyle(color: Colors.white70),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                final fileName = controller.text.trim();
                if (fileName.isEmpty) {
                  Navigator.of(context).pop(defaultName);
                } else {
                  Navigator.of(context).pop(fileName);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4ECDC4),
              ),
              child: Text(
                AppLocalizations.of(context).lcExport,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _exportAsExcel() async {
    if (_comparison == null) {
      print('ERROR: Cannot export - comparison is null');
      return;
    }

    // Show filename dialog
    final baseName = await _showFileNameDialog('xlsx');
    if (baseName == null) return; // User cancelled

    print('DEBUG: Starting Excel export...');
    setState(() => _isExporting = true);

    try {
      print('DEBUG: Creating export service...');
      final exportService = LoanExportService(
        currencySymbol: _getCurrencySymbol(),
        locale: 'de_DE',
      );

      final fileName = '$baseName.xlsx';
      print('DEBUG: Generating Excel file: $fileName');

      final excelBytes = await exportService.generateExcel(
        comparison: _comparison!,
        loanAmount: _loanAmount,
        apartmentPrice: double.parse(_apartmentPriceController.text),
        downPayment: _downPaymentAmount,
        annualInterestRate: double.parse(_interestRateController.text),
        termYears: int.parse(_termYearsController.text),
      );

      print('DEBUG: Excel generated successfully (${excelBytes.length} bytes)');
      print('DEBUG: Uploading to Google Drive...');

      final driveService = GoogleDriveService();
      final fileId = await driveService.uploadExcelFile(
        fileBytes: excelBytes,
        fileName: fileName,
      );

      print('DEBUG: Upload complete, file ID: $fileId');

      if (mounted && fileId != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text(AppLocalizations.of(context).loanCalcExportOk(fileName)),
            backgroundColor: const Color(0xFF4ECDC4),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text(AppLocalizations.of(context).loanCalcExportFailed('$e')),
            backgroundColor: const Color(0xFFFF6B6B),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF14161F),
      appBar: AppBar(
        backgroundColor: const Color(0xFF14161F),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          AppLocalizations.of(context).loanCalculator,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildInputForm(),
              const SizedBox(height: 24),
              if (_isCalculated && _comparison != null) ...[
                _buildSummaryCards(),
                const SizedBox(height: 16),
                _buildExportButtons(),
                const SizedBox(height: 24),
                _buildTabView(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInputForm() {
    final currencySymbol = _getCurrencySymbol();

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2432),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppLocalizations.of(context).lcApartmentDetails,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),
            _buildTextField(
              controller: _apartmentPriceController,
              label: AppLocalizations.of(context).loanCalcApartmentPrice,
              prefix: currencySymbol,
              keyboardType: TextInputType.number,
              onChanged: (_) =>
                  setState(() {}), // Refresh to update loan amount display
            ),
            const SizedBox(height: 16),
            _buildTextField(
              controller: _downPaymentController,
              label: AppLocalizations.of(context).loanCalcDownPayment,
              suffix: '%',
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) =>
                  setState(() {}), // Refresh to update loan amount display
            ),
            const SizedBox(height: 16),
            // Display calculated values
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF14161F),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFF4ECDC4).withValues(alpha: 0.3),
                  width: 1,
                ),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppLocalizations.of(context).lcDownPaymentAmount,
                        style: const TextStyle(
                          color: Color(0xFF9CA3AF),
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        _formatCurrency(_downPaymentAmount),
                        style: const TextStyle(
                          color: Color(0xFF4ECDC4),
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppLocalizations.of(context).lcLoanAmount,
                        style: const TextStyle(
                          color: Color(0xFF9CA3AF),
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        _formatCurrency(_loanAmount),
                        style: const TextStyle(
                          color: Color(0xFF4ECDC4),
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              AppLocalizations.of(context).lcLoanTerms,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            // Interest Rate Type Selector
            Text(
              AppLocalizations.of(context).lcRateType,
              style: const TextStyle(
                color: Color(0xFF9CA3AF),
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFF14161F),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFF2A3142),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _buildRateTypeButton(
                        AppLocalizations.of(context).lcFixed,
                        InterestRateType.fixed),
                  ),
                  Expanded(
                    child: _buildRateTypeButton(
                        AppLocalizations.of(context).lcCombined,
                        InterestRateType.combined),
                  ),
                  Expanded(
                    child: _buildRateTypeButton(
                        AppLocalizations.of(context).lcVariable,
                        InterestRateType.variable),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _buildTextField(
              controller: _interestRateController,
              label: _rateType == InterestRateType.combined
                  ? AppLocalizations.of(context).lcFixedRate
                  : AppLocalizations.of(context).lcAnnualRate,
              suffix: '%',
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
            ),
            if (_rateType == InterestRateType.combined) ...[
              const SizedBox(height: 16),
              _buildTextField(
                controller: _variableRateController,
                label: AppLocalizations.of(context).loanCalcVariableRate,
                suffix: '%',
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: _buildTextField(
                      controller: _fixedPeriodController,
                      label: AppLocalizations.of(context).loanCalcFixedPeriod,
                      suffix: _useYearsForFixedPeriod ? 'years' : '%',
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppLocalizations.of(context).lcUnit,
                          style: const TextStyle(
                            color: Color(0xFF9CA3AF),
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          height: 56,
                          decoration: BoxDecoration(
                            color: const Color(0xFF14161F),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: const Color(0xFF2A3142),
                              width: 1,
                            ),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<bool>(
                              value: _useYearsForFixedPeriod,
                              dropdownColor: const Color(0xFF1E2432),
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 16),
                              isExpanded: true,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 16),
                              items: [
                                DropdownMenuItem(
                                    value: true,
                                    child: Text(AppLocalizations.of(context)
                                        .loanCalcYears)),
                                const DropdownMenuItem(
                                    value: false, child: Text('%')),
                              ],
                              onChanged: (value) {
                                setState(() {
                                  _useYearsForFixedPeriod = value!;
                                });
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            _buildTextField(
              controller: _termYearsController,
              label: AppLocalizations.of(context).loanCalcTerm,
              suffix: 'years',
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 24),
            Text(
              AppLocalizations.of(context).lcExtraPayments,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _buildTextField(
              controller: _extraPaymentController,
              label: AppLocalizations.of(context).loanCalcExtraPayment,
              prefix: currencySymbol,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              required: false,
            ),
            const SizedBox(height: 16),
            // Early payments button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: OutlinedButton.icon(
                onPressed: _showEarlyPaymentDialog,
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF4ECDC4),
                  side: const BorderSide(color: Color(0xFF4ECDC4), width: 2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.calendar_today),
                label: Text(
                  _earlyPayments.isEmpty
                      ? AppLocalizations.of(context).lcAddEarly
                      : AppLocalizations.of(context)
                          .lcEarlyCount(_earlyPayments.length),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _calculateLoan,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4ECDC4),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  AppLocalizations.of(context).projCalculate,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    String? prefix,
    String? suffix,
    required TextInputType keyboardType,
    bool required = true,
    void Function(String)? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF9CA3AF),
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          style: const TextStyle(color: Colors.white, fontSize: 16),
          onChanged: onChanged,
          decoration: InputDecoration(
            prefixText: prefix != null ? '$prefix ' : null,
            suffixText: suffix != null ? ' $suffix' : null,
            prefixStyle:
                const TextStyle(color: Color(0xFF4ECDC4), fontSize: 16),
            suffixStyle:
                const TextStyle(color: Color(0xFF4ECDC4), fontSize: 16),
            filled: true,
            fillColor: const Color(0xFF14161F),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF2A3142), width: 1),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF4ECDC4), width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFFF6B6B), width: 1),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFFF6B6B), width: 2),
            ),
          ),
          validator: (value) {
            if (required && (value == null || value.isEmpty)) {
              return AppLocalizations.of(context).lcRequired;
            }
            if (value != null && value.isNotEmpty) {
              if (double.tryParse(value) == null) {
                return AppLocalizations.of(context).lcInvalidNumber;
              }
              if (double.parse(value) < 0) {
                return AppLocalizations.of(context).lcPositiveNumber;
              }
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildExportButtons() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _isExporting ? null : _exportAsExcel,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF4ECDC4),
          foregroundColor: Colors.white,
          disabledBackgroundColor: const Color(0xFF2A3142),
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
        ),
        icon: _isExporting
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : const Icon(Icons.table_chart, size: 20),
        label: Text(
          _isExporting
              ? AppLocalizations.of(context).lcExporting
              : AppLocalizations.of(context).lcExportExcel,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildRateTypeButton(String label, InterestRateType type) {
    final isSelected = _rateType == type;
    return GestureDetector(
      onTap: () {
        setState(() {
          _rateType = type;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF4ECDC4) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: isSelected ? Colors.white : const Color(0xFF9CA3AF),
            fontSize: 14,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCards() {
    final standard = _comparison!.standardScenario;
    final reduceTerm = _comparison!.reduceTermScenario;
    final reducePayment = _comparison!.reducePaymentScenario;
    final hasExtraPayment = reduceTerm.monthlyExtraPayment > 0 ||
        reduceTerm.earlyPayments.isNotEmpty;

    return Column(
      children: [
        // Standard scenario
        Row(
          children: [
            Expanded(
              child: _buildSummaryCard(
                title: AppLocalizations.of(context).loanCalcStandardMonthly,
                value: _formatCurrency(standard.payments.first.payment),
                color: const Color(0xFF9CA3AF),
                icon: Icons.calendar_month,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildSummaryCard(
                title: AppLocalizations.of(context).loanCalcStandardInterest,
                value: _formatCurrency(standard.totalInterestPaid),
                color: const Color(0xFFFF6B6B),
                icon: Icons.trending_up,
              ),
            ),
          ],
        ),
        if (hasExtraPayment) ...[
          const SizedBox(height: 12),
          // Reduce Term Strategy
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1E2432),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: const Color(0xFF4ECDC4).withValues(alpha: 0.3),
                  width: 2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.speed, color: Color(0xFF4ECDC4), size: 20),
                    const SizedBox(width: 8),
                    Text(
                      AppLocalizations.of(context).lcReduceTermStrategy,
                      style: const TextStyle(
                        color: Color(0xFF4ECDC4),
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                        child: _buildCompactStat(
                            AppLocalizations.of(context).lcTimeSaved,
                            AppLocalizations.of(context).lcMonthsShort(
                                _comparison!.reduceTermTimeSaved))),
                    Expanded(
                        child: _buildCompactStat(
                            AppLocalizations.of(context).lcInterestSaved,
                            _formatCurrency(
                                _comparison!.reduceTermInterestSavings))),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Reduce Payment Strategy
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1E2432),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: const Color(0xFFFFB84D).withValues(alpha: 0.3),
                  width: 2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.payments,
                        color: Color(0xFFFFB84D), size: 20),
                    const SizedBox(width: 8),
                    Text(
                      AppLocalizations.of(context).lcReducePaymentStrategy,
                      style: const TextStyle(
                        color: Color(0xFFFFB84D),
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                        child: _buildCompactStat(
                            AppLocalizations.of(context).lcNewPayment,
                            _formatCurrency(
                                reducePayment.payments.last.payment))),
                    Expanded(
                        child: _buildCompactStat(
                            AppLocalizations.of(context).lcInterestSaved,
                            _formatCurrency(
                                _comparison!.reducePaymentInterestSavings))),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildCompactStat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF9CA3AF),
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard({
    required String title,
    required String value,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2432),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFF9CA3AF),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabView() {
    return SizedBox(
      height: 800, // Fixed height to constrain the Expanded widgets
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1E2432),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            // Header with title and graph selector
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    AppLocalizations.of(context).lcAmortization,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF14161F),
                      borderRadius: BorderRadius.circular(8),
                      border:
                          Border.all(color: const Color(0xFF4ECDC4), width: 1),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                        value: _selectedGraphType,
                        dropdownColor: const Color(0xFF14161F),
                        style:
                            const TextStyle(color: Colors.white, fontSize: 12),
                        icon: const Icon(Icons.arrow_drop_down,
                            color: Color(0xFF4ECDC4), size: 20),
                        items: [
                          DropdownMenuItem(
                              value: 0,
                              child: Text(AppLocalizations.of(context)
                                  .loanCalcBalance)),
                          DropdownMenuItem(
                              value: 1,
                              child: Text(AppLocalizations.of(context)
                                  .loanCalcPrincipalInterest)),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _selectedGraphType = value!;
                          });
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Graph (top half - 50%)
            Expanded(
              flex: 1,
              child: _buildChart(),
            ),
            const Divider(color: Color(0xFF2A3142), height: 1),
            // Amortization list (bottom half - 50%)
            Expanded(
              flex: 1,
              child: _buildAmortizationList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChart() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: _selectedGraphType == 0
          ? _buildBalanceLineChart()
          : _buildPrincipalInterestStackedChart(),
    );
  }

  Widget _buildAmortizationList() {
    final scenario = _comparison!.acceleratedScenario.monthlyExtraPayment > 0 ||
            _comparison!.acceleratedScenario.earlyPayments.isNotEmpty
        ? _comparison!.acceleratedScenario
        : _comparison!.standardScenario;

    // Filter payments based on view mode
    final payments = _showMonthlyView
        ? scenario.payments
        : scenario.payments
            .where((p) =>
                p.month % 12 == 0 || p.month == scenario.payments.last.month)
            .toList();

    return Column(
      children: [
        // Toggle button for month/year view
        Padding(
          padding: const EdgeInsets.all(16),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFF1E2432),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF4ECDC4), width: 1.5),
            ),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _showMonthlyView = true;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: _showMonthlyView
                            ? const Color(0xFF4ECDC4)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        AppLocalizations.of(context).projMonthly,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _showMonthlyView
                              ? const Color(0xFF14161F)
                              : const Color(0xFF9CA3AF),
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _showMonthlyView = false;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: !_showMonthlyView
                            ? const Color(0xFF4ECDC4)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        AppLocalizations.of(context).lcYearly,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: !_showMonthlyView
                              ? const Color(0xFF14161F)
                              : const Color(0xFF9CA3AF),
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            controller: _amortizationScrollController,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: payments.length,
            itemBuilder: (context, index) {
              final payment = payments[index];
              final isSelected = _selectedPaymentIndex != null &&
                  payment.month == _selectedPaymentIndex;
              return _buildPaymentRow(payment, isSelected);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentRow(LoanPayment payment, bool isSelected) {
    final hasOneTimePayment = payment.oneTimePayment > 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isSelected
            ? const Color(0xFF4ECDC4).withValues(alpha: 0.15)
            : const Color(0xFF14161F),
        borderRadius: BorderRadius.circular(12),
        border: hasOneTimePayment
            ? Border.all(
                color: const Color(0xFFFFB84D).withValues(alpha: 0.5),
                width: 2,
              )
            : isSelected
                ? Border.all(
                    color: const Color(0xFF4ECDC4),
                    width: 2,
                  )
                : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(
                    _formatMonthDisplay(payment.month),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (hasOneTimePayment) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFB84D).withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        AppLocalizations.of(context).lcEarlyPayment,
                        style: const TextStyle(
                          color: Color(0xFFFFB84D),
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              Text(
                _formatCurrency(payment.totalPayment),
                style: TextStyle(
                  color: hasOneTimePayment
                      ? const Color(0xFFFFB84D)
                      : const Color(0xFF4ECDC4),
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildPaymentDetail(
                  AppLocalizations.of(context).projPrincipal,
                  _formatCurrency(payment.principal),
                  const Color(0xFF4ECDC4),
                ),
              ),
              Expanded(
                child: _buildPaymentDetail(
                  AppLocalizations.of(context).projInterest,
                  _formatCurrency(payment.interest),
                  const Color(0xFFFF6B6B),
                ),
              ),
            ],
          ),
          if (payment.extraPayment > 0 || payment.oneTimePayment > 0) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                if (payment.extraPayment > 0)
                  Expanded(
                    child: _buildPaymentDetail(
                      AppLocalizations.of(context).lcExtraPayment,
                      _formatCurrency(payment.extraPayment),
                      const Color(0xFF4ECDC4),
                    ),
                  ),
                if (payment.oneTimePayment > 0)
                  Expanded(
                    child: _buildPaymentDetail(
                      AppLocalizations.of(context).lcOneTimePayment,
                      _formatCurrency(payment.oneTimePayment),
                      const Color(0xFFFFB84D),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          _buildPaymentDetail(
            AppLocalizations.of(context).lcRemaining,
            _formatCurrency(payment.remainingBalance),
            const Color(0xFF9CA3AF),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentDetail(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF9CA3AF),
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildBalanceLineChart() {
    final standard = _comparison!.standardScenario;
    final reduceTerm = _comparison!.reduceTermScenario;
    final reducePayment = _comparison!.reducePaymentScenario;
    final hasExtraPayment = reduceTerm.monthlyExtraPayment > 0 ||
        reduceTerm.earlyPayments.isNotEmpty;

    // Sample data points (every 12 months for performance)
    final sampleInterval = 12;
    final maxPoints = (standard.payments.length / sampleInterval).ceil();

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: true,
          horizontalInterval:
              _getBalanceInterval(standard.payments.first.remainingBalance),
          verticalInterval: (maxPoints / 5).ceilToDouble(),
          getDrawingHorizontalLine: (value) => FlLine(
            color: const Color(0xFF2A3142).withValues(alpha: 0.3),
            strokeWidth: 1,
          ),
          getDrawingVerticalLine: (value) => FlLine(
            color: const Color(0xFF2A3142).withValues(alpha: 0.3),
            strokeWidth: 1,
          ),
        ),
        titlesData: FlTitlesData(
          show: true,
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              interval: (maxPoints / 5).ceilToDouble(),
              getTitlesWidget: (value, meta) {
                final monthIndex = value.toInt() * sampleInterval;
                final years = (monthIndex / 12).floor();
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    '${years}y',
                    style:
                        const TextStyle(color: Color(0xFF9CA3AF), fontSize: 10),
                  ),
                );
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval:
                  _getBalanceInterval(standard.payments.first.remainingBalance),
              reservedSize: 50,
              getTitlesWidget: (value, meta) {
                return Text(
                  NumberFormat.compact().format(value),
                  style:
                      const TextStyle(color: Color(0xFF9CA3AF), fontSize: 10),
                );
              },
            ),
          ),
        ),
        borderData: FlBorderData(
          show: true,
          border: Border.all(color: const Color(0xFF2A3142)),
        ),
        minX: 0,
        maxX: maxPoints.toDouble() - 1,
        minY: 0,
        maxY: standard.payments.first.remainingBalance * 1.1,
        lineBarsData: [
          _createBalanceLineData(
              standard.payments, const Color(0xFF9CA3AF), sampleInterval),
          if (hasExtraPayment)
            _createBalanceLineData(
                reduceTerm.payments, const Color(0xFF4ECDC4), sampleInterval),
          if (hasExtraPayment)
            _createBalanceLineData(reducePayment.payments,
                const Color(0xFFFFB84D), sampleInterval),
        ],
        lineTouchData: LineTouchData(
          enabled: true,
          touchCallback: (FlTouchEvent event, LineTouchResponse? response) {
            if (response != null &&
                response.lineBarSpots != null &&
                response.lineBarSpots!.isNotEmpty) {
              final spot = response.lineBarSpots!.first;
              final monthIndex = (spot.x.toInt() * sampleInterval)
                  .clamp(0, standard.payments.length - 1);
              setState(() {
                _selectedPaymentIndex = monthIndex + 1; // month is 1-indexed
              });
              _scrollToPayment(monthIndex);
            }
          },
          touchTooltipData: LineTouchTooltipData(
            getTooltipItems: (List<LineBarSpot> touchedSpots) {
              return touchedSpots.map((spot) {
                final monthIndex = spot.x.toInt() * sampleInterval;
                final years = (monthIndex / 12).floor();
                final months = monthIndex % 12;
                final t = AppLocalizations.of(context);
                final period = years > 0
                    ? t.lcPeriodYearsMonths(years, months)
                    : t.lcPeriodMonths(months);

                String strategyName;
                if (spot.barIndex == 0) {
                  strategyName = t.lcStandard;
                } else if (spot.barIndex == 1) {
                  strategyName = t.lcReduceTerm;
                } else {
                  strategyName = t.lcReducePayment;
                }

                return LineTooltipItem(
                  '$strategyName\\n$period\\n${_formatCurrency(spot.y)}',
                  const TextStyle(color: Colors.white, fontSize: 11),
                );
              }).toList();
            },
          ),
        ),
      ),
    );
  }

  LineChartBarData _createBalanceLineData(
      List<LoanPayment> payments, Color color, int sampleInterval) {
    final spots = <FlSpot>[];
    for (int i = 0; i < payments.length; i += sampleInterval) {
      final spotIndex = i ~/ sampleInterval;
      spots.add(FlSpot(spotIndex.toDouble(), payments[i].remainingBalance));
    }
    // Add final payment
    if (payments.length % sampleInterval != 0) {
      final finalIndex = (payments.length / sampleInterval).floor();
      spots.add(FlSpot(finalIndex.toDouble(), payments.last.remainingBalance));
    }

    return LineChartBarData(
      spots: spots,
      isCurved: true,
      color: color,
      barWidth: 3,
      isStrokeCapRound: true,
      dotData: FlDotData(
        show: true,
        getDotPainter: (spot, percent, barData, index) {
          return FlDotCirclePainter(
            radius: 3,
            color: color,
            strokeWidth: 0,
          );
        },
      ),
      belowBarData: BarAreaData(show: false),
    );
  }

  double _getBalanceInterval(double maxBalance) {
    if (maxBalance > 100000) return 50000;
    if (maxBalance > 50000) return 25000;
    if (maxBalance > 20000) return 10000;
    return 5000;
  }

  void _scrollToPayment(int monthIndex) {
    final scenario = _comparison!.acceleratedScenario.monthlyExtraPayment > 0 ||
            _comparison!.acceleratedScenario.earlyPayments.isNotEmpty
        ? _comparison!.acceleratedScenario
        : _comparison!.standardScenario;

    final payments = _showMonthlyView
        ? scenario.payments
        : scenario.payments
            .where((p) =>
                p.month % 12 == 0 || p.month == scenario.payments.last.month)
            .toList();

    // Find the index in the filtered list
    final targetMonth = monthIndex + 1;
    final listIndex = payments.indexWhere((p) => p.month == targetMonth);

    if (listIndex >= 0 && _amortizationScrollController.hasClients) {
      final itemHeight = 180.0; // Approximate height of each payment row
      final scrollPosition = listIndex * itemHeight;
      _amortizationScrollController.animateTo(
        scrollPosition,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  Widget _buildPrincipalInterestStackedChart() {
    final scenario = _comparison!.acceleratedScenario.monthlyExtraPayment > 0 ||
            _comparison!.acceleratedScenario.earlyPayments.isNotEmpty
        ? _comparison!.reduceTermScenario
        : _comparison!.standardScenario;

    // Sample data points (every 12 months for performance)
    final sampleInterval = 12;
    final maxPoints = (scenario.payments.length / sampleInterval).ceil();
    final maxPayment = scenario.payments
        .map((p) => p.principal + p.interest)
        .reduce((a, b) => a > b ? a : b);

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: true,
          horizontalInterval: _getPaymentInterval(maxPayment),
          verticalInterval: (maxPoints / 5).ceilToDouble(),
          getDrawingHorizontalLine: (value) => FlLine(
            color: const Color(0xFF2A3142).withValues(alpha: 0.3),
            strokeWidth: 1,
          ),
          getDrawingVerticalLine: (value) => FlLine(
            color: const Color(0xFF2A3142).withValues(alpha: 0.3),
            strokeWidth: 1,
          ),
        ),
        titlesData: FlTitlesData(
          show: true,
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              interval: (maxPoints / 5).ceilToDouble(),
              getTitlesWidget: (value, meta) {
                final monthIndex = value.toInt() * sampleInterval;
                final years = (monthIndex / 12).floor();
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    '${years}y',
                    style:
                        const TextStyle(color: Color(0xFF9CA3AF), fontSize: 10),
                  ),
                );
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: _getPaymentInterval(maxPayment),
              reservedSize: 50,
              getTitlesWidget: (value, meta) {
                return Text(
                  NumberFormat.compact().format(value),
                  style:
                      const TextStyle(color: Color(0xFF9CA3AF), fontSize: 10),
                );
              },
            ),
          ),
        ),
        borderData: FlBorderData(
          show: true,
          border: Border.all(color: const Color(0xFF2A3142)),
        ),
        minX: 0,
        maxX: maxPoints.toDouble() - 1,
        minY: 0,
        maxY: maxPayment * 1.1,
        lineBarsData: [
          // Total (Principal + Interest) as filled area
          _createStackedAreaData(scenario.payments, sampleInterval, true),
          // Principal only as filled area on top
          _createStackedAreaData(scenario.payments, sampleInterval, false),
        ],
        lineTouchData: LineTouchData(
          enabled: true,
          touchCallback: (FlTouchEvent event, LineTouchResponse? response) {
            if (response != null &&
                response.lineBarSpots != null &&
                response.lineBarSpots!.isNotEmpty) {
              final spot = response.lineBarSpots!.first;
              final monthIndex = (spot.x.toInt() * sampleInterval)
                  .clamp(0, scenario.payments.length - 1);
              setState(() {
                _selectedPaymentIndex = monthIndex + 1;
              });
              _scrollToPayment(monthIndex);
            }
          },
          touchTooltipData: LineTouchTooltipData(
            getTooltipItems: (List<LineBarSpot> touchedSpots) {
              if (touchedSpots.isEmpty) return [];
              final spot = touchedSpots.first;
              final monthIndex = spot.x.toInt() * sampleInterval;
              final payment = scenario
                  .payments[monthIndex.clamp(0, scenario.payments.length - 1)];
              final years = (monthIndex / 12).floor();
              final months = monthIndex % 12;
              final period = years > 0 ? '${years}y ${months}m' : '${months}m';

              return [
                LineTooltipItem(
                  '$period\\nPrincipal: ${_formatCurrency(payment.principal)}\\nInterest: ${_formatCurrency(payment.interest)}',
                  const TextStyle(color: Colors.white, fontSize: 11),
                ),
              ];
            },
          ),
        ),
      ),
    );
  }

  LineChartBarData _createStackedAreaData(
      List<LoanPayment> payments, int sampleInterval, bool isTotal) {
    final spots = <FlSpot>[];
    for (int i = 0; i < payments.length; i += sampleInterval) {
      final spotIndex = i ~/ sampleInterval;
      final payment = payments[i];
      final value =
          isTotal ? payment.principal + payment.interest : payment.principal;
      spots.add(FlSpot(spotIndex.toDouble(), value));
    }
    // Add final payment
    if (payments.length % sampleInterval != 0) {
      final finalIndex = (payments.length / sampleInterval).floor();
      final payment = payments.last;
      final value =
          isTotal ? payment.principal + payment.interest : payment.principal;
      spots.add(FlSpot(finalIndex.toDouble(), value));
    }

    return LineChartBarData(
      spots: spots,
      isCurved: true,
      color: isTotal ? const Color(0xFFFF6B6B) : const Color(0xFF4ECDC4),
      barWidth: 0,
      isStrokeCapRound: true,
      dotData: const FlDotData(show: false),
      belowBarData: BarAreaData(
        show: true,
        color: isTotal
            ? const Color(0xFFFF6B6B).withValues(alpha: 0.3)
            : const Color(0xFF4ECDC4).withValues(alpha: 0.5),
      ),
    );
  }

  double _getPaymentInterval(double maxPayment) {
    if (maxPayment > 5000) return 2000;
    if (maxPayment > 2000) return 1000;
    if (maxPayment > 1000) return 500;
    return 200;
  }
}

// Early Payment Dialog
class _EarlyPaymentDialog extends StatefulWidget {
  final List<EarlyPayment> existingPayments;
  final int maxMonths;
  final String currencySymbol;
  final Function(List<EarlyPayment>) onSave;

  const _EarlyPaymentDialog({
    required this.existingPayments,
    required this.maxMonths,
    required this.currencySymbol,
    required this.onSave,
  });

  @override
  State<_EarlyPaymentDialog> createState() => _EarlyPaymentDialogState();
}

class _EarlyPaymentDialogState extends State<_EarlyPaymentDialog> {
  late List<EarlyPayment> _payments;
  final _monthController = TextEditingController();
  final _amountController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _payments = List.from(widget.existingPayments);
    _payments.sort((a, b) => a.month.compareTo(b.month));
  }

  @override
  void dispose() {
    _monthController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  void _addPayment() {
    final month = int.tryParse(_monthController.text);
    final amount = double.tryParse(_amountController.text);

    if (month != null &&
        amount != null &&
        month > 0 &&
        month <= widget.maxMonths &&
        amount > 0) {
      setState(() {
        _payments.add(EarlyPayment(month: month, amount: amount));
        _payments.sort((a, b) => a.month.compareTo(b.month));
        _monthController.clear();
        _amountController.clear();
      });
    }
  }

  void _removePayment(int index) {
    setState(() {
      _payments.removeAt(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF1E2432),
      title: Text(
        AppLocalizations.of(context).lcOneTimeEarly,
        style: const TextStyle(color: Colors.white),
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _monthController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(context).loanCalcMonth,
                      labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                      hintText: '1-${widget.maxMonths}',
                      hintStyle: const TextStyle(color: Color(0xFF6B7280)),
                      filled: true,
                      fillColor: const Color(0xFF14161F),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _amountController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(context).commonAmount,
                      labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                      prefixText: '${widget.currencySymbol} ',
                      prefixStyle: const TextStyle(color: Color(0xFF4ECDC4)),
                      filled: true,
                      fillColor: const Color(0xFF14161F),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: _addPayment,
                  icon: const Icon(Icons.add_circle, color: Color(0xFF4ECDC4)),
                  iconSize: 32,
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_payments.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24.0),
                child: Text(
                  AppLocalizations.of(context).lcNoEarly,
                  style: const TextStyle(
                    color: Color(0xFF9CA3AF),
                    fontSize: 14,
                  ),
                ),
              )
            else
              Container(
                constraints: const BoxConstraints(maxHeight: 200),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _payments.length,
                  itemBuilder: (context, index) {
                    final payment = _payments[index];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF14161F),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFB84D)
                                  .withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'M${payment.month}',
                              style: const TextStyle(
                                color: Color(0xFFFFB84D),
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              '${widget.currencySymbol}${payment.amount.toStringAsFixed(2)}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => _removePayment(index),
                            icon: const Icon(Icons.delete_outline,
                                color: Color(0xFFFF6B6B)),
                          ),
                        ],
                      ),
                    );
                  },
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
          onPressed: () {
            widget.onSave(_payments);
            Navigator.pop(context);
          },
          child: Text(
            AppLocalizations.of(context).commonSave,
            style: const TextStyle(color: Color(0xFF4ECDC4)),
          ),
        ),
      ],
    );
  }
}

// Interactive widget for balance chart with touch tooltip
class InteractiveBalanceChart extends StatefulWidget {
  final List<LoanPayment> standardPayments;
  final List<LoanPayment>? reduceTermPayments;
  final List<LoanPayment>? reducePaymentPayments;
  final String Function(double) formatCurrency;

  const InteractiveBalanceChart({
    super.key,
    required this.standardPayments,
    this.reduceTermPayments,
    this.reducePaymentPayments,
    required this.formatCurrency,
  });

  @override
  State<InteractiveBalanceChart> createState() =>
      _InteractiveBalanceChartState();
}

class _InteractiveBalanceChartState extends State<InteractiveBalanceChart> {
  Offset? _touchPosition;
  int? _selectedYearIndex;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTapDown: (details) {
            _updateSelection(details.localPosition);
          },
          onPanUpdate: (details) {
            _updateSelection(details.localPosition);
          },
          onPanEnd: (_) {
            setState(() {
              _touchPosition = null;
              _selectedYearIndex = null;
            });
          },
          child: Stack(
            children: [
              SizedBox(
                height: 300,
                child: CustomPaint(
                  size: const Size(double.infinity, 300),
                  painter: BalanceChartPainter(
                    standardPayments: widget.standardPayments,
                    reduceTermPayments: widget.reduceTermPayments,
                    reducePaymentPayments: widget.reducePaymentPayments,
                    selectedYearIndex: _selectedYearIndex,
                  ),
                ),
              ),
              if (_touchPosition != null && _selectedYearIndex != null)
                Positioned(
                  left: _touchPosition!.dx + 10,
                  top: _touchPosition!.dy,
                  child: _buildTooltip(),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 16,
          runSpacing: 8,
          children: [
            _buildLegendItem('Standard', const Color(0xFF9CA3AF)),
            if (widget.reduceTermPayments != null) ...[
              _buildLegendItem('Reduce Term', const Color(0xFF4ECDC4)),
              _buildLegendItem('Reduce Payment', const Color(0xFFFFB84D)),
            ],
          ],
        ),
      ],
    );
  }

  void _updateSelection(Offset localPosition) {
    const chartLeft = 60.0;
    const chartTop = 30.0;
    final chartRight = context.size!.width - 10.0;
    final chartBottom = 300.0 - 50.0;
    final chartWidth = chartRight - chartLeft;

    if (localPosition.dx < chartLeft ||
        localPosition.dx > chartRight ||
        localPosition.dy < chartTop ||
        localPosition.dy > chartBottom) {
      setState(() {
        _touchPosition = null;
        _selectedYearIndex = null;
      });
      return;
    }

    final maxYears = (widget.standardPayments.length / 12).ceil();
    final relativeX = localPosition.dx - chartLeft;
    final yearPosition = (relativeX / chartWidth) * maxYears;
    final nearestYear = yearPosition.round();

    setState(() {
      _touchPosition = localPosition;
      _selectedYearIndex = nearestYear;
    });
  }

  Widget _buildTooltip() {
    if (_selectedYearIndex == null) return const SizedBox.shrink();

    final monthIndex =
        (_selectedYearIndex! * 12).clamp(0, widget.standardPayments.length - 1);
    final standardPayment = widget.standardPayments[monthIndex];
    final date = DateTime.now().add(Duration(days: monthIndex * 30));
    final dateStr = '${_getMonthName(date.month)} ${date.year}';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2432),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFF4ECDC4), width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            dateStr,
            style: const TextStyle(
              color: Color(0xFF4ECDC4),
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          _buildTooltipRow(AppLocalizations.of(context).lcStandard,
              standardPayment.remainingBalance, const Color(0xFF9CA3AF)),
          if (widget.reduceTermPayments != null &&
              monthIndex < widget.reduceTermPayments!.length)
            _buildTooltipRow(
                AppLocalizations.of(context).lcReduceTerm,
                widget.reduceTermPayments![monthIndex].remainingBalance,
                const Color(0xFF4ECDC4)),
          if (widget.reducePaymentPayments != null &&
              monthIndex < widget.reducePaymentPayments!.length)
            _buildTooltipRow(
                AppLocalizations.of(context).lcReducePayment,
                widget.reducePaymentPayments![monthIndex].remainingBalance,
                const Color(0xFFFFB84D)),
        ],
      ),
    );
  }

  Widget _buildTooltipRow(String label, double value, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 12,
            height: 3,
            color: color,
          ),
          const SizedBox(width: 8),
          Text(
            '$label: ${widget.formatCurrency(value)}',
            style: const TextStyle(color: Colors.white, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16,
          height: 3,
          color: color,
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF9CA3AF),
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  String _getMonthName(int month) {
    return DateFormat.MMM(
            dateLocale(Localizations.localeOf(context).toString()))
        .format(DateTime(2000, month, 1));
  }
}

// Custom painter for balance over time chart
class BalanceChartPainter extends CustomPainter {
  final List<LoanPayment> standardPayments;
  final List<LoanPayment>? reduceTermPayments;
  final List<LoanPayment>? reducePaymentPayments;
  final int? selectedYearIndex;

  BalanceChartPainter({
    required this.standardPayments,
    this.reduceTermPayments,
    this.reducePaymentPayments,
    this.selectedYearIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final maxBalance = standardPayments.first.remainingBalance +
        standardPayments.first.payment;
    final maxYears = (standardPayments.length / 12).ceil();
    final maxMonths = standardPayments.length;

    // Chart area (leave margins for axes labels)
    const chartLeft = 60.0;
    const chartTop = 30.0;
    final chartRight = size.width - 10.0;
    final chartBottom = size.height - 50.0;
    final chartWidth = chartRight - chartLeft;
    final chartHeight = chartBottom - chartTop;

    // Background with light mint fill
    final bgPaint = Paint()
      ..color = const Color(0xFF4ECDC4).withValues(alpha: 0.05)
      ..style = PaintingStyle.fill;
    canvas.drawRect(
        Rect.fromLTRB(chartLeft, chartTop, chartRight, chartBottom), bgPaint);

    // Draw Y-axis labels (euros with K suffix)
    _drawYAxisLabels(canvas, chartLeft, chartTop, chartHeight, maxBalance);

    // Draw X-axis labels (years)
    _drawXAxisLabels(canvas, chartLeft, chartBottom, chartWidth, maxYears);

    // Draw grid lines
    _drawGrid(canvas, chartLeft, chartTop, chartRight, chartBottom, maxYears);

    // Draw filled area between standard and reduce term (if exists)
    if (reduceTermPayments != null) {
      _drawFilledArea(canvas, chartLeft, chartTop, chartWidth, chartHeight,
          maxBalance, maxMonths);
    }

    // Draw the main line with sample points
    _drawLineWithSamples(canvas, chartLeft, chartTop, chartWidth, chartHeight,
        maxBalance, maxMonths);

    // Draw axes
    final axisPaint = Paint()
      ..color = const Color(0xFF9CA3AF)
      ..strokeWidth = 2;

    canvas.drawLine(const Offset(chartLeft, chartTop),
        Offset(chartLeft, chartBottom), axisPaint);
    canvas.drawLine(Offset(chartLeft, chartBottom),
        Offset(chartRight, chartBottom), axisPaint);
  }

  void _drawYAxisLabels(Canvas canvas, double chartLeft, double chartTop,
      double chartHeight, double maxBalance) {
    const steps = 5;
    for (int i = 0; i <= steps; i++) {
      final value = (maxBalance / steps) * (steps - i);
      final y = chartTop + (chartHeight / steps) * i;

      // Format with K suffix
      String label;
      if (value >= 1000) {
        label = '${(value / 1000).toStringAsFixed(0)}k';
      } else {
        label = value.toStringAsFixed(0);
      }

      final textSpan = TextSpan(
        text: label,
        style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 11),
      );
      final textPainter = TextPainter(
        text: textSpan,
        textDirection: ui.TextDirection.ltr,
        textAlign: TextAlign.right,
      );
      textPainter.layout();
      textPainter.paint(
          canvas,
          Offset(
              chartLeft - textPainter.width - 8, y - textPainter.height / 2));
    }
  }

  void _drawXAxisLabels(Canvas canvas, double chartLeft, double chartBottom,
      double chartWidth, int maxYears) {
    const yearStep = 5; // Always use step of 5 years
    final steps = (maxYears / yearStep).ceil();

    for (int i = 0; i <= steps; i++) {
      final year = yearStep * i;
      if (year > maxYears) break;

      final x = chartLeft + (chartWidth / maxYears) * year;

      final textSpan = TextSpan(
        text: '$year',
        style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 11),
      );
      final textPainter = TextPainter(
        text: textSpan,
        textDirection: ui.TextDirection.ltr,
      );
      textPainter.layout();
      textPainter.paint(
          canvas, Offset(x - textPainter.width / 2, chartBottom + 10));
    }
  }

  void _drawGrid(Canvas canvas, double chartLeft, double chartTop,
      double chartRight, double chartBottom, int maxYears) {
    final gridPaint = Paint()
      ..color = const Color(0xFF2A3142).withValues(alpha: 0.3)
      ..strokeWidth = 0.5;

    // Horizontal grid lines
    const ySteps = 5;
    final yStepHeight = (chartBottom - chartTop) / ySteps;
    for (int i = 0; i <= ySteps; i++) {
      final y = chartTop + yStepHeight * i;
      canvas.drawLine(Offset(chartLeft, y), Offset(chartRight, y), gridPaint);
    }

    // Vertical grid lines (every 5 years)
    const yearStep = 5;
    final xStepWidth = (chartRight - chartLeft) / maxYears * yearStep;
    final steps = (maxYears / yearStep).ceil();
    for (int i = 0; i <= steps; i++) {
      final x = chartLeft + xStepWidth * i;
      canvas.drawLine(Offset(x, chartTop), Offset(x, chartBottom), gridPaint);
    }
  }

  void _drawFilledArea(Canvas canvas, double chartLeft, double chartTop,
      double chartWidth, double chartHeight, double maxBalance, int maxMonths) {
    final payments = reduceTermPayments!;

    final fillPath = Path();

    // Start from first point of reduce term
    final startX = chartLeft;
    final startY = chartTop +
        chartHeight -
        (payments[0].remainingBalance / maxBalance) * chartHeight;
    fillPath.moveTo(startX, startY);

    // Follow reduce term line
    for (int i = 0; i < payments.length; i++) {
      final monthInYears = (i / 12);
      final x = chartLeft + (monthInYears / (maxMonths / 12)) * chartWidth;
      final y = chartTop +
          chartHeight -
          (payments[i].remainingBalance / maxBalance) * chartHeight;
      fillPath.lineTo(x, y);
    }

    // Go to corresponding point on standard line
    final reduceTermEndMonth = payments.length - 1;
    if (reduceTermEndMonth < standardPayments.length) {
      final monthInYears = (reduceTermEndMonth / 12);
      final x = chartLeft + (monthInYears / (maxMonths / 12)) * chartWidth;
      final standardY = chartTop +
          chartHeight -
          (standardPayments[reduceTermEndMonth].remainingBalance / maxBalance) *
              chartHeight;
      fillPath.lineTo(x, standardY);

      // Follow standard line backwards to start
      for (int i = reduceTermEndMonth; i >= 0; i--) {
        final monthInYears = (i / 12);
        final x = chartLeft + (monthInYears / (maxMonths / 12)) * chartWidth;
        final y = chartTop +
            chartHeight -
            (standardPayments[i].remainingBalance / maxBalance) * chartHeight;
        fillPath.lineTo(x, y);
      }
    }

    fillPath.close();

    final fillPaint = Paint()
      ..color = const Color(0xFF4ECDC4).withValues(alpha: 0.15)
      ..style = PaintingStyle.fill;

    canvas.drawPath(fillPath, fillPaint);
  }

  void _drawLineWithSamples(Canvas canvas, double chartLeft, double chartTop,
      double chartWidth, double chartHeight, double maxBalance, int maxMonths) {
    // Draw standard line
    _drawSingleLine(
        canvas,
        chartLeft,
        chartTop,
        chartWidth,
        chartHeight,
        maxBalance,
        maxMonths,
        standardPayments,
        const Color(0xFF9CA3AF),
        false);

    // Draw reduce term line if available
    if (reduceTermPayments != null) {
      _drawSingleLine(
          canvas,
          chartLeft,
          chartTop,
          chartWidth,
          chartHeight,
          maxBalance,
          maxMonths,
          reduceTermPayments!,
          const Color(0xFF4ECDC4),
          true);
    }

    // Draw reduce payment line if available
    if (reducePaymentPayments != null) {
      _drawSingleLine(
          canvas,
          chartLeft,
          chartTop,
          chartWidth,
          chartHeight,
          maxBalance,
          maxMonths,
          reducePaymentPayments!,
          const Color(0xFFFFB84D),
          true);
    }
  }

  void _drawSingleLine(
      Canvas canvas,
      double chartLeft,
      double chartTop,
      double chartWidth,
      double chartHeight,
      double maxBalance,
      int maxMonths,
      List<LoanPayment> payments,
      Color color,
      bool drawSamples) {
    // Draw line
    final linePaint = Paint()
      ..color = color
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    final path = Path();

    for (int i = 0; i < payments.length; i++) {
      final monthInYears = (i / 12);
      final x = chartLeft + (monthInYears / (maxMonths / 12)) * chartWidth;
      final y = chartTop +
          chartHeight -
          (payments[i].remainingBalance / maxBalance) * chartHeight;

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(path, linePaint);

    // Draw sample points every 12 months
    if (drawSamples) {
      final pointPaint = Paint()
        ..color = color
        ..style = PaintingStyle.fill;

      for (int i = 0; i < payments.length; i += 12) {
        final monthInYears = (i / 12);
        final x = chartLeft + (monthInYears / (maxMonths / 12)) * chartWidth;
        final y = chartTop +
            chartHeight -
            (payments[i].remainingBalance / maxBalance) * chartHeight;

        final isSelected =
            selectedYearIndex != null && (i / 12).round() == selectedYearIndex;
        canvas.drawCircle(Offset(x, y), isSelected ? 6 : 4, pointPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// Interactive widget for payment breakdown chart with touch tooltip
class InteractivePaymentBreakdownChart extends StatefulWidget {
  final List<LoanPayment> payments;
  final String Function(double) formatCurrency;

  const InteractivePaymentBreakdownChart({
    super.key,
    required this.payments,
    required this.formatCurrency,
  });

  @override
  State<InteractivePaymentBreakdownChart> createState() =>
      _InteractivePaymentBreakdownChartState();
}

class _InteractivePaymentBreakdownChartState
    extends State<InteractivePaymentBreakdownChart> {
  Offset? _touchPosition;
  int? _selectedMonth;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (details) {
        _updateSelection(details.localPosition, context);
      },
      onPanUpdate: (details) {
        _updateSelection(details.localPosition, context);
      },
      onPanEnd: (_) {
        setState(() {
          _touchPosition = null;
          _selectedMonth = null;
        });
      },
      onTapCancel: () {
        setState(() {
          _touchPosition = null;
          _selectedMonth = null;
        });
      },
      child: Stack(
        children: [
          CustomPaint(
            size: const Size(double.infinity, 200),
            painter: PaymentBreakdownChartPainter(
              payments: widget.payments,
              selectedMonth: _selectedMonth,
            ),
          ),
          if (_touchPosition != null && _selectedMonth != null)
            Positioned(
              left: _touchPosition!.dx,
              top: _touchPosition!.dy - 80,
              child: _buildTooltip(),
            ),
        ],
      ),
    );
  }

  void _updateSelection(Offset position, BuildContext context) {
    final renderBox = context.findRenderObject() as RenderBox;
    final size = renderBox.size;
    final sampleSize = (widget.payments.length / 50).ceil();

    // Chart area margins
    const chartLeft = 60.0;
    final chartRight = size.width - 10.0;
    final chartWidth = chartRight - chartLeft;

    // Check if touch is within chart area
    if (position.dx < chartLeft || position.dx > chartRight) {
      setState(() {
        _touchPosition = null;
        _selectedMonth = null;
      });
      return;
    }

    // Calculate which bar was touched (accounting for margins)
    final relativeX = position.dx - chartLeft;
    final index = ((relativeX / chartWidth) * widget.payments.length).floor();
    if (index >= 0 && index < widget.payments.length) {
      // Round to nearest sampled payment
      final sampledIndex = (index / sampleSize).round() * sampleSize;
      if (sampledIndex < widget.payments.length) {
        setState(() {
          _selectedMonth = sampledIndex;
          // Adjust tooltip position to prevent going off screen
          double tooltipX = position.dx;
          if (tooltipX < 80) tooltipX = 80;
          if (tooltipX > size.width - 80) tooltipX = size.width - 80;
          _touchPosition = Offset(tooltipX, position.dy);
        });
      }
    }
  }

  Widget _buildTooltip() {
    final payment = widget.payments[_selectedMonth!];
    final monthNumber = payment.month;
    final years = monthNumber ~/ 12;
    final months = monthNumber % 12;
    final t = AppLocalizations.of(context);
    final dateStr = years > 0
        ? t.lcTooltipYearsMonths(years, months)
        : t.lcTooltipMonths(months);
    final total = payment.principal + payment.interest;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2432),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFF4ECDC4), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            dateStr,
            style: const TextStyle(
              color: Color(0xFF4ECDC4),
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            t.lcPrincipalAmount(widget.formatCurrency(payment.principal)),
            style: const TextStyle(
              color: Color(0xFF4ECDC4),
              fontSize: 11,
            ),
          ),
          Text(
            t.lcInterestAmount(widget.formatCurrency(payment.interest)),
            style: const TextStyle(
              color: Color(0xFFFF6B6B),
              fontSize: 11,
            ),
          ),
          const Divider(color: Color(0xFF2A3142), height: 8),
          Text(
            t.lcTotalAmount(widget.formatCurrency(total)),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

// Custom painter for payment breakdown chart
class PaymentBreakdownChartPainter extends CustomPainter {
  final List<LoanPayment> payments;
  final int? selectedMonth;

  PaymentBreakdownChartPainter({
    required this.payments,
    this.selectedMonth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final maxPayment =
        payments.map((p) => p.payment).reduce((a, b) => a > b ? a : b);
    final maxYears = (payments.length / 12).ceil();

    // Chart area (leave margins for axes labels)
    const chartLeft = 60.0;
    const chartTop = 30.0;
    final chartRight = size.width - 10.0;
    final chartBottom = size.height - 50.0;
    final chartWidth = chartRight - chartLeft;
    final chartHeight = chartBottom - chartTop;

    // Background with light mint fill
    final bgPaint = Paint()
      ..color = const Color(0xFF4ECDC4).withValues(alpha: 0.05)
      ..style = PaintingStyle.fill;
    canvas.drawRect(
        Rect.fromLTRB(chartLeft, chartTop, chartRight, chartBottom), bgPaint);

    // Draw Y-axis labels (payment amounts with K suffix)
    _drawYAxisLabels(canvas, chartLeft, chartTop, chartHeight, maxPayment);

    // Draw X-axis labels (years)
    _drawXAxisLabels(canvas, chartLeft, chartBottom, chartWidth, maxYears);

    // Draw grid lines
    _drawGrid(canvas, chartLeft, chartTop, chartRight, chartBottom, maxYears);

    final barWidth = chartWidth / payments.length;
    final sampleSize =
        (payments.length / 50).ceil(); // Show every Nth payment for readability

    for (int i = 0; i < payments.length; i += sampleSize) {
      final payment = payments[i];
      final x = chartLeft + (i / payments.length) * chartWidth;
      final isSelected = selectedMonth != null && i == selectedMonth;

      // Draw principal (bottom)
      final principalHeight = (payment.principal / maxPayment) * chartHeight;
      final principalRect = Rect.fromLTWH(
        x,
        chartBottom - principalHeight,
        barWidth * sampleSize * 0.8,
        principalHeight,
      );
      canvas.drawRect(
        principalRect,
        Paint()
          ..color =
              isSelected ? const Color(0xFF6EEEE4) : const Color(0xFF4ECDC4),
      );

      // Draw interest (top)
      final interestHeight = (payment.interest / maxPayment) * chartHeight;
      final interestRect = Rect.fromLTWH(
        x,
        chartBottom - principalHeight - interestHeight,
        barWidth * sampleSize * 0.8,
        interestHeight,
      );
      canvas.drawRect(
        interestRect,
        Paint()
          ..color =
              isSelected ? const Color(0xFFFF8B8B) : const Color(0xFFFF6B6B),
      );
    }

    // Draw axes
    final axisPaint = Paint()
      ..color = const Color(0xFF9CA3AF)
      ..strokeWidth = 2;

    canvas.drawLine(const Offset(chartLeft, chartTop),
        Offset(chartLeft, chartBottom), axisPaint);
    canvas.drawLine(Offset(chartLeft, chartBottom),
        Offset(chartRight, chartBottom), axisPaint);
  }

  void _drawYAxisLabels(Canvas canvas, double chartLeft, double chartTop,
      double chartHeight, double maxPayment) {
    const steps = 5;
    for (int i = 0; i <= steps; i++) {
      final value = (maxPayment / steps) * (steps - i);
      final y = chartTop + (chartHeight / steps) * i;

      // Format with K suffix
      String label;
      if (value >= 1000) {
        label = '${(value / 1000).toStringAsFixed(0)}k';
      } else {
        label = value.toStringAsFixed(0);
      }

      final textSpan = TextSpan(
        text: label,
        style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 11),
      );
      final textPainter = TextPainter(
        text: textSpan,
        textDirection: ui.TextDirection.ltr,
        textAlign: TextAlign.right,
      );
      textPainter.layout();
      textPainter.paint(
          canvas,
          Offset(
              chartLeft - textPainter.width - 8, y - textPainter.height / 2));
    }
  }

  void _drawXAxisLabels(Canvas canvas, double chartLeft, double chartBottom,
      double chartWidth, int maxYears) {
    const yearStep = 5; // Always use step of 5 years
    final steps = (maxYears / yearStep).ceil();

    for (int i = 0; i <= steps; i++) {
      final year = yearStep * i;
      if (year > maxYears) break;

      final x = chartLeft + (chartWidth / maxYears) * year;

      final textSpan = TextSpan(
        text: '$year',
        style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 11),
      );
      final textPainter = TextPainter(
        text: textSpan,
        textDirection: ui.TextDirection.ltr,
      );
      textPainter.layout();
      textPainter.paint(
          canvas, Offset(x - textPainter.width / 2, chartBottom + 10));
    }
  }

  void _drawGrid(Canvas canvas, double chartLeft, double chartTop,
      double chartRight, double chartBottom, int maxYears) {
    final gridPaint = Paint()
      ..color = const Color(0xFF2A3142).withValues(alpha: 0.3)
      ..strokeWidth = 0.5;

    // Horizontal grid lines
    const ySteps = 5;
    final yStepHeight = (chartBottom - chartTop) / ySteps;
    for (int i = 0; i <= ySteps; i++) {
      final y = chartTop + yStepHeight * i;
      canvas.drawLine(Offset(chartLeft, y), Offset(chartRight, y), gridPaint);
    }

    // Vertical grid lines (every 5 years)
    const yearStep = 5;
    final xStepWidth = (chartRight - chartLeft) / maxYears * yearStep;
    final steps = (maxYears / yearStep).ceil();
    for (int i = 0; i <= steps; i++) {
      final x = chartLeft + xStepWidth * i;
      canvas.drawLine(Offset(x, chartTop), Offset(x, chartBottom), gridPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
// Chart type enum
