import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/localization/l10n_extension.dart';
import '../../../core/money/money.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/state/budget_ai_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/figma_components.dart';

/// 3-step onboarding walkthrough matching the BudgetAI Figma design.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  List<_OnboardingSlideData> _slides(bool isArabic) {
    return [
      _OnboardingSlideData(
        title: isArabic
            ? 'اعرف أين يذهب كل جنيه'
            : 'Know where every pound goes',
        subtitle: isArabic
            ? 'تابع مصاريفك، امسح الفواتير، واحصل على نصائح ذكية مبنية على أرقامك الحقيقية.'
            : 'Track spending, scan receipts, and get AI advice grounded in your real numbers.',
        badge: isArabic ? 'المساعد نشط' : 'Copilot Active',
        periodLabel: isArabic ? 'هذا الشهر' : 'This month',
        metricLabel: isArabic ? 'إجمالي الرصيد الصافي' : 'TOTAL NET BALANCE',
        metricValue: Money.fromMinorUnits(2485040),
        deltaLabel: '+12.4%',
        insightText: isArabic
            ? 'أنت أقل من حد المطاعم بمقدار 240 ج.م هذا الشهر.'
            : "You're pacing EGP 240 under your dining limit this month.",
        barHeights: const [0.38, 0.50, 0.28, 0.64, 0.44, 0.85, 0.54],
        highlightedBar: 5,
      ),
      _OnboardingSlideData(
        title: isArabic
            ? 'ميزانيات ذكية وتحكم كامل'
            : 'Smart budgets & real-time control',
        subtitle: isArabic
            ? 'ضع حدوداً شهرية لكل فئة وتابع التوقعات قبل تجاوز الميزانية.'
            : 'Set monthly category envelopes and see end-of-month projections before overspending.',
        badge: isArabic ? 'مسار آمن' : 'Safe Track',
        periodLabel: isArabic ? 'توقع الشهر' : 'Monthly pace',
        metricLabel: isArabic ? 'المتبقي الآمن' : 'REMAINING BUFFER',
        metricValue: Money.fromMinorUnits(132000),
        deltaLabel: '71% Used',
        insightText: isArabic
            ? 'التحويلات بين حساباتك لا تُحسب أبداً ضمن المصروفات.'
            : 'Internal transfers never distort your income or expense totals.',
        barHeights: const [0.48, 0.62, 0.55, 0.72, 0.68, 0.52, 0.78],
        highlightedBar: 3,
      ),
      _OnboardingSlideData(
        title: isArabic
            ? 'امسح الفواتير وراجع قبل الحفظ'
            : 'Scan receipts with full review',
        subtitle: isArabic
            ? 'يتم حفظ الإيصالات كمسودات لتعديل المبلغ والفئة قبل التأكيد النهائي.'
            : 'Receipts stay as drafts until you verify the merchant, amount, and category.',
        badge: isArabic ? 'تم التحقق' : 'AI Verified',
        periodLabel: isArabic ? 'ماسح ذكي' : 'OCR Drafts',
        metricLabel: isArabic ? 'دقة الاستخراج' : 'REVIEWED ACCURACY',
        metricValue: Money.fromMinorUnits(42575),
        deltaLabel: 'Draft First',
        insightText: isArabic
            ? 'لا يتم تعديل أرصدتك أبداً إلا بعد موافقتك وتأكيدك المباشر.'
            : 'Your balances and budgets only update when you tap Confirm.',
        barHeights: const [0.35, 0.45, 0.74, 0.52, 0.80, 0.60, 0.48],
        highlightedBar: 4,
      ),
    ];
  }

  void _onNext(int count) {
    if (_currentPage < count - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeInOut,
      );
    } else {
      context.go(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final controller = BudgetAiScope.maybeOf(context);
    final slides = _slides(isArabic);
    final textPrimary = AppColors.adaptiveTextPrimary(context);
    final textSecondary = AppColors.adaptiveTextSecondary(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Top bar: BudgetAI logo + Skip
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.primary.withAlpha(110),
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Image.asset(
                      AppAssets.logo,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Icon(
                        Icons.auto_awesome,
                        color: AppColors.primary,
                        size: 18,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    l10n.appTitle,
                    style: TextStyle(
                      color: textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => context.go(AppRoutes.login),
                    child: Text(
                      isArabic ? 'تخطي' : 'Skip',
                      style: const TextStyle(
                        color: AppColors.primaryLight,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Slide content
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: slides.length,
                onPageChanged: (idx) => setState(() => _currentPage = idx),
                itemBuilder: (context, index) {
                  final slide = slides[index];
                  final formattedBalance = controller != null
                      ? controller.formatMoney(
                          slide.metricValue,
                          isArabic: isArabic,
                        )
                      : slide.metricValue.format(isArabic ? 'ar' : 'en');

                  return SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Preview Dashboard Card
                        FigmaCard(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  StatusPill(
                                    label: slide.badge,
                                    color: AppColors.mint,
                                    leadingDot: true,
                                  ),
                                  Text(
                                    slide.periodLabel,
                                    style: TextStyle(
                                      color: textSecondary,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                slide.metricLabel,
                                style: TextStyle(
                                  color: textSecondary,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Flexible(
                                    child: Text(
                                      formattedBalance,
                                      style: TextStyle(
                                        color: textPrimary,
                                        fontSize: 26,
                                        fontWeight: FontWeight.w700,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  StatusPill(
                                    label: slide.deltaLabel,
                                    color: AppColors.mint,
                                    fontSize: 10.5,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 18),

                              // 7-bar stylized chart matching Figma Image 7
                              SizedBox(
                                height: 74,
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: List.generate(
                                    slide.barHeights.length,
                                    (barIndex) {
                                      final isHighlighted =
                                          barIndex == slide.highlightedBar;
                                      return Expanded(
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 4,
                                          ),
                                          child: FractionallySizedBox(
                                            heightFactor:
                                                slide.barHeights[barIndex],
                                            alignment: Alignment.bottomCenter,
                                            child: Container(
                                              decoration: BoxDecoration(
                                                borderRadius:
                                                    BorderRadius.circular(7),
                                                gradient: isHighlighted
                                                    ? const LinearGradient(
                                                        colors: [
                                                          AppColors.primaryLight,
                                                          AppColors.primaryDark,
                                                        ],
                                                        begin:
                                                            Alignment.topCenter,
                                                        end: Alignment
                                                            .bottomCenter,
                                                      )
                                                    : null,
                                                color: isHighlighted
                                                    ? null
                                                    : AppColors
                                                          .adaptiveElevated(
                                                            context,
                                                          ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),

                              // AI Hint Pill Box
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.adaptiveSurface(context),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: AppColors.adaptiveBorder(context),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.auto_awesome,
                                      size: 16,
                                      color: AppColors.mint,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        slide.insightText,
                                        style: TextStyle(
                                          color: textSecondary,
                                          fontSize: 12,
                                          height: 1.35,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Headline + Subtitle
                        Text(
                          slide.title,
                          style: TextStyle(
                            color: textPrimary,
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          slide.subtitle,
                          style: TextStyle(
                            color: textSecondary,
                            fontSize: 14,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 22),

                        // 3 Feature Icon Pills
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _FeaturePill(
                              icon: Icons.bar_chart_rounded,
                              label: isArabic
                                  ? 'تتبع المصروفات'
                                  : 'Track Spending',
                              iconColor: AppColors.primaryLight,
                            ),
                            _FeaturePill(
                              icon: Icons.receipt_long_rounded,
                              label: isArabic
                                  ? 'مسح الفواتير'
                                  : 'Scan Receipts',
                              iconColor: AppColors.textPrimary,
                            ),
                            _FeaturePill(
                              icon: Icons.auto_awesome,
                              label: isArabic ? 'مستشار ذكي' : 'AI Advisor',
                              iconColor: AppColors.mint,
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Bottom Pagination Dots + CTA + Login Link
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(slides.length, (index) {
                      final active = index == _currentPage;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: active ? 24 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: active
                              ? AppColors.primary
                              : AppColors.adaptiveBorder(context),
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusFull,
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FigmaGlowButton(
                      label: isArabic
                          ? (_currentPage == slides.length - 1
                                ? 'ابدأ الآن'
                                : 'التالي')
                          : (_currentPage == slides.length - 1
                                ? 'Get Started'
                                : 'Get Started'),
                      onPressed: () => _onNext(slides.length),
                    ),
                  ),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: () => context.go(AppRoutes.login),
                    child: RichText(
                      text: TextSpan(
                        text: isArabic
                            ? 'لديك حساب بالفعل؟ '
                            : 'Already have an account? ',
                        style: TextStyle(color: textSecondary, fontSize: 13),
                        children: [
                          TextSpan(
                            text: isArabic ? 'تسجيل الدخول' : 'Log In',
                            style: const TextStyle(
                              color: AppColors.primaryLight,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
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

class _FeaturePill extends StatelessWidget {
  const _FeaturePill({
    required this.icon,
    required this.label,
    required this.iconColor,
  });

  final IconData icon;
  final String label;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.adaptiveCard(context),
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.adaptiveBorder(context)),
          ),
          child: Icon(icon, color: iconColor, size: 20),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            color: AppColors.adaptiveTextSecondary(context),
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _OnboardingSlideData {
  final String title;
  final String subtitle;
  final String badge;
  final String periodLabel;
  final String metricLabel;
  final Money metricValue;
  final String deltaLabel;
  final String insightText;
  final List<double> barHeights;
  final int highlightedBar;

  const _OnboardingSlideData({
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.periodLabel,
    required this.metricLabel,
    required this.metricValue,
    required this.deltaLabel,
    required this.insightText,
    required this.barHeights,
    required this.highlightedBar,
  });
}
