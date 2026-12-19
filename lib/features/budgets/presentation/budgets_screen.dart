import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_categories.dart';
import '../../../core/localization/l10n_extension.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/state/budget_ai_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/figma_components.dart';

/// Budgets screen matching BudgetAI Figma Image 11.
class BudgetsScreen extends StatelessWidget {
  const BudgetsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final controller = BudgetAiScope.of(context);
    final textPrimary = AppColors.adaptiveTextPrimary(context);
    final textSecondary = AppColors.adaptiveTextSecondary(context);

    final month = controller.selectedMonth;
    final overallBudget = controller.overallBudgetForMonth(
      month.year,
      month.month,
    );
    final overallUsage = overallBudget != null
        ? controller.budgetUsage(overallBudget)
        : null;
    final categoryBudgets = controller.categoryBudgetsForMonth(
      month.year,
      month.month,
    );

    final monthLabel = _formatMonthYear(month, isArabic);

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: BudgetAiHeader(
                subtitle: l10n.budgets,
                onNotificationsTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        isArabic
                            ? 'تنبيهات الميزانية مفعلة عند 80% من الحد'
                            : 'Budget threshold alerts active at 80% usage',
                      ),
                    ),
                  );
                },
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              sliver: SliverList.list(
                children: [
                  // Top Quick Switcher matching Log Expense / Manage Budgets flow
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.budgets,
                              style: TextStyle(
                                color: textPrimary,
                                fontSize: 26,
                                fontWeight: FontWeight.w700,
                                height: 1.15,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              isArabic
                                  ? 'الحدود الشهرية ومظاريف الفئات.'
                                  : 'Monthly limits and category envelopes.',
                              style: TextStyle(
                                color: textSecondary,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => context.push(AppRoutes.addTransaction),
                        icon: const Icon(
                          Icons.add_circle_outline_rounded,
                          size: 16,
                          color: AppColors.primaryLight,
                        ),
                        label: Text(
                          isArabic ? 'تسجيل مصروف' : 'Log Expense',
                          style: const TextStyle(
                            color: AppColors.primaryLight,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Month selector < November 2026 >
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _CircleChevronButton(
                        icon: Icons.chevron_left_rounded,
                        onTap: () => controller.shiftSelectedMonth(-1),
                      ),
                      Text(
                        monthLabel,
                        style: TextStyle(
                          color: textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      _CircleChevronButton(
                        icon: Icons.chevron_right_rounded,
                        onTap: () => controller.shiftSelectedMonth(1),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // OVERALL MONTHLY BUDGET Card
                  if (overallUsage != null) ...[
                    FigmaCard(
                      onTap: () => context.push(
                        AppRoutes.createBudget,
                        extra: overallUsage.budget,
                      ),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                isArabic
                                    ? 'إجمالي الميزانية الشهرية'
                                    : 'OVERALL MONTHLY BUDGET',
                                style: TextStyle(
                                  color: textSecondary,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.7,
                                ),
                              ),
                              StatusPill(
                                label: overallUsage.isOverBudget
                                    ? l10n.overBudget
                                    : (isArabic ? 'على المسار' : 'On track'),
                                icon: overallUsage.isOverBudget
                                    ? Icons.warning_amber_rounded
                                    : Icons.check_rounded,
                                color: overallUsage.isOverBudget
                                    ? AppColors.expense
                                    : AppColors.mint,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            controller.formatMoney(
                              overallUsage.budget.limit,
                              isArabic: isArabic,
                            ),
                            style: TextStyle(
                              color: textPrimary,
                              fontSize: 28,
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: overallUsage.ratio.clamp(0.0, 1.0),
                              minHeight: 7,
                              backgroundColor: AppColors.adaptiveElevated(
                                context,
                              ),
                              color: overallUsage.isOverBudget
                                  ? AppColors.expense
                                  : AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _OverallStat(
                                label: l10n.spent,
                                value: controller.formatMoney(
                                  overallUsage.spent,
                                  isArabic: isArabic,
                                  showDecimals: false,
                                ),
                                valueColor: textPrimary,
                              ),
                              _OverallStat(
                                label: l10n.remaining,
                                value: controller.formatMoney(
                                  overallUsage.remaining.abs(),
                                  isArabic: isArabic,
                                  showDecimals: false,
                                ),
                                valueColor: overallUsage.isOverBudget
                                    ? AppColors.expense
                                    : AppColors.mint,
                                alignCenter: true,
                              ),
                              _OverallStat(
                                label: isArabic ? 'المستخدم' : 'Used',
                                value: '${overallUsage.percentage}%',
                                valueColor: textPrimary,
                                alignEnd: true,
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            isArabic
                                ? 'متبقي 11 يوماً في هذه الدورة'
                                : '11 days remaining in this cycle',
                            style: TextStyle(
                              color: textSecondary,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],

                  // CATEGORY BUDGETS Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isArabic ? 'ميزانيات الفئات' : 'CATEGORY BUDGETS',
                        style: TextStyle(
                          color: textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.7,
                        ),
                      ),
                      Text(
                        isArabic
                            ? '${categoryBudgets.length} نشطة'
                            : '${categoryBudgets.length} active',
                        style: TextStyle(color: textSecondary, fontSize: 12),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Category Budget Cards
                  ...categoryBudgets.map((b) {
                    final usage = controller.budgetUsage(b);
                    final cat = b.category ?? 'Other';
                    final statusColor = usage.isOverBudget
                        ? AppColors.expense
                        : (usage.isNearLimit ? AppColors.warning : AppColors.mint);

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: FigmaCard(
                        onTap: () =>
                            context.push(AppRoutes.createBudget, extra: b),
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: AppColors.adaptiveElevated(context),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.adaptiveBorder(context),
                                    ),
                                  ),
                                  child: Icon(
                                    AppCategories.iconFor(cat),
                                    size: 17,
                                    color: AppCategories.colorFor(cat),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    AppCategories.localizedLabel(
                                      cat,
                                      isArabic: isArabic,
                                    ),
                                    style: TextStyle(
                                      color: textPrimary,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                RichText(
                                  text: TextSpan(
                                    text: controller.formatMoney(
                                      usage.spent,
                                      isArabic: isArabic,
                                      showDecimals: false,
                                    ),
                                    style: TextStyle(
                                      color: usage.isOverBudget
                                          ? AppColors.expense
                                          : (usage.isNearLimit
                                                ? AppColors.warning
                                                : textPrimary),
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                    children: [
                                      TextSpan(
                                        text:
                                            ' / ${controller.formatMoney(b.limit, isArabic: isArabic, showDecimals: false)}',
                                        style: TextStyle(
                                          color: textSecondary,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: usage.ratio.clamp(0.0, 1.0),
                                minHeight: 5,
                                backgroundColor: AppColors.adaptiveElevated(
                                  context,
                                ),
                                color: statusColor,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      usage.isOverBudget || usage.isNearLimit
                                          ? Icons.warning_amber_rounded
                                          : Icons.check_rounded,
                                      size: 13.5,
                                      color: statusColor,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      usage.isOverBudget
                                          ? (isArabic
                                                ? 'تجاوز بمقدار ${controller.formatMoney(usage.remaining.abs(), isArabic: isArabic, showDecimals: false)}'
                                                : 'Over budget by ${controller.formatMoney(usage.remaining.abs(), isArabic: isArabic, showDecimals: false)}')
                                          : (usage.isNearLimit
                                                ? (isArabic
                                                      ? 'قريب من الحد'
                                                      : 'Near limit')
                                                : (isArabic
                                                      ? 'على المسار'
                                                      : 'On track')),
                                      style: TextStyle(
                                        color: statusColor,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  '${usage.percentage}%',
                                  style: TextStyle(
                                    color: textSecondary,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),

                  const SizedBox(height: 4),
                  InfoBanner(
                    message: isArabic
                        ? 'تُحتسب المصروفات فقط ضمن الميزانيات. يتم استبعاد الدخل والتحويلات.'
                        : 'Only expenses count toward budgets. Income and transfers are excluded.',
                  ),
                  const SizedBox(height: 14),

                  FigmaGlowButton(
                    label: isArabic ? '+ إنشاء ميزانية' : '+ Create Budget',
                    onPressed: () => context.push(AppRoutes.createBudget),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatMonthYear(DateTime dt, bool isArabic) {
    const enMonths = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    const arMonths = [
      'يناير',
      'فبراير',
      'مارس',
      'أبريل',
      'مايو',
      'يونيو',
      'يوليو',
      'أغسطس',
      'سبتمبر',
      'أكتوبر',
      'نوفمبر',
      'ديسمبر',
    ];
    final name = isArabic ? arMonths[dt.month - 1] : enMonths[dt.month - 1];
    return '$name ${dt.year}';
  }
}

class _CircleChevronButton extends StatelessWidget {
  const _CircleChevronButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: AppColors.adaptiveCard(context),
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.adaptiveBorder(context)),
        ),
        child: Icon(
          icon,
          color: AppColors.adaptiveTextPrimary(context),
          size: 20,
        ),
      ),
    );
  }
}

class _OverallStat extends StatelessWidget {
  const _OverallStat({
    required this.label,
    required this.value,
    required this.valueColor,
    this.alignCenter = false,
    this.alignEnd = false,
  });

  final String label;
  final String value;
  final Color valueColor;
  final bool alignCenter;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: alignCenter
          ? CrossAxisAlignment.center
          : (alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start),
      children: [
        Text(
          label,
          style: TextStyle(
            color: AppColors.adaptiveTextSecondary(context),
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontSize: 14,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
