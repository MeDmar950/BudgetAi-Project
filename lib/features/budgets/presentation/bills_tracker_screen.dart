import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/money/money.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';

/// BudgetAI Bills & Installments Tracker matching Figma node `1:711`.
class BillsTrackerScreen extends StatefulWidget {
  const BillsTrackerScreen({super.key});

  @override
  State<BillsTrackerScreen> createState() => _BillsTrackerScreenState();
}

class _BillsTrackerScreenState extends State<BillsTrackerScreen> {
  int _selectedDayIndex = 1; // Today (Oct 27)
  bool _showAuditor = true;

  static const _days = <_TimelineDay>[
    _TimelineDay(dayEn: 'Oct', dayAr: 'أكت', num: '26', status: 'paid'),
    _TimelineDay(dayEn: 'Today', dayAr: 'اليوم', num: '27', status: 'today'),
    _TimelineDay(dayEn: 'Oct', dayAr: 'أكت', num: '28', status: 'none'),
    _TimelineDay(dayEn: 'Nov', dayAr: 'نوف', num: '1', status: 'due'),
    _TimelineDay(dayEn: 'Nov', dayAr: 'نوف', num: '4', status: 'due'),
    _TimelineDay(dayEn: 'Nov', dayAr: 'نوف', num: '7', status: 'upcoming'),
    _TimelineDay(dayEn: 'Nov', dayAr: 'نوف', num: '12', status: 'upcoming'),
  ];

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final localeCode = isArabic ? 'ar' : 'en';

