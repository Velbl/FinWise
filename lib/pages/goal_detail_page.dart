import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/finance_data_provider.dart';
import '../services/google_sheets_service.dart';
import '../services/app_settings_service.dart';
import '../models/goal.dart';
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
  final GoogleSheetsService _sheetsService = GoogleSheetsService();
  late Goal _goal;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _goal = widget.goal;
  }

  Future<void> _saveGoals(List<Goal> updatedGoals, {String? successMessage}) async {
    setState(() {
      _isSaving = true;
    });

    try {
      final success = await _sheetsService.updateGoals(updatedGoals);

      if (success) {
        // Invalidate cache and reload data before showing success
        final provider = context.read<FinanceDataProvider>();
        provider.invalidateGoals();
        await provider.loadGoals(forceRefresh: true);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(successMessage ?? 'Goal saved successfully'),
              backgroundColor: const Color(0xFF4ECDC4),
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to save goal'),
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

  void _showEditGoalDialog() {
    final settings = AppSettingsService();
    final nameController = TextEditingController(text: _goal.name);
    final targetController = TextEditingController(
      text: settings.convertFromEur(_goal.targetAmount).toStringAsFixed(2),
    );
    final dateController = TextEditingController(
      text: _goal.deadline != null ? '${_goal.deadline!.month}/${_goal.deadline!.day}/${_goal.deadline!.year}' : '',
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
            'Edit ${_goal.name}',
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
                        'Monthly Savings: ${_getCurrencySymbol()}${settings.convertFromEur(_goal.monthlyAmount).toStringAsFixed(2)}',
                        style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 14),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Remaining: ${_getCurrencySymbol()}${settings.convertFromEur(_goal.remainingAmount).toStringAsFixed(2)}',
                        style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 14),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Months Left: ${_goal.monthsUntilTarget}',
                        style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 14),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Progress: ${_goal.progressPercentage}%',
                        style: const TextStyle(color: Color(0xFF4ECDC4), fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: nameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Goal Name',
                    labelStyle: TextStyle(color: Color(0xFF9CA3AF)),
                    enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF4ECDC4)),
                    ),
                    focusedBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF4ECDC4), width: 2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: targetController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Target Price',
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
                const SizedBox(height: 16),
                TextField(
                  controller: dateController,
                  readOnly: true,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Target Date',
                    labelStyle: TextStyle(color: Color(0xFF9CA3AF)),
                    suffixIcon: Icon(Icons.calendar_today, color: Color(0xFF4ECDC4)),
                    enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF4ECDC4)),
                    ),
                    focusedBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF4ECDC4), width: 2),
                    ),
                  ),
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: selectedDate ?? DateTime.now().add(const Duration(days: 365)),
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
                        dateController.text = '${date.month}/${date.day}/${date.year}';
                      });
                    }
                  },
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: currentController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Amount Saved',
                    hintText: 'How much have you saved? (update monthly)',
                    hintStyle: const TextStyle(color: Color(0xFF6B7280), fontSize: 12),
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
              child: const Text(
                'Cancel',
                style: TextStyle(color: Color(0xFF9CA3AF)),
              ),
            ),
            TextButton(
              onPressed: () async {
                final name = nameController.text.trim();
                final target = double.tryParse(targetController.text.trim());
                final current = double.tryParse(currentController.text.trim());

                if (name.isNotEmpty && target != null && target > 0 && current != null && current >= 0) {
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
              child: const Text(
                'Save',
                style: TextStyle(color: Color(0xFF4ECDC4)),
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
        title: const Text(
          'Add Savings',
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
                      'Current Amount Saved: ${_getCurrencySymbol()}${settings.convertFromEur(_goal.currentAmount).toStringAsFixed(2)}',
                      style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Target: ${_getCurrencySymbol()}${settings.convertFromEur(_goal.targetAmount).toStringAsFixed(2)}',
                      style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Remaining: ${_getCurrencySymbol()}${settings.convertFromEur(_goal.remainingAmount).toStringAsFixed(2)}',
                      style: const TextStyle(color: Color(0xFF4ECDC4), fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                autofocus: true,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Amount to Add',
                  hintText: 'Enter your monthly savings',
                  hintStyle: const TextStyle(color: Color(0xFF6B7280), fontSize: 12),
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
            child: const Text(
              'Add',
              style: TextStyle(color: Color(0xFF4ECDC4)),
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
        title: const Text(
          'Remove Savings',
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
                      'Current Amount Saved: ${_getCurrencySymbol()}${settings.convertFromEur(_goal.currentAmount).toStringAsFixed(2)}',
                      style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Target: ${_getCurrencySymbol()}${settings.convertFromEur(_goal.targetAmount).toStringAsFixed(2)}',
                      style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 14),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                autofocus: true,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Amount to Remove',
                  hintText: 'Enter amount to subtract',
                  hintStyle: const TextStyle(color: Color(0xFF6B7280), fontSize: 12),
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
                final newTotal = (_goal.currentAmount - amountInEur).clamp(0.0, double.infinity);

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
                await _saveGoals(updatedGoals, successMessage: 'Savings removed successfully');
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

  void _deleteGoal() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E2432),
        title: const Text(
          'Delete Goal',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'Are you sure you want to delete "${_goal.name}"?\n\nThis will remove the entire row from the spreadsheet.',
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
              Navigator.pop(context); // Close dialog

              setState(() {
                _isSaving = true;
              });

              try {
                final success = await _sheetsService.deleteGoal(_goal);

                if (success && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Goal deleted successfully'),
                      backgroundColor: Color(0xFF4ECDC4),
                    ),
                  );

                  final provider = context.read<FinanceDataProvider>();
                  provider.invalidateGoals();

                  Navigator.pop(context, true); // Return to list with refresh flag
                } else if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Failed to delete goal'),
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
              _goal.name,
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
                                    backgroundColor: const Color(0xFF2A2F3D),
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
                        '${_formatNumber(_goal.currentAmount)} of ${_formatNumber(_goal.targetAmount)}',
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
                              'Monthly Savings',
                              _formatNumber(_goal.monthlyAmount),
                            ),
                          ),
                          Expanded(
                            child: _buildInfoColumn(
                              'Remaining Amount',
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
                                'Target Date',
                                DateFormat('MMM d, y').format(_goal.deadline!),
                              ),
                            ),
                            Expanded(
                              child: _buildInfoColumn(
                                'Months Left',
                                '${_goal.monthsUntilTarget}',
                              ),
                            ),
                          ],
                        ),
                      ],

                      const SizedBox(height: 32),

                      // Primary Actions - Add and Remove Savings
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _showAddSavingsDialog,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF4ECDC4),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(Icons.add, size: 22),
                              label: const Text(
                                'Add',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _showRemoveSavingsDialog,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFFF6B6B),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(Icons.remove, size: 22),
                              label: const Text(
                                'Remove',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // Secondary Actions - Edit and Delete
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _showEditGoalDialog,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF9CA3AF),
                                side: const BorderSide(color: Color(0xFF9CA3AF)),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                              icon: const Icon(Icons.edit, size: 20),
                              label: const Text('Edit'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _deleteGoal,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFFFF6B6B),
                                side: const BorderSide(color: Color(0xFFFF6B6B)),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                              icon: const Icon(Icons.delete, size: 20),
                              label: const Text('Delete'),
                            ),
                          ),
                        ],
                      ),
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
