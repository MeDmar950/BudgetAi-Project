import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/localization/localization_extensions.dart';
import '../../../core/money/money.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/glass_card.dart';
import '../data/mock_recurring_data.dart';
import '../data/supabase_recurring_bills_repository.dart';
import '../domain/recurring_bill.dart';

String _localizedFrequency(bool isArabic, BillFrequency frequency) {
  switch (frequency) {
    case BillFrequency.monthly:
      return isArabic ? 'شهري' : 'Monthly';
    case BillFrequency.quarterly:
      return isArabic ? 'ربع سنوي' : 'Quarterly';
    case BillFrequency.yearly:
      return isArabic ? 'سنوي' : 'Yearly';
  }
}

/// Recurring Bills & Subscriptions screen displaying rent, internet,
/// installments, and subscriptions with an Add Bill dialog.
class RecurringBillsScreen extends StatefulWidget {
  const RecurringBillsScreen({super.key});

  @override
  State<RecurringBillsScreen> createState() => _RecurringBillsScreenState();
}

class _RecurringBillsScreenState extends State<RecurringBillsScreen> {
  static const String _storageKey = 'budgetai_recurring_bills_v1';
  late List<RecurringBill> _bills;

  @override
  void initState() {
    super.initState();
    _bills = SupabaseConfig.isInitialized
        ? <RecurringBill>[]
        : List<RecurringBill>.from(MockRecurringData.mockBills);
    _loadPersistedBills();
  }

