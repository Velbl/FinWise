import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/finance_data_provider.dart';
import '../services/finance_repository.dart';
import '../services/app_settings_service.dart';
import '../models/loan.dart';
import '../widgets/settings_button.dart';
import 'loan_detail_page.dart';
import 'loan_calculator_page.dart';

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

class _LoansPageState extends State<LoansPage> {
  final FinanceRepository _sheetsService = FinanceRepository();
  List<Loan> _loans = [];
  bool _isLoading = true;
  bool _hasChanges = false;
  String? _errorMessage;
  SortOrder _sortOrder = SortOrder.nameAsc;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadFromProvider();
    });
  }

  Future<void> _loadFromProvider() async {
    final provider = context.read<FinanceDataProvider>();
    await provider.loadLoans(forceRefresh: false);

    if (mounted && provider.loans != null) {
      setState(() {
        _loans = List.from(provider.loans!);
        _isLoading = false;
      });
    } else if (mounted) {
      setState(() {
        _errorMessage = 'Could not load loans. Check Excel sheet connection.';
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
      setState(() {
        _loans = List.from(provider.loans!);
        _isLoading = false;
      });
    } else if (mounted) {
      setState(() {
        _errorMessage = 'Could not load loans. Check Excel sheet connection.';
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
        const SnackBar(
          content: Row(
            children: [
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
              SizedBox(width: 12),
              Text('Saving loans...'),
            ],
          ),
          backgroundColor: Color(0xFF9B59B6),
          duration: Duration(seconds: 30),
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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white, size: 20),
                SizedBox(width: 12),
                Text('Loans saved successfully'),
              ],
            ),
            backgroundColor: Color(0xFF4ECDC4),
            duration: Duration(seconds: 2),
          ),
        );

        final provider = context.read<FinanceDataProvider>();
        provider.invalidateLoans();
        await provider.loadLoans(forceRefresh: true);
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
                Expanded(child: Text('Failed to save: $e')),
              ],
            ),
            backgroundColor: const Color(0xFFFF6B6B),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  void _addLoan() {
    final nameController = TextEditingController();
    final principalController = TextEditingController();
    final dateController = TextEditingController();
    final rateController = TextEditingController();
    DateTime? selectedDate;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF1E2432),
          title: const Text(
            'Add New Loan',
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
                    labelText: 'Loan Name',
                    hintText: 'e.g., Home Loan, Car Loan',
                    hintStyle:
                        TextStyle(color: Color(0xFF6B7280), fontSize: 12),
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
                    labelText: 'Principal Amount (Total Loan)',
                    hintText: 'Original loan amount',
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
                const SizedBox(height: 16),
                TextField(
                  controller: dateController,
                  readOnly: true,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Target Date',
                    hintText: 'When do you plan to pay off the loan?',
                    hintStyle:
                        TextStyle(color: Color(0xFF6B7280), fontSize: 12),
                    labelStyle: TextStyle(color: Color(0xFF9CA3AF)),
                    suffixIcon:
                        Icon(Icons.calendar_today, color: Color(0xFF9B59B6)),
                    enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF9B59B6)),
                    ),
                    focusedBorder: UnderlineInputBorder(
                      borderSide:
                          BorderSide(color: Color(0xFF9B59B6), width: 2),
                    ),
                  ),
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate:
                          DateTime.now().add(const Duration(days: 365)),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now()
                          .add(const Duration(days: 3650 * 3)), // 30 years
                      builder: (context, child) {
                        return Theme(
                          data: Theme.of(context).copyWith(
                            colorScheme: const ColorScheme.dark(
                              primary: Color(0xFF9B59B6),
                              surface: Color(0xFF1E2432),
                            ),
                          ),
                          child: child!,
                        );
                      },
                    );
                    if (date != null) {
                      setDialogState(() {
                        selectedDate = date;
                        dateController.text =
                            '${date.month}/${date.day}/${date.year}';
                      });
                    }
                  },
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: rateController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Interest Rate (% per year)',
                    hintText: 'Annual interest rate (enter 0 if none)',
                    hintStyle:
                        TextStyle(color: Color(0xFF6B7280), fontSize: 12),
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

                if (name.isNotEmpty && principal != null && principal > 0) {
                  final settings = AppSettingsService();
                  final principalInEur = settings.convertToEur(principal);

                  final newLoan = Loan(
                    id: '${name}_${DateTime.now().millisecondsSinceEpoch}',
                    name: name,
                    principalAmount: principalInEur,
                    targetDate: selectedDate,
                    monthlyPayment: 0.0,
                    interestRate: rate ?? 0,
                    outstandingBalance: principalInEur,
                    totalPaymentsMade: 0.0,
                  );

                  Navigator.pop(context);

                  // Use insertDimension to add row properly within the table
                  final success = await _sheetsService.addLoan(newLoan);

                  if (success) {
                    // Auto-create matching fixed expense for this loan's monthly payment
                    unawaited(_sheetsService.addOrUpdateLoanFixedExpense(
                      newLoan.name,
                      newLoan.monthlyPayment,
                    ));
                  }

                  if (success && mounted) {
                    // Refresh the loans list
                    final provider = context.read<FinanceDataProvider>();
                    provider.invalidateLoans();
                    provider.invalidateFixedExpenses();
                    await _loadLoans();

                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Loan added successfully'),
                        backgroundColor: Color(0xFF9B59B6),
                      ),
                    );
                  } else if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Failed to add loan'),
                        backgroundColor: Color(0xFFFF6B6B),
                      ),
                    );
                  }
                }
              },
              child: const Text(
                'Add',
                style: TextStyle(color: Color(0xFF9B59B6)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSortDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E2432),
        title: const Text(
          'Sort Loans',
          style: TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildSortOption('Name (A-Z)', SortOrder.nameAsc),
            _buildSortOption('Name (Z-A)', SortOrder.nameDesc),
            _buildSortOption(
                'Outstanding (Low to High)', SortOrder.outstandingAsc),
            _buildSortOption(
                'Outstanding (High to Low)', SortOrder.outstandingDesc),
          ],
        ),
      ),
    );
  }

  Widget _buildSortOption(String title, SortOrder order) {
    return ListTile(
      title: Text(
        title,
        style: const TextStyle(color: Colors.white),
      ),
      trailing: _sortOrder == order
          ? const Icon(Icons.check, color: Color(0xFF9B59B6))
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
    final settings = AppSettingsService();
    final sortedLoans = List<Loan>.from(_loans);

    switch (_sortOrder) {
      case SortOrder.nameAsc:
        sortedLoans.sort((a, b) => a.name.compareTo(b.name));
        break;
      case SortOrder.nameDesc:
        sortedLoans.sort((a, b) => b.name.compareTo(a.name));
        break;
      case SortOrder.outstandingAsc:
        sortedLoans.sort((a, b) => settings
            .convertFromEur(a.outstandingBalance)
            .compareTo(settings.convertFromEur(b.outstandingBalance)));
        break;
      case SortOrder.outstandingDesc:
        sortedLoans.sort((a, b) => settings
            .convertFromEur(b.outstandingBalance)
            .compareTo(settings.convertFromEur(a.outstandingBalance)));
        break;
    }

    return sortedLoans;
  }

  Future<void> _navigateToDetail(Loan loan) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => LoanDetailPage(
          loan: loan,
          allLoans: _loans,
        ),
      ),
    );

    if (result == true || mounted) {
      await _loadLoans();
    }
  }

  /// Slim action row shown in embedded mode (calculator, sort, conditional
  /// save) replacing the AppBar actions the container header doesn't host.
  Widget _buildEmbeddedToolbar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          IconButton(
            icon: const Icon(Icons.calculate_outlined, color: Colors.white),
            tooltip: 'Loan Calculator',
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
            tooltip: 'Sort',
            onPressed: _showSortDialog,
          ),
          if (_hasChanges)
            IconButton(
              icon: const Icon(Icons.save, color: Color(0xFF9B59B6)),
              tooltip: 'Save changes',
              onPressed: _saveLoans,
            ),
        ],
      ),
    );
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
                  title: const Text(
                    'Loans',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  actions: [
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
                            backgroundColor: Color(0xFF9B59B6),
                            duration: Duration(seconds: 30),
                          ),
                        );

                        final provider = context.read<FinanceDataProvider>();
                        provider.invalidateLoans();
                        await _loadLoans();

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
                              backgroundColor: Color(0xFF4ECDC4),
                              duration: Duration(seconds: 2),
                            ),
                          );
                        }
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.calculate_outlined,
                          color: Colors.white),
                      tooltip: 'Loan Calculator',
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
                        icon: const Icon(Icons.save, color: Color(0xFF9B59B6)),
                        onPressed: _saveLoans,
                      ),
                    const SettingsButton(),
                  ],
                ),
          body: Column(
            children: [
              if (widget.embedded) _buildEmbeddedToolbar(),
              Expanded(
                child: _isLoading
                    ? const Center(
                        child:
                            CircularProgressIndicator(color: Color(0xFF9B59B6)),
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
                                      backgroundColor: const Color(0xFF9B59B6),
                                      foregroundColor: Colors.white,
                                    ),
                                    child: const Text('Retry'),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : sortedLoans.isEmpty
                            ? Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: const [
                                    Icon(
                                      Icons.account_balance,
                                      size: 64,
                                      color: Color(0xFF9CA3AF),
                                    ),
                                    SizedBox(height: 16),
                                    Text(
                                      'No loans yet',
                                      style: TextStyle(
                                        color: Color(0xFF9CA3AF),
                                        fontSize: 18,
                                      ),
                                    ),
                                    SizedBox(height: 8),
                                    Text(
                                      'Tap + to add a loan',
                                      style: TextStyle(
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
                                            color: const Color(0xFF9B59B6)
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
                                                  const Text(
                                                    'Total Outstanding',
                                                    style: TextStyle(
                                                      color: Color(0xFF9CA3AF),
                                                      fontSize: 12,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    settings.formatCurrency(
                                                        totalOutstanding),
                                                    style: const TextStyle(
                                                      color: Color(0xFF9B59B6),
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
                                                  const Text(
                                                    'Monthly Payments',
                                                    style: TextStyle(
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
                                        final settings = AppSettingsService();

                                        return Container(
                                          margin:
                                              const EdgeInsets.only(bottom: 12),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF1E2432),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            border: Border.all(
                                              color: const Color(0xFF9B59B6)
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
                                                        const Color(0xFF2A2F3D),
                                                    color:
                                                        const Color(0xFF9B59B6),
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
                                                  'Outstanding: ${_formatNumber(settings.convertFromEur(loan.outstandingBalance))}',
                                                  style: const TextStyle(
                                                    color: Color(0xFF9B59B6),
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  'Principal: ${_formatNumber(settings.convertFromEur(loan.principalAmount))}',
                                                  style: const TextStyle(
                                                    color: Color(0xFF9CA3AF),
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            trailing: const Icon(
                                              Icons.chevron_right,
                                              color: Color(0xFF9B59B6),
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
            backgroundColor: const Color(0xFF9B59B6),
            child: const Icon(Icons.add, color: Colors.white),
          ),
          floatingActionButtonLocation:
              FloatingActionButtonLocation.centerFloat,
        );
      },
    );
  }
}
