import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/l10n_extension.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../auth/presentation/auth_error_localizer.dart';

/// BudgetAI Settings screen matching Figma node `4025:2`.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.onToggleLanguage,
    required this.currentLocale,
    required this.onToggleTheme,
    required this.themeMode,
    required this.authController,
  });

  final VoidCallback onToggleLanguage;
  final Locale currentLocale;
  final VoidCallback onToggleTheme;
  final ThemeMode themeMode;
  final AuthController authController;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  AuthController get _authController => widget.authController;
  bool _budgetAlerts = true;
  bool _weeklyAiSummary = false;

  Future<void> _editProfileName() async {
    final l10n = context.l10n;
    final isArabic = widget.currentLocale.languageCode == 'ar';

    final updatedName = await showDialog<String>(
      context: context,
      builder: (_) => _EditProfileNameDialog(
        initialName: _authController.session?.displayName ?? '',
        title: isArabic ? 'تعديل الاسم' : 'Edit Profile Name',
        label: isArabic ? 'الاسم' : 'Name',
        cancelLabel: l10n.cancel,
        saveLabel: l10n.save,
      ),
    );

    if (updatedName == null || updatedName.isEmpty || !mounted) return;
    final ok = await _authController.updateDisplayName(updatedName);
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.authDisplayNameUpdated)));
    } else if (_authController.failureCode != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            localizeAuthFailure(l10n, _authController.failureCode!),
          ),
        ),
      );
    }
  }

  Future<void> _showPrivacyDialog() async {
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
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
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.done),
          ),
        ],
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
              style: const TextStyle(color: AppColors.expenseSoft),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final ok = await _authController.signOut();
    if (!mounted) return;
    if (!ok) {
      final code = _authController.failureCode;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            code != null
                ? localizeAuthFailure(l10n, code)
                : l10n.authSignOutFailed,
          ),
        ),
      );
      return;
    }
    context.go(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ListenableBuilder(
      listenable: _authController,
      builder: (context, _) {
        final session = _authController.session;
        final displayName =
            session?.displayName ?? (isArabic ? 'مستخدم BudgetAI' : 'BudgetAI');
        final email = session?.email ?? '';
        final initials = displayName.trim().isNotEmpty
            ? displayName.trim().substring(0, 1).toUpperCase()
            : 'B';

        return Scaffold(
          backgroundColor: isDark
              ? AppColors.background
              : AppColors.lightBackground,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                FigmaTabHeader(
                  subtitle: l10n.settings,
                  trailing: IconButton(
                    onPressed: _showPrivacyDialog,
                    icon: Icon(
                      Icons.notifications_none_rounded,
                      size: 21,
                      color: isDark
                          ? AppColors.textPrimary
                          : AppColors.lightTextPrimary,
                    ),
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
                    children: [
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 448),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                l10n.settings,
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
                                    ? 'إدارة حسابك، اللغة، المظهر، وخصوصية بياناتك.'
                                    : 'Manage your profile, language, appearance, and data.',
                                style: TextStyle(
                                  fontSize: AppTypography.fontBodySm,
                                  color: isDark
                                      ? AppColors.textSecondary
                                      : AppColors.lightTextSecondary,
                                ),
                              ),
                              const SizedBox(height: 18),

                              // Profile Card
                              GlassCard(
                                padding: const EdgeInsets.all(16),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 56,
                                      height: 56,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        gradient: AppColors.primaryGradient,
                                      ),
                                      child: Center(
                                        child: Text(
                                          initials,
                                          style: const TextStyle(
                                            color: AppColors.onPrimary,
                                            fontSize: AppTypography.fontHeading,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            displayName,
                                            style: TextStyle(
                                              fontSize:
                                                  AppTypography.fontTitleSm,
                                              fontWeight: FontWeight.w600,
                                              color: isDark
                                                  ? AppColors.textPrimary
                                                  : AppColors.lightTextPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            email,
                                            style: const TextStyle(
                                              fontSize:
                                                  AppTypography.fontBodySm,
                                              color: AppColors.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Material(
                                      color: isDark
                                          ? AppColors.surfaceElevated
                                          : AppColors.lightBackground,
                                      shape: const CircleBorder(),
                                      child: InkWell(
                                        onTap: _editProfileName,
                                        customBorder: const CircleBorder(),
                                        child: Container(
                                          width: 34,
                                          height: 34,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: isDark
                                                  ? AppColors.border
                                                  : AppColors.lightBorder,
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.edit_outlined,
                                            size: 16,
                                            color: AppColors.primaryLight,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 20),

                              // Language Section
                              Text(
                                isArabic ? 'اللغة واتجاه التطبيق' : 'LANGUAGE',
                                style: const TextStyle(
                                  fontSize: AppTypography.fontCaptionSm,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.8,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? AppColors.surface
                                      : AppColors.lightSurface,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: isDark
                                        ? AppColors.border
                                        : AppColors.lightBorder,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    _LangSegment(
                                      label: 'English (LTR)',
                                      active: !isArabic,
                                      onTap: () {
                                        if (isArabic) widget.onToggleLanguage();
                                      },
                                    ),
                                    _LangSegment(
                                      label: 'العربية (مصر)',
                                      active: isArabic,
                                      onTap: () {
                                        if (!isArabic) {
                                          widget.onToggleLanguage();
                                        }
                                      },
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                              _InfoBannerNote(
                                text: isArabic
                                    ? 'يتحوّل اتجاه الواجهة تلقائياً بين اليمين لليسار (RTL) واليسار لليمين (LTR).'
                                    : 'The app layout switches direction automatically between LTR and RTL.',
                              ),
                              const SizedBox(height: 20),

                              // Display Section
                              Text(
                                isArabic ? 'المظهر والعملة' : 'DISPLAY',
                                style: const TextStyle(
                                  fontSize: AppTypography.fontCaptionSm,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.8,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 10),
                              GlassCard(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 4,
                                ),
                                child: Column(
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 8,
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            isDark
                                                ? Icons.dark_mode_outlined
                                                : Icons.light_mode_outlined,
                                            size: 19,
                                            color: AppColors.primaryLight,
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  isArabic
                                                      ? (isDark
                                                            ? 'الوضع الداكن'
                                                            : 'الوضع الفاتح')
                                                      : (isDark
                                                            ? 'Dark Mode'
                                                            : 'Light Mode'),
                                                  style: TextStyle(
                                                    fontSize:
                                                        AppTypography.fontBody,
                                                    fontWeight: FontWeight.w600,
                                                    color: isDark
                                                        ? AppColors.textPrimary
                                                        : AppColors
                                                              .lightTextPrimary,
                                                  ),
                                                ),
                                                Text(
                                                  isArabic ? 'المظهر' : 'Theme',
                                                  style: const TextStyle(
                                                    fontSize: AppTypography
                                                        .fontCaption,
                                                    color: AppColors.textMuted,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Switch(
                                            key: const Key(
                                              'settings_theme_switch',
                                            ),
                                            value: isDark,
                                            activeThumbColor:
                                                AppColors.primaryDark,
                                            activeTrackColor: AppColors.primary,
                                            onChanged: (_) =>
                                                widget.onToggleTheme(),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Divider(
                                      color: AppColors.borderSubtle,
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 12,
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.payments_outlined,
                                            size: 19,
                                            color: AppColors.primaryLight,
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Text(
                                              isArabic
                                                  ? 'العملة الافتراضية'
                                                  : 'Currency format',
                                              style: TextStyle(
                                                fontSize:
                                                    AppTypography.fontBody,
                                                fontWeight: FontWeight.w500,
                                                color: isDark
                                                    ? AppColors.textPrimary
                                                    : AppColors
                                                          .lightTextPrimary,
                                              ),
                                            ),
                                          ),
                                          Text(
                                            isArabic
                                                ? 'ج.م (EGP)'
                                                : 'EGP (ج.م)',
                                            style: const TextStyle(
                                              fontSize:
                                                  AppTypography.fontBodySm,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.primaryLight,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                              _InfoBannerNote(
                                text: isArabic
                                    ? 'تغيير تنسيق العرض لا يعدّل القيم المالية المخزنة بالقرش.'
                                    : 'Changing the display format never alters stored integer balances.',
                              ),
                              const SizedBox(height: 20),

                              // Notifications Section
                              Text(
                                isArabic ? 'التنبيهات' : 'NOTIFICATIONS',
                                style: const TextStyle(
                                  fontSize: AppTypography.fontCaptionSm,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.8,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 10),
                              GlassCard(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 4,
                                ),
                                child: Column(
                                  children: [
                                    _NotificationToggleRow(
                                      icon: Icons.notifications_active_outlined,
                                      title: isArabic
                                          ? 'تنبيهات الميزانية'
                                          : 'Budget alerts',
                                      subtitle: isArabic
                                          ? 'نبّهني عند الاقتراب من الحد الأقصى'
                                          : 'Warn me near my limits',
                                      value: _budgetAlerts,
                                      onChanged: (v) =>
                                          setState(() => _budgetAlerts = v),
                                    ),
                                    const Divider(
                                      color: AppColors.borderSubtle,
                                    ),
                                    _NotificationToggleRow(
                                      icon: Icons.auto_awesome_rounded,
                                      title: isArabic
                                          ? 'ملخص الذكاء الاصطناعي الأسبوعي'
                                          : 'Weekly AI summary',
                                      subtitle: isArabic
                                          ? 'رؤى من معاملاتك المؤكدة فقط'
                                          : 'Insights from your verified transactions',
                                      value: _weeklyAiSummary,
                                      onChanged: (v) =>
                                          setState(() => _weeklyAiSummary = v),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 20),

                              // Data & Privacy Section
                              Text(
                                isArabic
                                    ? 'البيانات والخصوصية'
                                    : 'DATA & PRIVACY',
                                style: const TextStyle(
                                  fontSize: AppTypography.fontCaptionSm,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.8,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 10),
                              GlassCard(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 4,
                                ),
                                child: Column(
                                  children: [
                                    _SettingsLinkRow(
                                      icon:
                                          Icons.account_balance_wallet_outlined,
                                      title: l10n.accounts,
                                      trailingText: isArabic
                                          ? '4 نشطة'
                                          : '4 active',
                                      onTap: () =>
                                          context.push(AppRoutes.accountsList),
                                    ),
                                    const Divider(
                                      color: AppColors.borderSubtle,
                                    ),
                                    _SettingsLinkRow(
                                      icon: Icons.auto_awesome_outlined,
                                      title: isArabic
                                          ? 'المساعد المالي الذكي (AI)'
                                          : 'AI Financial Assistant',
                                      onTap: () =>
                                          context.push(AppRoutes.aiChat),
                                    ),
                                    const Divider(
                                      color: AppColors.borderSubtle,
                                    ),
                                    _SettingsLinkRow(
                                      icon: Icons.repeat_rounded,
                                      title: isArabic
                                          ? 'الفواتير والاشتراكات المتكررة'
                                          : 'Recurring Bills & Subscriptions',
                                      onTap: () => context.push(
                                        AppRoutes.recurringBills,
                                      ),
                                    ),
                                    const Divider(
                                      color: AppColors.borderSubtle,
                                    ),
                                    _SettingsLinkRow(
                                      icon: Icons.document_scanner_outlined,
                                      title: isArabic
                                          ? 'ماسح الفواتير (مسودة OCR)'
                                          : 'OCR Receipt Draft Scanner',
                                      onTap: () => context.push(
                                        AppRoutes.ocrDraftScanner,
                                      ),
                                    ),
                                    const Divider(
                                      color: AppColors.borderSubtle,
                                    ),
                                    _SettingsLinkRow(
                                      icon: Icons.pie_chart_outline_rounded,
                                      title: isArabic
                                          ? 'إدارة الميزانيات السريعة'
                                          : 'Quick Budgets Manager',
                                      onTap: () =>
                                          context.push(AppRoutes.simpleBudgets),
                                    ),
                                    const Divider(
                                      color: AppColors.borderSubtle,
                                    ),
                                    _SettingsLinkRow(
                                      icon: Icons.upload_file_outlined,
                                      title: isArabic
                                          ? 'استيراد معاملات (CSV)'
                                          : 'Import transactions (CSV)',
                                      onTap: () =>
                                          context.push(AppRoutes.importCsv),
                                    ),
                                    const Divider(
                                      color: AppColors.borderSubtle,
                                    ),
                                    _SettingsLinkRow(
                                      icon: Icons.shield_outlined,
                                      title: isArabic
                                          ? 'معلومات الخصوصية والأمان'
                                          : 'Privacy information',
                                      onTap: _showPrivacyDialog,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 20),

                              // Logout Button
                              GlassCard(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                borderColor: AppColors.expenseSoftBorder,
                                onTap: _confirmLogout,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.logout_rounded,
                                      size: 18,
                                      color: AppColors.expenseSoft,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      l10n.logout,
                                      style: const TextStyle(
                                        fontSize: AppTypography.fontBodyLg,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.expenseSoft,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                isArabic
                                    ? 'BudgetAI v1.0 · بياناتك المالية تبقى خاصة وآمنة.'
                                    : 'BudgetAI v1.0 · Your financial data stays private.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: AppTypography.fontCaption,
                                  color: AppColors.textMuted,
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
      },
    );
  }
}

class _LangSegment extends StatelessWidget {
  const _LangSegment({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: active
                ? (isDark
                      ? AppColors.surfaceElevated
                      : AppColors.primaryContainer)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: AppTypography.fontBodySm,
              fontWeight: active ? FontWeight.w600 : FontWeight.w500,
              color: active
                  ? (isDark ? AppColors.textPrimary : AppColors.primaryDark)
                  : AppColors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoBannerNote extends StatelessWidget {
  const _InfoBannerNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.surfaceElevated.withValues(alpha: 0.5)
            : AppColors.lightSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isDark ? AppColors.borderSubtle : AppColors.lightBorder,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Icons.info_outline_rounded,
              size: 14,
              color: AppColors.primaryLight,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: AppTypography.fontCaption,
                height: 1.4,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationToggleRow extends StatelessWidget {
  const _NotificationToggleRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 19, color: AppColors.primaryLight),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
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
                  subtitle,
                  style: const TextStyle(
                    fontSize: AppTypography.fontCaption,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Checkbox(
            value: value,
            activeColor: AppColors.primary,
            onChanged: (v) => onChanged(v ?? false),
          ),
        ],
      ),
    );
  }
}

class _SettingsLinkRow extends StatelessWidget {
  const _SettingsLinkRow({
    required this.icon,
    required this.title,
    this.trailingText,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String? trailingText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Icon(icon, size: 19, color: AppColors.primaryLight),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: AppTypography.fontBody,
                  fontWeight: FontWeight.w500,
                  color: isDark
                      ? AppColors.textPrimary
                      : AppColors.lightTextPrimary,
                ),
              ),
            ),
            if (trailingText != null) ...[
              Text(
                trailingText!,
                style: const TextStyle(
                  fontSize: AppTypography.fontBodySm,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(width: 6),
            ],
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _EditProfileNameDialog extends StatefulWidget {
  const _EditProfileNameDialog({
    required this.initialName,
    required this.title,
    required this.label,
    required this.cancelLabel,
    required this.saveLabel,
  });

  final String initialName;
  final String title;
  final String label;
  final String cancelLabel;
  final String saveLabel;

  @override
  State<_EditProfileNameDialog> createState() => _EditProfileNameDialogState();
}

class _EditProfileNameDialogState extends State<_EditProfileNameDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: AppTextField(
        controller: _controller,
        labelText: widget.label,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(widget.cancelLabel),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: Text(widget.saveLabel),
        ),
      ],
    );
  }
}
