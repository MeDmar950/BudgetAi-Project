import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/localization/localization_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../domain/budget_model.dart';
import 'budget_form_sheet.dart';
import 'budgets_controller.dart';

/// Budgets screen: a list of cards, each with an animated progress bar
/// that shifts color (green / yellow / red) based on spending thresholds.
class SimpleBudgetsScreen extends StatefulWidget {
  const SimpleBudgetsScreen({super.key});

  @override
  State<SimpleBudgetsScreen> createState() => _SimpleBudgetsScreenState();
}

class _SimpleBudgetsScreenState extends State<SimpleBudgetsScreen> {
  BudgetsController? _fallbackController;

  BudgetsController _resolveController(
    BuildContext context, {
    bool listen = true,
  }) {
    try {
      return listen
          ? context.watch<BudgetsController>()
          : context.read<BudgetsController>();
    } catch (_) {
      return _fallbackController ??= BudgetsController();
    }
  }

  @override
  void dispose() {
    _fallbackController?.dispose();
    super.dispose();
  }

  Future<void> _openForm([BudgetModel? existing]) async {
    final messenger = ScaffoldMessenger.of(context);
    final controller = _resolveController(context, listen: false);
    final result = await showModalBottomSheet<BudgetFormResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => BudgetFormSheet(existing: existing),
    );
    if (result == null) return;

    final String message;
    if (existing == null) {
      await controller.createBudget(
        category: result.category,
        limit: result.limit,
      );
      message = 'Budget added';
    } else if (result.delete) {
      await controller.deleteBudget(existing.id);
      message = 'Budget deleted';
    } else {
      await controller.updateBudget(
        existing.copyWith(
          category: result.category,
          limit: result.limit,
          spent: result.spent,
        ),
      );
      message = 'Budget updated';
    }
    if (!mounted) return;
    setState(() {});
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final budgets = _resolveController(context).budgets;
    return Scaffold(
      appBar: AppBar(title: const Text('Budgets')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        onPressed: _openForm,
        icon: const Icon(Icons.add),
        label: const Text('Add Budget'),
      ),
      body: budgets.isEmpty
          ? const Center(
              child: Text('No budgets yet. Tap "Add Budget" to create one.'),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              itemCount: budgets.length,
              itemBuilder: (context, index) {
                final budget = budgets[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _BudgetCard(
                    budget: budget,
                    onTap: () => _openForm(budget),
                  ),
                );
              },
            ),
    );
  }
}

class _BudgetCard extends StatefulWidget {
  const _BudgetCard({required this.budget, required this.onTap});

  final BudgetModel budget;
  final VoidCallback onTap;

  @override
  State<_BudgetCard> createState() => _BudgetCardState();
}

class _BudgetCardState extends State<_BudgetCard> {
  double _shownPercent = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _shownPercent = widget.budget.percent);
    });
  }

  @override
  void didUpdateWidget(covariant _BudgetCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _shownPercent = widget.budget.percent;
  }

  @override
  Widget build(BuildContext context) {
    final budget = widget.budget;
    final state = budget.state;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: isDark ? AppColors.surfaceCard : AppColors.lightSurfaceCard,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: widget.onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      budget.category,
                      style: textTheme.titleMedium,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(state.icon, size: 16, color: state.color),
                  const SizedBox(width: 4),
                  Text(
                    state.label,
                    style: textTheme.bodySmall?.copyWith(color: state.color),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, box) {
                  final fullWidth = box.maxWidth;
                  final barWidth =
                      fullWidth * _shownPercent.clamp(0.0, 1.0).toDouble();
                  return Stack(
                    children: [
                      Container(
                        height: 10,
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.surface
                              : AppColors.lightBorder,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 600),
                        curve: Curves.easeOut,
                        height: 10,
                        width: barWidth,
                        decoration: BoxDecoration(
                          color: state.color,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${context.formatMoney(budget.spent)} of ${context.formatMoney(budget.limit)}',
                      style: textTheme.bodyMedium,
                    ),
                  ),
                  Text(
                    '${(budget.percent * 100).round()}%',
                    style: textTheme.bodyMedium,
                  ),
                ],
              ),
              if (state == BudgetState.over)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    'Over by ${context.formatMoney(budget.remaining.abs())}',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.error,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
