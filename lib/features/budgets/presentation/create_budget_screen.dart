import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/l10n_extension.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';

/// BudgetAI Create Budget screen matching Figma node `4024:249`.
class CreateBudgetScreen extends StatefulWidget {
  const CreateBudgetScreen({super.key});

  @override
  State<CreateBudgetScreen> createState() => _CreateBudgetScreenState();
}

class _CreateBudgetScreenState extends State<CreateBudgetScreen> {
  bool _isCategoryMode = true;
  String _selectedCategory = 'Dining & Drinks';
  final TextEditingController _limitController = TextEditingController(
    text: '600.00',
  );
  bool _alertAt80 = true;
  bool _includeRecurring = false;

  static const _categories = <_BudgetCategoryChoice>[
    _BudgetCategoryChoice(
      id: 'Dining & Drinks',
      labelAr: 'طعام ومشروبات',
      icon: Icons.local_cafe_outlined,
    ),
    _BudgetCategoryChoice(
      id: 'Groceries',
      labelAr: 'بقالة',
      icon: Icons.shopping_cart_outlined,
    ),
    _BudgetCategoryChoice(
      id: 'Transport',
      labelAr: 'مواصلات',
      icon: Icons.directions_car_outlined,
    ),
    _BudgetCategoryChoice(
      id: 'Housing',
      labelAr: 'سكن',
      icon: Icons.home_outlined,
    ),
    _BudgetCategoryChoice(
      id: 'Utilities',
      labelAr: 'مرافق',
      icon: Icons.bolt_rounded,
    ),
    _BudgetCategoryChoice(
      id: 'Fun',
      labelAr: 'ترفيه',
      icon: Icons.sports_esports_outlined,
    ),
  ];

  @override
  void dispose() {
    _limitController.dispose();
    super.dispose();
  }

