import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/l10n_extension.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/state/budget_ai_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/data/mock_auth_repository.dart';

/// Settings screen matching BudgetAI Figma Image 9.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.onToggleLanguage,
    required this.currentLocale,
    required this.onToggleTheme,
    required this.themeMode,
    this.authRepository,
  });

  final VoidCallback onToggleLanguage;
  final Locale currentLocale;
  final VoidCallback onToggleTheme;
  final ThemeMode themeMode;
  final MockAuthRepository? authRepository;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final MockAuthRepository _repo;
  bool _ownsRepo = false;

  @override
  void initState() {
    super.initState();
    if (widget.authRepository != null) {
      _repo = widget.authRepository!;
    } else {
      _repo = MockAuthRepository();
      _ownsRepo = true;
    }
  }

  @override
  void dispose() {
    if (_ownsRepo) _repo.dispose();
    super.dispose();
  }

  Future<void> _editProfileName() async {
    final l10n = context.l10n;
    final isArabic = widget.currentLocale.languageCode == 'ar';
    final nameController = TextEditingController(
      text: _repo.currentSession?.displayName ?? '',
    );

    final updatedName = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(isArabic ? 'تعديل الاسم' : 'Edit Profile Name'),
        content: AppTextField(
          controller: nameController,
          labelText: isArabic ? 'الاسم' : 'Name',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(nameController.text.trim()),
            child: Text(l10n.save),
          ),
        ],
      ),
    );
    nameController.dispose();

    if (updatedName == null || updatedName.isEmpty || !mounted) return;
    setState(() {
      _repo.updateDisplayName(updatedName);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isArabic ? 'تم تحديث الاسم بنجاح' : 'Profile updated successfully',
        ),
      ),
    );
  }

  Future<void> _confirmLogout() async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.logout),
        content: Text(l10n.logoutConfirmation),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              l10n.confirm,
              style: const TextStyle(color: AppColors.expense),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    await _repo.signOut();
    if (!mounted) return;
    context.go(AppRoutes.login);
  }

  void _showPrivacyDialog(bool isArabic) {
    final l10n = context.l10n;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          isArabic ? 'الخصوصية وقواعد الأمان' : 'Privacy & Guardrails',
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.ocrDraftNotice),
            const SizedBox(height: 10),
            Text(l10n.aiDisclaimer),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.close),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final controller = BudgetAiScope.of(context);
    final textPrimary = AppColors.adaptiveTextPrimary(context);
    final textSecondary = AppColors.adaptiveTextSecondary(context);

    final session = _repo.currentSession;
    final displayName =
        session?.displayName ?? (isArabic ? 'أحمد محمد' : 'Alex Morgan');
    final email = session?.email ?? 'alex.morgan@budgetai.eg';
    final parts = displayName.trim().split(RegExp(r'\s+'));
    final initials = parts.length >= 2
        ? '${parts[0][0]}${parts[1][0]}'.toUpperCase()
        : (displayName.isNotEmpty ? displayName[0].toUpperCase() : 'B');

    final activeCount = controller.activeAccounts.length;

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: BudgetAiHeader(
                subtitle: l10n.settings,
                onNotificationsTap: () {},
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
              sliver: SliverList.list(
                children: [
                  Text(
                    l10n.settings,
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
                        ? 'الملف الشخصي والتفضيلات والخصوصية.'
                        : 'Profile, preferences and privacy.',
                    style: TextStyle(color: textSecondary, fontSize: 12.5),
                  ),
                  const SizedBox(height: 14),

                  // 1. Profile Card
                  FigmaCard(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 25,
                          backgroundColor: AppColors.primary,
                          child: Text(
                            initials,
                            style: const TextStyle(
                              color: AppColors.onPrimary,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                displayName,
                                style: TextStyle(
                                  color: textPrimary,
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                email,
                                style: TextStyle(
                                  color: textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        InkWell(
                          onTap: _editProfileName,
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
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
                              Icons.edit_outlined,
                              size: 16,
                              color: textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // 2. LANGUAGE Section
                  Text(
                    isArabic ? 'اللغة' : 'LANGUAGE',
                    style: TextStyle(
                      color: textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.7,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.adaptiveCard(context),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: AppColors.adaptiveBorder(context),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: isArabic ? widget.onToggleLanguage : null,
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 9),
                              decoration: BoxDecoration(
                                color: !isArabic
                                    ? AppColors.adaptiveElevated(context)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                'English (LTR)',
                                style: TextStyle(
                                  color: !isArabic
                                      ? textPrimary
                                      : textSecondary,
                                  fontSize: 13,
                                  fontWeight: !isArabic
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: !isArabic ? widget.onToggleLanguage : null,
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 9),
                              decoration: BoxDecoration(
                                color: isArabic
                                    ? AppColors.adaptiveElevated(context)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                'العربية (RTL)',
                                style: TextStyle(
                                  color: isArabic ? textPrimary : textSecondary,
                                  fontSize: 13,
                                  fontWeight: isArabic
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  InfoBanner(
                    message: isArabic
                        ? 'يتحول اتجاه التطبيق تلقائياً عند تغيير اللغة.'
                        : 'The app layout switches direction automatically when you change the language.',
                  ),
                  const SizedBox(height: 18),

                  // 3. DISPLAY Section
                  Text(
                    isArabic ? 'المظهر والعرض' : 'DISPLAY',
                    style: TextStyle(
                      color: textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.7,
                    ),
                  ),
                  const SizedBox(height: 8),
                  FigmaCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        ListTile(
                          leading: Icon(
                            isDark
                                ? Icons.dark_mode_outlined
                                : Icons.light_mode_outlined,
                            color: textSecondary,
                            size: 20,
                          ),
                          title: Text(
                            isArabic ? 'المظهر' : 'Theme',
                            style: TextStyle(
                              color: textPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                isDark
                                    ? (isArabic ? 'داكن' : 'Dark')
                                    : (isArabic ? 'فاتح' : 'Light'),
                                style: TextStyle(
                                  color: textSecondary,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                Icons.chevron_right_rounded,
                                color: textSecondary,
                                size: 20,
                              ),
                            ],
                          ),
                          onTap: widget.onToggleTheme,
                        ),
                        Divider(
                          height: 1,
                          color: AppColors.adaptiveBorder(context),
                        ),
                        ListTile(
                          leading: Icon(
                            Icons.attach_money_rounded,
                            color: textSecondary,
                            size: 20,
                          ),
                          title: Text(
                            isArabic ? 'تنسيق العملة' : 'Currency format',
                            style: TextStyle(
                              color: textPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                controller.currencyFormat ==
                                        DisplayCurrencyFormat.usd
                                    ? 'USD (\$)'
                                    : (isArabic ? 'ج.م (EGP)' : 'EGP (ج.م)'),
                                style: TextStyle(
                                  color: textSecondary,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                Icons.chevron_right_rounded,
                                color: textSecondary,
                                size: 20,
                              ),
                            ],
                          ),
                          onTap: () {
                            controller.setCurrencyFormat(
                              controller.currencyFormat ==
                                      DisplayCurrencyFormat.egp
                                  ? DisplayCurrencyFormat.usd
                                  : DisplayCurrencyFormat.egp,
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  InfoBanner(
                    message: isArabic
                        ? 'تغيير تنسيق العرض لا يقوم بتحويل قيم المعاملات المخزنة.'
                        : 'Changing the display format does not convert your stored transaction amounts.',
                  ),
                  const SizedBox(height: 18),

                  // 4. NOTIFICATIONS Section
                  Text(
                    isArabic ? 'الإشعارات' : 'NOTIFICATIONS',
                    style: TextStyle(
                      color: textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.7,
                    ),
                  ),
                  const SizedBox(height: 8),
                  FigmaCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        SwitchListTile(
                          secondary: Icon(
                            Icons.notifications_none_rounded,
                            color: textSecondary,
                            size: 20,
                          ),
                          title: Text(
                            isArabic ? 'تنبيهات الميزانية' : 'Budget alerts',
                            style: TextStyle(
                              color: textPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            isArabic
                                ? 'نبهني عند الاقتراب من الحدود'
                                : 'Warn me near my limits',
                            style: TextStyle(
                              color: textSecondary,
                              fontSize: 11.5,
                            ),
                          ),
                          value: controller.budgetAlertsEnabled,
                          activeThumbColor: Colors.white,
                          activeTrackColor: AppColors.primary,
                          onChanged: controller.toggleBudgetAlerts,
                        ),
                        Divider(
                          height: 1,
                          color: AppColors.adaptiveBorder(context),
                        ),
                        SwitchListTile(
                          secondary: Icon(
                            Icons.auto_awesome,
                            color: textSecondary,
                            size: 20,
                          ),
                          title: Text(
                            isArabic
                                ? 'ملخص الذكاء الأسبوعي'
                                : 'Weekly AI summary',
                            style: TextStyle(
                              color: textPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            isArabic
                                ? 'رؤى مبنية على بياناتك الموثقة'
                                : 'Insights from your verified data',
                            style: TextStyle(
                              color: textSecondary,
                              fontSize: 11.5,
                            ),
                          ),
                          value: controller.weeklyAiSummaryEnabled,
                          activeThumbColor: Colors.white,
                          activeTrackColor: AppColors.primary,
                          onChanged: controller.toggleWeeklyAiSummary,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // 5. DATA & PRIVACY Section
                  Text(
                    isArabic ? 'البيانات والخصوصية' : 'DATA & PRIVACY',
                    style: TextStyle(
                      color: textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.7,
                    ),
                  ),
                  const SizedBox(height: 8),
                  FigmaCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        ListTile(
                          leading: Icon(
                            Icons.account_balance_wallet_outlined,
                            color: textSecondary,
                            size: 20,
                          ),
                          title: Text(
                            l10n.accounts,
                            style: TextStyle(
                              color: textPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                isArabic
                                    ? '$activeCount نشطة'
                                    : '$activeCount active',
                                style: TextStyle(
                                  color: textSecondary,
                                  fontSize: 12.5,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                Icons.chevron_right_rounded,
                                color: textSecondary,
                                size: 20,
                              ),
                            ],
                          ),
                          onTap: () => context.push(AppRoutes.accountsList),
                        ),
                        Divider(
                          height: 1,
                          color: AppColors.adaptiveBorder(context),
                        ),
                        ListTile(
                          leading: Icon(
                            Icons.upload_file_outlined,
                            color: textSecondary,
                            size: 20,
                          ),
                          title: Text(
                            isArabic
                                ? 'استيراد معاملات (CSV)'
                                : 'Import transactions (CSV)',
                            style: TextStyle(
                              color: textPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            color: textSecondary,
                            size: 20,
                          ),
                          onTap: () => context.push(AppRoutes.importCsv),
                        ),
                        Divider(
                          height: 1,
                          color: AppColors.adaptiveBorder(context),
                        ),
                        ListTile(
                          leading: Icon(
                            Icons.repeat_rounded,
                            color: textSecondary,
                            size: 20,
                          ),
                          title: Text(
                            l10n.recurringBills,
                            style: TextStyle(
                              color: textPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            color: textSecondary,
                            size: 20,
                          ),
                          onTap: () => context.push(AppRoutes.recurringBills),
                        ),
                        Divider(
                          height: 1,
                          color: AppColors.adaptiveBorder(context),
                        ),
                        ListTile(
                          leading: Icon(
                            Icons.shield_outlined,
                            color: textSecondary,
                            size: 20,
                          ),
                          title: Text(
                            isArabic
                                ? 'معلومات الخصوصية'
                                : 'Privacy information',
                            style: TextStyle(
                              color: textPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            color: textSecondary,
                            size: 20,
                          ),
                          onTap: () => _showPrivacyDialog(isArabic),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // 6. Sign Out Button
                  FigmaOutlineButton(
                    label: l10n.logout,
                    icon: const Icon(Icons.logout_rounded),
                    color: AppColors.expense,
                    borderColor: AppColors.expense.withAlpha(110),
                    onPressed: _confirmLogout,
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: Text(
                      isArabic
                          ? 'BudgetAI v1.0 · بياناتك المالية تبقى خاصة.'
                          : 'BudgetAI v1.0 · Your financial data stays private.',
                      style: TextStyle(
                        color: AppColors.adaptiveTextMuted(context),
                        fontSize: 11.5,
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
