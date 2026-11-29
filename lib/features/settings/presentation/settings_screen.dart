import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/l10n_extension.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/data/mock_auth_repository.dart';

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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final session = _repo.currentSession;
    final displayName =
        session?.displayName ?? (isArabic ? 'أحمد محمد' : 'Ahmed Mohamed');
    final email = session?.email ?? 'ahmed@budgetai.eg';
    final initial = displayName.isNotEmpty ? displayName[0].toUpperCase() : 'B';

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settings)),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          // Profile Card
          AppCard(
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: AppColors.primaryContainer,
                  child: Text(
                    initial,
                    style: const TextStyle(
                      color: AppColors.primaryLight,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(email, style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: l10n.edit,
                  icon: const Icon(
                    Icons.edit_outlined,
                    color: AppColors.primary,
                  ),
                  onPressed: _editProfileName,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Appearance & Language Preferences
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                SwitchListTile(
                  secondary: Icon(
                    isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                    color: AppColors.primary,
                  ),
                  title: Text(isArabic ? 'الوضع الداكن' : 'Dark Mode'),
                  subtitle: Text(
                    isDark
                        ? (isArabic ? 'مُفعّل' : 'Enabled')
                        : (isArabic ? 'الوضع الفاتح' : 'Light Mode'),
                  ),
                  value: isDark,
                  activeThumbColor: AppColors.primary,
                  onChanged: (_) => widget.onToggleTheme(),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.language, color: AppColors.primary),
                  title: Text(l10n.currentLanguage),
                  subtitle: Text(isArabic ? 'العربية (مصر)' : 'English (US)'),
                  trailing: TextButton(
                    onPressed: widget.onToggleLanguage,
                    child: Text(l10n.switchLanguage),
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(
                    Icons.payments_outlined,
                    color: AppColors.primary,
                  ),
                  title: Text(
                    isArabic ? 'العملة الافتراضية' : 'Default Currency',
                  ),
                  trailing: Chip(
                    label: Text(l10n.currencyEGP),
                    backgroundColor: AppColors.primaryContainer,
                    labelStyle: const TextStyle(
                      color: AppColors.primaryLight,
                      fontWeight: FontWeight.w600,
                    ),
                    side: BorderSide.none,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Security & Guardrails Info
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.verified_user_outlined,
                      color: AppColors.primary,
                      size: 20,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      isArabic
                          ? 'قواعد الأمان والدقة'
                          : 'Security & Guardrails',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.ocrDraftNotice,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  l10n.aiDisclaimer,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Logout Action
          AppButton(
            label: l10n.logout,
            variant: AppButtonVariant.outline,
            icon: const Icon(Icons.logout_rounded, size: 18),
            onPressed: _confirmLogout,
          ),
        ],
      ),
    );
  }
}