  Future<void> _loadPersistedBills() async {
    if (SupabaseConfig.isInitialized) {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId != null && userId.isNotEmpty) {
        try {
          final repo = SupabaseRecurringBillsRepository(
            Supabase.instance.client,
          );
          final remoteBills = await repo.getRecurringBills(ownerId: userId);
          if (mounted) {
            setState(() => _bills = List<RecurringBill>.from(remoteBills));
          }
          return;
        } catch (_) {
          // Fall through to local cache if offline.
        }
      }
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is! List) return;
      final loaded = <RecurringBill>[];
      for (final item in decoded.whereType<Map>()) {
        loaded.add(
          RecurringBill(
            id: item['id']?.toString() ?? '',
            name: item['name']?.toString() ?? '',
            amount: Money.fromMinorUnits(item['amountMinor'] as int),
            category: item['category']?.toString() ?? 'Housing & Utilities',
            frequency: BillFrequency.values.firstWhere(
              (f) => f.name == item['frequency'],
              orElse: () => BillFrequency.monthly,
            ),
            dayOfMonth: item['dayOfMonth'] as int? ?? 1,
            isActive: item['isActive'] != false,
            nextDueDate:
                DateTime.tryParse(item['nextDueDate']?.toString() ?? '') ??
                DateTime.now(),
          ),
        );
      }
      if (mounted && loaded.isNotEmpty) {
        setState(() => _bills = loaded);
      }
    } catch (_) {
      // Keep default bills if SharedPreferences is unavailable.
    }
  }

  Future<void> _persistBills() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final payload = jsonEncode(
        _bills
            .map(
              (b) => <String, Object?>{
                'id': b.id,
                'name': b.name,
                'amountMinor': b.amount.minorUnits,
                'category': b.category,
                'frequency': b.frequency.name,
                'dayOfMonth': b.dayOfMonth,
                'isActive': b.isActive,
                'nextDueDate': b.nextDueDate?.toIso8601String(),
              },
            )
            .toList(),
      );
      await prefs.setString(_storageKey, payload);
    } catch (_) {}
  }

  Future<void> _showAddBillDialog() async {
    final result = await showDialog<RecurringBill>(
      context: context,
      builder: (context) => const _AddRecurringBillDialog(),
    );
    if (result != null && mounted) {
      var savedBill = result;
      if (SupabaseConfig.isInitialized) {
        final userId = Supabase.instance.client.auth.currentUser?.id;
        if (userId != null && userId.isNotEmpty) {
          try {
            final repo = SupabaseRecurringBillsRepository(
              Supabase.instance.client,
            );
            savedBill = await repo.createRecurringBill(
              ownerId: userId,
              bill: result,
            );
          } catch (_) {
            // Keep optimistic local copy if offline.
          }
        }
      }
      if (!mounted) return;
      setState(() => _bills.insert(0, savedBill));
      _persistBills();
      final isArabic = Localizations.localeOf(context).languageCode == 'ar';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${isArabic ? 'تمت إضافة الفاتورة' : 'Recurring bill added'}: ${savedBill.name}',
          ),
          backgroundColor: AppColors.primaryDark,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final textPrimary = isDark
        ? AppColors.textPrimary
        : AppColors.lightTextPrimary;
    final textSecondary = isDark
        ? AppColors.textSecondary
        : AppColors.lightTextSecondary;

    final activeBills = _bills.where((b) => b.isActive);
    final monthlyTotal = activeBills
        .where((b) => b.frequency == BillFrequency.monthly)
        .fold<int>(0, (sum, b) => sum + b.amount.minorUnits);

    final formattedTotal = context.formatMoney(
      Money.fromMinorUnits(monthlyTotal),
    );

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.accounts);
            }
          },
        ),
        title: Text(
          isArabic
              ? 'الفواتير والاشتراكات المتكررة'
              : 'Recurring Bills & Subscriptions',
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddBillDialog,
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        icon: const Icon(Icons.add),
        label: Text(isArabic ? 'إضافة فاتورة' : 'Add Bill'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Summary Header Card
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
              child: GlassCard(
                borderColor: AppColors.primary.withValues(alpha: 0.35),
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
                              isArabic
                                  ? 'الإجمالي الشهري النشط'
                                  : 'Active Monthly Total',
                              style: TextStyle(
                                color: textSecondary,
                                fontSize: AppTypography.fontCaption,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              formattedTotal,
                              style: TextStyle(
                                color: textPrimary,
                                fontSize: AppTypography.fontHeadingLg,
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
                    Row(
                      children: [
                        _StatusPill(
                          label:
                              '${activeBills.length} ${isArabic ? 'نشط' : 'Active'}',
                          color: AppColors.mint,
                        ),
                        const SizedBox(width: 8),
                        _StatusPill(
                          label:
                              '${_bills.where((b) => !b.isActive).length} ${isArabic ? 'متوقف' : 'Paused'}',
                          color: textSecondary,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Bills List
            Expanded(
              child: _bills.isEmpty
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
                            isArabic
                                ? 'لا توجد فواتير متكررة بعد'
                                : 'No recurring bills yet',
                            style: TextStyle(
                              color: textSecondary,
                              fontSize: AppTypography.fontBodyLg,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                      itemCount: _bills.length,
                      itemBuilder: (context, index) {
                        final bill = _bills[index];
                        return _RecurringBillTile(
                          bill: bill,
                          isArabic: isArabic,
                          onToggle: () {
                            setState(() {
                              _bills[index] = bill.copyWith(
                                isActive: !bill.isActive,
                              );
                            });
                          },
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

class _StatusPill extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: AppTypography.fontCaption,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _RecurringBillTile extends StatelessWidget {
  final RecurringBill bill;
  final bool isArabic;
  final VoidCallback onToggle;

  const _RecurringBillTile({
    required this.bill,
    required this.isArabic,
    required this.onToggle,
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
    'Education': AppColors.primary,
    'Food & Dining': AppColors.mint,
    'Other': AppColors.textMuted,
  };

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = _categoryColors[bill.category] ?? AppColors.primaryLight;
    final icon = _categoryIcons[bill.category] ?? Icons.category_outlined;
    final textPrimary = isDark
        ? AppColors.textPrimary
        : AppColors.lightTextPrimary;
    final textSecondary = isDark
        ? AppColors.textSecondary
        : AppColors.lightTextSecondary;
    final badgeBg = isDark
        ? AppColors.surfaceElevated
        : AppColors.lightBackground;

    final amountStr = context.formatMoney(bill.amount);
    final dueDayLabel = isArabic ? 'يوم' : 'Day';

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        padding: const EdgeInsets.all(14),
        child: Opacity(
          opacity: bill.isActive ? 1.0 : 0.5,
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: color.withValues(alpha: 0.3)),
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
                        fontSize: AppTypography.fontBody,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            _localizedFrequency(isArabic, bill.frequency),
                            style: TextStyle(
                              color: textSecondary,
                              fontSize: AppTypography.fontCaptionSm,
                            ),
                          ),
                        ),
                        if (bill.nextDueDate != null)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.calendar_today_outlined,
                                size: 12,
                                color: textSecondary,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                '$dueDayLabel ${bill.dayOfMonth}',
                                style: TextStyle(
                                  color: textSecondary,
                                  fontSize: AppTypography.fontCaptionSm,
                                ),
                              ),
                            ],
                          ),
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
                      fontSize: AppTypography.fontBody,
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
                      activeThumbColor: AppColors.white,
                      activeTrackColor: AppColors.primary,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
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

class _AddRecurringBillDialog extends StatefulWidget {
  const _AddRecurringBillDialog();

  @override
  State<_AddRecurringBillDialog> createState() =>
      _AddRecurringBillDialogState();
}

class _AddRecurringBillDialogState extends State<_AddRecurringBillDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _amountController = TextEditingController();

  String _selectedCategory = 'Housing & Utilities';
  BillFrequency _selectedFrequency = BillFrequency.monthly;
  int _dayOfMonth = 1;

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
    final bill = RecurringBill(
      id: 'rec-${DateTime.now().millisecondsSinceEpoch}',
      name: _nameController.text.trim(),
      amount: Money.parse(normalizedAmount),
      category: _selectedCategory,
      frequency: _selectedFrequency,
      dayOfMonth: _dayOfMonth,
      isActive: true,
      nextDueDate: _computeNextDueDate(),
    );

    Navigator.of(context).pop(bill);
  }

  DateTime _computeNextDueDate() {
    final now = DateTime.now();
    var next = DateTime(now.year, now.month, _dayOfMonth);
    if (next.isBefore(now) || next.isAtSameMomentAs(now)) {
      next = DateTime(now.year, now.month + 1, _dayOfMonth);
    }
    return next;
  }

  String _catLabel(bool isArabic, String key) {
    if (!isArabic) return key;
    switch (key) {
      case 'Housing & Utilities':
        return 'سكن وفواتير';
      case 'Transportation':
        return 'مواصلات';
      case 'Entertainment':
        return 'ترفيه';
      case 'Health & Medical':
        return 'صحة وعلاج';
      case 'Education':
        return 'تعليم';
      case 'Food & Dining':
        return 'طعام ومطاعم';
      default:
        return 'أخرى';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    final cardColor = isDark
        ? AppColors.surfaceCard
        : AppColors.lightSurfaceCard;
    final surfaceColor = isDark ? AppColors.surface : AppColors.lightSurface;
    final borderColor = isDark ? AppColors.border : AppColors.lightBorder;
    final dueDayLabel = isArabic ? 'يوم' : 'Day';

    return Dialog(
      backgroundColor: cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: borderColor),
      ),
      child: SingleChildScrollView(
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
                    child: const Icon(
                      Icons.repeat,
                      color: AppColors.primaryLight,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    isArabic ? 'إضافة فاتورة متكررة' : 'Add Recurring Bill',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              AppTextField(
                controller: _nameController,
                labelText: isArabic ? 'اسم الفاتورة' : 'Bill Name',
                hintText: isArabic
                    ? 'مثال: إيجار، إنترنت WE، قسط...'
                    : 'e.g., Rent, Internet, Installment...',
                prefixIcon: const Icon(Icons.description_outlined),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? (isArabic ? 'هذا الحقل مطلوب' : 'This field is required')
                    : null,
              ),
              const SizedBox(height: 12),
              AppTextField(
                controller: _amountController,
                labelText: isArabic ? 'المبلغ' : 'Amount',
                hintText: '0.00',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                prefixIcon: const Icon(Icons.payments_outlined),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return isArabic
                        ? 'هذا الحقل مطلوب'
                        : 'This field is required';
                  }
                  try {
                    final amount = Money.parse(
                      value.trim().toWesternArabicDigits(),
                    );
                    if (!amount.isPositive) {
                      return isArabic
                          ? 'يجب أن يكون المبلغ أكبر من صفر'
                          : 'Amount must be greater than zero';
                    }
                  } on FormatException {
                    return isArabic ? 'مبلغ غير صالح' : 'Invalid amount';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              Text(
                isArabic ? 'الفئة' : 'Category',
                style: theme.textTheme.labelMedium,
              ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: surfaceColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: borderColor),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedCategory,
                    isExpanded: true,
                    dropdownColor: cardColor,
                    items: _categories
                        .map(
                          (c) => DropdownMenuItem(
                            value: c,
                            child: Text(_catLabel(isArabic, c)),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _selectedCategory = v);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                isArabic ? 'التكرار' : 'Frequency',
                style: theme.textTheme.labelMedium,
              ),
              const SizedBox(height: 6),
              SegmentedButton<BillFrequency>(
                segments: [
                  ButtonSegment(
                    value: BillFrequency.monthly,
                    label: Text(isArabic ? 'شهري' : 'Monthly'),
                  ),
                  ButtonSegment(
                    value: BillFrequency.quarterly,
                    label: Text(isArabic ? 'ربع سنوي' : 'Quarterly'),
                  ),
                  ButtonSegment(
                    value: BillFrequency.yearly,
                    label: Text(isArabic ? 'سنوي' : 'Yearly'),
                  ),
                ],
                selected: {_selectedFrequency},
                onSelectionChanged: (sel) {
                  setState(() => _selectedFrequency = sel.first);
                },
              ),
              const SizedBox(height: 12),
              Text(
                isArabic ? 'يوم الاستحقاق' : 'Due Day of Month',
                style: theme.textTheme.labelMedium,
              ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: surfaceColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: borderColor),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: _dayOfMonth,
                    isExpanded: true,
                    dropdownColor: cardColor,
                    items: List.generate(
                      28,
                      (i) => DropdownMenuItem(
                        value: i + 1,
                        child: Text('$dueDayLabel ${i + 1}'),
                      ),
                    ),
                    onChanged: (v) {
                      if (v != null) setState(() => _dayOfMonth = v);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(isArabic ? 'إلغاء' : 'Cancel'),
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
                      child: Text(isArabic ? 'إضافة' : 'Add'),
                    ),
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