  void _save() {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final raw = _limitController.text.replaceAll(',', '').trim();
    int minorUnits;
    try {
      minorUnits = Money.parse(raw).minorUnits;
    } catch (_) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l10n.invalidAmount)));
      return;
    }
    if (minorUnits <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.amountMustBePositive)),
      );
      return;
    }

    final cat = _categories.firstWhere((c) => c.id == _selectedCategory);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isArabic ? 'تم حفظ الميزانية بنجاح' : 'Budget saved successfully',
        ),
      ),
    );
    context.pop({
      'nameEn': _isCategoryMode ? cat.id : 'Overall Budget',
      'nameAr': _isCategoryMode ? cat.labelAr : 'الميزانية الشاملة',
      'limitMinor': minorUnits,
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final localeCode = isArabic ? 'ar' : 'en';

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.background
          : AppColors.lightBackground,
      body: SafeArea(
        child: Column(
          children: [
            FigmaSubHeader(
              title: isArabic ? 'إنشاء ميزانية' : 'Create Budget',
              onBack: () => context.pop(),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 448),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Overall vs Category Segmented Control
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.surface
                                : AppColors.lightSurface,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isDark
                                  ? AppColors.border
                                  : AppColors.lightBorder,
                            ),
                          ),
                          child: Row(
                            children: [
                              _ModeTab(
                                label: isArabic ? 'شاملة' : 'Overall',
                                active: !_isCategoryMode,
                                onTap: () =>
                                    setState(() => _isCategoryMode = false),
                              ),
                              _ModeTab(
                                label: isArabic ? 'فئة محددة' : 'Category',
                                active: _isCategoryMode,
                                onTap: () =>
                                    setState(() => _isCategoryMode = true),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Period Selector
                        Text(
                          isArabic ? 'فترة الميزانية' : 'Budget period',
                          style: const TextStyle(
                            fontSize: AppTypography.fontCaption,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          height: 44,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.inputSurface
                                : AppColors.lightSurface,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: isDark
                                  ? AppColors.border
                                  : AppColors.lightBorder,
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.calendar_today_outlined,
                                size: 16,
                                color: AppColors.primaryLight,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  isArabic ? 'نوفمبر 2026' : 'November 2026',
                                  style: TextStyle(
                                    fontSize: AppTypography.fontBody,
                                    color: isDark
                                        ? AppColors.textPrimary
                                        : AppColors.lightTextPrimary,
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 18,
                                color: AppColors.textMuted,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),

                        if (_isCategoryMode) ...[
                          Text(
                            isArabic ? 'الفئة' : 'CATEGORY',
                            style: const TextStyle(
                              fontSize: AppTypography.fontCaptionSm,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.8,
                              color: AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _categories.map((cat) {
                              final selected = cat.id == _selectedCategory;
                              return GestureDetector(
                                onTap: () =>
                                    setState(() => _selectedCategory = cat.id),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? AppColors.primaryContainer
                                        : (isDark
                                              ? AppColors.surface
                                              : AppColors.lightSurface),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: selected
                                          ? AppColors.primary
                                          : (isDark
                                                ? AppColors.border
                                                : AppColors.lightBorder),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        cat.icon,
                                        size: 13,
                                        color: selected
                                            ? AppColors.primaryLight
                                            : AppColors.textSecondary,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        isArabic ? cat.labelAr : cat.id,
                                        style: TextStyle(
                                          fontSize: AppTypography.fontCaption,
                                          fontWeight: FontWeight.w500,
                                          color: selected
                                              ? AppColors.primaryLight
                                              : (isDark
                                                    ? AppColors.textPrimary
                                                    : AppColors
                                                          .lightTextPrimary),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 18),
                        ],

                        // Monthly Limit Glass Card
                        GlassCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 20,
                          ),
                          child: Column(
                            children: [
                              Text(
                                isArabic ? 'الحد الشهري' : 'MONTHLY LIMIT',
                                style: const TextStyle(
                                  fontSize: AppTypography.fontCaptionSm,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.9,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Text(
                                    l10n.currencyEGP,
                                    style: const TextStyle(
                                      fontSize: AppTypography.fontTitleSm,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  IntrinsicWidth(
                                    child: TextField(
                                      controller: _limitController,
                                      textAlign: TextAlign.center,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                            decimal: true,
                                          ),
                                      style: AppTypography.mono(
                                        fontSize: AppTypography.fontDisplayLg,
                                        fontWeight: FontWeight.w700,
                                        color: isDark
                                            ? AppColors.textPrimary
                                            : AppColors.lightTextPrimary,
                                      ),
                                      decoration: const InputDecoration(
                                        border: InputBorder.none,
                                        isDense: true,
                                        contentPadding: EdgeInsets.zero,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryContainer,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.auto_awesome_rounded,
                                      size: 13,
                                      color: AppColors.primaryLight,
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        isArabic
                                            ? 'اقتراح: متوسط آخر 3 أشهر هو ${Money.fromMinorUnits(54000).format(localeCode)}'
                                            : 'Suggestion: 3-month average is ${Money.fromMinorUnits(54000).format(localeCode)}',
                                        style: const TextStyle(
                                          fontSize: AppTypography.fontCaption,
                                          color: AppColors.primaryLight,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Alert Options Card
                        GlassCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          child: Column(
                            children: [
                              _SwitchOptionRow(
                                icon: Icons.notifications_active_outlined,
                                title: isArabic
                                    ? 'نبّهني عند استهلاك 80%'
                                    : 'Alert me at 80% used',
                                subtitle: isArabic
                                    ? 'احصل على إشعار قبل الوصول للحد الأقصى'
                                    : 'Get notified before you reach your limit',
                                value: _alertAt80,
                                onChanged: (v) =>
                                    setState(() => _alertAt80 = v),
                              ),
                              const Divider(color: AppColors.borderSubtle),
                              _SwitchOptionRow(
                                icon: Icons.shield_outlined,
                                title: isArabic
                                    ? 'تضمين الفواتير المتكررة'
                                    : 'Include recurring bills',
                                subtitle: isArabic
                                    ? 'احتساب الاشتراكات ضمن هذه الميزانية'
                                    : 'Count subscriptions toward this budget',
                                value: _includeRecurring,
                                onChanged: (v) =>
                                    setState(() => _includeRecurring = v),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Rules Note
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.surfaceElevated.withValues(
                                    alpha: 0.55,
                                  )
                                : AppColors.lightSurface,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isDark
                                  ? AppColors.borderSubtle
                                  : AppColors.lightBorder,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 1),
                                child: Icon(
                                  Icons.info_outline_rounded,
                                  size: 15,
                                  color: AppColors.primaryLight,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  isArabic
                                      ? 'يُحسب استخدام الميزانية من معاملات المصروفات المؤكدة فقط.'
                                      : 'Budget usage is calculated from confirmed expense transactions only.',
                                  style: const TextStyle(
                                    fontSize: AppTypography.fontCaption,
                                    height: 1.45,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        GradientPrimaryButton(
                          label: isArabic ? 'حفظ الميزانية' : 'Save Budget',
                          leadingIcon: const Icon(
                            Icons.check_rounded,
                            size: 18,
                            color: AppColors.onPrimary,
                          ),
                          onPressed: _save,
                        ),
                        const SizedBox(height: 12),

                        GlassCard(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          onTap: () => context.pop(),
                          child: Center(
                            child: Text(
                              l10n.cancel,
                              style: TextStyle(
                                fontSize: AppTypography.fontBody,
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? AppColors.textPrimary
                                    : AppColors.lightTextPrimary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeTab extends StatelessWidget {
  const _ModeTab({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: active
                ? (isDark
                      ? AppColors.surfaceElevated
                      : AppColors.primaryContainer)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: AppTypography.fontBodySm,
              fontWeight: active ? FontWeight.w600 : FontWeight.w500,
              color: active
                  ? (isDark ? AppColors.textPrimary : AppColors.primaryDark)
                  : AppColors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _SwitchOptionRow extends StatelessWidget {
  const _SwitchOptionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.primaryLight),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: AppTypography.fontBody,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? AppColors.textPrimary
                        : AppColors.lightTextPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: AppTypography.fontCaption,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            activeThumbColor: AppColors.primaryDark,
            activeTrackColor: AppColors.primary,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

final class _BudgetCategoryChoice {
  const _BudgetCategoryChoice({
    required this.id,
    required this.labelAr,
    required this.icon,
  });

  final String id;
  final String labelAr;
  final IconData icon;
}
