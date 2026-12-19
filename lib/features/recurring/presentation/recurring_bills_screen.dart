import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/l10n_extension.dart';
import '../../../core/localization/localization_extensions.dart';
import '../../../core/money/money.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/state/budget_ai_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/figma_components.dart';
import '../data/in_memory_recurring_bills_repository.dart';
import '../data/mock_recurring_data.dart';
import '../domain/recurring_bill.dart';

String _localizedFrequency(dynamic l10n, BillFrequency frequency) {
  switch (frequency) {
    case BillFrequency.monthly:
      return l10n.recurringMonthly as String;
    case BillFrequency.quarterly:
      return l10n.recurringQuarterly as String;
    case BillFrequency.yearly:
      return l10n.recurringYearly as String;
  }
}

/// Recurring Bills & Subscriptions screen backed by [RecurringBillsRepository].
///
/// Supports full CRUD (add, edit, delete), active/paused toggle, and an
/// idempotent **Mark as Paid** action that posts one real expense transaction
/// per billing cycle with zero duplicates.
class RecurringBillsScreen extends StatefulWidget {
  const RecurringBillsScreen({super.key});

  @override
  State<RecurringBillsScreen> createState() => _RecurringBillsScreenState();
}

class _RecurringBillsScreenState extends State<RecurringBillsScreen> {
  InMemoryRecurringBillsRepository? _standaloneRepo;
  List<RecurringBill> _standaloneBills = const [];

  @override
  void initState() {
    super.initState();
    _standaloneRepo = InMemoryRecurringBillsRepository(
      initialBills: MockRecurringData.mockBills,
    );
    _standaloneBills = List.from(MockRecurringData.mockBills);
  }

  @override
  void dispose() {
    _standaloneRepo?.dispose();
    super.dispose();
  }

