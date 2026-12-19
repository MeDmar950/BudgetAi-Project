import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_categories.dart';
import '../../../core/localization/l10n_extension.dart';
import '../../../core/money/money.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/state/budget_ai_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/figma_components.dart';
import '../../transactions/domain/transaction.dart';

/// Home Dashboard screen matching BudgetAI Figma Images 3 & 4.
class HomeDashboardScreen extends StatelessWidget {
  const HomeDashboardScreen({
    super.key,
    required this.onToggleLanguage,
    required this.currentLocale,
    required this.onNavigateToTab,
    this.userDisplayName,
  });

  final VoidCallback onToggleLanguage;
  final Locale currentLocale;
  final ValueChanged<int> onNavigateToTab;
  final String? userDisplayName;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final controller = BudgetAiScope.of(context);
    final textPrimary = AppColors.adaptiveTextPrimary(context);
    final textSecondary = AppColors.adaptiveTextSecondary(context);

    final totalBalance = controller.totalTrackedBalance;
    final month = controller.selectedMonth;
    final cashFlow = controller.cashFlowForMonth(month.year, month.month);
    final overallBudget = controller.overallBudgetForMonth(
      month.year,
      month.month,
    );
    final overallUsage = overallBudget != null
        ? controller.budgetUsage(overallBudget)
        : null;

    final incomeMinor = cashFlow.totalIncome.minorUnits;
    final expenseMinor = cashFlow.totalExpense.minorUnits;
    final savingsRate = incomeMinor > 0
        ? (((incomeMinor - expenseMinor) / incomeMinor) * 100).clamp(0.0, 99.9)
        : 0.0;
    final healthScore = _computeHealthScore(
      savingsRate: savingsRate,
      budgetRatio: overallUsage?.ratio ?? 0.71,
    );

    final greetingName =
        (userDisplayName != null && userDisplayName!.trim().isNotEmpty)
        ? userDisplayName!.split(' ').first
        : (isArabic ? 'أحمد' : 'Alex');

