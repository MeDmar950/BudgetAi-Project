import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/l10n_extension.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/widgets.dart';

/// 3-step onboarding walkthrough introducing BudgetAI's core Egypt-first features.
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

  List<_OnboardingSlide> _slides(bool isArabic) {
    return [
      _OnboardingSlide(
        icon: Icons.account_balance_wallet_rounded,
        title: isArabic
            ? 'تحكّم في كل حساباتك من مكان واحد'
            : 'All Your Accounts in One Place',
        subtitle: isArabic
            ? 'تابع رصيد البنك، الكاش، فودافون كاش وإنستاباي بالجنيه المصري بدقة تامة.'
            : 'Track your bank, cash, Vodafone Cash, and InstaPay wallets in EGP with exact precision.',
      ),
      _OnboardingSlide(
        icon: Icons.pie_chart_rounded,
        title: isArabic
            ? 'ميزانيات ذكية وتحليلات واضحة'
            : 'Smart Budgets & Clear Analytics',
        subtitle: isArabic
            ? 'حدد سقف مصاريف لكل فئة وشوف صافي التوفير بدون ما التحويلات تلخبط أرقامك.'
            : 'Set category spending limits and view true net savings without transfers distorting totals.',
      ),
      _OnboardingSlide(
        icon: Icons.document_scanner_rounded,
        title: isArabic
            ? 'مسح الفواتير ومساعد ذكي آمن'
            : 'Receipt Scanning & Safe AI Insights',
        subtitle: isArabic
            ? 'امسح فواتيرك كمسودات تراجعها بنفسك، وخد نصائح توفير ذكية بدون تعديل تلقائي على رصيدك.'
            : 'Scan receipts as reviewable drafts and get assistive savings tips that never alter balances.',
      ),
    ];
  }

  void _onNextPressed(int slideCount) {
    if (_currentPage < slideCount - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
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
    final slides = _slides(isArabic);
    final isLastPage = _currentPage == slides.length - 1;

    return Scaffold(
      appBar: AppBar(
        actions: [
          TextButton(
            onPressed: () => context.go(AppRoutes.login),
            child: Text(isArabic ? 'تخطي' : 'Skip'),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: AppSpacing.screenPadding,
          child: Column(
            children: [
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: slides.length,
                  onPageChanged: (index) =>
                      setState(() => _currentPage = index),
                  itemBuilder: (context, index) {
                    final slide = slides[index];
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.xl),
                          decoration: BoxDecoration(
                            color: AppColors.primaryContainer.withAlpha(180),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            slide.icon,
                            size: 72,
                            color: AppColors.primaryLight,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        Text(
                          slide.title,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          slide.subtitle,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(slides.length, (index) {
                  final active = index == _currentPage;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: active ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: active ? AppColors.primary : AppColors.border,
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusFull,
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: AppSpacing.xl),
              SizedBox(
                width: double.infinity,
                child: AppButton(
                  label: isLastPage ? l10n.continueButton : l10n.next,
                  onPressed: () => _onNextPressed(slides.length),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        ),
      ),
    );
  }
}

final class _OnboardingSlide {
  final IconData icon;
  final String title;
  final String subtitle;

  const _OnboardingSlide({
    required this.icon,
    required this.title,
    required this.subtitle,
  });
}
