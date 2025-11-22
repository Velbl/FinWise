import 'package:flutter/material.dart';
import '../models/loan_data.dart';
import '../services/app_settings_service.dart';

class LoanCalculatorPage extends StatefulWidget {
  const LoanCalculatorPage({super.key});

  @override
  State<LoanCalculatorPage> createState() => _LoanCalculatorPageState();
}

class _LoanCalculatorPageState extends State<LoanCalculatorPage> with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _apartmentPriceController = TextEditingController(text: '300000');
  final _downPaymentController = TextEditingController(text: '20');
  final _interestRateController = TextEditingController(text: '3.5');
  final _termYearsController = TextEditingController(text: '30');
  final _extraPaymentController = TextEditingController(text: '0');

  LoanComparison? _comparison;
  late TabController _tabController;
  bool _isCalculated = false;
  List<EarlyPayment> _earlyPayments = [];

  double get _loanAmount {
    final apartmentPrice = double.tryParse(_apartmentPriceController.text) ?? 0;
    final downPaymentPercent = double.tryParse(_downPaymentController.text) ?? 0;
    return LoanCalculator.calculateLoanAmount(
      apartmentPrice: apartmentPrice,
      downPaymentPercent: downPaymentPercent,
    );
  }

  double get _downPaymentAmount {
    final apartmentPrice = double.tryParse(_apartmentPriceController.text) ?? 0;
    final downPaymentPercent = double.tryParse(_downPaymentController.text) ?? 0;
    return LoanCalculator.calculateDownPayment(
      apartmentPrice: apartmentPrice,
      downPaymentPercent: downPaymentPercent,
    );
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _apartmentPriceController.dispose();
    _downPaymentController.dispose();
    _interestRateController.dispose();
    _termYearsController.dispose();
    _extraPaymentController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  void _calculateLoan() {
    if (_formKey.currentState!.validate()) {
      final loanAmount = _loanAmount;
      final interestRate = double.parse(_interestRateController.text);
      final termYears = int.parse(_termYearsController.text);
      final extraPayment = double.tryParse(_extraPaymentController.text) ?? 0;

      setState(() {
        _comparison = LoanCalculator.comparePaymentOptions(
          loanAmount: loanAmount,
          annualInterestRate: interestRate,
          termMonths: termYears * 12,
          monthlyExtraPayment: extraPayment,
          earlyPayments: _earlyPayments,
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
        title: const Text(
          'Loan Calculator',
          style: TextStyle(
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
            const Text(
              'Apartment Details',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),
            _buildTextField(
              controller: _apartmentPriceController,
              label: 'Total Apartment Price',
              prefix: currencySymbol,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}), // Refresh to update loan amount display
            ),
            const SizedBox(height: 16),
            _buildTextField(
              controller: _downPaymentController,
              label: 'Down Payment',
              suffix: '%',
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => setState(() {}), // Refresh to update loan amount display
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
                      const Text(
                        'Down Payment Amount:',
                        style: TextStyle(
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
                      const Text(
                        'Loan Amount:',
                        style: TextStyle(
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
            const Text(
              'Loan Terms',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _buildTextField(
              controller: _interestRateController,
              label: 'Annual Interest Rate',
              suffix: '%',
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 16),
            _buildTextField(
              controller: _termYearsController,
              label: 'Loan Term',
              suffix: 'years',
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 24),
            const Text(
              'Extra Payments (Optional)',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _buildTextField(
              controller: _extraPaymentController,
              label: 'Recurring Monthly Extra Payment',
              prefix: currencySymbol,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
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
                      ? 'Add One-Time Early Payments'
                      : 'Early Payments (${_earlyPayments.length})',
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
                child: const Text(
                  'Calculate',
                  style: TextStyle(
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
            prefixStyle: const TextStyle(color: Color(0xFF4ECDC4), fontSize: 16),
            suffixStyle: const TextStyle(color: Color(0xFF4ECDC4), fontSize: 16),
            filled: true,
            fillColor: const Color(0xFF14161F),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF2D3748), width: 1),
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
              return 'This field is required';
            }
            if (value != null && value.isNotEmpty) {
              if (double.tryParse(value) == null) {
                return 'Please enter a valid number';
              }
              if (double.parse(value) < 0) {
                return 'Please enter a positive number';
              }
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildSummaryCards() {
    final standard = _comparison!.standardScenario;
    final reduceTerm = _comparison!.reduceTermScenario;
    final reducePayment = _comparison!.reducePaymentScenario;
    final hasExtraPayment = reduceTerm.monthlyExtraPayment > 0 || reduceTerm.earlyPayments.isNotEmpty;

    return Column(
      children: [
        // Standard scenario
        Row(
          children: [
            Expanded(
              child: _buildSummaryCard(
                title: 'Standard Monthly',
                value: _formatCurrency(standard.payments.first.payment),
                color: const Color(0xFF9CA3AF),
                icon: Icons.calendar_month,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildSummaryCard(
                title: 'Standard Interest',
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
              border: Border.all(color: const Color(0xFF4ECDC4).withValues(alpha: 0.3), width: 2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.speed, color: Color(0xFF4ECDC4), size: 20),
                    const SizedBox(width: 8),
                    const Text(
                      'Reduce Term Strategy',
                      style: TextStyle(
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
                    Expanded(child: _buildCompactStat('Time Saved', '${_comparison!.reduceTermTimeSaved} mo')),
                    Expanded(child: _buildCompactStat('Interest Saved', _formatCurrency(_comparison!.reduceTermInterestSavings))),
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
              border: Border.all(color: const Color(0xFFFFA500).withValues(alpha: 0.3), width: 2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.payments, color: Color(0xFFFFA500), size: 20),
                    const SizedBox(width: 8),
                    const Text(
                      'Reduce Payment Strategy',
                      style: TextStyle(
                        color: Color(0xFFFFA500),
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _buildCompactStat('New Payment', _formatCurrency(reducePayment.payments.last.payment))),
                    Expanded(child: _buildCompactStat('Interest Saved', _formatCurrency(_comparison!.reducePaymentInterestSavings))),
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
    return Container(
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
          Container(
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: Color(0xFF2D3748),
                  width: 1,
                ),
              ),
            ),
            child: TabBar(
              controller: _tabController,
              indicatorColor: const Color(0xFF4ECDC4),
              labelColor: const Color(0xFF4ECDC4),
              unselectedLabelColor: const Color(0xFF9CA3AF),
              labelStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
              tabs: const [
                Tab(text: 'Amortization'),
                Tab(text: 'Charts'),
                Tab(text: 'Summary'),
              ],
            ),
          ),
          SizedBox(
            height: 500,
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildAmortizationTable(),
                _buildChartsView(),
                _buildSummaryView(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAmortizationTable() {
    final scenario = _comparison!.acceleratedScenario.monthlyExtraPayment > 0 ||
            _comparison!.acceleratedScenario.earlyPayments.isNotEmpty
        ? _comparison!.acceleratedScenario
        : _comparison!.standardScenario;

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: scenario.payments.length,
      itemBuilder: (context, index) {
        final payment = scenario.payments[index];
        return _buildPaymentRow(payment);
      },
    );
  }

  Widget _buildPaymentRow(LoanPayment payment) {
    final hasOneTimePayment = payment.oneTimePayment > 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF14161F),
        borderRadius: BorderRadius.circular(12),
        border: hasOneTimePayment
            ? Border.all(
                color: const Color(0xFFFFA500).withValues(alpha: 0.5),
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
                    'Month ${payment.month}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (hasOneTimePayment) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFA500).withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'Early Payment',
                        style: TextStyle(
                          color: Color(0xFFFFA500),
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
                  color: hasOneTimePayment ? const Color(0xFFFFA500) : const Color(0xFF4ECDC4),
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
                  'Principal',
                  _formatCurrency(payment.principal),
                  const Color(0xFF4ECDC4),
                ),
              ),
              Expanded(
                child: _buildPaymentDetail(
                  'Interest',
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
                      'Extra Payment',
                      _formatCurrency(payment.extraPayment),
                      const Color(0xFF4ECDC4),
                    ),
                  ),
                if (payment.oneTimePayment > 0)
                  Expanded(
                    child: _buildPaymentDetail(
                      'One-Time Payment',
                      _formatCurrency(payment.oneTimePayment),
                      const Color(0xFFFFA500),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          _buildPaymentDetail(
            'Remaining',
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

  Widget _buildChartsView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildBalanceChart(),
          const SizedBox(height: 24),
          _buildPaymentBreakdownChart(),
        ],
      ),
    );
  }

  Widget _buildBalanceChart() {
    final standard = _comparison!.standardScenario;
    final reduceTerm = _comparison!.reduceTermScenario;
    final reducePayment = _comparison!.reducePaymentScenario;
    final hasExtraPayment = reduceTerm.monthlyExtraPayment > 0 || reduceTerm.earlyPayments.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Remaining Balance Over Time',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 200,
          child: CustomPaint(
            size: const Size(double.infinity, 200),
            painter: BalanceChartPainter(
              standardPayments: standard.payments,
              reduceTermPayments: hasExtraPayment ? reduceTerm.payments : null,
              reducePaymentPayments: hasExtraPayment ? reducePayment.payments : null,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 16,
          runSpacing: 8,
          children: [
            _buildLegendItem('Standard', const Color(0xFF9CA3AF)),
            if (hasExtraPayment) ...[
              _buildLegendItem('Reduce Term (-${_comparison!.reduceTermTimeSaved}mo)', const Color(0xFF4ECDC4)),
              _buildLegendItem('Reduce Payment', const Color(0xFFFFA500)),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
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

  Widget _buildPaymentBreakdownChart() {
    final scenario = _comparison!.acceleratedScenario.monthlyExtraPayment > 0 ||
            _comparison!.acceleratedScenario.earlyPayments.isNotEmpty
        ? _comparison!.acceleratedScenario
        : _comparison!.standardScenario;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Principal vs Interest Over Time',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 200,
          child: CustomPaint(
            size: const Size(double.infinity, 200),
            painter: PaymentBreakdownChartPainter(
              payments: scenario.payments,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildLegendItem('Principal', const Color(0xFF4ECDC4)),
            const SizedBox(width: 24),
            _buildLegendItem('Interest', const Color(0xFFFF6B6B)),
          ],
        ),
      ],
    );
  }

  Widget _buildSummaryView() {
    final standard = _comparison!.standardScenario;
    final accelerated = _comparison!.acceleratedScenario;
    final hasExtraPayment = accelerated.monthlyExtraPayment > 0 || accelerated.earlyPayments.isNotEmpty;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildSummarySection(
          'Standard Payment Plan',
          [
            _buildSummaryRow('Monthly Payment', _formatCurrency(standard.payments.first.payment)),
            _buildSummaryRow('Number of Payments', '${standard.actualTermMonths} months'),
            _buildSummaryRow('Total Principal', _formatCurrency(standard.loanAmount)),
            _buildSummaryRow('Total Interest', _formatCurrency(standard.totalInterestPaid)),
            _buildSummaryRow('Total Paid', _formatCurrency(standard.totalPaid)),
          ],
        ),
        if (hasExtraPayment) ...[
          const SizedBox(height: 24),
          _buildSummarySection(
            'Accelerated Payment Plan',
            [
              _buildSummaryRow('Monthly Payment', _formatCurrency(accelerated.payments.first.payment)),
              if (accelerated.monthlyExtraPayment > 0)
                _buildSummaryRow('Extra Payment', _formatCurrency(accelerated.monthlyExtraPayment)),
              if (accelerated.monthlyExtraPayment > 0)
                _buildSummaryRow(
                    'Total Monthly', _formatCurrency(accelerated.payments.first.payment + accelerated.monthlyExtraPayment)),
              if (accelerated.earlyPayments.isNotEmpty)
                _buildSummaryRow('One-Time Payments', '${accelerated.earlyPayments.length} scheduled'),
              if (accelerated.totalEarlyPayments > 0)
                _buildSummaryRow('Total Early Payments', _formatCurrency(accelerated.totalEarlyPayments)),
              _buildSummaryRow('Number of Payments', '${accelerated.actualTermMonths} months'),
              _buildSummaryRow('Total Interest', _formatCurrency(accelerated.totalInterestPaid)),
              _buildSummaryRow('Total Paid', _formatCurrency(accelerated.totalPaid)),
            ],
          ),
          const SizedBox(height: 24),
          _buildSummarySection(
            'Savings',
            [
              _buildSummaryRow('Time Saved', '${_comparison!.timeSavedMonths} months', const Color(0xFF4ECDC4)),
              _buildSummaryRow('Interest Saved', _formatCurrency(_comparison!.interestSavings), const Color(0xFF4ECDC4)),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildSummarySection(String title, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF14161F),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, [Color? valueColor]) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF9CA3AF),
              fontSize: 14,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: valueColor ?? Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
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

    if (month != null && amount != null && month > 0 && month <= widget.maxMonths && amount > 0) {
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
      title: const Text(
        'One-Time Early Payments',
        style: TextStyle(color: Colors.white),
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
                      labelText: 'Month',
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
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'Amount',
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
              const Padding(
                padding: EdgeInsets.all(24.0),
                child: Text(
                  'No early payments scheduled',
                  style: TextStyle(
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
                              color: const Color(0xFFFFA500).withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'M${payment.month}',
                              style: const TextStyle(
                                color: Color(0xFFFFA500),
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
                            icon: const Icon(Icons.delete_outline, color: Color(0xFFFF6B6B)),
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
          child: const Text(
            'Cancel',
            style: TextStyle(color: Color(0xFF9CA3AF)),
          ),
        ),
        TextButton(
          onPressed: () {
            widget.onSave(_payments);
            Navigator.pop(context);
          },
          child: const Text(
            'Save',
            style: TextStyle(color: Color(0xFF4ECDC4)),
          ),
        ),
      ],
    );
  }
}

// Custom painter for balance over time chart
class BalanceChartPainter extends CustomPainter {
  final List<LoanPayment> standardPayments;
  final List<LoanPayment>? reduceTermPayments;
  final List<LoanPayment>? reducePaymentPayments;

  BalanceChartPainter({
    required this.standardPayments,
    this.reduceTermPayments,
    this.reducePaymentPayments,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final maxBalance = standardPayments.first.remainingBalance + standardPayments.first.payment;
    final maxMonths = standardPayments.length;

    // Draw standard scenario
    paint.color = const Color(0xFF9CA3AF);
    _drawLine(canvas, size, standardPayments, maxBalance, maxMonths, paint);

    // Draw reduce term scenario if available
    if (reduceTermPayments != null) {
      paint.color = const Color(0xFF4ECDC4);
      _drawLine(canvas, size, reduceTermPayments!, maxBalance, maxMonths, paint);

      // Draw time saved annotation
      final termEndX = (reduceTermPayments!.length / maxMonths) * size.width;
      final standardEndX = size.width;

      // Draw bracket showing time difference
      final bracketY = size.height * 0.9;
      final bracketPaint = Paint()
        ..color = const Color(0xFF4ECDC4)
        ..strokeWidth = 1
        ..style = PaintingStyle.stroke;

      // Horizontal line
      canvas.drawLine(
        Offset(termEndX, bracketY),
        Offset(standardEndX, bracketY),
        bracketPaint,
      );

      // End ticks
      canvas.drawLine(Offset(termEndX, bracketY - 5), Offset(termEndX, bracketY + 5), bracketPaint);
      canvas.drawLine(Offset(standardEndX, bracketY - 5), Offset(standardEndX, bracketY + 5), bracketPaint);
    }

    // Draw reduce payment scenario if available
    if (reducePaymentPayments != null) {
      paint.color = const Color(0xFFFFA500);
      _drawLine(canvas, size, reducePaymentPayments!, maxBalance, maxMonths, paint);
    }

    // Draw axes
    final axisPaint = Paint()
      ..color = const Color(0xFF2D3748)
      ..strokeWidth = 1;

    canvas.drawLine(
      Offset(0, size.height),
      Offset(size.width, size.height),
      axisPaint,
    );
    canvas.drawLine(
      const Offset(0, 0),
      Offset(0, size.height),
      axisPaint,
    );
  }

  void _drawLine(Canvas canvas, Size size, List<LoanPayment> payments, double maxBalance, int maxMonths, Paint paint) {
    final path = Path();

    for (int i = 0; i < payments.length; i++) {
      final x = (i / maxMonths) * size.width;
      final y = size.height - (payments[i].remainingBalance / maxBalance) * size.height;

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// Custom painter for payment breakdown chart
class PaymentBreakdownChartPainter extends CustomPainter {
  final List<LoanPayment> payments;

  PaymentBreakdownChartPainter({required this.payments});

  @override
  void paint(Canvas canvas, Size size) {
    final maxPayment = payments.map((p) => p.payment).reduce((a, b) => a > b ? a : b);
    final barWidth = size.width / payments.length;
    final sampleSize = (payments.length / 50).ceil(); // Show every Nth payment for readability

    for (int i = 0; i < payments.length; i += sampleSize) {
      final payment = payments[i];
      final x = (i / payments.length) * size.width;

      // Draw interest (bottom)
      final interestHeight = (payment.interest / maxPayment) * size.height;
      final interestRect = Rect.fromLTWH(
        x,
        size.height - interestHeight,
        barWidth * sampleSize * 0.8,
        interestHeight,
      );
      canvas.drawRect(
        interestRect,
        Paint()..color = const Color(0xFFFF6B6B),
      );

      // Draw principal (top)
      final principalHeight = (payment.principal / maxPayment) * size.height;
      final principalRect = Rect.fromLTWH(
        x,
        size.height - interestHeight - principalHeight,
        barWidth * sampleSize * 0.8,
        principalHeight,
      );
      canvas.drawRect(
        principalRect,
        Paint()..color = const Color(0xFF4ECDC4),
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
