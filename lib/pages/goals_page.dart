import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/finance_data_provider.dart';
import '../services/finance_repository.dart';
import '../services/app_settings_service.dart';
import '../l10n/app_localizations.dart';
import '../models/goal.dart';
import '../utils/month_date.dart';
import '../widgets/emergency_fund_card.dart';
import '../widgets/settings_button.dart';
import '../widgets/unsaved_changes_banner.dart';
import 'goal_detail_page.dart';
import 'segmented_domain_page.dart';

enum GoalSortOrder {
  nameAsc,
  nameDesc,
  progressAsc,
  progressDesc,
}

class GoalsPage extends StatefulWidget {
  /// When true the page renders without its own AppBar (no back button, no
  /// title) so it can sit inside a [SegmentedDomainPage] tab. Its Scaffold
  /// and FAB are kept; the lost AppBar actions (sort, conditional save) are
  /// relocated to a slim in-body toolbar.
  final bool embedded;

  const GoalsPage({super.key, this.embedded = false});

  @override
  State<GoalsPage> createState() => _GoalsPageState();
}

class _GoalsPageState extends State<GoalsPage> implements SegmentActionHost {
  final FinanceRepository _sheetsService = FinanceRepository();
  List<Goal> _goals = [];
  bool _isLoading = true;
  bool _hasChanges = false;
  String? _errorMessage;
  GoalSortOrder _sortOrder = GoalSortOrder.nameAsc;

  FinanceDataProvider? _provider;
  List<Goal>? _syncedGoals;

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

  /// Takes over new goals from the provider (after a write on this page, in a
  /// detail page or anywhere else), unless there are unsaved edits.
  void _onProviderChanged() {
    final goals = _provider?.goals;
    if (!mounted || goals == null || identical(goals, _syncedGoals)) return;
    if (_hasChanges) return;
    _syncedGoals = goals;
    setState(() {
      _goals = List.from(goals);
      _isLoading = false;
      _errorMessage = null;
    });
  }

  Future<void> _loadFromProvider() async {
    final provider = context.read<FinanceDataProvider>();
    await provider.loadGoals(forceRefresh: false);

    if (mounted && provider.goals != null) {
      _syncedGoals = provider.goals;
      setState(() {
        _goals = List.from(provider.goals!);
        _isLoading = false;
      });
    } else if (mounted) {
      setState(() {
        _errorMessage = AppLocalizations.of(context).goalsLoadError;
        _isLoading = false;
      });
    }
  }

  Future<void> _loadGoals() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final provider = context.read<FinanceDataProvider>();
    await provider.loadGoals(forceRefresh: true);

