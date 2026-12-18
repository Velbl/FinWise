import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:provider/provider.dart';
import '../utils/month_date.dart';
import 'package:intl/intl.dart';
import '../providers/finance_data_provider.dart';
import '../services/finance_repository.dart';
import '../services/app_settings_service.dart';
import '../l10n/app_localizations.dart';
import '../models/goal.dart';
import '../widgets/detail_action_bar.dart';
import '../widgets/settings_button.dart';

class GoalDetailPage extends StatefulWidget {
  final Goal goal;
  final List<Goal> allGoals;

  const GoalDetailPage({
    super.key,
    required this.goal,
    required this.allGoals,
  });

  @override
  State<GoalDetailPage> createState() => _GoalDetailPageState();
}

class _GoalDetailPageState extends State<GoalDetailPage> {
  final FinanceRepository _sheetsService = FinanceRepository();
  late Goal _goal;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _goal = widget.goal;
  }

  Future<void> _saveGoals(List<Goal> updatedGoals,
      {String? successMessage}) async {
    setState(() {
      _isSaving = true;
    });

    try {
      final success = await _sheetsService.updateGoals(updatedGoals);

      if (success) {
        // Invalidate cache and reload data before showing success
        final provider = context.read<FinanceDataProvider>();
        await provider.invalidateGoals();

        if (mounted) {}
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(AppLocalizations.of(context).goalSaveFailed),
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

  void _showEditGoalDialog() {
    final settings = AppSettingsService();
    final nameController = TextEditingController(text: _goal.name);
    final targetController = TextEditingController(
      text: settings.convertFromEur(_goal.targetAmount).toStringAsFixed(2),
    );
    final dateController = TextEditingController(
      text: _goal.deadline != null
          ? '${_goal.deadline!.month}/${_goal.deadline!.day}/${_goal.deadline!.year}'
          : '',
    );
    final currentController = TextEditingController(
      text: settings.convertFromEur(_goal.currentAmount).toStringAsFixed(2),
    );
    DateTime? selectedDate = _goal.deadline;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF1E2432),
          title: Text(
            AppLocalizations.of(context).detailEditTitle(_goal.name),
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
                        AppLocalizations.of(context).goalMonthlySavingsAmt(
                            '${_getCurrencySymbol()}${settings.convertFromEur(_goal.monthlyAmount).toStringAsFixed(2)}'),
                        style: const TextStyle(
                            color: Color(0xFF9CA3AF), fontSize: 14),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppLocalizations.of(context).goalRemainingAmt(
                            '${_getCurrencySymbol()}${settings.convertFromEur(_goal.remainingAmount).toStringAsFixed(2)}'),
                        style: const TextStyle(
                            color: Color(0xFF9CA3AF), fontSize: 14),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppLocalizations.of(context)
                            .detailMonthsLeftN('${_goal.monthsUntilTarget}'),
                        style: const TextStyle(
                            color: Color(0xFF9CA3AF), fontSize: 14),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppLocalizations.of(context)
                            .goalProgressPct('${_goal.progressPercentage}'),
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
                    labelText: AppLocalizations.of(context).goalName,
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
                      initialDate: selectedDate ??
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
                  controller: currentController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: AppLocalizations.of(context).goalAmountSaved,
                    hintText: AppLocalizations.of(context).goalAmountSavedHint,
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
                final target = double.tryParse(targetController.text.trim());
                final current = double.tryParse(currentController.text.trim());

                if (name.isNotEmpty &&
                    target != null &&
                    target > 0 &&
                    current != null &&
                    current >= 0) {
                  final targetInEur = settings.convertToEur(target);
                  final currentInEur = settings.convertToEur(current);

                  // Update local state
                  setState(() {
                    _goal = _goal.copyWith(
                      name: name,
                      targetAmount: targetInEur,
                      currentAmount: currentInEur,
                      deadline: selectedDate,
                    );
                  });

                  // Update in the full list
                  final updatedGoals = widget.allGoals.map((g) {
                    if (g.id == _goal.id) {
                      return _goal;
                    }
                    return g;
                  }).toList();

                  Navigator.pop(context);
                  await _saveGoals(updatedGoals);
                }
              },
              child: Text(
                AppLocalizations.of(context).commonSave,
                style: const TextStyle(color: Color(0xFF4ECDC4)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddSavingsDialog() {
    final settings = AppSettingsService();
    final amountController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E2432),
        title: Text(
          AppLocalizations.of(context).goalAddSavings,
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
                      AppLocalizations.of(context).goalCurrentSavedAmt(
                          '${_getCurrencySymbol()}${settings.convertFromEur(_goal.currentAmount).toStringAsFixed(2)}'),
                      style: const TextStyle(
                          color: Color(0xFF9CA3AF), fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppLocalizations.of(context).goalTargetAmt(
                          '${_getCurrencySymbol()}${settings.convertFromEur(_goal.targetAmount).toStringAsFixed(2)}'),
                      style: const TextStyle(
                          color: Color(0xFF9CA3AF), fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppLocalizations.of(context).goalRemainingAmt(
                          '${_getCurrencySymbol()}${settings.convertFromEur(_goal.remainingAmount).toStringAsFixed(2)}'),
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
                controller: amountController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                autofocus: true,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: AppLocalizations.of(context).goalAmountToAdd,
                  hintText: AppLocalizations.of(context).goalAmountToAddHint,
                  hintStyle:
                      const TextStyle(color: Color(0xFF6B7280), fontSize: 12),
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
                final newTotal = _goal.currentAmount + amountInEur;

                setState(() {
                  _goal = _goal.copyWith(currentAmount: newTotal);
                });

                final updatedGoals = widget.allGoals.map((g) {
                  if (g.id == _goal.id) {
                    return _goal;
                  }
                  return g;
                }).toList();

                Navigator.pop(context);
                await _saveGoals(updatedGoals);
              }
            },
            child: Text(
              AppLocalizations.of(context).commonAdd,
              style: const TextStyle(color: Color(0xFF4ECDC4)),
            ),
          ),
        ],
      ),
    );
  }

  void _showRemoveSavingsDialog() {
    final settings = AppSettingsService();
    final amountController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E2432),
        title: Text(
          AppLocalizations.of(context).goalRemoveSavings,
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
                      AppLocalizations.of(context).goalCurrentSavedAmt(
                          '${_getCurrencySymbol()}${settings.convertFromEur(_goal.currentAmount).toStringAsFixed(2)}'),
                      style: const TextStyle(
                          color: Color(0xFF9CA3AF), fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppLocalizations.of(context).goalTargetAmt(
                          '${_getCurrencySymbol()}${settings.convertFromEur(_goal.targetAmount).toStringAsFixed(2)}'),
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
                final newTotal = (_goal.currentAmount - amountInEur)
                    .clamp(0.0, double.infinity);

                setState(() {
                  _goal = _goal.copyWith(currentAmount: newTotal);
                });

                final updatedGoals = widget.allGoals.map((g) {
                  if (g.id == _goal.id) {
                    return _goal;
                  }
                  return g;
                }).toList();

                Navigator.pop(context);
                await _saveGoals(updatedGoals,
                    successMessage:
                        AppLocalizations.of(context).goalSavingsRemoved);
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

  void _deleteGoal() {
    showDialog(
      context: context,
      // `context` below is the page's: the dialog's is gone once it closes.
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF1E2432),
        title: Text(
          AppLocalizations.of(context).goalDeleteTitle,
          style: const TextStyle(color: Colors.white),
        ),
        content: Text(
          AppLocalizations.of(context).detailDeleteConfirm(_goal.name),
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
              Navigator.pop(dialogContext); // Close dialog

              setState(() {
                _isSaving = true;
              });

              try {
                final success = await _sheetsService.deleteGoal(_goal);

                if (success && mounted) {
                  final provider = context.read<FinanceDataProvider>();
                  await provider.invalidateGoals();
                  if (!mounted) return;

                  Navigator.pop(
                      context, true); // Return to list with refresh flag
                } else if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content:
                          Text(AppLocalizations.of(context).goalDeleteFailed),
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
              _goal.name == kEmergencyFundName ? t.emergencyTitle : _goal.name,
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
                      color: const Color(0xFF4ECDC4),
                      onTap: _showAddSavingsDialog,
                    ),
                    DetailAction(
                      icon: Icons.remove,
                      label: t.commonRemove,
                      color: const Color(0xFFFF6B6B),
                      onTap: _showRemoveSavingsDialog,
                    ),
                    DetailAction(
                      icon: Icons.edit,
                      label: t.commonEdit,
                      color: Colors.white70,
                      onTap: _showEditGoalDialog,
                    ),
                  ],
                  destructive: DetailAction(
                    icon: Icons.delete_outline,
                    label: t.goalDeleteAction,
                    color: const Color(0xFFFF6B6B),
                    onTap: _deleteGoal,
                  ),
                ),
          body: _isSaving
              ? const Center(
                  child: CircularProgressIndicator(color: Color(0xFF4ECDC4)),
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
                                    progress: _goal.progress,
                                    progressColor: const Color(0xFF4ECDC4),
                                    backgroundColor: const Color(0xFF2A3142),
                                  ),
                                ),
                              ),
                            ),
                            Center(
                              child: Text(
                                '${_goal.progressPercentage}%',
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

                      // Current / Target Amount
                      Text(
                        t.goalAmountOf(_formatNumber(_goal.currentAmount),
                            _formatNumber(_goal.targetAmount)),
                        style: const TextStyle(
                          color: Color(0xFF9CA3AF),
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 32),

                      // Monthly Savings and Remaining Amount
                      Row(
                        children: [
                          Expanded(
                            child: _buildInfoColumn(
                              t.goalMonthlySavings,
                              _formatNumber(_goal.monthlyAmount),
                            ),
                          ),
                          Expanded(
                            child: _buildInfoColumn(
                              t.goalRemainingAmount,
                              _formatNumber(_goal.remainingAmount),
                            ),
                          ),
                        ],
                      ),

                      if (_goal.deadline != null) ...[
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            Expanded(
                              child: _buildInfoColumn(
                                t.goalTargetDate,
                                DateFormat.yMMMd(dateLocale(
                                        Localizations.localeOf(context)
                                            .toString()))
                                    .format(_goal.deadline!),
                              ),
                            ),
                            Expanded(
                              child: _buildInfoColumn(
                                t.goalMonthsLeft,
                                '${_goal.monthsUntilTarget}',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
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

    // Draw background circle
    final backgroundPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(center, radius - strokeWidth / 2, backgroundPaint);

    // Draw progress arc
    final progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    const startAngle = -math.pi / 2; // Start from top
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
