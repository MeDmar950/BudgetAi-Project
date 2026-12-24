import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/localization/l10n_extension.dart';
import '../../../core/money/money.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import 'budgets_controller.dart';

/// BudgetAI Budgets Overview screen matching Figma node `4024:80`.
class BudgetsScreen extends StatefulWidget {
  const BudgetsScreen({super.key});

  @override
  State<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends State<BudgetsScreen> {
  int _monthOffset = 0;

  static const _monthsEn = ['October 2026', 'November 2026', 'December 2026'];
  static const _monthsAr = ['أكتوبر 2026', 'نوفمبر 2026', 'ديسمبر 2026'];

  final List<_CategoryBudgetItem> _budgets = [
    const _CategoryBudgetItem(
      nameEn: 'Housing',
      nameAr: 'سكن وفواتير',
      spentMinor: 145000,
      limitMinor: 160000,
      icon: Icons.home_outlined,
    ),
    const _CategoryBudgetItem(
      nameEn: 'Dining & Drinks',
      nameAr: 'طعام ومشروبات',
      spentMinor: 62000,
      limitMinor: 60000,
      icon: Icons.local_cafe_outlined,
    ),
    const _CategoryBudgetItem(
      nameEn: 'Tech & Utilities',
      nameAr: 'تكنولوجيا ومرافق',
      spentMinor: 38000,
      limitMinor: 50000,
      icon: Icons.bolt_rounded,
    ),
    const _CategoryBudgetItem(
      nameEn: 'Entertainment',
      nameAr: 'ترفيه وخروج',
      spentMinor: 24000,
      limitMinor: 40000,
      icon: Icons.sports_esports_outlined,
    ),
    const _CategoryBudgetItem(
      nameEn: 'Transport',
      nameAr: 'مواصلات',
      spentMinor: 49000,
      limitMinor: 70000,
      icon: Icons.directions_car_outlined,
    ),
  ];

  Future<void> _openCreateBudget() async {
    final result = await context.push<Map<String, dynamic>>(
      AppRoutes.createBudget,
    );
    if (result == null || !mounted) return;
    final nameEn = result['nameEn'] as String? ?? '';
    final nameAr = result['nameAr'] as String? ?? nameEn;
    final limitMinor = result['limitMinor'] as int? ?? 0;
    if (nameEn.isEmpty || limitMinor <= 0) return;

    BudgetsController? budgetsController;
    try {
      budgetsController = context.read<BudgetsController>();
    } catch (_) {
      budgetsController = null;
    }

    if (budgetsController != null) {
      final error = await budgetsController.createBudget(
        category: nameEn,
        limit: Money.fromMinorUnits(limitMinor),
      );
      if (!mounted) return;
      if (error != null) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(error)));
      }
      return;
    }

    if (!mounted) return;
    setState(() {
      _budgets.add(
        _CategoryBudgetItem(
          nameEn: nameEn,
          nameAr: nameAr,
          spentMinor: 0,
          limitMinor: limitMinor,
          icon: Icons.pie_chart_outline_rounded,
        ),
      );
    });
  }

  static String _arabicBudgetLabel(String category) => switch (category) {
    'Food & Groceries' => 'طعام وبقالة',
    'Dining & Drinks' => 'طعام ومشروبات',
    'Transportation' || 'Transport' => 'مواصلات',
    'Entertainment' => 'ترفيه وخروج',
    'Shopping' => 'تسوق',
    'Bills & Utilities' => 'فواتير ومرافق',
    'Housing' => 'سكن وفواتير',
    _ => category,
  };

  static IconData _budgetIcon(String category) => switch (category) {
    'Food & Groceries' || 'Dining & Drinks' => Icons.local_cafe_outlined,
    'Transportation' || 'Transport' => Icons.directions_car_outlined,
    'Entertainment' => Icons.sports_esports_outlined,
    'Shopping' => Icons.shopping_bag_outlined,
    'Bills & Utilities' => Icons.bolt_rounded,
    'Housing' => Icons.home_outlined,
    _ => Icons.pie_chart_outline_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final localeCode = isArabic ? 'ar' : 'en';

    BudgetsController? budgetsController;
    try {
      budgetsController = context.watch<BudgetsController>();
    } catch (_) {
      budgetsController = null;
    }

    final activeBudgets = budgetsController != null
        ? budgetsController.budgets
              .map(
                (b) => _CategoryBudgetItem(
                  nameEn: b.category,
                  nameAr: _arabicBudgetLabel(b.category),
                  spentMinor: b.spent.minorUnits,
                  limitMinor: b.limit.minorUnits,
                  icon: _budgetIcon(b.category),
                ),
              )
              .toList(growable: false)
        : _budgets;

    final monthIdx = (_monthOffset + 1).clamp(0, 2);
    final monthLabel = isArabic ? _monthsAr[monthIdx] : _monthsEn[monthIdx];

    final overallLimitMinor = activeBudgets.fold<int>(
      0,
      (sum, item) => sum + item.limitMinor,
    );
    final overallSpentMinor = activeBudgets.fold<int>(
      0,
      (sum, item) => sum + item.spentMinor,
    );
    final overallRemainingMinor = overallLimitMinor - overallSpentMinor;
    final usedRatio = overallLimitMinor > 0
        ? (overallSpentMinor / overallLimitMinor).clamp(0.0, 1.0)
        : 0.0;

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.background
          : AppColors.lightBackground,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            FigmaTabHeader(
              subtitle: l10n.budgets,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: isArabic
                        ? 'الفواتير والأقساط'
                        : 'Bills & Installments',
                    onPressed: () => context.push(AppRoutes.billsTracker),
                    icon: const Icon(
                      Icons.calendar_month_outlined,
                      size: 21,
                      color: AppColors.primaryLight,
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            isArabic
                                ? 'تنبيه: فئة الطعام والمشروبات تجاوزت الحد'
                                : 'Alert: Dining & Drinks exceeded its monthly cap',
                          ),
                        ),
                      );
                    },
                    icon: Icon(
                      Icons.notifications_none_rounded,
                      size: 21,
                      color: isDark
                          ? AppColors.textPrimary
                          : AppColors.lightTextPrimary,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 448),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l10n.budgets,
                          style: TextStyle(
                            fontSize: AppTypography.fontDisplaySm,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.5,
                            color: isDark
                                ? AppColors.textPrimary
                                : AppColors.lightTextPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isArabic
                              ? 'تحكّم في سقف مصاريفك الشهرية لكل فئة بوضوح.'
                              : 'Track monthly limits and stay ahead of every category.',
                          style: TextStyle(
                            fontSize: AppTypography.fontBodySm,
                            color: isDark
                                ? AppColors.textSecondary
                                : AppColors.lightTextSecondary,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Month Selector Bar
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _RoundStepButton(
                              icon: Icons.chevron_left_rounded,
                              onTap: () => setState(
                                () => _monthOffset = (_monthOffset - 1).clamp(
                                  -1,
                                  1,
                                ),
                              ),
                            ),
                            Text(
                              monthLabel,
                              style: TextStyle(
                                fontSize: AppTypography.fontBodyLg,
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? AppColors.textPrimary
                                    : AppColors.lightTextPrimary,
                              ),
                            ),
                            _RoundStepButton(
                              icon: Icons.chevron_right_rounded,
                              onTap: () => setState(
                                () => _monthOffset = (_monthOffset + 1).clamp(
                                  -1,
                                  1,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Overall Monthly Budget Hero Card
                        GlassCard(
                          padding: const EdgeInsets.all(17),
                          showTopAmbientGlow: true,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Flexible(
                                    child: Text(
                                      isArabic
                                          ? 'الميزانية الشهرية الإجمالية'
                                          : 'OVERALL MONTHLY BUDGET',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: AppTypography.fontCaptionSm,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 0.7,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.mintContainer,
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: AppColors.mintBorder,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.check_rounded,
                                          size: 12,
                                          color: AppColors.mint,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          isArabic ? 'في المسار' : 'On track',
                                          style: const TextStyle(
                                            fontSize:
                                                AppTypography.fontCaptionSm,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.mint,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                Money.fromMinorUnits(overallLimitMinor)
                                    .format(localeCode),
                                style: TextStyle(
                                  fontSize: AppTypography.fontDisplay,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.6,
                                  color: isDark
                                      ? AppColors.textPrimary
                                      : AppColors.lightTextPrimary,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: LinearProgressIndicator(
                                  value: usedRatio,
                                  minHeight: 7,
                                  backgroundColor: isDark
                                      ? AppColors.inputSurface
                                      : AppColors.lightBorder,
                                  valueColor:
                                      const AlwaysStoppedAnimation<Color>(
                                        AppColors.primary,
                                      ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  _BudgetMetricCol(
                                    label: l10n.spent,
                                    value: Money.fromMinorUnits(
                                      overallSpentMinor,
                                    ).format(localeCode),
                                    align: CrossAxisAlignment.start,
                                  ),
                                  _BudgetMetricCol(
                                    label: l10n.remaining,
                                    value: Money.fromMinorUnits(
                                      overallRemainingMinor,
                                    ).format(localeCode),
                                    valueColor: AppColors.mint,
                                    align: CrossAxisAlignment.center,
                                  ),
                                  _BudgetMetricCol(
                                    label: isArabic ? 'المستخدم' : 'Used',
                                    value: '${(usedRatio * 100).round()}%',
                                    align: CrossAxisAlignment.end,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                isArabic
                                    ? 'متبقي 11 يوماً في هذه الدورة الشهرية'
                                    : '11 days remaining in this cycle',
                                style: const TextStyle(
                                  fontSize: AppTypography.fontCaption,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Quick entry to Bills & Installments Tracker
                        GlassCard(
                          padding: const EdgeInsets.all(14),
                          borderColor: AppColors.aiCardBorder,
                          onTap: () => context.push(AppRoutes.billsTracker),
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppColors.primaryContainer,
                                ),
                                child: const Icon(
                                  Icons.event_repeat_rounded,
                                  size: 19,
                                  color: AppColors.primaryLight,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isArabic
                                          ? 'متابعة الفواتير والأقساط'
                                          : 'Bills & Installments Tracker',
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
                                      isArabic
                                          ? '4 التزامات ثابتة · اشتراكان غير مستخدمين'
                                          : '4 fixed bills · 2 zombie subscriptions detected',
                                      style: const TextStyle(
                                        fontSize: AppTypography.fontCaption,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: AppColors.primaryLight,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Category Budgets Header
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              isArabic ? 'ميزانيات الفئات' : 'CATEGORY BUDGETS',
                              style: const TextStyle(
                                fontSize: AppTypography.fontCaptionSm,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.8,
                                color: AppColors.textMuted,
                              ),
                            ),
                            Text(
                              isArabic
                                  ? '${_budgets.length} نشطة'
                                  : '${_budgets.length} active',
                              style: const TextStyle(
                                fontSize: AppTypography.fontCaption,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryLight,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        for (final item in activeBudgets) ...[
                          _CategoryBudgetCard(
                            item: item,
                            isArabic: isArabic,
                            localeCode: localeCode,
                          ),
                          const SizedBox(height: 12),
                        ],

                        const SizedBox(height: 4),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 1),
                              child: Icon(
                                Icons.info_outline_rounded,
                                size: 14,
                                color: AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                isArabic
                                    ? 'تُحتسب المصروفات المؤكدة فقط ضمن الميزانيات. التحويلات والدخل مستثناة.'
                                    : 'Only confirmed expenses count toward budgets. Internal transfers and income are excluded.',
                                style: const TextStyle(
                                  fontSize: AppTypography.fontCaption,
                                  height: 1.4,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),

                        GradientPrimaryButton(
                          label: isArabic ? 'إنشاء ميزانية' : 'Create Budget',
                          leadingIcon: const Icon(
                            Icons.add_rounded,
                            size: 20,
                            color: AppColors.onPrimary,
                          ),
                          onPressed: _openCreateBudget,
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

class _RoundStepButton extends StatelessWidget {
  const _RoundStepButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: isDark ? AppColors.surfaceElevated : AppColors.lightSurface,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: isDark ? AppColors.border : AppColors.lightBorder,
            ),
          ),
          child: Icon(
            icon,
            size: 18,
            color: isDark ? AppColors.textPrimary : AppColors.lightTextPrimary,
          ),
        ),
      ),
    );
  }
}

class _BudgetMetricCol extends StatelessWidget {
  const _BudgetMetricCol({
    required this.label,
    required this.value,
    this.valueColor,
    required this.align,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final CrossAxisAlignment align;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: align,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: AppTypography.fontCaptionSm,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: AppTypography.mono(
            fontSize: AppTypography.fontBody,
            fontWeight: FontWeight.w700,
            color:
                valueColor ??
                (isDark ? AppColors.textPrimary : AppColors.lightTextPrimary),
          ),
        ),
      ],
    );
  }
}

class _CategoryBudgetCard extends StatelessWidget {
  const _CategoryBudgetCard({
    required this.item,
    required this.isArabic,
    required this.localeCode,
  });

  final _CategoryBudgetItem item;
  final bool isArabic;
  final String localeCode;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ratio = item.limitMinor == 0
        ? 0.0
        : item.spentMinor / item.limitMinor;
    final pct = (ratio * 100).round();
    final isOver = item.spentMinor > item.limitMinor;
    final isNear = !isOver && ratio >= 0.85;

    final statusColor = isOver
        ? AppColors.expense
        : (isNear ? AppColors.warning : AppColors.mint);

    final statusIcon = (isOver || isNear)
        ? Icons.warning_amber_rounded
        : Icons.check_circle_outline_rounded;

    final overDiff = Money.fromMinorUnits(
      (item.spentMinor - item.limitMinor).abs(),
    ).format(localeCode);

    final statusText = isOver
        ? (isArabic
              ? 'تجاوز الحد بمقدار $overDiff'
              : 'Over budget by $overDiff')
        : (isNear
              ? (isArabic ? 'قريب من الحد الأقصى' : 'Near limit')
              : (isArabic ? 'في المسار' : 'On track'));

    return GlassCard(
      padding: const EdgeInsets.all(15),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isDark
                      ? AppColors.surfaceElevated
                      : AppColors.lightBackground,
                  border: Border.all(
                    color: isDark ? AppColors.border : AppColors.lightBorder,
                  ),
                ),
                child: Icon(item.icon, size: 17, color: AppColors.primaryLight),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  isArabic ? item.nameAr : item.nameEn,
                  style: TextStyle(
                    fontSize: AppTypography.fontBody,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? AppColors.textPrimary
                        : AppColors.lightTextPrimary,
                  ),
                ),
              ),
              Text(
                Money.fromMinorUnits(item.spentMinor).format(localeCode),
                style: AppTypography.mono(
                  fontSize: AppTypography.fontBody,
                  fontWeight: FontWeight.w700,
                  color: isDark
                      ? AppColors.textPrimary
                      : AppColors.lightTextPrimary,
                ),
              ),
              Text(
                ' / ${Money.fromMinorUnits(item.limitMinor).format(localeCode)}',
                style: AppTypography.mono(
                  fontSize: AppTypography.fontCaption,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: ratio.clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: isDark
                  ? AppColors.inputSurface
                  : AppColors.lightBorder,
              valueColor: AlwaysStoppedAnimation<Color>(statusColor),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(statusIcon, size: 14, color: statusColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  statusText,
                  style: TextStyle(
                    fontSize: AppTypography.fontCaption,
                    fontWeight: FontWeight.w500,
                    color: statusColor,
                  ),
                ),
              ),
              Text(
                '$pct%',
                style: AppTypography.mono(
                  fontSize: AppTypography.fontCaption,
                  fontWeight: FontWeight.w600,
                  color: statusColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

final class _CategoryBudgetItem {
  const _CategoryBudgetItem({
    required this.nameEn,
    required this.nameAr,
    required this.spentMinor,
    required this.limitMinor,
    required this.icon,
  });

  final String nameEn;
  final String nameAr;
  final int spentMinor;
  final int limitMinor;
  final IconData icon;
}