    if (mounted && provider.goals != null) {
      _syncedGoals = provider.goals;
      setState(() {
        _goals = List.from(provider.goals!);
        _isLoading = false;
      });
    } else if (mounted) {
      setState(() {
        _errorMessage = AppLocalizations.of(context).goalsLoadError;
        _isLoading = false;
      });
    }
  }

  Future<void> _saveGoals() async {
    if (!_hasChanges) return;

    final backupGoals = List<Goal>.from(_goals);

    setState(() {
      _hasChanges = false;
    });

    if (mounted) {}

    try {
      final success = await _sheetsService.updateGoals(_goals);

      if (!success) {
        throw Exception('Failed to save goals');
      }

      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();

        final provider = context.read<FinanceDataProvider>();
        await provider.invalidateGoals();
      }
    } catch (e) {
      setState(() {
        _goals.clear();
        _goals.addAll(backupGoals);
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

  /// Open the existing emergency fund in the goal detail screen (manage
  /// savings, edit, delete), refreshing on return.
  Future<void> _openEmergencyFund(Goal? goal) async {
    if (goal == null) return;
    // The detail page writes through the provider; the listener updates the list.
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GoalDetailPage(goal: goal, allGoals: _goals),
      ),
    );
  }

  /// First-time setup: pick a target amount (with 3/6-month quick options based
  /// on estimated monthly expenses) and create the reserved emergency-fund goal.
  void _setupEmergencyFund(Goal? existing) {
    if (existing != null) {
      _openEmergencyFund(existing);
      return;
    }
    final settings = AppSettingsService();
    final provider = context.read<FinanceDataProvider>();
    final monthly = _monthlyExpenses(provider); // EUR
    final targetController = TextEditingController();

    void setMonths(int months, void Function(void Function()) setDialogState) {
      final amountInCurrency = settings.convertFromEur(monthly * months);
      setDialogState(() {
        targetController.text = amountInCurrency.toStringAsFixed(0);
      });
    }

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF1E2432),
          title: Text(AppLocalizations.of(dialogContext).emergencyTitle,
              style: const TextStyle(color: Colors.white)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppLocalizations.of(dialogContext).emergencyDialogPrompt,
                style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 13),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: targetController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText:
                      AppLocalizations.of(dialogContext).emergencyTargetAmount,
                  labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                  prefixText: '${_getCurrencySymbol()} ',
                  prefixStyle: const TextStyle(color: Color(0xFF4ECDC4)),
                  enabledBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(color: Color(0xFF4ECDC4)),
                  ),
                  focusedBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(color: Color(0xFF4ECDC4), width: 2),
                  ),
                ),
              ),
              if (monthly > 0) ...[
                const SizedBox(height: 16),
                Text(AppLocalizations.of(dialogContext).emergencyQuickPick,
                    style: const TextStyle(
                        color: Color(0xFF9CA3AF), fontSize: 12)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final m in const [3, 6])
                      ActionChip(
                        backgroundColor: const Color(0xFF2A3142),
                        label: Text(
                          AppLocalizations.of(dialogContext)
                              .emergencyQuickPickChip(
                                  m, settings.formatCurrency(monthly * m)),
                          style: const TextStyle(
                              color: Colors.white, fontSize: 12),
                        ),
                        onPressed: () => setMonths(m, setDialogState),
                      ),
                  ],
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(AppLocalizations.of(dialogContext).commonCancel,
                  style: const TextStyle(color: Color(0xFF9CA3AF))),
            ),
            TextButton(
              onPressed: () async {
                final target = double.tryParse(targetController.text.trim());
                if (target == null || target <= 0) return;
                final targetInEur = settings.convertToEur(target);
                Navigator.pop(dialogContext);

                final goal = Goal(
                  id: 'emergency_fund_${DateTime.now().millisecondsSinceEpoch}',
                  name: kEmergencyFundName,
                  targetAmount: targetInEur,
                  currentAmount: 0.0,
                  monthlyAmount: 0.0,
                );
                final ok = await _sheetsService.addGoal(goal);
                if (ok && mounted) {
                  await context.read<FinanceDataProvider>().invalidateGoals();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content:
                            Text(AppLocalizations.of(context).emergencyCreated),
                        backgroundColor: const Color(0xFF4ECDC4),
                      ),
                    );
                  }
                } else if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                          AppLocalizations.of(context).emergencyCreateFailed),
                      backgroundColor: const Color(0xFFFF6B6B),
                    ),
                  );
                }
              },
              child: Text(AppLocalizations.of(dialogContext).commonCreate,
                  style: const TextStyle(color: Color(0xFF4ECDC4))),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddGoalDialog() {
    final nameController = TextEditingController();
    final targetController = TextEditingController();
    final dateController = TextEditingController();
    final monthsController = TextEditingController();
    DateTime? selectedDate;

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF1E2432),
          title: Text(
            AppLocalizations.of(context).goalAddNew,
            style: const TextStyle(color: Colors.white),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: AppLocalizations.of(context).goalName,
                    hintText: AppLocalizations.of(context).goalNameHint,
                    hintStyle:
                        const TextStyle(color: Color(0xFF6B7280), fontSize: 12),
                    labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                    enabledBorder: const UnderlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF4ECDC4)),
                    ),
                    focusedBorder: const UnderlineInputBorder(
                      borderSide:
                          BorderSide(color: Color(0xFF4ECDC4), width: 2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: targetController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: AppLocalizations.of(context).goalTargetPrice,
                    hintText: AppLocalizations.of(context).goalTargetPriceHint,
                    hintStyle:
                        const TextStyle(color: Color(0xFF6B7280), fontSize: 12),
                    labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                    prefixText: '${_getCurrencySymbol()} ',
                    prefixStyle: const TextStyle(color: Color(0xFF4ECDC4)),
                    enabledBorder: const UnderlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF4ECDC4)),
                    ),
                    focusedBorder: const UnderlineInputBorder(
                      borderSide:
                          BorderSide(color: Color(0xFF4ECDC4), width: 2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: dateController,
                  readOnly: true,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: AppLocalizations.of(context).goalTargetDate,
                    hintText: AppLocalizations.of(context).goalTargetDateHint,
                    hintStyle:
                        const TextStyle(color: Color(0xFF6B7280), fontSize: 12),
                    labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                    suffixIcon: const Icon(Icons.calendar_today,
                        color: Color(0xFF4ECDC4)),
                    enabledBorder: const UnderlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF4ECDC4)),
                    ),
                    focusedBorder: const UnderlineInputBorder(
                      borderSide:
                          BorderSide(color: Color(0xFF4ECDC4), width: 2),
                    ),
                  ),
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate:
                          DateTime.now().add(const Duration(days: 365)),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 3650)),
                      builder: (context, child) {
                        return Theme(
                          data: Theme.of(context).copyWith(
                            colorScheme: const ColorScheme.dark(
                              primary: Color(0xFF4ECDC4),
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
                  controller: monthsController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: AppLocalizations.of(context).goalByMonths,
                    hintText: AppLocalizations.of(context).goalByMonthsHint,
                    hintStyle:
                        const TextStyle(color: Color(0xFF6B7280), fontSize: 12),
                    labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                    suffixText: AppLocalizations.of(context).goalMonthsSuffix,
                    suffixStyle: const TextStyle(color: Color(0xFF4ECDC4)),
                    enabledBorder: const UnderlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF4ECDC4)),
                    ),
                    focusedBorder: const UnderlineInputBorder(
                      borderSide:
                          BorderSide(color: Color(0xFF4ECDC4), width: 2),
                    ),
                  ),
                  onChanged: (value) {
                    final months = int.tryParse(value.trim());
                    if (months != null && months > 0) {
                      final date = dateFromMonths(months);
                      setDialogState(() {
                        selectedDate = date;
                        dateController.text =
                            '${date.month}/${date.day}/${date.year}';
                      });
                    }
                  },
                ),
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
              onPressed: () async {
                final name = nameController.text.trim();
                final target = double.tryParse(targetController.text.trim());

                if (name.isNotEmpty && target != null && target > 0) {
                  final settings = AppSettingsService();
                  final targetInEur = settings.convertToEur(target);

                  final newGoal = Goal(
                    id: '${name}_${DateTime.now().millisecondsSinceEpoch}',
                    name: name,
                    targetAmount: targetInEur,
                    currentAmount: 0.0,
                    monthlyAmount: 0.0,
                    deadline: selectedDate,
                  );

                  Navigator.pop(dialogContext);

                  // Use insertDimension to add row properly within the table
                  final success = await _sheetsService.addGoal(newGoal);

                  if (success && mounted) {
                    // Refresh the goals list
                    final provider = context.read<FinanceDataProvider>();
                    await provider.invalidateGoals();
                  } else if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content:
                            Text(AppLocalizations.of(context).goalAddFailed),
                        backgroundColor: const Color(0xFFFF6B6B),
                      ),
                    );
                  }
                }
              },
              child: Text(
                AppLocalizations.of(context).commonAdd,
                style: const TextStyle(color: Color(0xFF4ECDC4)),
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
      builder: (context) {
        final t = AppLocalizations.of(context);
        return AlertDialog(
          backgroundColor: const Color(0xFF1E2432),
          title: Text(
            t.goalsSortTitle,
            style: const TextStyle(color: Colors.white),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildSortOption(t.sortNameAsc, GoalSortOrder.nameAsc),
              _buildSortOption(t.sortNameDesc, GoalSortOrder.nameDesc),
              _buildSortOption(t.sortProgressAsc, GoalSortOrder.progressAsc),
              _buildSortOption(t.sortProgressDesc, GoalSortOrder.progressDesc),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSortOption(String title, GoalSortOrder order) {
    return ListTile(
      title: Text(
        title,
        style: const TextStyle(color: Colors.white),
      ),
      trailing: _sortOrder == order
          ? const Icon(Icons.check, color: Color(0xFF4ECDC4))
          : null,
      onTap: () {
        setState(() {
          _sortOrder = order;
        });
        Navigator.pop(context);
      },
    );
  }

  /// The reserved emergency-fund goal, surfaced as its own card rather than in
  /// the ordinary list. Null until the user sets one up.
  Goal? get _emergencyGoal {
    for (final g in _goals) {
      if (g.isEmergencyFund) return g;
    }
    return null;
  }

  /// Estimated essential monthly expenses (fixed + this month's spending),
  /// used to express the emergency fund in months covered and to suggest a
  /// target. Zero when nothing is loaded yet.
  double _monthlyExpenses(FinanceDataProvider provider) {
    final fixed =
        provider.fixedExpenses?.values.fold<double>(0.0, (s, v) => s + v) ??
            0.0;
    final spending = provider.actualLifeExpenses ?? 0.0;
    return fixed + spending;
  }

  List<Goal> _getSortedGoals() {
    // The emergency fund has its own card; keep it out of the ordinary list.
    final sortedGoals = _goals.where((g) => !g.isEmergencyFund).toList();

    switch (_sortOrder) {
      case GoalSortOrder.nameAsc:
        sortedGoals.sort((a, b) => a.name.compareTo(b.name));
        break;
      case GoalSortOrder.nameDesc:
        sortedGoals.sort((a, b) => b.name.compareTo(a.name));
        break;
      case GoalSortOrder.progressAsc:
        sortedGoals.sort((a, b) => a.progress.compareTo(b.progress));
        break;
      case GoalSortOrder.progressDesc:
        sortedGoals.sort((a, b) => b.progress.compareTo(a.progress));
        break;
    }

    return sortedGoals;
  }

  String _formatNumber(double number) {
    final settings = AppSettingsService();
    return settings.formatCurrency(number);
  }

  String _getCurrencySymbol() {
    final settings = AppSettingsService();
    return settings.currency.symbol;
  }

  Future<void> _navigateToDetail(Goal goal) async {
    // The detail page writes through the provider (also on delete); the
    // listener updates the list.
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => GoalDetailPage(
          goal: goal,
          allGoals: _goals,
        ),
      ),
    );
  }

  /// Static header actions for the embedded (segmented) view. The conditional
  /// save lives in an in-body [UnsavedChangesBanner] instead.
  @override
  List<Widget> buildSegmentActions(BuildContext context) {
    return [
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
        final sortedGoals = _getSortedGoals();
        final provider = context.watch<FinanceDataProvider>();
        final emergencyGoal = _emergencyGoal;
        final monthlyExpenses = _monthlyExpenses(provider);

        return Scaffold(
          backgroundColor: const Color(0xFF14161F),
          appBar: widget.embedded
              ? null
              : AppBar(
                  backgroundColor: const Color(0xFF1E2432),
                  elevation: 0,
                  title: Text(
                    AppLocalizations.of(context).navGoals,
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
                        await provider.invalidateGoals();

                        if (context.mounted) {
                          ScaffoldMessenger.of(context).hideCurrentSnackBar();
                        }
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.sort, color: Colors.white),
                      onPressed: _showSortDialog,
                    ),
                    if (_hasChanges)
                      IconButton(
                        icon: const Icon(Icons.save, color: Color(0xFF4ECDC4)),
                        onPressed: _saveGoals,
                      ),
                    const SettingsButton(),
                  ],
                ),
          body: Column(
            children: [
              if (widget.embedded && _hasChanges)
                UnsavedChangesBanner(onSave: _saveGoals),
              Expanded(
                child: _isLoading
                    ? const Center(
                        child:
                            CircularProgressIndicator(color: Color(0xFF4ECDC4)),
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
                                    onPressed: _loadGoals,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF4ECDC4),
                                      foregroundColor: Colors.white,
                                    ),
                                    child: Text(AppLocalizations.of(context)
                                        .commonRetry),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : Column(
                            children: [
                              EmergencyFundCard(
                                goal: emergencyGoal,
                                monthlyExpenses: monthlyExpenses,
                                onSetup: () =>
                                    _setupEmergencyFund(emergencyGoal),
                                onOpen: () => _openEmergencyFund(emergencyGoal),
                              ),
                              Expanded(
                                child: sortedGoals.isEmpty
                                    ? Center(
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            const Icon(
                                              Icons.flag,
                                              size: 64,
                                              color: Color(0xFF9CA3AF),
                                            ),
                                            const SizedBox(height: 16),
                                            Text(
                                              AppLocalizations.of(context)
                                                  .goalsEmptyTitle,
                                              style: const TextStyle(
                                                color: Color(0xFF9CA3AF),
                                                fontSize: 18,
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              AppLocalizations.of(context)
                                                  .goalsEmptyHint,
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
                                              final settings =
                                                  AppSettingsService();
                                              final totalTarget =
                                                  sortedGoals.fold<double>(
                                                      0.0,
                                                      (s, g) =>
                                                          s + g.targetAmount);
                                              final totalSaved =
                                                  sortedGoals.fold<double>(
                                                      0.0,
                                                      (s, g) =>
                                                          s + g.currentAmount);
                                              final totalRemaining =
                                                  totalTarget - totalSaved;
                                              return Container(
                                                padding:
                                                    const EdgeInsets.all(16),
                                                decoration: BoxDecoration(
                                                  color:
                                                      const Color(0xFF1E2432),
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                  border: Border.all(
                                                    color:
                                                        const Color(0xFF4ECDC4)
                                                            .withValues(
                                                                alpha: 0.4),
                                                    width: 1,
                                                  ),
                                                ),
                                                child: Row(
                                                  children: [
                                                    Expanded(
                                                      child: Column(
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .start,
                                                        children: [
                                                          Text(
                                                            AppLocalizations.of(
                                                                    context)
                                                                .goalsTotalTarget,
                                                            style:
                                                                const TextStyle(
                                                              color: Color(
                                                                  0xFF9CA3AF),
                                                              fontSize: 12,
                                                            ),
                                                          ),
                                                          const SizedBox(
                                                              height: 4),
                                                          Text(
                                                            settings
                                                                .formatCurrency(
                                                                    totalTarget),
                                                            style:
                                                                const TextStyle(
                                                              color: Color(
                                                                  0xFF4ECDC4),
                                                              fontSize: 16,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                            ),
                                                          ),
                                                          const SizedBox(
                                                              height: 8),
                                                          Text(
                                                            AppLocalizations.of(
                                                                    context)
                                                                .goalsSavedSoFar,
                                                            style:
                                                                const TextStyle(
                                                              color: Color(
                                                                  0xFF9CA3AF),
                                                              fontSize: 12,
                                                            ),
                                                          ),
                                                          const SizedBox(
                                                              height: 4),
                                                          Text(
                                                            settings
                                                                .formatCurrency(
                                                                    totalSaved),
                                                            style:
                                                                const TextStyle(
                                                              color:
                                                                  Colors.white,
                                                              fontSize: 16,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                    Expanded(
                                                      child: Column(
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .end,
                                                        children: [
                                                          Text(
                                                            AppLocalizations.of(
                                                                    context)
                                                                .labelRemaining,
                                                            style:
                                                                const TextStyle(
                                                              color: Color(
                                                                  0xFF9CA3AF),
                                                              fontSize: 12,
                                                            ),
                                                          ),
                                                          const SizedBox(
                                                              height: 4),
                                                          Text(
                                                            settings.formatCurrency(
                                                                totalRemaining),
                                                            style: TextStyle(
                                                              color: totalRemaining >
                                                                      0
                                                                  ? const Color(
                                                                      0xFFFF6B6B)
                                                                  : const Color(
                                                                      0xFF4ECDC4),
                                                              fontSize: 22,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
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
                                          // Goals list
                                          Expanded(
                                            child: ListView.builder(
                                              padding: const EdgeInsets.all(16),
                                              itemCount: sortedGoals.length,
                                              itemBuilder: (context, index) {
                                                final goal = sortedGoals[index];

                                                return Container(
                                                  margin: const EdgeInsets.only(
                                                      bottom: 12),
                                                  decoration: BoxDecoration(
                                                    color:
                                                        const Color(0xFF1E2432),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            12),
                                                    border: Border.all(
                                                      color: const Color(
                                                              0xFF4ECDC4)
                                                          .withOpacity(0.3),
                                                      width: 1,
                                                    ),
                                                  ),
                                                  child: ListTile(
                                                    contentPadding:
                                                        const EdgeInsets
                                                            .symmetric(
                                                      horizontal: 16,
                                                      vertical: 8,
                                                    ),
                                                    onTap: () =>
                                                        _navigateToDetail(goal),
                                                    leading: SizedBox(
                                                      width: 50,
                                                      height: 50,
                                                      child: Stack(
                                                        alignment:
                                                            Alignment.center,
                                                        children: [
                                                          CircularProgressIndicator(
                                                            value:
                                                                goal.progress,
                                                            backgroundColor:
                                                                const Color(
                                                                    0xFF2A3142),
                                                            color: const Color(
                                                                0xFF4ECDC4),
                                                            strokeWidth: 4,
                                                          ),
                                                          Text(
                                                            '${goal.progressPercentage}%',
                                                            style:
                                                                const TextStyle(
                                                              color:
                                                                  Colors.white,
                                                              fontSize: 11,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                    title: Text(
                                                      goal.name,
                                                      style: const TextStyle(
                                                        color: Colors.white,
                                                        fontSize: 16,
                                                        fontWeight:
                                                            FontWeight.w500,
                                                      ),
                                                    ),
                                                    subtitle: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        const SizedBox(
                                                            height: 4),
                                                        Text(
                                                          '${_formatNumber(goal.currentAmount)} of ${_formatNumber(goal.targetAmount)}',
                                                          style:
                                                              const TextStyle(
                                                            color: Color(
                                                                0xFF4ECDC4),
                                                            fontSize: 14,
                                                            fontWeight:
                                                                FontWeight.w500,
                                                          ),
                                                        ),
                                                        if (goal.deadline !=
                                                            null) ...[
                                                          const SizedBox(
                                                              height: 2),
                                                          Text(
                                                            AppLocalizations.of(
                                                                    context)
                                                                .goalTargetMonthYear(
                                                                    goal.deadline!
                                                                        .month,
                                                                    goal.deadline!
                                                                        .year),
                                                            style:
                                                                const TextStyle(
                                                              color: Color(
                                                                  0xFF9CA3AF),
                                                              fontSize: 12,
                                                            ),
                                                          ),
                                                        ],
                                                      ],
                                                    ),
                                                    trailing: const Icon(
                                                      Icons.chevron_right,
                                                      color: Color(0xFF4ECDC4),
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
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: _showAddGoalDialog,
            child: const Icon(Icons.add),
          ),
        );
      },
    );
  }
}