    final commitments = <_BillItem>[
      const _BillItem(
        titleEn: 'Apartment Rent',
        titleAr: 'إيجار الشقة',
        categoryEn: 'Housing · Nov 1',
        categoryAr: 'سكن · 1 نوفمبر',
        minorUnits: 145000,
        badgeEn: 'Due in 4 days',
        badgeAr: 'بعد 4 أيام',
        badgeColor: AppColors.warning,
        icon: Icons.home_outlined,
      ),
      const _BillItem(
        titleEn: 'Car Loan Installment',
        titleAr: 'قسط السيارة',
        categoryEn: 'Installment 12/36 · Nov 4',
        categoryAr: 'قسط 12/36 · 4 نوفمبر',
        minorUnits: 52000,
        badgeEn: 'Auto-Pay',
        badgeAr: 'خصم تلقائي',
        badgeColor: AppColors.mint,
        icon: Icons.directions_car_outlined,
      ),
      const _BillItem(
        titleEn: 'Apple One Bundle',
        titleAr: 'باقة Apple One',
        categoryEn: 'Subscription · Nov 7',
        categoryAr: 'اشتراك · 7 نوفمبر',
        minorUnits: 21000,
        badgeEn: 'Scheduled',
        badgeAr: 'مجدول',
        badgeColor: AppColors.primaryLight,
        icon: Icons.subscriptions_outlined,
      ),
      const _BillItem(
        titleEn: 'Gym All-Access',
        titleAr: 'اشتراك الجيم',
        categoryEn: 'Fitness · Nov 12',
        categoryAr: 'لياقة · 12 نوفمبر',
        minorUnits: 24000,
        badgeEn: 'Zombie Sub',
        badgeAr: 'غير مستخدم',
        badgeColor: AppColors.expense,
        icon: Icons.fitness_center_rounded,
      ),
    ];

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.background
          : AppColors.lightBackground,
      body: SafeArea(
        child: Column(
          children: [
            FigmaSubHeader(
              title: isArabic ? 'الفواتير والأقساط' : 'Bills & Installments',
              onBack: () => context.pop(),
              trailing: Material(
                color: AppColors.primaryContainer,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          isArabic
                              ? 'يمكنك إضافة الفواتير المتكررة من شاشة الإدخال اليدوي'
                              : 'Add recurring bills directly from Manual Entry',
                        ),
                      ),
                    );
                  },
                  child: const SizedBox(
                    width: 32,
                    height: 32,
                    child: Icon(
                      Icons.add_rounded,
                      size: 18,
                      color: AppColors.primaryLight,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 448),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Header + Autopay Pill
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                isArabic
                                    ? 'ملخص الالتزامات'
                                    : 'Summary Metrics',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                            ),
                            const SizedBox(width: 8),
                            CopilotStatusChip(
                              label: isArabic ? 'تتبع تلقائي' : 'Autopay Sync',
                              compact: true,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Metric Tile 1: Total Fixed Monthly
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
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        isArabic
                                            ? 'إجمالي الالتزامات الشهرية'
                                            : 'TOTAL FIXED MONTHLY',
                                        style: const TextStyle(
                                          fontSize: AppTypography.fontCaptionSm,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: 0.7,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        Money.fromMinorUnits(242000)
                                            .format(localeCode),
                                        style: AppTypography.mono(
                                          fontSize: AppTypography.fontDisplaySm,
                                          fontWeight: FontWeight.w700,
                                          color: isDark
                                              ? AppColors.textPrimary
                                              : AppColors.lightTextPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: AppColors.primaryContainer,
                                      border: Border.all(
                                        color: AppColors.aiCardBorder,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.receipt_long_rounded,
                                      size: 20,
                                      color: AppColors.primaryLight,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              const Divider(color: AppColors.borderSubtle),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Flexible(
                                    child: Text(
                                      isArabic
                                          ? '4 التزامات نشطة هذا الشهر'
                                          : '4 active recurring commitments',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: AppTypography.fontCaption,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    isArabic ? '29% من الدخل' : '29% of income',
                                    style: AppTypography.mono(
                                      fontSize: AppTypography.fontCaption,
                                      color: AppColors.mint,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Metric Tiles 2 & 3
                        Row(
                          children: [
                            Expanded(
                              child: GlassCard(
                                padding: const EdgeInsets.all(14),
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
                                                ? 'خلال 7 أيام'
                                                : 'Next 7 Days',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize:
                                                  AppTypography.fontCaption,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.warningContainer,
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                          ),
                                          child: Text(
                                            isArabic ? '2 قريباً' : '2 due',
                                            style: const TextStyle(
                                              fontSize: AppTypography.fontMicro,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.warning,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment:
                                          AlignmentDirectional.centerStart,
                                      child: Text(
                                        Money.fromMinorUnits(197000)
                                            .format(localeCode),
                                        style: AppTypography.mono(
                                          fontSize: AppTypography.fontTitle,
                                          fontWeight: FontWeight.w700,
                                          color: isDark
                                              ? AppColors.textPrimary
                                              : AppColors.lightTextPrimary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      isArabic
                                          ? 'مستحق قبل 4 نوفمبر'
                                          : 'Due before Nov 4',
                                      style: const TextStyle(
                                        fontSize: AppTypography.fontCaptionSm,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: GlassCard(
                                padding: const EdgeInsets.all(14),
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
                                                ? 'الأقساط المتبقية'
                                                : 'Debt Remaining',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize:
                                                  AppTypography.fontCaption,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        const Icon(
                                          Icons.trending_down_rounded,
                                          size: 15,
                                          color: AppColors.mint,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment:
                                          AlignmentDirectional.centerStart,
                                      child: Text(
                                        Money.fromMinorUnits(1420000)
                                            .format(localeCode),
                                        style: AppTypography.mono(
                                          fontSize: AppTypography.fontTitle,
                                          fontWeight: FontWeight.w700,
                                          color: isDark
                                              ? AppColors.textPrimary
                                              : AppColors.lightTextPrimary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      isArabic
                                          ? 'الانتهاء: يونيو 2027'
                                          : 'Payoff: June 2027',
                                      style: const TextStyle(
                                        fontSize: AppTypography.fontCaptionSm,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // Timeline Calendar Scrubber
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.calendar_today_outlined,
                                    size: 15,
                                    color: AppColors.primaryLight,
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      isArabic ? 'الجدول الزمني' : 'Timeline',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _LegendDot(
                                  color: AppColors.mint,
                                  label: isArabic ? 'مدفوع' : 'Paid',
                                ),
                                const SizedBox(width: 8),
                                _LegendDot(
                                  color: AppColors.expense,
                                  label: isArabic ? 'مستحق' : 'Due',
                                ),
                                const SizedBox(width: 8),
                                _LegendDot(
                                  color: AppColors.primaryLight,
                                  label: isArabic ? 'قادم' : 'Soon',
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 74,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: _days.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 8),
                            itemBuilder: (context, index) {
                              final d = _days[index];
                              final selected = index == _selectedDayIndex;
                              final dotColor = switch (d.status) {
                                'paid' => AppColors.mint,
                                'due' => AppColors.expense,
                                'today' => AppColors.primaryLight,
                                'upcoming' => AppColors.warning,
                                _ => Colors.transparent,
                              };
                              return GestureDetector(
                                onTap: () =>
                                    setState(() => _selectedDayIndex = index),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  width: 54,
                                  decoration: BoxDecoration(
                                    gradient: selected
                                        ? AppColors.primaryGradient
                                        : null,
                                    color: selected
                                        ? null
                                        : (isDark
                                              ? AppColors.surface
                                              : AppColors.lightSurface),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: selected
                                          ? AppColors.white.withValues(
                                              alpha: 0.25,
                                            )
                                          : (isDark
                                                ? AppColors.border
                                                : AppColors.lightBorder),
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        isArabic ? d.dayAr : d.dayEn,
                                        style: TextStyle(
                                          fontSize: AppTypography.fontCaptionSm,
                                          fontWeight: FontWeight.w500,
                                          color: selected
                                              ? AppColors.onPrimary
                                              : AppColors.textMuted,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        d.num,
                                        style: AppTypography.mono(
                                          fontSize: AppTypography.fontBodyLg,
                                          fontWeight: FontWeight.w700,
                                          color: selected
                                              ? AppColors.onPrimary
                                              : (isDark
                                                    ? AppColors.textPrimary
                                                    : AppColors
                                                          .lightTextPrimary),
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Container(
                                        width: 6,
                                        height: 6,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: selected
                                              ? AppColors.onPrimary
                                              : dotColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 18),

                        // AI Subscription Auditor Card
                        if (_showAuditor) ...[
                          GlassCard(
                            padding: const EdgeInsets.all(16),
                            gradient: isDark ? AppColors.aiCardGradient : null,
                            borderColor: AppColors.aiCardBorder,
                            boxShadow: const [
                              BoxShadow(
                                color: AppColors.aiCardGlow,
                                blurRadius: 28,
                                spreadRadius: -4,
                              ),
                            ],
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.auto_awesome_rounded,
                                            size: 18,
                                            color: AppColors.primaryLight,
                                          ),
                                          const SizedBox(width: 8),
                                          Flexible(
                                            child: Text(
                                              isArabic
                                                  ? 'مدقق الاشتراكات الذكي'
                                                  : 'AI Subscription Auditor',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize:
                                                    AppTypography.fontBodyLg,
                                                fontWeight: FontWeight.w700,
                                                color: isDark
                                                    ? AppColors.textPrimary
                                                    : AppColors
                                                          .lightTextPrimary,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.mintContainer,
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                      child: Text(
                                        isArabic
                                            ? 'وفّر 380 ج.م'
                                            : 'Save EGP 380',
                                        style: const TextStyle(
                                          fontSize: AppTypography.fontCaptionSm,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.mint,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? AppColors.inputSurface.withValues(
                                            alpha: 0.7,
                                          )
                                        : AppColors.lightBackground,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: AppColors.borderHeader,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        isArabic
                                            ? 'تم اكتشاف اشتراكين غير مستخدمين'
                                            : 'AI Detected 2 Zombie Subscriptions',
                                        style: TextStyle(
                                          fontSize: AppTypography.fontBody,
                                          fontWeight: FontWeight.w600,
                                          color: isDark
                                              ? AppColors.textPrimary
                                              : AppColors.lightTextPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        isArabic
                                            ? 'لم تستخدم اشتراك الجيم وتخزين السحابة منذ أكثر من 30 يوماً.'
                                            : 'Gym All-Access and Cloud Plus show zero activity in the last 30+ days.',
                                        style: const TextStyle(
                                          fontSize: AppTypography.fontCaption,
                                          height: 1.4,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: GradientPrimaryButton(
                                        label: isArabic
                                            ? 'مراجعة الاشتراكات'
                                            : 'Review Plans',
                                        height: 38,
                                        fontSize: AppTypography.fontBodySm,
                                        foregroundColor:
                                            AppColors.onPrimaryLight,
                                        onPressed: () {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    isArabic
                                                        ? 'تمت إضافة تنبيه لمراجعة الاشتراكات غير المستخدمة'
                                                        : 'Reminder set to review unused subscriptions',
                                                  ),
                                                ),
                                              );
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    TextButton(
                                      onPressed: () =>
                                          setState(() => _showAuditor = false),
                                      child: Text(
                                        isArabic ? 'تجاهل' : 'Dismiss',
                                        style: const TextStyle(
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],

                        // Upcoming Commitments List
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                isArabic
                                    ? 'الالتزامات القادمة'
                                    : 'Upcoming Commitments',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              isArabic ? '4 عناصر' : '4 items',
                              style: const TextStyle(
                                fontSize: AppTypography.fontCaption,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),

                        for (final bill in commitments) ...[
                          GlassCard(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: isDark
                                        ? AppColors.surfaceElevated
                                        : AppColors.lightBackground,
                                    border: Border.all(
                                      color: isDark
                                          ? AppColors.border
                                          : AppColors.lightBorder,
                                    ),
                                  ),
                                  child: Icon(
                                    bill.icon,
                                    size: 19,
                                    color: AppColors.primaryLight,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        isArabic ? bill.titleAr : bill.titleEn,
                                        style: TextStyle(
                                          fontSize: AppTypography.fontBody,
                                          fontWeight: FontWeight.w600,
                                          color: isDark
                                              ? AppColors.textPrimary
                                              : AppColors.lightTextPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        isArabic
                                            ? bill.categoryAr
                                            : bill.categoryEn,
                                        style: const TextStyle(
                                          fontSize: AppTypography.fontCaption,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      Money.fromMinorUnits(bill.minorUnits)
                                          .format(localeCode),
                                      style: AppTypography.mono(
                                        fontSize: AppTypography.fontBodyLg,
                                        fontWeight: FontWeight.w700,
                                        color: isDark
                                            ? AppColors.textPrimary
                                            : AppColors.lightTextPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: bill.badgeColor.withValues(
                                          alpha: 0.14,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                      child: Text(
                                        isArabic ? bill.badgeAr : bill.badgeEn,
                                        style: TextStyle(
                                          fontSize: AppTypography.fontCaptionSm,
                                          fontWeight: FontWeight.w600,
                                          color: bill.badgeColor,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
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

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: AppTypography.fontCaptionSm,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}

final class _TimelineDay {
  const _TimelineDay({
    required this.dayEn,
    required this.dayAr,
    required this.num,
    required this.status,
  });

  final String dayEn;
  final String dayAr;
  final String num;
  final String status;
}

final class _BillItem {
  const _BillItem({
    required this.titleEn,
    required this.titleAr,
    required this.categoryEn,
    required this.categoryAr,
    required this.minorUnits,
    required this.badgeEn,
    required this.badgeAr,
    required this.badgeColor,
    required this.icon,
  });

  final String titleEn;
  final String titleAr;
  final String categoryEn;
  final String categoryAr;
  final int minorUnits;
  final String badgeEn;
  final String badgeAr;
  final Color badgeColor;
  final IconData icon;
}
