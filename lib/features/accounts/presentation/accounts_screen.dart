import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/localization/l10n_extension.dart';
import '../../../core/money/money.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/data/mock_auth_repository.dart';

/// BudgetAI Dashboard & Overview screen matching Figma node `1:478`.
class AccountsScreen extends StatefulWidget {
  final VoidCallback onToggleLanguage;
  final Locale currentLocale;
  final MockAuthRepository? authRepository;

  const AccountsScreen({
    super.key,
    required this.onToggleLanguage,
    required this.currentLocale,
    this.authRepository,
  });

  @override
  State<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends State<AccountsScreen> {
  bool _showAiCard = true;
  bool _sweepApproved = false;

  String _userFirstName(bool isArabic) {
    final fullName = widget.authRepository?.currentSession?.displayName?.trim();
    if (fullName != null && fullName.isNotEmpty) {
      return fullName.split(' ').first;
    }
    return isArabic ? 'أحمد' : 'Alex';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final localeCode = isArabic ? 'ar' : 'en';

    // Exact integer minor-unit financial values (piastres)
    final totalBalance = Money.fromMinorUnits(2485040);
    final monthlyIn = Money.fromMinorUnits(842000);
    final monthlyOut = Money.fromMinorUnits(318050);
    final monthlyCapSpent = Money.fromMinorUnits(318000);
    final monthlyCapLimit = Money.fromMinorUnits(450000);
    final monthlyBuffer = Money.fromMinorUnits(132000);

    final firstName = _userFirstName(isArabic);

    final recentItems = <_DashboardActivityItem>[
      _DashboardActivityItem(
        title: isArabic ? 'تحويل عمل حر (Stripe)' : 'Stripe Payout',
        tag: isArabic ? 'عمل حر' : 'Freelance',
        timestamp: isArabic ? 'اليوم، 09:42 ص' : 'Today, 09:42 AM',
        amount: '+${Money.fromMinorUnits(145000).format(localeCode)}',
        subLabel: isArabic ? 'مكتمل' : 'Completed',
        icon: Icons.account_balance_wallet_outlined,
        isIncome: true,
      ),
      _DashboardActivityItem(
        title: isArabic ? 'سوبرماركت كارفور' : 'Whole Foods Market',
        tag: isArabic ? 'بقالة' : 'Groceries',
        timestamp: isArabic ? 'أمس، 05:18 م' : 'Yesterday, 5:18 PM',
        amount: '-${Money.fromMinorUnits(7840).format(localeCode)}',
        subLabel: 'Apple Pay',
        icon: Icons.shopping_cart_outlined,
        isIncome: false,
      ),
      _DashboardActivityItem(
        title: isArabic ? 'اشتراك Apple One' : 'Apple One Premier',
        tag: isArabic ? 'متكرر' : 'Recurring',
        timestamp: isArabic ? '24 أكتوبر، 02:00 ص' : 'Oct 24, 02:00 AM',
        amount: '-${Money.fromMinorUnits(3795).format(localeCode)}',
        subLabel: 'Visa · 9410',
        icon: Icons.subscriptions_outlined,
        isIncome: false,
      ),
      _DashboardActivityItem(
        title: isArabic ? 'رحلات أوبر' : 'Uber Technologies',
        tag: isArabic ? 'مواصلات' : 'Transport',
        timestamp: isArabic ? '23 أكتوبر، 11:15 م' : 'Oct 23, 11:15 PM',
        amount: '-${Money.fromMinorUnits(2430).format(localeCode)}',
        subLabel: 'Mastercard · 1044',
        icon: Icons.directions_car_outlined,
        isIncome: false,
      ),
    ];

    return Scaffold(
      backgroundColor: isDark ? AppColors.background : AppColors.lightBackground,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _DashboardTopBar(
              appTitle: l10n.appTitle,
              greeting: isArabic
                  ? 'صباح الخير، $firstName'
                  : 'Good morning, $firstName',
              copilotLabel: isArabic ? 'المساعد نشط' : 'Copilot Active',
              switchLangLabel: l10n.switchLanguage,
              onToggleLanguage: widget.onToggleLanguage,
              onTapCopilot: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.aiDisclaimer)),
                );
              },
              onTapNotifications: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      isArabic
                          ? 'لا توجد إشعارات جديدة حالياً'
                          : 'You are all caught up on notifications',
                    ),
                  ),
                );
              },
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 112),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 448),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // 1. HERO CARD: Total Net Balance & Cashflow Split
                        GestureDetector(
                          onTap: () => context.push(AppRoutes.accountsList),
                          child: _HeroBalanceCard(
                            label: isArabic
                                ? 'إجمالي صافي الرصيد'
                                : 'TOTAL NET BALANCE',
                            balanceValue: totalBalance.format(localeCode),
                            currencyCode: l10n.currencyEGP,
                            deltaText: '+12.4%',
                            monthlyInLabel: isArabic
                                ? 'الدخل الشهري'
                                : 'Monthly In',
                            monthlyInAmount: monthlyIn.format(localeCode),
                            monthlyInDelta: '+8.1%',
                            monthlyOutLabel: isArabic
                                ? 'المصروف الشهري'
                                : 'Monthly Out',
                            monthlyOutAmount: monthlyOut.format(localeCode),
                            monthlyOutDelta: '-3.4%',
                          ),
                        ),
                        const SizedBox(height: 16),

                        // 2. AI COPILOT RECOMMENDATION
                        if (_showAiCard) ...[
                          _AiCopilotRecommendationCard(
                            isArabic: isArabic,
                            sweepApproved: _sweepApproved,
                            onApprove: () {
                              setState(() => _sweepApproved = true);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    isArabic
                                        ? 'تم حفظ توصية الادخار للمراجعة والتأكيد.'
                                        : 'Savings sweep recommendation queued for confirmation.',
                                  ),
                                ),
                              );
                            },
                            onDismiss: () =>
                                setState(() => _showAiCard = false),
                          ),
                          const SizedBox(height: 16),
                        ],

                        // 3. FINANCIAL HEALTH SCORE & VITALS
                        _FinancialHealthCard(
                          isArabic: isArabic,
                          score: 88,
                        ),
                        const SizedBox(height: 16),

                        // 4. MONTHLY CAP SEGMENTED PROGRESS
                        _MonthlyCapCard(
                          isArabic: isArabic,
                          spentFormatted: monthlyCapSpent.format(localeCode),
                          limitFormatted: monthlyCapLimit.format(localeCode),
                          bufferFormatted: monthlyBuffer.format(localeCode),
                        ),
                        const SizedBox(height: 18),

                        // 5. RECENT ACTIVITY
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                isArabic ? 'النشاط الأخير' : 'Recent Activity',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              GestureDetector(
                                onTap: () => context.go(AppRoutes.transactions),
                                child: Text(
                                  isArabic ? 'عرض الكل' : 'View All',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primaryLight,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        GlassCard(
                          padding: EdgeInsets.zero,
                          borderColor: isDark
                              ? AppColors.glassBorderSubtle
                              : AppColors.lightBorder,
                          child: Column(
                            children: List.generate(recentItems.length, (i) {
                              final item = recentItems[i];
                              return Column(
                                children: [
                                  if (i > 0)
                                    Divider(
                                      height: 1,
                                      color: isDark
                                          ? AppColors.borderSubtle
                                          : AppColors.lightBorder,
                                    ),
                                  _ActivityRow(
                                    item: item,
                                    onTap: () =>
                                        context.go(AppRoutes.transactions),
                                  ),
                                ],
                              );
                            }),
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

class _DashboardTopBar extends StatelessWidget {
  const _DashboardTopBar({
    required this.appTitle,
    required this.greeting,
    required this.copilotLabel,
    required this.switchLangLabel,
    required this.onToggleLanguage,
    required this.onTapCopilot,
    required this.onTapNotifications,
  });

  final String appTitle;
  final String greeting;
  final String copilotLabel;
  final String switchLangLabel;
  final VoidCallback onToggleLanguage;
  final VoidCallback onTapCopilot;
  final VoidCallback onTapNotifications;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: isDark
          ? AppColors.background.withValues(alpha: 0.85)
          : AppColors.lightBackground,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 448),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isDark ? AppColors.border : AppColors.lightBorder,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Image.asset(
                  AppAssets.userAvatar,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Image.asset(
                    AppAssets.logo,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      appTitle,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.45,
                        height: 1.1,
                        color: isDark
                            ? AppColors.textPrimary
                            : AppColors.lightTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      greeting,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? AppColors.textSecondary
                            : AppColors.lightTextSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: onTapCopilot,
                child: CopilotStatusChip(label: copilotLabel),
              ),
              const SizedBox(width: 4),
              IconButton(
                key: const Key('dashboard_lang_toggle'),
                tooltip: switchLangLabel,
                onPressed: onToggleLanguage,
                icon: Icon(
                  Icons.language_rounded,
                  size: 19,
                  color: isDark
                      ? AppColors.textSecondary
                      : AppColors.lightTextSecondary,
                ),
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                padding: EdgeInsets.zero,
              ),
              IconButton(
                onPressed: onTapNotifications,
                icon: Icon(
                  Icons.notifications_none_rounded,
                  size: 21,
                  color: isDark
                      ? AppColors.textPrimary
                      : AppColors.lightTextPrimary,
                ),
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                padding: EdgeInsets.zero,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroBalanceCard extends StatelessWidget {
  const _HeroBalanceCard({
    required this.label,
    required this.balanceValue,
    required this.currencyCode,
    required this.deltaText,
    required this.monthlyInLabel,
    required this.monthlyInAmount,
    required this.monthlyInDelta,
    required this.monthlyOutLabel,
    required this.monthlyOutAmount,
    required this.monthlyOutDelta,
  });

  final String label;
  final String balanceValue;
  final String currencyCode;
  final String deltaText;
  final String monthlyInLabel;
  final String monthlyInAmount;
  final String monthlyInDelta;
  final String monthlyOutLabel;
  final String monthlyOutAmount;
  final String monthlyOutDelta;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GlassCard(
      padding: const EdgeInsets.all(17),
      showTopAmbientGlow: true,
      borderColor: isDark ? AppColors.glassBorderSubtle : AppColors.lightBorder,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.55,
                  color: isDark
                      ? AppColors.textSecondary
                      : AppColors.lightTextSecondary,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.mint.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: AppColors.mint.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.trending_up_rounded,
                      size: 13,
                      color: AppColors.mint,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      deltaText,
                      style: AppTypography.mono(
                        fontSize: 12,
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
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  balanceValue,
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.8,
                    color: isDark
                        ? AppColors.textPrimary
                        : AppColors.lightTextPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  currencyCode,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: isDark
                        ? AppColors.textSecondary
                        : AppColors.lightTextSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.only(top: 10),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: isDark ? AppColors.borderSubtle : AppColors.lightBorder,
                ),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _CashflowMiniChip(
                    label: monthlyInLabel,
                    amount: monthlyInAmount,
                    delta: monthlyInDelta,
                    icon: Icons.arrow_downward_rounded,
                    iconColor: AppColors.mint,
                    amountColor: AppColors.mint,
                    deltaColor: AppColors.mint.withValues(alpha: 0.8),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _CashflowMiniChip(
                    label: monthlyOutLabel,
                    amount: monthlyOutAmount,
                    delta: monthlyOutDelta,
                    icon: Icons.arrow_upward_rounded,
                    iconColor: AppColors.expense,
                    amountColor: isDark
                        ? AppColors.textPrimary
                        : AppColors.lightTextPrimary,
                    deltaColor: isDark
                        ? AppColors.textSecondary
                        : AppColors.lightTextSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CashflowMiniChip extends StatelessWidget {
  const _CashflowMiniChip({
    required this.label,
    required this.amount,
    required this.delta,
    required this.icon,
    required this.iconColor,
    required this.amountColor,
    required this.deltaColor,
  });

  final String label;
  final String amount;
  final String delta;
  final IconData icon;
  final Color iconColor;
  final Color amountColor;
  final Color deltaColor;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.inputSurface.withValues(alpha: 0.6)
            : AppColors.lightBackground,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isDark ? AppColors.borderHeader : AppColors.lightBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark
                        ? AppColors.textSecondary
                        : AppColors.lightTextSecondary,
                  ),
                ),
              ),
              Icon(icon, size: 13, color: iconColor),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    amount,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.18,
                      color: amountColor,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Text(
                delta,
                style: AppTypography.mono(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: deltaColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AiCopilotRecommendationCard extends StatelessWidget {
  const _AiCopilotRecommendationCard({
    required this.isArabic,
    required this.sweepApproved,
    required this.onApprove,
    required this.onDismiss,
  });

  final bool isArabic;
  final bool sweepApproved;
  final VoidCallback onApprove;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final diningAmount = isArabic ? '240 ج.م' : 'EGP 240';
    final sweepAmount = isArabic ? '150 ج.م' : 'EGP 150';

    return GlassCard(
      padding: const EdgeInsets.all(17),
      gradient: isDark ? AppColors.aiCardGradient : null,
      borderColor: AppColors.aiCardBorder,
      boxShadow: const [
        BoxShadow(
          color: AppColors.aiCardGlow,
          blurRadius: 32,
          spreadRadius: -4,
        ),
      ],
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            margin: const EdgeInsets.only(top: 2),
            decoration: BoxDecoration(
              color: AppColors.primaryLight.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: AppColors.primaryLight.withValues(alpha: 0.30),
              ),
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              size: 16,
              color: AppColors.primaryLight,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        isArabic
                            ? 'توصية المساعد الذكي'
                            : 'AI COPILOT RECOMMENDATION',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.55,
                          color: AppColors.primaryLight,
                        ),
                      ),
                    ),
                    Text(
                      isArabic ? 'الآن' : 'Now',
                      style: AppTypography.mono(
                        fontSize: 12,
                        color: isDark
                            ? AppColors.textSecondary
                            : AppColors.lightTextSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text.rich(
                  TextSpan(
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.45,
                      color: isDark
                          ? AppColors.textPrimary
                          : AppColors.lightTextPrimary,
                    ),
                    children: isArabic
                        ? [
                            const TextSpan(text: 'أنت توفر '),
                            TextSpan(
                              text: diningAmount,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: AppColors.mint,
                              ),
                            ),
                            const TextSpan(
                              text:
                                  ' تحت حد المطاعم هذا الأسبوع. هل تقترح تحويل ',
                            ),
                            TextSpan(
                              text: sweepAmount,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryLight,
                              ),
                            ),
                            const TextSpan(text: ' إلى حساب الادخار؟'),
                          ]
                        : [
                            const TextSpan(text: "You're pacing "),
                            TextSpan(
                              text: diningAmount,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: AppColors.mint,
                              ),
                            ),
                            const TextSpan(
                              text:
                                  ' under your dining limit this week. Auto-sweep ',
                            ),
                            TextSpan(
                              text: sweepAmount,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryLight,
                              ),
                            ),
                            const TextSpan(text: ' to High-Yield Savings?'),
                          ],
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    GradientPrimaryButton(
                      label: sweepApproved
                          ? (isArabic ? 'تمت الموافقة' : 'Approved')
                          : (isArabic ? 'موافقة على التحويل' : 'Approve Sweep'),
                      onPressed: sweepApproved ? null : onApprove,
                      height: 32,
                      borderRadius: 999,
                      expand: false,
                      fontSize: 12,
                      foregroundColor: AppColors.onPrimaryLight,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      trailingIcon: const Icon(
                        Icons.check_rounded,
                        size: 14,
                        color: AppColors.onPrimaryLight,
                      ),
                    ),
                    Material(
                      color: AppColors.surfaceTag.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(999),
                      child: InkWell(
                        onTap: onDismiss,
                        borderRadius: BorderRadius.circular(999),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          child: Text(
                            isArabic ? 'تجاهل' : 'Dismiss',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark
                                  ? AppColors.textSecondary
                                  : AppColors.lightTextSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FinancialHealthCard extends StatelessWidget {
  const _FinancialHealthCard({
    required this.isArabic,
    required this.score,
  });

  final bool isArabic;
  final int score;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GlassCard(
      padding: const EdgeInsets.all(17),
      borderColor: isDark ? AppColors.glassBorderSubtle : AppColors.lightBorder,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.monitor_heart_outlined,
                    size: 18,
                    color: AppColors.primaryLight,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isArabic ? 'الصحة المالية' : 'Financial Health',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.mint.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: AppColors.mint.withValues(alpha: 0.22),
                  ),
                ),
                child: Text(
                  isArabic ? 'ممتاز' : 'Optimal',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.44,
                    color: AppColors.mint,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              SizedBox(
                width: 96,
                height: 96,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CustomPaint(
                      size: const Size(96, 96),
                      painter: _HealthRingPainter(
                        progress: score / 100.0,
                        trackColor: isDark
                            ? AppColors.border
                            : AppColors.lightBorder,
                        progressColor: AppColors.mint,
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$score',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            height: 1.0,
                            color: isDark
                                ? AppColors.textPrimary
                                : AppColors.lightTextPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '/ 100',
                          style: AppTypography.mono(
                            fontSize: 12,
                            color: isDark
                                ? AppColors.textSecondary
                                : AppColors.lightTextSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  children: [
                    _HealthVitalRow(
                      label: isArabic ? 'معدل الادخار' : 'Savings Rate',
                      value: '42.0%',
                      valueColor: AppColors.mint,
                      icon: Icons.check_circle_outline_rounded,
                      iconColor: AppColors.mint,
                      showDivider: true,
                    ),
                    const SizedBox(height: 8),
                    _HealthVitalRow(
                      label: isArabic ? 'نسبة الديون' : 'Debt Ratio',
                      value: isArabic ? 'منخفض (6%)' : 'Low (6%)',
                      valueColor: isDark
                          ? AppColors.textPrimary
                          : AppColors.lightTextPrimary,
                      icon: Icons.verified_outlined,
                      iconColor: AppColors.mint,
                      showDivider: true,
                    ),
                    const SizedBox(height: 8),
                    _HealthVitalRow(
                      label: isArabic ? 'وتيرة الميزانية' : 'Budget Pacing',
                      value: isArabic ? 'في المسار' : 'On Track',
                      valueColor: AppColors.primaryLight,
                      icon: Icons.speed_rounded,
                      iconColor: AppColors.primaryLight,
                      showDivider: false,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HealthVitalRow extends StatelessWidget {
  const _HealthVitalRow({
    required this.label,
    required this.value,
    required this.valueColor,
    required this.icon,
    required this.iconColor,
    required this.showDivider,
  });

  final String label;
  final String value;
  final Color valueColor;
  final IconData icon;
  final Color iconColor;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: EdgeInsets.only(bottom: showDivider ? 7 : 0),
      decoration: showDivider
          ? BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: isDark ? AppColors.borderSubtle : AppColors.lightBorder,
                ),
              ),
            )
          : null,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: isDark
                    ? AppColors.textSecondary
                    : AppColors.lightTextSecondary,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value,
                style: AppTypography.mono(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: valueColor,
                ),
              ),
              const SizedBox(width: 5),
              Icon(icon, size: 14, color: iconColor),
            ],
          ),
        ],
      ),
    );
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
    const strokeWidth = 7.5;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2 - 4;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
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
  bool shouldRepaint(covariant _HealthRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.progressColor != progressColor ||
      oldDelegate.trackColor != trackColor;
}

class _MonthlyCapCard extends StatelessWidget {
  const _MonthlyCapCard({
    required this.isArabic,
    required this.spentFormatted,
    required this.limitFormatted,
    required this.bufferFormatted,
  });

  final bool isArabic;
  final String spentFormatted;
  final String limitFormatted;
  final String bufferFormatted;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GlassCard(
      padding: const EdgeInsets.all(17),
      borderColor: isDark ? AppColors.glassBorderSubtle : AppColors.lightBorder,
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
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    isArabic
                        ? 'متبقي 11 يوماً في الدورة'
                        : '11 days remaining in cycle',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark
                          ? AppColors.textSecondary
                          : AppColors.lightTextSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 8),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerEnd,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        spentFormatted,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? AppColors.textPrimary
                              : AppColors.lightTextPrimary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      Text(
                        ' / $limitFormatted',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? AppColors.textSecondary
                              : AppColors.lightTextSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            height: 12,
            padding: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.inputSurface.withValues(alpha: 0.85)
                  : AppColors.lightBackground,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: isDark ? AppColors.borderHeader : AppColors.lightBorder,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 48,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  flex: 15,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.mint,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  flex: 8,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.expense,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  flex: 29,
                  child: Container(
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.surfaceElevated.withValues(alpha: 0.6)
                          : AppColors.lightBorder,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isArabic ? '71% مستخدم' : '71% Utilized',
                style: AppTypography.mono(
                  fontSize: 11,
                  color: isDark
                      ? AppColors.textSecondary
                      : AppColors.lightTextSecondary,
                ),
              ),
              Text(
                isArabic
                    ? 'فائض آمن $bufferFormatted'
                    : '$bufferFormatted Buffer Safe',
                style: AppTypography.mono(
                  fontSize: 11,
                  color: AppColors.mint,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({
    required this.item,
    required this.onTap,
  });

  final _DashboardActivityItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: item.isIncome
                      ? AppColors.mint.withValues(alpha: 0.15)
                      : (isDark
                            ? AppColors.surfaceElevated.withValues(alpha: 0.7)
                            : AppColors.lightBackground),
                  border: Border.all(
                    color: item.isIncome
                        ? AppColors.mint.withValues(alpha: 0.25)
                        : (isDark
                              ? AppColors.borderHeader
                              : AppColors.lightBorder),
                  ),
                ),
                child: Icon(
                  item.icon,
                  size: 18,
                  color: item.isIncome
                      ? AppColors.mint
                      : (isDark
                            ? AppColors.textSecondary
                            : AppColors.lightTextSecondary),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? AppColors.textPrimary
                                  : AppColors.lightTextPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.surfaceTag
                                : AppColors.lightBackground,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            item.tag,
                            style: TextStyle(
                              fontSize: 10,
                              color: isDark
                                  ? AppColors.textSecondary
                                  : AppColors.lightTextSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.timestamp,
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? AppColors.textSecondary
                            : AppColors.lightTextSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    item.amount,
                    style: AppTypography.mono(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: item.isIncome
                          ? AppColors.mint
                          : (isDark
                                ? AppColors.textPrimary
                                : AppColors.lightTextPrimary),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    item.subLabel,
                    style: AppTypography.mono(
                      fontSize: 11,
                      color: item.isIncome
                          ? AppColors.mint.withValues(alpha: 0.75)
                          : (isDark
                                ? AppColors.textSecondary
                                : AppColors.lightTextSecondary),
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

final class _DashboardActivityItem {
  const _DashboardActivityItem({
    required this.title,
    required this.tag,
    required this.timestamp,
    required this.amount,
    required this.subLabel,
    required this.icon,
    required this.isIncome,
  });

  final String title;
  final String tag;
  final String timestamp;
  final String amount;
  final String subLabel;
  final IconData icon;
  final bool isIncome;
}