  Future<void> _showAddBillDialog() async {
    final controller = BudgetAiScope.maybeOf(context);
    final result = await showDialog<RecurringBill>(
      context: context,
      builder: (context) => _RecurringBillFormDialog(controller: controller),
    );
    if (result == null || !mounted) return;

    if (controller != null) {
      await controller.addRecurringBillAsync(result);
    } else {
      await _standaloneRepo!.addBill(result);
      final refreshed = await _standaloneRepo!.getBills(
        ownerId: result.ownerId,
      );
      if (mounted) {
        setState(() => _standaloneBills = refreshed);
      }
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${context.l10n.recurringBillAdded}: ${result.name}'),
        backgroundColor: AppColors.primaryDark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        ),
      ),
    );
  }

  Future<void> _showEditBillDialog(RecurringBill bill) async {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final controller = BudgetAiScope.maybeOf(context);
    final result = await showDialog<RecurringBill>(
      context: context,
      builder: (context) => _RecurringBillFormDialog(
        existingBill: bill,
        controller: controller,
      ),
    );
    if (result == null || !mounted) return;

    if (controller != null) {
      await controller.updateRecurringBill(result);
    } else {
      await _standaloneRepo!.updateBill(result);
      final refreshed = await _standaloneRepo!.getBills(ownerId: bill.ownerId);
      if (mounted) {
        setState(() => _standaloneBills = refreshed);
      }
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isArabic
              ? 'تم تحديث الفاتورة: ${result.name}'
              : 'Bill updated: ${result.name}',
        ),
        backgroundColor: AppColors.primaryDark,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _confirmDeleteBill(RecurringBill bill) async {
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isArabic ? 'حذف الفاتورة المتكررة' : 'Delete Recurring Bill'),
        content: Text(
          isArabic
              ? 'هل أنت متأكد من حذف "${bill.name}"؟ لن تتأثر المصروفات المسجلة مسبقاً.'
              : 'Delete "${bill.name}"? Previously recorded expense transactions will remain intact.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              l10n.delete,
              style: const TextStyle(color: AppColors.expense),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final controller = BudgetAiScope.maybeOf(context);
    if (controller != null) {
      await controller.deleteRecurringBill(bill.id);
    } else {
      await _standaloneRepo!.deleteBill(id: bill.id, ownerId: bill.ownerId);
      final refreshed = await _standaloneRepo!.getBills(ownerId: bill.ownerId);
      if (mounted) {
        setState(() => _standaloneBills = refreshed);
      }
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isArabic
              ? 'تم حذف الفاتورة: ${bill.name}'
              : 'Bill deleted: ${bill.name}',
        ),
        backgroundColor: AppColors.expense,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _markBillAsPaid(RecurringBill bill) async {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final controller = BudgetAiScope.maybeOf(context);

    if (controller != null) {
      final result = await controller.markRecurringBillAsPaid(
        billId: bill.id,
        accountId: bill.accountId,
      );
      if (!mounted) return;

      if (result.alreadyPaid) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isArabic
                  ? 'تم دفع "${bill.name}" بالفعل في هذه الدورة (${result.cycleKey})'
                  : '"${bill.name}" is already paid for cycle ${result.cycleKey}',
            ),
          ),
        );
        return;
      }

      final amountStr = controller.formatMoney(
        bill.amount,
        isArabic: isArabic,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'تم تسجيل دفع "${bill.name}" ($amountStr) كمصروف فعلي للدورة ${result.cycleKey}'
                : 'Recorded expense for "${bill.name}" ($amountStr) · Cycle ${result.cycleKey}',
          ),
          backgroundColor: AppColors.primaryDark,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      final result = await _standaloneRepo!.markAsPaid(
        billId: bill.id,
        ownerId: bill.ownerId,
        accountId: bill.accountId ?? 'default-account',
      );
      final refreshed = await _standaloneRepo!.getBills(ownerId: bill.ownerId);
      if (!mounted) return;
      setState(() => _standaloneBills = refreshed);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.alreadyPaid
                ? (isArabic
                      ? 'تم دفع هذه الفاتورة بالفعل في هذه الدورة'
                      : 'Already paid for this cycle')
                : (isArabic
                      ? 'تم تسجيل الدفع: ${bill.name}'
                      : 'Marked as paid: ${bill.name}'),
          ),
        ),
      );
    }
  }

  Future<void> _toggleBill(RecurringBill bill) async {
    final controller = BudgetAiScope.maybeOf(context);
    if (controller != null) {
      controller.toggleRecurringBill(bill.id);
    } else {
      final updated = bill.copyWith(isActive: !bill.isActive);
      await _standaloneRepo!.updateBill(updated);
      final refreshed = await _standaloneRepo!.getBills(ownerId: bill.ownerId);
      if (mounted) {
        setState(() => _standaloneBills = refreshed);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final controller = BudgetAiScope.maybeOf(context);
    final bills = controller?.recurringBills ?? _standaloneBills;
    final textPrimary = AppColors.adaptiveTextPrimary(context);
    final textSecondary = AppColors.adaptiveTextSecondary(context);
    final now = DateTime.now();

    final activeBills = bills.where((b) => b.isActive);
    final paidThisCycleCount = bills
        .where((b) => b.isPaidForCycle(now))
        .length;
    final monthlyTotal = activeBills
        .where((b) => b.frequency == BillFrequency.monthly)
        .fold<int>(0, (sum, b) => sum + b.amount.minorUnits);

    final formattedTotal = controller != null
        ? controller.formatMoney(
            Money.fromMinorUnits(monthlyTotal),
            isArabic: isArabic,
          )
        : context.formatMoney(Money.fromMinorUnits(monthlyTotal));

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddBillDialog,
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        icon: const Icon(Icons.add),
        label: Text(l10n.recurringAddBill),
      ),
      body: SafeArea(
        child: Column(
          children: [
            FigmaSubHeader(
              title: l10n.recurringBills,
              onBack: () {
                final router = GoRouter.maybeOf(context);
                if (router != null) {
                  if (router.canPop()) {
                    router.pop();
                  } else {
                    router.go(AppRoutes.accounts);
                  }
                } else {
                  Navigator.of(context).maybePop();
                }
              },
            ),

            // Summary Header Card
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
              child: FigmaCard(
                borderColor: AppColors.primary.withAlpha(90),
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.recurringMonthlyTotal,
                              style: TextStyle(
                                color: textSecondary,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              formattedTotal,
                              style: TextStyle(
                                color: textPrimary,
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: const BoxDecoration(
                            color: AppColors.primaryContainer,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.repeat_rounded,
                            color: AppColors.primaryLight,
                            size: 22,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        StatusPill(
                          label: '${activeBills.length} ${l10n.recurringActive}',
                          color: AppColors.mint,
                          leadingDot: true,
                        ),
                        StatusPill(
                          label:
                              '${bills.where((b) => !b.isActive).length} ${l10n.recurringPaused}',
                          color: textSecondary,
                          leadingDot: true,
                        ),
                        StatusPill(
                          icon: Icons.check_circle_outline_rounded,
                          label: isArabic
                              ? '$paidThisCycleCount مدفوعة'
                              : '$paidThisCycleCount paid',
                          color: AppColors.primaryLight,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Bills List
            Expanded(
              child: bills.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.repeat_outlined,
                            size: 48,
                            color: textSecondary,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            l10n.recurringNoBills,
                            style: TextStyle(color: textSecondary, fontSize: 15),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                      itemCount: bills.length,
                      itemBuilder: (context, index) {
                        final bill = bills[index];
                        return _RecurringBillTile(
                          bill: bill,
                          controller: controller,
                          isArabic: isArabic,
                          isPaidThisCycle: bill.isPaidForCycle(now),
                          cycleKey: bill.cycleKeyFor(now),
                          onToggle: () => _toggleBill(bill),
                          onMarkPaid: () => _markBillAsPaid(bill),
                          onEdit: () => _showEditBillDialog(bill),
                          onDelete: () => _confirmDeleteBill(bill),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecurringBillTile extends StatelessWidget {
  final RecurringBill bill;
  final BudgetAiController? controller;
  final bool isArabic;
  final bool isPaidThisCycle;
  final String cycleKey;
  final VoidCallback onToggle;
  final VoidCallback onMarkPaid;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _RecurringBillTile({
    required this.bill,
    required this.controller,
    required this.isArabic,
    required this.isPaidThisCycle,
    required this.cycleKey,
    required this.onToggle,
    required this.onMarkPaid,
    required this.onEdit,
    required this.onDelete,
  });

  static const Map<String, IconData> _categoryIcons = {
    'Housing & Utilities': Icons.home_outlined,
    'Transportation': Icons.directions_car_outlined,
    'Entertainment': Icons.movie_outlined,
    'Health & Medical': Icons.local_hospital_outlined,
    'Education': Icons.school_outlined,
    'Food & Dining': Icons.restaurant_outlined,
    'Other': Icons.category_outlined,
  };

  static const Map<String, Color> _categoryColors = {
    'Housing & Utilities': AppColors.transfer,
    'Transportation': AppColors.warning,
    'Entertainment': AppColors.primaryLight,
    'Health & Medical': AppColors.expense,
    'Education': AppColors.cyan,
    'Food & Dining': AppColors.mint,
    'Other': AppColors.textMuted,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final color = _categoryColors[bill.category] ?? AppColors.primaryLight;
    final icon = _categoryIcons[bill.category] ?? Icons.category_outlined;
    final textPrimary = AppColors.adaptiveTextPrimary(context);
    final textSecondary = AppColors.adaptiveTextSecondary(context);

    final amountStr = controller != null
        ? controller!.formatMoney(bill.amount, isArabic: isArabic)
        : context.formatMoney(bill.amount);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: FigmaCard(
        padding: const EdgeInsets.all(14),
        child: Opacity(
          opacity: bill.isActive ? 1.0 : 0.6,
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: color.withAlpha(28),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: color.withAlpha(70)),
                    ),
                    child: Icon(icon, color: color, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          bill.name,
                          style: TextStyle(
                            color: textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.adaptiveElevated(context),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                _localizedFrequency(l10n, bill.frequency),
                                style: TextStyle(
                                  color: textSecondary,
                                  fontSize: 10.5,
                                ),
                              ),
                            ),
                            if (bill.nextDueDate != null) ...[
                              const SizedBox(width: 8),
                              Icon(
                                Icons.calendar_today_outlined,
                                size: 12,
                                color: textSecondary,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                '${l10n.recurringDueDay} ${bill.dayOfMonth}',
                                style: TextStyle(
                                  color: textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        amountStr,
                        style: const TextStyle(
                          color: AppColors.expense,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 4),
                      SizedBox(
                        height: 24,
                        child: Switch.adaptive(
                          value: bill.isActive,
                          onChanged: (_) => onToggle(),
                          activeThumbColor: Colors.white,
                          activeTrackColor: AppColors.primary,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Divider(
                height: 1,
                color: AppColors.adaptiveBorder(context),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  // Mark as Paid / Paid badge
                  if (isPaidThisCycle)
                    StatusPill(
                      icon: Icons.check_circle_rounded,
                      label: isArabic
                          ? 'مدفوعة ($cycleKey)'
                          : 'Paid ($cycleKey)',
                      color: AppColors.mint,
                      fontSize: 11,
                    )
                  else
                    InkWell(
                      onTap: bill.isActive ? onMarkPaid : null,
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: bill.isActive
                              ? AppColors.primaryContainer
                              : AppColors.adaptiveElevated(context),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: bill.isActive
                                ? AppColors.primary.withAlpha(140)
                                : AppColors.adaptiveBorder(context),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.check_circle_outline_rounded,
                              size: 14,
                              color: bill.isActive
                                  ? AppColors.primaryLight
                                  : textSecondary,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              isArabic ? 'تحديد كمدفوع' : 'Mark as Paid',
                              style: TextStyle(
                                color: bill.isActive
                                    ? AppColors.primaryLight
                                    : textSecondary,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const Spacer(),
                  IconButton(
                    tooltip: l10n.edit,
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      Icons.edit_outlined,
                      size: 18,
                      color: textSecondary,
                    ),
                    onPressed: onEdit,
                  ),
                  IconButton(
                    tooltip: l10n.delete,
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: AppColors.expense,
                    ),
                    onPressed: onDelete,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecurringBillFormDialog extends StatefulWidget {
  const _RecurringBillFormDialog({
    this.existingBill,
    this.controller,
  });

  final RecurringBill? existingBill;
  final BudgetAiController? controller;

  @override
  State<_RecurringBillFormDialog> createState() =>
      _RecurringBillFormDialogState();
}

class _RecurringBillFormDialogState extends State<_RecurringBillFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _amountController;

  late String _selectedCategory;
  late BillFrequency _selectedFrequency;
  late int _dayOfMonth;
  String? _selectedAccountId;

  static const List<String> _categories = [
    'Housing & Utilities',
    'Transportation',
    'Entertainment',
    'Health & Medical',
    'Education',
    'Food & Dining',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    final existing = widget.existingBill;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _amountController = TextEditingController(
      text: existing != null ? existing.amount.toDecimalString() : '',
    );
    _selectedCategory =
        existing != null && _categories.contains(existing.category)
        ? existing.category
        : 'Housing & Utilities';
    _selectedFrequency = existing?.frequency ?? BillFrequency.monthly;
    _dayOfMonth = existing?.dayOfMonth ?? 1;
    _selectedAccountId =
        existing?.accountId ?? widget.controller?.activeAccounts.firstOrNull?.id;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final normalizedAmount = _amountController.text
        .trim()
        .toWesternArabicDigits();
    final existing = widget.existingBill;
    final nextDue = RecurringBill.computeUpcomingDueDate(
      dayOfMonth: _dayOfMonth,
      frequency: _selectedFrequency,
    );

    final bill = existing != null
        ? existing.copyWith(
            name: _nameController.text.trim(),
            amount: Money.parse(normalizedAmount),
            category: _selectedCategory,
            accountId: _selectedAccountId,
            frequency: _selectedFrequency,
            dayOfMonth: _dayOfMonth,
            nextDueDate: nextDue,
          )
        : RecurringBill(
            id: 'rec-${DateTime.now().millisecondsSinceEpoch}',
            ownerId: widget.controller?.ownerId ?? 'demo-user-001',
            name: _nameController.text.trim(),
            amount: Money.parse(normalizedAmount),
            category: _selectedCategory,
            accountId: _selectedAccountId,
            frequency: _selectedFrequency,
            dayOfMonth: _dayOfMonth,
            isActive: true,
            nextDueDate: nextDue,
          );

    Navigator.of(context).pop(bill);
  }

  String _catLabel(dynamic l10n, String key) {
    switch (key) {
      case 'Housing & Utilities':
        return l10n.categoryHousing as String;
      case 'Transportation':
        return l10n.categoryTransportation as String;
      case 'Entertainment':
        return l10n.categoryEntertainment as String;
      case 'Health & Medical':
        return l10n.categoryHealth as String;
      case 'Education':
        return l10n.categoryEducation as String;
      case 'Food & Dining':
        return l10n.categoryFood as String;
      default:
        return l10n.categoryOther as String;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final theme = Theme.of(context);
    final isEditing = widget.existingBill != null;
    final accounts = widget.controller?.activeAccounts ?? const [];

    final maxDialogHeight =
        (MediaQuery.sizeOf(context).height * 0.86).clamp(360.0, 620.0);

    return Dialog(
      backgroundColor: AppColors.adaptiveCard(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: AppColors.adaptiveBorder(context)),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 440,
          maxHeight: maxDialogHeight,
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                        color: AppColors.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isEditing ? Icons.edit_outlined : Icons.repeat,
                        color: AppColors.primaryLight,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        isEditing
                            ? (isArabic ? 'تعديل الفاتورة' : 'Edit Bill')
                            : l10n.recurringAddBill,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppTextField(
                          controller: _nameController,
                          labelText: l10n.recurringBillName,
                          hintText: l10n.recurringBillNameHint,
                          prefixIcon: const Icon(Icons.description_outlined),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? l10n.fieldRequired
                              : null,
                        ),
                        const SizedBox(height: 12),
                        AppTextField(
                          controller: _amountController,
                          labelText: l10n.amount,
                          hintText: '0.00',
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          prefixIcon: const Icon(Icons.payments_outlined),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return l10n.fieldRequired;
                            }
                            try {
                              final amount = Money.parse(
                                value.trim().toWesternArabicDigits(),
                              );
                              if (!amount.isPositive) {
                                return l10n.amountMustBePositive;
                              }
                            } on FormatException {
                              return l10n.invalidAmount;
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        Text(l10n.category, style: theme.textTheme.labelMedium),
                        const SizedBox(height: 6),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: AppColors.adaptiveSurface(context),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.adaptiveBorder(context),
                            ),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _selectedCategory,
                              isExpanded: true,
                              dropdownColor: AppColors.adaptiveCard(context),
                              items: _categories
                                  .map(
                                    (c) => DropdownMenuItem(
                                      value: c,
                                      child: Text(_catLabel(l10n, c)),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  setState(() => _selectedCategory = v);
                                }
                              },
                            ),
                          ),
                        ),
                        if (accounts.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Text(
                            isArabic ? 'حساب الدفع' : 'Payment Account',
                            style: theme.textTheme.labelMedium,
                          ),
                          const SizedBox(height: 6),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: AppColors.adaptiveSurface(context),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppColors.adaptiveBorder(context),
                              ),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _selectedAccountId ?? accounts.first.id,
                                isExpanded: true,
                                dropdownColor: AppColors.adaptiveCard(context),
                                items: accounts
                                    .map(
                                      (acc) => DropdownMenuItem(
                                        value: acc.id,
                                        child: Text(acc.name),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (v) {
                                  if (v != null) {
                                    setState(() => _selectedAccountId = v);
                                  }
                                },
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Text(
                          l10n.recurringFrequency,
                          style: theme.textTheme.labelMedium,
                        ),
                        const SizedBox(height: 6),
                        SegmentedButton<BillFrequency>(
                          segments: [
                            ButtonSegment(
                              value: BillFrequency.monthly,
                              label: Text(l10n.recurringMonthly),
                            ),
                            ButtonSegment(
                              value: BillFrequency.quarterly,
                              label: Text(l10n.recurringQuarterly),
                            ),
                            ButtonSegment(
                              value: BillFrequency.yearly,
                              label: Text(l10n.recurringYearly),
                            ),
                          ],
                          selected: {_selectedFrequency},
                          onSelectionChanged: (sel) {
                            setState(() => _selectedFrequency = sel.first);
                          },
                        ),
                        const SizedBox(height: 12),
                        Text(
                          l10n.recurringDayOfMonth,
                          style: theme.textTheme.labelMedium,
                        ),
                        const SizedBox(height: 6),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: AppColors.adaptiveSurface(context),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.adaptiveBorder(context),
                            ),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<int>(
                              value: _dayOfMonth,
                              isExpanded: true,
                              dropdownColor: AppColors.adaptiveCard(context),
                              items: List.generate(
                                28,
                                (i) => DropdownMenuItem(
                                  value: i + 1,
                                  child: Text('${l10n.recurringDueDay} ${i + 1}'),
                                ),
                              ),
                              onChanged: (v) {
                                if (v != null) setState(() => _dayOfMonth = v);
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(l10n.cancel),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        onPressed: _submit,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.onPrimary,
                        ),
                        child: Text(isEditing ? l10n.save : l10n.add),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