    final recentTx = controller.transactions.take(4).toList(growable: false);

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: BudgetAiHeader(
                subtitle: isArabic
                    ? 'صباح الخير، $greetingName'
                    : 'Good morning, $greetingName',
                statusBadge: StatusPill(
                  label: isArabic ? 'المساعد نشط' : 'Copilot Active',
                  color: AppColors.mint,
                  leadingDot: true,
                ),
                unreadNotificationDot: controller.budgetAlertsEnabled,
                extraAction: IconButton(
                  tooltip: l10n.switchLanguage,
                  visualDensity: VisualDensity.compact,
                  onPressed: onToggleLanguage,
                  icon: Icon(Icons.language, color: textSecondary, size: 20),
                ),
                onNotificationsTap: () => _showAlertsSheet(context, isArabic),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
              sliver: SliverList.list(
                children: [
                  // 1. TOTAL NET BALANCE Card
                  FigmaCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              isArabic
                                  ? 'إجمالي الرصيد الصافي'
                                  : 'TOTAL NET BALANCE',
                              style: TextStyle(
                                color: textSecondary,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.7,
                              ),
                            ),
                            StatusPill(
                              label: '+12.4%',
                              icon: Icons.trending_up_rounded,
                              color: AppColors.mint,
                              fontSize: 11,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Flexible(
                              child: Text(
                                controller.formatMoney(
                                  totalBalance,
                                  isArabic: isArabic,
                                ),
                                style: TextStyle(
                                  color: textPrimary,
                                  fontSize: 30,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              controller.currencyFormat ==
                                      DisplayCurrencyFormat.usd
                                  ? 'USD'
                                  : (isArabic ? 'ج.م' : 'EGP'),
                              style: TextStyle(
                                color: textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: _BalanceStatBox(
                                label: isArabic
                                    ? 'الدخل الشهري'
                                    : 'Monthly In',
                                amountText: controller.formatMoney(
                                  cashFlow.totalIncome,
                                  isArabic: isArabic,
                                ),
                                deltaText: '+8.1%',
                                deltaColor: AppColors.mint,
                                arrowIcon: Icons.arrow_downward_rounded,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _BalanceStatBox(
                                label: isArabic
                                    ? 'المصروف الشهري'
                                    : 'Monthly Out',
                                amountText: controller.formatMoney(
                                  cashFlow.totalExpense,
                                  isArabic: isArabic,
                                ),
                                deltaText: '-3.4%',
                                deltaColor: AppColors.textSecondary,
                                arrowIcon: Icons.arrow_upward_rounded,
                                arrowColor: AppColors.expense,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 2. AI COPILOT RECOMMENDATION Card
                  if (!controller.homeRecommendationDismissed) ...[
                    FigmaCard(
                      borderColor: AppColors.primary.withAlpha(110),
                      padding: const EdgeInsets.all(15),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: AppColors.primaryContainer,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: AppColors.primary.withAlpha(90),
                              ),
                            ),
                            child: const Icon(
                              Icons.auto_awesome,
                              color: AppColors.primaryLight,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      isArabic
                                          ? 'توصية المساعد الذكي'
                                          : 'AI COPILOT RECOMMENDATION',
                                      style: const TextStyle(
                                        color: AppColors.primaryLight,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.6,
                                      ),
                                    ),
                                    Text(
                                      isArabic ? 'الآن' : 'Now',
                                      style: TextStyle(
                                        color: textSecondary,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  controller.homeRecommendationApproved
                                      ? (isArabic
                                            ? 'تم تنفيذ التحويل إلى حساب التوفير بنجاح (+150).'
                                            : 'Auto-sweep of ${controller.formatMoney(Money.fromMajor(150), isArabic: isArabic, showDecimals: false)} to Savings Vault completed.')
                                      : (isArabic
                                            ? 'أنت أقل من حد المطاعم بمقدار ${controller.formatMoney(Money.fromMajor(240), isArabic: isArabic, showDecimals: false)} هذا الأسبوع. هل تريد تحويل ${controller.formatMoney(Money.fromMajor(150), isArabic: isArabic, showDecimals: false)} إلى التوفير؟'
                                            : "You're pacing ${controller.formatMoney(Money.fromMajor(240), isArabic: isArabic, showDecimals: false)} under your dining limit this week. Auto-sweep ${controller.formatMoney(Money.fromMajor(150), isArabic: isArabic, showDecimals: false)} to High-Yield Savings?"),
                                  style: TextStyle(
                                    color: textPrimary,
                                    fontSize: 12.5,
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                if (!controller.homeRecommendationApproved)
                                  Row(
                                    children: [
                                      ElevatedButton.icon(
                                        onPressed: () {
                                          controller.approveHomeSweep();
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                isArabic
                                                    ? 'تم تنفيذ التحويل إلى التوفير بنجاح'
                                                    : 'Sweep transfer recorded to Savings Vault',
                                              ),
                                            ),
                                          );
                                        },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.primary,
                                          foregroundColor: AppColors.onPrimary,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 8,
                                          ),
                                          minimumSize: const Size(0, 34),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                          ),
                                          textStyle: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        icon: const Icon(Icons.check, size: 15),
                                        label: Text(
                                          isArabic
                                              ? 'اعتماد التحويل'
                                              : 'Approve Sweep',
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      TextButton(
                                        onPressed: controller
                                            .dismissHomeRecommendation,
                                        style: TextButton.styleFrom(
                                          backgroundColor:
                                              AppColors.adaptiveElevated(
                                                context,
                                              ),
                                          foregroundColor: textSecondary,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 8,
                                          ),
                                          minimumSize: const Size(0, 34),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                          ),
                                        ),
                                        child: Text(
                                          isArabic ? 'تجاهل' : 'Dismiss',
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  // 3. Financial Health Card
                  FigmaCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.monitor_heart_outlined,
                                  color: AppColors.primaryLight,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  isArabic
                                      ? 'الصحة المالية'
                                      : 'Financial Health',
                                  style: TextStyle(
                                    color: textPrimary,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            StatusPill(
                              label: isArabic ? 'ممتاز' : 'Optimal',
                              color: AppColors.mint,
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            SizedBox(
                              width: 88,
                              height: 88,
                              child: CustomPaint(
                                painter: _HealthRingPainter(
                                  progress: healthScore / 100.0,
                                  trackColor: AppColors.adaptiveElevated(
                                    context,
                                  ),
                                  progressColor: AppColors.mint,
                                ),
                                child: Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '$healthScore',
                                        style: TextStyle(
                                          color: textPrimary,
                                          fontSize: 22,
                                          fontWeight: FontWeight.w700,
                                          height: 1.1,
                                        ),
                                      ),
                                      Text(
                                        '/ 100',
                                        style: TextStyle(
                                          color: textSecondary,
                                          fontSize: 10.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 18),
                            Expanded(
                              child: Column(
                                children: [
                                  _HealthMetricRow(
                                    label: isArabic
                                        ? 'معدل الادخار'
                                        : 'Savings Rate',
                                    value: '${savingsRate.toStringAsFixed(1)}%',
                                    valueColor: AppColors.mint,
                                    icon: Icons.check_circle_outline_rounded,
                                  ),
                                  const SizedBox(height: 10),
                                  _HealthMetricRow(
                                    label: isArabic
                                        ? 'نسبة الالتزامات'
                                        : 'Debt Ratio',
                                    value: isArabic
                                        ? 'منخفضة (6%)'
                                        : 'Low (6%)',
                                    valueColor: AppColors.mint,
                                    icon: Icons.check_circle_outline_rounded,
                                  ),
                                  const SizedBox(height: 10),
                                  _HealthMetricRow(
                                    label: isArabic
                                        ? 'وتيرة الميزانية'
                                        : 'Budget Pacing',
                                    value: (overallUsage?.isOverBudget ?? false)
                                        ? (isArabic ? 'متجاوز' : 'Over Cap')
                                        : (isArabic ? 'على المسار' : 'On Track'),
                                    valueColor:
                                        (overallUsage?.isOverBudget ?? false)
                                        ? AppColors.expense
                                        : AppColors.primaryLight,
                                    icon: Icons.speed_rounded,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 4. Monthly Cap Card
                  if (overallUsage != null) ...[
                    FigmaCard(
                      onTap: () => onNavigateToTab(2),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isArabic ? 'السقف الشهري' : 'Monthly Cap',
                                    style: TextStyle(
                                      color: textPrimary,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    isArabic
                                        ? 'متبقي 11 يوماً في الدورة'
                                        : '11 days remaining in cycle',
                                    style: TextStyle(
                                      color: textSecondary,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                              RichText(
                                text: TextSpan(
                                  text: controller.formatMoney(
                                    overallUsage.spent,
                                    isArabic: isArabic,
                                    showDecimals: false,
                                  ),
                                  style: TextStyle(
                                    color: textPrimary,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  children: [
                                    TextSpan(
                                      text:
                                          ' / ${controller.formatMoney(overallUsage.budget.limit, isArabic: isArabic, showDecimals: false)}',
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
                          const SizedBox(height: 12),
                          _SegmentedCapBar(
                            ratio: overallUsage.ratio.clamp(0.0, 1.0),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                isArabic
                                    ? '${overallUsage.percentage}% مستهلك'
                                    : '${overallUsage.percentage}% Utilized',
                                style: TextStyle(
                                  color: textSecondary,
                                  fontSize: 11.5,
                                ),
                              ),
                              Text(
                                overallUsage.isOverBudget
                                    ? (isArabic
                                          ? 'تجاوز بمقدار ${controller.formatMoney(overallUsage.remaining.abs(), isArabic: isArabic, showDecimals: false)}'
                                          : 'Over by ${controller.formatMoney(overallUsage.remaining.abs(), isArabic: isArabic, showDecimals: false)}')
                                    : (isArabic
                                          ? 'فائض آمن ${controller.formatMoney(overallUsage.remaining, isArabic: isArabic, showDecimals: false)}'
                                          : '${controller.formatMoney(overallUsage.remaining, isArabic: isArabic, showDecimals: false)} Buffer Safe'),
                                style: TextStyle(
                                  color: overallUsage.isOverBudget
                                      ? AppColors.expense
                                      : AppColors.mint,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Quick Action Strip (Log Expense / Scan Receipt / Recurring)
                  Row(
                    children: [
                      Expanded(
                        child: _QuickActionChip(
                          icon: Icons.add_rounded,
                          label: isArabic ? 'إضافة معاملة' : 'Log Expense',
                          color: AppColors.primary,
                          onTap: () => context.push(AppRoutes.addTransaction),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _QuickActionChip(
                          icon: Icons.document_scanner_outlined,
                          label: isArabic ? 'مسح فاتورة' : 'Scan Receipt',
                          color: AppColors.mint,
                          onTap: () => context.push(AppRoutes.ocrScan),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _QuickActionChip(
                          icon: Icons.repeat_rounded,
                          label: isArabic ? 'الفواتير' : 'Recurring',
                          color: AppColors.cyan,
                          onTap: () => context.push(AppRoutes.recurringBills),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // 5. Recent Activity Section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isArabic ? 'النشاط الأخير' : 'Recent Activity',
                        style: TextStyle(
                          color: textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      GestureDetector(
                        onTap: () => onNavigateToTab(3),
                        child: Text(
                          isArabic ? 'عرض الكل' : 'View All',
                          style: const TextStyle(
                            color: AppColors.primaryLight,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  FigmaCard(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      children: [
                        for (var i = 0; i < recentTx.length; i++) ...[
                          _RecentActivityRow(
                            tx: recentTx[i],
                            controller: controller,
                            isArabic: isArabic,
                            onTap: () => context.push(
                              AppRoutes.transactionDetails,
                              extra: recentTx[i],
                            ),
                          ),
                          if (i < recentTx.length - 1)
                            Divider(
                              height: 1,
                              indent: 62,
                              color: AppColors.adaptiveBorder(context),
                            ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  int _computeHealthScore({
    required double savingsRate,
    required double budgetRatio,
  }) {
    final savingsPart = (savingsRate * 1.1).clamp(0.0, 50.0);
    final pacingPart = ((1.2 - budgetRatio) * 50).clamp(15.0, 50.0);
    return (savingsPart + pacingPart).round().clamp(40, 99);
  }

  void _showAlertsSheet(BuildContext context, bool isArabic) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.adaptiveCard(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isArabic ? 'التنبيهات الذكية' : 'Smart Notifications',
              style: TextStyle(
                color: AppColors.adaptiveTextPrimary(context),
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(
                backgroundColor: AppColors.expenseContainer,
                child: Icon(
                  Icons.warning_amber_rounded,
                  color: AppColors.expense,
                ),
              ),
              title: Text(
                isArabic
                    ? 'تجاوز ميزانية المطاعم والمشروبات'
                    : 'Dining & Drinks Over Budget',
                style: TextStyle(
                  color: AppColors.adaptiveTextPrimary(context),
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                isArabic
                    ? 'تجاوزت الحد الشهري بمقدار 20'
                    : 'Exceeded monthly envelope by 3% (103% used)',
                style: TextStyle(
                  color: AppColors.adaptiveTextSecondary(context),
                  fontSize: 12,
                ),
              ),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(
                backgroundColor: AppColors.mintContainer,
                child: Icon(Icons.auto_awesome, color: AppColors.mint),
              ),
              title: Text(
                isArabic ? 'فرصة ادخار تلقائي' : 'Weekly Savings Opportunity',
                style: TextStyle(
                  color: AppColors.adaptiveTextPrimary(context),
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                isArabic
                    ? 'رصيدك في المسار الآمن هذا الشهر'
                    : 'Overall monthly spending is on track at 71% utilized.',
                style: TextStyle(
                  color: AppColors.adaptiveTextSecondary(context),
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BalanceStatBox extends StatelessWidget {
  const _BalanceStatBox({
    required this.label,
    required this.amountText,
    required this.deltaText,
    required this.deltaColor,
    required this.arrowIcon,
    this.arrowColor,
  });

  final String label;
  final String amountText;
  final String deltaText;
  final Color deltaColor;
  final IconData arrowIcon;
  final Color? arrowColor;

  @override
  Widget build(BuildContext context) {
    final textPrimary = AppColors.adaptiveTextPrimary(context);
    final textSecondary = AppColors.adaptiveTextSecondary(context);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.adaptiveElevated(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.adaptiveBorder(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: TextStyle(color: textSecondary, fontSize: 11)),
              Icon(arrowIcon, size: 14, color: arrowColor ?? deltaColor),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: Text(
                  amountText,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Text(
                deltaText,
                style: TextStyle(
                  color: deltaColor,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HealthMetricRow extends StatelessWidget {
  const _HealthMetricRow({
    required this.label,
    required this.value,
    required this.valueColor,
    required this.icon,
  });

  final String label;
  final String value;
  final Color valueColor;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: AppColors.adaptiveTextSecondary(context),
              fontSize: 12,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(width: 5),
        Icon(icon, size: 14, color: valueColor),
      ],
    );
  }
}

class _SegmentedCapBar extends StatelessWidget {
  const _SegmentedCapBar({required this.ratio});

  final double ratio;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: Container(
        height: 7,
        color: AppColors.adaptiveElevated(context),
        child: FractionallySizedBox(
          alignment: AlignmentDirectional.centerStart,
          widthFactor: ratio.clamp(0.0, 1.0),
          child: Row(
            children: [
              Expanded(flex: 55, child: Container(color: AppColors.primary)),
              const SizedBox(width: 3),
              Expanded(flex: 28, child: Container(color: AppColors.mint)),
              const SizedBox(width: 3),
              Expanded(flex: 17, child: Container(color: AppColors.expense)),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActionChip extends StatelessWidget {
  const _QuickActionChip({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: AppColors.adaptiveCard(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.adaptiveBorder(context)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.adaptiveTextPrimary(context),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentActivityRow extends StatelessWidget {
  const _RecentActivityRow({
    required this.tx,
    required this.controller,
    required this.isArabic,
    required this.onTap,
  });

  final Transaction tx;
  final BudgetAiController controller;
  final bool isArabic;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isIncome = tx.type == TransactionType.income;
    final isTransfer = tx.type == TransactionType.transfer;
    final color = AppCategories.colorFor(tx.category);
    final icon = AppCategories.iconFor(tx.category);
    final textPrimary = AppColors.adaptiveTextPrimary(context);
    final textSecondary = AppColors.adaptiveTextSecondary(context);

    final amountStr = isTransfer
        ? controller.formatMoney(tx.amount, isArabic: isArabic)
        : controller.formatMoney(
            isIncome ? tx.amount : -tx.amount,
            isArabic: isArabic,
            showPlusSign: true,
          );
    final amountColor = isIncome
        ? AppColors.mint
        : (isTransfer ? textSecondary : textPrimary);

    final accountName = controller.accountById(tx.accountId)?.name ?? '';

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: isIncome
                    ? AppColors.mintContainer
                    : AppColors.adaptiveElevated(context),
                shape: BoxShape.circle,
                border: Border.all(
                  color: isIncome
                      ? AppColors.mint.withAlpha(80)
                      : AppColors.adaptiveBorder(context),
                ),
              ),
              child: Icon(
                icon,
                color: isIncome ? AppColors.mint : color,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          tx.displayTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: textPrimary,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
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
                          AppCategories.localizedLabel(
                            tx.category,
                            isArabic: isArabic,
                          ),
                          style: TextStyle(
                            color: textSecondary,
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${_formatRelativeTime(tx.dateTime, isArabic)} • $accountName',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: textSecondary, fontSize: 11),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  amountStr,
                  style: TextStyle(
                    color: amountColor,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isIncome
                      ? (isArabic ? 'مكتمل' : 'Completed')
                      : (tx.isRecurring
                            ? (isArabic ? 'متكرر' : 'Recurring')
                            : (isArabic ? 'تم التسجيل' : 'Recorded')),
                  style: TextStyle(
                    color: isIncome ? AppColors.mint : textSecondary,
                    fontSize: 10.5,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatRelativeTime(DateTime dt, bool isArabic) {
    final now = DateTime.now();
    final diffDays = DateTime(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime(dt.year, dt.month, dt.day)).inDays;
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final min = dt.minute.toString().padLeft(2, '0');
    final amPm = dt.hour >= 12 ? (isArabic ? 'م' : 'PM') : (isArabic ? 'ص' : 'AM');
    if (diffDays == 0) {
      return '${isArabic ? 'اليوم' : 'Today'}, $hour:$min $amPm';
    }
    if (diffDays == 1) {
      return '${isArabic ? 'أمس' : 'Yesterday'}, $hour:$min $amPm';
    }
    return '${dt.day}/${dt.month}, $hour:$min $amPm';
  }
}

class _HealthRingPainter extends CustomPainter {
  const _HealthRingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - 6;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;

    final progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress.clamp(0.0, 1.0),
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _HealthRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.progressColor != progressColor;
  }
}
