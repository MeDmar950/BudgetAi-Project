import 'package:flutter/material.dart';

import '../../../core/constants/app_categories.dart';
import '../../../core/localization/l10n_extension.dart';
import '../../../core/money/money.dart';
import '../../../core/state/budget_ai_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/figma_components.dart';

enum _AnalyticsPeriod { week, month, quarter, year }

/// Smart Analytics screen matching BudgetAI Figma Images 1 & 2.
class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({
    super.key,
    this.onOpenBudgets,
    this.onDrillDownCategory,
  });

  final VoidCallback? onOpenBudgets;
  final ValueChanged<String>? onDrillDownCategory;

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  _AnalyticsPeriod _period = _AnalyticsPeriod.month;

  double get _periodMultiplier {
    switch (_period) {
      case _AnalyticsPeriod.week:
        return 0.25;
      case _AnalyticsPeriod.month:
        return 1.0;
      case _AnalyticsPeriod.quarter:
        return 3.0;
      case _AnalyticsPeriod.year:
        return 12.0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final controller = BudgetAiScope.of(context);
    final textPrimary = AppColors.adaptiveTextPrimary(context);
    final textSecondary = AppColors.adaptiveTextSecondary(context);

    final month = controller.selectedMonth;
    final cashFlow = controller.cashFlowForMonth(month.year, month.month);
    final overallBudget = controller.overallBudgetForMonth(
      month.year,
      month.month,
    );
    final baseLimitMinor = overallBudget?.limit.minorUnits ?? 450000;
    final limitMoney = Money.fromMinorUnits(
      (baseLimitMinor * _periodMultiplier).round(),
    );

    final actualSpentMinor =
        (cashFlow.totalExpense.minorUnits * _periodMultiplier).round();
    final projectedMinor = ((limitMoney.minorUnits * 0.915)).round();
    final projectedMoney = Money.fromMinorUnits(projectedMinor);
    final bufferMoney = Money.fromMinorUnits(
      (limitMoney.minorUnits - projectedMinor).abs(),
    );
    final isSafeTrack = projectedMinor <= limitMoney.minorUnits;

    final bandLow = Money.fromMinorUnits((projectedMinor * 0.96).round());
    final bandHigh = Money.fromMinorUnits((projectedMinor * 1.04).round());

    final breakdown = controller.spendingBreakdownForMonth(
      month.year,
      month.month,
    );
    final totalBreakdownMinor = breakdown.values.fold<int>(
      0,
      (sum, m) => sum + m.minorUnits,
    );

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: BudgetAiHeader(
                extraAction: IconButton(
                  tooltip: isArabic ? 'تصدير التقرير' : 'Export report',
                  visualDensity: VisualDensity.compact,
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          isArabic
                              ? 'تم تجهيز ملخص التحليلات للتصدير'
                              : 'Analytics summary prepared for export',
                        ),
                      ),
                    );
                  },
                  icon: Icon(
                    Icons.file_download_outlined,
                    color: textPrimary,
                    size: 21,
                  ),
                ),
                onNotificationsTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        isArabic
                            ? 'تم رصد ارتفاع +38% في المطاعم هذا الأسبوع'
                            : 'Weekly anomaly: Dining out +38% higher this weekend',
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
                  // Header Title + LIVE badge
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isArabic ? 'التحليلات الذكية' : 'Smart Analytics',
                              style: TextStyle(
                                color: textPrimary,
                                fontSize: 25,
                                fontWeight: FontWeight.w700,
                                height: 1.15,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              isArabic
                                  ? 'التوقعات الفورية والمؤشرات الديناميكية'
                                  : 'Real-time projection & dynamic heuristics',
                              style: TextStyle(
                                color: textSecondary,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      StatusPill(
                        label: isArabic ? 'مباشر' : 'LIVE',
                        color: AppColors.mint,
                        leadingDot: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Period Tabs: Week | Month | Quarter | Year
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.adaptiveCard(context),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.adaptiveBorder(context),
                      ),
                    ),
                    child: Row(
                      children: [
                        _PeriodTab(
                          label: isArabic ? 'أسبوع' : 'Week',
                          selected: _period == _AnalyticsPeriod.week,
                          onTap: () =>
                              setState(() => _period = _AnalyticsPeriod.week),
                        ),
                        _PeriodTab(
                          label: isArabic ? 'شهر' : 'Month',
                          selected: _period == _AnalyticsPeriod.month,
                          onTap: () =>
                              setState(() => _period = _AnalyticsPeriod.month),
                        ),
                        _PeriodTab(
                          label: isArabic ? 'ربع سنة' : 'Quarter',
                          selected: _period == _AnalyticsPeriod.quarter,
                          onTap: () => setState(
                            () => _period = _AnalyticsPeriod.quarter,
                          ),
                        ),
                        _PeriodTab(
                          label: isArabic ? 'سنة' : 'Year',
                          selected: _period == _AnalyticsPeriod.year,
                          onTap: () =>
                              setState(() => _period = _AnalyticsPeriod.year),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Card 1: Projected End-of-Month + Trajectory Chart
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
                                Text(
                                  isArabic
                                      ? 'التوقع لنهاية الفترة'
                                      : 'PROJECTED END-OF-MONTH',
                                  style: TextStyle(
                                    color: textSecondary,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.7,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                const Icon(
                                  Icons.auto_awesome,
                                  size: 13,
                                  color: AppColors.primaryLight,
                                ),
                              ],
                            ),
                            StatusPill(
                              label: isSafeTrack
                                  ? (isArabic ? 'مسار آمن' : 'Safe Track')
                                  : (isArabic ? 'تجاوز متوقع' : 'Over Pace'),
                              color: isSafeTrack
                                  ? AppColors.mint
                                  : AppColors.expense,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              controller.formatMoney(
                                projectedMoney,
                                isArabic: isArabic,
                                showDecimals: false,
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
                            const SizedBox(width: 10),
                            Icon(
                              Icons.show_chart_rounded,
                              size: 15,
                              color: isSafeTrack
                                  ? AppColors.mint
                                  : AppColors.expense,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                '${controller.formatMoney(bufferMoney, isArabic: isArabic, showDecimals: false)} ${isArabic ? 'فائض' : 'buffer'}',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: isSafeTrack
                                      ? AppColors.mint
                                      : AppColors.expense,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Confidence Band & Limit sub-card
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.adaptiveElevated(context),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.adaptiveBorder(context),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.unfold_less_rounded,
                                size: 17,
                                color: AppColors.primaryLight,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  isArabic ? 'نطاق الثقة:' : 'Confidence Band:',
                                  style: TextStyle(
                                    color: textSecondary,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  '${controller.formatMoney(bandLow, isArabic: isArabic, showDecimals: false)} - ${controller.formatMoney(bandHigh, isArabic: isArabic, showDecimals: false)}',
                                  style: TextStyle(
                                    color: textPrimary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    isArabic ? 'الحد:' : 'Limit:',
                                    style: TextStyle(
                                      color: textSecondary,
                                      fontSize: 11,
                                    ),
                                  ),
                                  Text(
                                    controller.formatMoney(
                                      limitMoney,
                                      isArabic: isArabic,
                                      showDecimals: false,
                                    ),
                                    style: TextStyle(
                                      color: textPrimary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Trajectory Chart
                        SizedBox(
                          height: 148,
                          width: double.infinity,
                          child: CustomPaint(
                            painter: _TrajectoryChartPainter(
                              spentLabel:
                                  '${controller.formatMoney(Money.fromMinorUnits(actualSpentMinor), isArabic: isArabic, showDecimals: false)} ${isArabic ? 'مصروف' : 'spent'}',
                              gridColor: AppColors.adaptiveBorder(context),
                              primaryColor: AppColors.primary,
                              primaryLightColor: AppColors.primaryLight,
                              paceColor: textSecondary.withAlpha(140),
                              tooltipBg: AppColors.adaptiveElevated(context),
                              tooltipBorder: AppColors.adaptiveBorder(context),
                              textColor: textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              isArabic ? 'يوم 1' : 'Day 1',
                              style: TextStyle(
                                color: textSecondary,
                                fontSize: 10.5,
                              ),
                            ),
                            Text(
                              isArabic ? 'يوم 10' : 'Day 10',
                              style: TextStyle(
                                color: textSecondary,
                                fontSize: 10.5,
                              ),
                            ),
                            Text(
                              isArabic ? 'اليوم (18)' : 'Today (18)',
                              style: TextStyle(
                                color: textPrimary,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              isArabic ? 'يوم 25' : 'Day 25',
                              style: TextStyle(
                                color: textSecondary,
                                fontSize: 10.5,
                              ),
                            ),
                            Text(
                              isArabic ? 'يوم 30' : 'Day 30',
                              style: TextStyle(
                                color: textSecondary,
                                fontSize: 10.5,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _LegendItem(
                              color: AppColors.primaryLight,
                              label: isArabic
                                  ? 'المسار الفعلي'
                                  : 'Actual Trajectory',
                            ),
                            _LegendItem(
                              color: AppColors.primary,
                              dashed: true,
                              label: isArabic
                                  ? 'المسار المتوقع'
                                  : 'Predicted Path',
                            ),
                            _LegendItem(
                              color: textSecondary,
                              label: isArabic
                                  ? 'حد الميزانية'
                                  : 'Budget Pace',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Card 2: Spending Breakdown
                  FigmaCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.spendingByCategory,
                                  style: TextStyle(
                                    color: textPrimary,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  isArabic
                                      ? 'التوزيع عبر فئات الميزانية النشطة'
                                      : 'Distribution across active budget buckets',
                                  style: TextStyle(
                                    color: textSecondary,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                            GestureDetector(
                              onTap: widget.onOpenBudgets,
                              child: Row(
                                children: [
                                  Text(
                                    isArabic ? 'التفاصيل' : 'Details',
                                    style: const TextStyle(
                                      color: AppColors.primaryLight,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const Icon(
                                    Icons.chevron_right_rounded,
                                    color: AppColors.primaryLight,
                                    size: 18,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Stacked horizontal breakdown bar
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: SizedBox(
                            height: 9,
                            child: Row(
                              children: breakdown.isEmpty
                                  ? [
                                      Expanded(
                                        child: Container(
                                          color: AppColors.adaptiveElevated(
                                            context,
                                          ),
                                        ),
                                      ),
                                    ]
                                  : breakdown.entries.map((entry) {
                                      final flex =
                                          entry.value.minorUnits
                                              .clamp(1, 100000000);
                                      return Expanded(
                                        flex: flex,
                                        child: Container(
                                          color: AppCategories.colorFor(
                                            entry.key,
                                          ),
                                        ),
                                      );
                                    }).toList(),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Category rows (tappable for drill-down FR-09)
                        ...breakdown.entries.map((entry) {
                          final pct = totalBreakdownMinor > 0
                              ? ((entry.value.minorUnits /
                                          totalBreakdownMinor) *
                                      100)
                                  .round()
                              : 0;
                          final color = AppCategories.colorFor(entry.key);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: InkWell(
                              onTap: () =>
                                  widget.onDrillDownCategory?.call(entry.key),
                              borderRadius: BorderRadius.circular(10),
                              child: Row(
                                children: [
                                  Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: color.withAlpha(24),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: color.withAlpha(70),
                                      ),
                                    ),
                                    child: Icon(
                                      AppCategories.iconFor(entry.key),
                                      color: color,
                                      size: 18,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          AppCategories.localizedLabel(
                                            entry.key,
                                            isArabic: isArabic,
                                          ),
                                          style: TextStyle(
                                            color: textPrimary,
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 5),
                                        ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          child: LinearProgressIndicator(
                                            value: (pct / 100).clamp(0.05, 1.0),
                                            minHeight: 4,
                                            backgroundColor:
                                                AppColors.adaptiveElevated(
                                                  context,
                                                ),
                                            color: color,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        controller.formatMoney(
                                          entry.value,
                                          isArabic: isArabic,
                                          showDecimals: false,
                                        ),
                                        style: TextStyle(
                                          color: textPrimary,
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                      Text(
                                        isArabic
                                            ? '$pct% من الإجمالي'
                                            : '$pct% of total',
                                        style: TextStyle(
                                          color: textSecondary,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Card 3: Copilot Advisor (Gradient Border)
                  if (!controller.analyticsCopilotDismissed) ...[
                    FigmaCard(
                      gradientBorder: const LinearGradient(
                        colors: [AppColors.primary, AppColors.mint],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Stack(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryContainer,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: AppColors.primary.withAlpha(110),
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.smart_toy_outlined,
                                      color: AppColors.primaryLight,
                                      size: 20,
                                    ),
                                  ),
                                  Positioned(
                                    top: 0,
                                    right: 0,
                                    child: Container(
                                      width: 9,
                                      height: 9,
                                      decoration: const BoxDecoration(
                                        color: AppColors.mint,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          isArabic
                                              ? 'المستشار الذكي'
                                              : 'Copilot Advisor',
                                          style: TextStyle(
                                            color: textPrimary,
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        const StatusPill(
                                          label: 'AI PROACTIVE',
                                          color: AppColors.primaryLight,
                                          fontSize: 9.5,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      isArabic
                                          ? 'إعادة موازنة السيولة بناءً على بياناتك'
                                          : 'Heuristic liquidity rebalancing',
                                      style: TextStyle(
                                        color: textSecondary,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.adaptiveElevated(context),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppColors.adaptiveBorder(context),
                              ),
                            ),
                            child: Text(
                              controller.analyticsCopilotExecuted
                                  ? (isArabic
                                        ? 'تم تنفيذ التوصية: تم تحويل 320 إلى خزنة الطوارئ/التوفير.'
                                        : 'Allocation executed: ${controller.formatMoney(Money.fromMajor(320), isArabic: isArabic, showDecimals: false)} transferred to Savings Vault.')
                                  : (isArabic
                                        ? 'توصية ذكية للتدفق النقدي: فواتير المرافق ترتفع هذا الشهر. نوصي بتحويل ${controller.formatMoney(Money.fromMajor(320), isArabic: isArabic, showDecimals: false)} من بند المطاعم إلى خزنة الأمان الآن.'
                                        : 'Autonomous Cash Flow Recommendation: Your utility bills spike this month. We recommend moving ${controller.formatMoney(Money.fromMajor(320), isArabic: isArabic, showDecimals: false)} from Discretionary Dining into your Buffer Vault now.'),
                              style: TextStyle(
                                color: textPrimary,
                                fontSize: 12.5,
                                height: 1.45,
                              ),
                            ),
                          ),
                          if (!controller.analyticsCopilotExecuted) ...[
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: FigmaGlowButton(
                                    height: 44,
                                    label: isArabic
                                        ? 'تنفيذ التوزيع'
                                        : 'Execute Allocation',
                                    icon: const Icon(Icons.bolt_rounded),
                                    onPressed: () {
                                      controller.executeAnalyticsAllocation();
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            isArabic
                                                ? 'تم تحويل 320 إلى حساب التوفير'
                                                : 'Allocation recorded to Savings Vault',
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  flex: 1,
                                  child: FigmaOutlineButton(
                                    height: 44,
                                    label: isArabic ? 'تجاهل' : 'Dismiss',
                                    onPressed:
                                        controller.dismissAnalyticsCopilot,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  // Card 4: Weekly Anomaly Alert (Coral left accent)
                  FigmaCard(
                    leftAccentColor: AppColors.expense,
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: const BoxDecoration(
                            color: AppColors.expenseContainer,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.warning_amber_rounded,
                            color: AppColors.expense,
                            size: 20,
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
                                  Flexible(
                                    child: Text(
                                      isArabic
                                          ? 'تنبيه شذوذ أسبوعي'
                                          : 'Weekly Anomaly Alert',
                                      style: TextStyle(
                                        color: textPrimary,
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  StatusPill(
                                    label: isArabic
                                        ? '+38% ارتفاع'
                                        : '+38% Spike',
                                    color: AppColors.expense,
                                    fontSize: 10.5,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                isArabic
                                    ? 'ارتفاع غير معتاد: الإنفاق على المطاعم أعلى بنسبة +38% نهاية هذا الأسبوع.'
                                    : 'Unusual spike: Dining out was +38% higher this weekend due to 2 dining visits.',
                                style: TextStyle(
                                  color: textSecondary,
                                  fontSize: 12.5,
                                  height: 1.4,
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
            ),
          ],
        ),
      ),
    );
  }
}

class _PeriodTab extends StatelessWidget {
  const _PeriodTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: selected
                  ? AppColors.onPrimary
                  : AppColors.adaptiveTextSecondary(context),
              fontSize: 12.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.color,
    required this.label,
    this.dashed = false,
  });

  final Color color;
  final String label;
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 2,
          decoration: BoxDecoration(
            color: dashed ? Colors.transparent : color,
            border: dashed ? Border.all(color: color, width: 1) : null,
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            color: AppColors.adaptiveTextSecondary(context),
            fontSize: 10.5,
          ),
        ),
      ],
    );
  }
}

class _TrajectoryChartPainter extends CustomPainter {
  const _TrajectoryChartPainter({
    required this.spentLabel,
    required this.gridColor,
    required this.primaryColor,
    required this.primaryLightColor,
    required this.paceColor,
    required this.tooltipBg,
    required this.tooltipBorder,
    required this.textColor,
  });

  final String spentLabel;
  final Color gridColor;
  final Color primaryColor;
  final Color primaryLightColor;
  final Color paceColor;
  final Color tooltipBg;
  final Color tooltipBorder;
  final Color textColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Horizontal subtle grid lines
    final gridPaint = Paint()
      ..color = gridColor.withAlpha(110)
      ..strokeWidth = 0.8;
    for (var i = 1; i <= 3; i++) {
      final y = (h / 4) * i;
      canvas.drawLine(Offset(0, y), Offset(w, y), gridPaint);
    }

    // Dotted Budget Pace line (bottom-left to top-right)
    final pacePaint = Paint()
      ..color = paceColor
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    _drawDashedPath(
      canvas,
      Path()
        ..moveTo(0, h * 0.92)
        ..lineTo(w, h * 0.08),
      pacePaint,
      dash: 3,
      gap: 4,
    );

    // Actual Trajectory points (0 -> Today 56%)
    final todayPoint = Offset(w * 0.56, h * 0.52);
    final actualPath = Path()
      ..moveTo(0, h * 0.92)
      ..cubicTo(
        w * 0.18,
        h * 0.84,
        w * 0.36,
        h * 0.72,
        todayPoint.dx,
        todayPoint.dy,
      );

    // Predicted Path (Today 56% -> End 100%)
    final endPoint = Offset(w, h * 0.22);
    final predictedPath = Path()
      ..moveTo(todayPoint.dx, todayPoint.dy)
      ..cubicTo(
        w * 0.72,
        h * 0.36,
        w * 0.88,
        h * 0.18,
        endPoint.dx,
        endPoint.dy,
      );

    // Gradient fill under trajectory
    final areaPath = Path()
      ..moveTo(0, h * 0.92)
      ..cubicTo(
        w * 0.18,
        h * 0.84,
        w * 0.36,
        h * 0.72,
        todayPoint.dx,
        todayPoint.dy,
      )
      ..cubicTo(
        w * 0.72,
        h * 0.36,
        w * 0.88,
        h * 0.18,
        endPoint.dx,
        endPoint.dy,
      )
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    final areaPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          primaryColor.withAlpha(75),
          primaryColor.withAlpha(10),
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawPath(areaPath, areaPaint);

    // Draw solid actual trajectory
    final actualPaint = Paint()
      ..color = primaryLightColor
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(actualPath, actualPaint);

    // Draw dashed predicted path
    final predictedPaint = Paint()
      ..color = primaryColor
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke;
    _drawDashedPath(canvas, predictedPath, predictedPaint, dash: 5, gap: 4);

    // Glow dot at Today
    canvas.drawCircle(
      todayPoint,
      9,
      Paint()..color = primaryColor.withAlpha(75),
    );
    canvas.drawCircle(todayPoint, 5, Paint()..color = primaryLightColor);
    canvas.drawCircle(todayPoint, 2.5, Paint()..color = Colors.white);

    // Tooltip pill above Today
    final tp = TextPainter(
      text: TextSpan(
        text: spentLabel,
        style: TextStyle(
          color: textColor,
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          fontFamily: 'Cairo',
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(todayPoint.dx, h * 0.22),
        width: tp.width + 18,
        height: 24,
      ),
      const Radius.circular(8),
    );
    canvas.drawRRect(rect, Paint()..color = tooltipBg);
    canvas.drawRRect(
      rect,
      Paint()
        ..color = tooltipBorder
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    tp.paint(
      canvas,
      Offset(
        rect.center.dx - tp.width / 2,
        rect.center.dy - tp.height / 2,
      ),
    );
  }

  void _drawDashedPath(
    Canvas canvas,
    Path path,
    Paint paint, {
    required double dash,
    required double gap,
  }) {
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = (distance + dash).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TrajectoryChartPainter oldDelegate) {
    return oldDelegate.spentLabel != spentLabel;
  }
}
