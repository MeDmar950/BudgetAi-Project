import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/money/money.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/state/app_settings_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';

/// BudgetAI Onboarding matching Figma node `4003:2` with RTL/Arabic & EGP support.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _currentPage = 0;

  void _completeOnboarding(String route) {
    try {
      context.read<AppSettingsController>().markOnboardingCompleted();
    } catch (_) {
      // Standalone widget test without Provider above OnboardingScreen.
    }
    context.go(route);
  }

  void _goToPage(int index, int count) {
    final clamped = index.clamp(0, count - 1);
    if (clamped != _currentPage) {
      setState(() => _currentPage = clamped);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final balance = Money.fromMinorUnits(2485040);
    final diningSavings = Money.fromMinorUnits(24000);

    final slides = <_OnboardingSlideData>[
      _OnboardingSlideData(
        title: isArabic
            ? 'اعرف أين يذهب كل جنيه'
            : 'Know where every pound goes',
        subtitle: isArabic
            ? 'تابع مصاريفك، امسح الفواتير، واحصل على نصائح ذكاء اصطناعي مبنية على أرقامك الحقيقية.'
            : 'Track spending, scan receipts, and get AI advice grounded in your real numbers.',
        badgeLabel: isArabic ? 'المساعد نشط' : 'Copilot Active',
        periodLabel: isArabic ? 'هذا الشهر' : 'This month',
        metricLabel: isArabic ? 'إجمالي صافي الرصيد' : 'TOTAL NET BALANCE',
        metricValue: isArabic ? balance.format('ar') : 'EGP 24,850.40',
        deltaLabel: '+12.4%',
        bars: const [28, 40, 24, 52, 36, 60, 44],
        activeBarIndex: 5,
        aiTip: isArabic
            ? 'أنت توفر ${diningSavings.format('ar')} تحت حد المطاعم هذا الشهر.'
            : "You're pacing EGP 240 under your dining limit this month.",
      ),
      _OnboardingSlideData(
        title: isArabic ? 'امسح فواتيرك في ثوانٍ' : 'Scan receipts in seconds',
        subtitle: isArabic
            ? 'صوّر أي إيصال ليقرأه المساعد الذكي كمسودة تراجعها وتؤكدها قبل حفظها.'
            : 'Snap any receipt and let AI extract items into a draft you review before saving.',
        badgeLabel: isArabic ? 'مسح ذكي OCR' : 'AI OCR Ready',
        periodLabel: isArabic ? 'دقة عالية' : 'High Accuracy',
        metricLabel: isArabic ? 'إيصالات هذا الشهر' : 'SCANNED THIS MONTH',
        metricValue: isArabic ? '18 إيصال' : '18 Receipts',
        deltaLabel: '98.5%',
        bars: const [22, 34, 48, 32, 54, 42, 60],
        activeBarIndex: 6,
        aiTip: isArabic
            ? 'جميع الإيصالات تُحفظ كمسودات آمنة حتى تؤكدها بنفسك.'
            : 'Scanned receipts stay as safe drafts until you confirm every line.',
      ),
      _OnboardingSlideData(
        title: isArabic
            ? 'ميزانيات ذكية ونصائح فورية'
            : 'Smart budgets & instant advice',
        subtitle: isArabic
            ? 'راقب سقف مصاريفك الشهرية والأقساط واحمِ مدخراتك بوضوح تام.'
            : 'Monitor monthly caps, recurring bills, and savings pace with crystal clarity.',
        badgeLabel: isArabic ? 'صحة مالية ممتازة' : 'Optimal Health',
        periodLabel: isArabic ? 'معدل الادخار' : 'Savings Rate',
        metricLabel: isArabic ? 'مؤشر الصحة المالية' : 'FINANCIAL HEALTH SCORE',
        metricValue: '88 / 100',
        deltaLabel: '42.0%',
        bars: const [32, 38, 44, 46, 50, 56, 60],
        activeBarIndex: 5,
        aiTip: isArabic ? 'مسارك المالي ممتاز — لديك فائض آمن لنهاية الشهر.' : 'On track with a healthy buffer remaining for the rest of the cycle.',
      ),
    ];

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.background
          : AppColors.lightBackground,
      body: SafeArea(
        child: Column(
          children: [
            FigmaBrandHeader(
              trailing: TextButton(
                onPressed: () => _completeOnboarding(AppRoutes.login),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  isArabic ? 'تخطي' : 'Skip',
                  style: const TextStyle(
                    fontSize: AppTypography.fontCaption,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryLight,
                  ),
                ),
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: (constraints.maxHeight - 44).clamp(
                          0,
                          double.infinity,
                        ),
                        maxWidth: 440,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            children: [
                              GestureDetector(
                                onHorizontalDragEnd: (details) {
                                  final v = details.primaryVelocity ?? 0;
                                  if (v.abs() < 150) return;
                                  final isRtl =
                                      Directionality.of(context) ==
                                      TextDirection.rtl;
                                  final next = isRtl ? v > 0 : v < 0;
                                  _goToPage(
                                    _currentPage + (next ? 1 : -1),
                                    slides.length,
                                  );
                                },
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 260),
                                  child: KeyedSubtree(
                                    key: ValueKey<int>(_currentPage),
                                    child: _OnboardingSlideView(
                                      slide: slides[_currentPage],
                                      isArabic: isArabic,
                                      isDark: isDark,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              _FeatureHighlightsRow(
                                isArabic: isArabic,
                                isDark: isDark,
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(slides.length, (index) {
                                  final active = index == _currentPage;
                                  return GestureDetector(
                                    onTap: () =>
                                        _goToPage(index, slides.length),
                                    child: AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 240,
                                      ),
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 3,
                                      ),
                                      width: active ? 24 : 6,
                                      height: 6,
                                      decoration: BoxDecoration(
                                        gradient: active
                                            ? AppColors.primaryGradient
                                            : null,
                                        color: active
                                            ? null
                                            : AppColors.dotInactive,
                                        borderRadius: BorderRadius.circular(3),
                                      ),
                                    ),
                                  );
                                }),
                              ),
                              const SizedBox(height: 18),
                              GradientPrimaryButton(
                                label: isArabic ? 'ابدأ الآن' : 'Get Started',
                                onPressed: () =>
                                    _completeOnboarding(AppRoutes.register),
                              ),
                              const SizedBox(height: 14),
                              GestureDetector(
                                onTap: () =>
                                    _completeOnboarding(AppRoutes.login),
                                child: Text.rich(
                                  TextSpan(
                                    style: TextStyle(
                                      fontSize: AppTypography.fontCaption,
                                      color: isDark
                                          ? AppColors.textSecondary
                                          : AppColors.lightTextSecondary,
                                    ),
                                    children: [
                                      TextSpan(
                                        text: isArabic
                                            ? 'لديك حساب بالفعل؟ '
                                            : 'Already have an account? ',
                                      ),
                                      TextSpan(
                                        text: isArabic
                                            ? 'تسجيل الدخول'
                                            : 'Log In',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.primaryLight,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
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

class _OnboardingSlideView extends StatelessWidget {
  const _OnboardingSlideView({
    required this.slide,
    required this.isArabic,
    required this.isDark,
  });

  final _OnboardingSlideData slide;
  final bool isArabic;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GlassCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CopilotStatusChip(label: slide.badgeLabel, compact: true),
                  Text(
                    slide.periodLabel,
                    style: const TextStyle(
                      fontSize: AppTypography.fontCaptionSm,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                slide.metricLabel,
                style: const TextStyle(
                  fontSize: AppTypography.fontCaptionSm,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.0,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 10,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    slide.metricValue,
                    style: TextStyle(
                      fontSize: AppTypography.fontDisplaySm,
                      fontWeight: FontWeight.w700,
                      color: isDark
                          ? AppColors.textPrimary
                          : AppColors.lightTextPrimary,
                      letterSpacing: -0.6,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.mint.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      slide.deltaLabel,
                      style: const TextStyle(
                        fontSize: AppTypography.fontCaption,
                        fontWeight: FontWeight.w600,
                        color: AppColors.mint,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 64,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List.generate(slide.bars.length, (i) {
                    final isHighlighted = i == slide.activeBarIndex;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          left: i == 0 ? 0 : 4,
                          right: i == slide.bars.length - 1 ? 0 : 4,
                        ),
                        child: Container(
                          height: slide.bars[i],
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6),
                            gradient: isHighlighted
                                ? const LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      AppColors.primary,
                                      AppColors.primaryDark,
                                    ],
                                  )
                                : null,
                            color: isHighlighted
                                ? null
                                : AppColors.primary.withValues(alpha: 0.30),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.surfaceElevated.withValues(alpha: 0.6)
                      : AppColors.lightBackground,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isDark ? AppColors.border : AppColors.lightBorder,
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.auto_awesome_rounded,
                      size: 18,
                      color: AppColors.mint,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        slide.aiTip,
                        style: TextStyle(
                          fontSize: AppTypography.fontCaption,
                          height: 1.45,
                          color: isDark
                              ? AppColors.textSecondary
                              : AppColors.lightTextSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          slide.title,
          style: TextStyle(
            fontSize: AppTypography.fontDisplaySm,
            fontWeight: FontWeight.w600,
            height: 1.24,
            letterSpacing: -0.5,
            color: isDark ? AppColors.textPrimary : AppColors.lightTextPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          slide.subtitle,
          style: TextStyle(
            fontSize: AppTypography.fontBody,
            height: 1.45,
            color: isDark
                ? AppColors.textSecondary
                : AppColors.lightTextSecondary,
          ),
        ),
      ],
    );
  }
}

class _FeatureHighlightsRow extends StatelessWidget {
  const _FeatureHighlightsRow({required this.isArabic, required this.isDark});

  final bool isArabic;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _FeatureBadge(
            icon: Icons.bar_chart_rounded,
            iconColor: AppColors.primaryLight,
            label: isArabic ? 'تتبع المصاريف' : 'Track Spending',
            isDark: isDark,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _FeatureBadge(
            icon: Icons.receipt_long_rounded,
            iconColor: AppColors.primaryLight,
            label: isArabic ? 'مسح الفواتير' : 'Scan Receipts',
            isDark: isDark,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _FeatureBadge(
            icon: Icons.auto_awesome_rounded,
            iconColor: AppColors.mint,
            label: isArabic ? 'المستشار الذكي' : 'AI Advisor',
            isDark: isDark,
          ),
        ),
      ],
    );
  }
}

class _FeatureBadge extends StatelessWidget {
  const _FeatureBadge({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.isDark,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isDark ? AppColors.surfaceElevated : AppColors.lightSurface,
            border: Border.all(
              color: isDark ? AppColors.border : AppColors.lightBorder,
            ),
          ),
          child: Icon(icon, size: 20, color: iconColor),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: AppTypography.fontCaption,
            fontWeight: FontWeight.w500,
            color: isDark
                ? AppColors.textSecondary
                : AppColors.lightTextSecondary,
          ),
        ),
      ],
    );
  }
}

final class _OnboardingSlideData {
  const _OnboardingSlideData({
    required this.title,
    required this.subtitle,
    required this.badgeLabel,
    required this.periodLabel,
    required this.metricLabel,
    required this.metricValue,
    required this.deltaLabel,
    required this.bars,
    required this.activeBarIndex,
    required this.aiTip,
  });

  final String title;
  final String subtitle;
  final String badgeLabel;
  final String periodLabel;
  final String metricLabel;
  final String metricValue;
  final String deltaLabel;
  final List<double> bars;
  final int activeBarIndex;
  final String aiTip;
}
