import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/money/money.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';

/// BudgetAI Accounts screen matching Figma node `4023:281`.
class AccountsListScreen extends StatefulWidget {
  const AccountsListScreen({super.key});

  @override
  State<AccountsListScreen> createState() => _AccountsListScreenState();
}

class _AccountsListScreenState extends State<AccountsListScreen> {
  bool _showArchived = false;

  final List<_TrackedAccountItem> _accounts = [
    const _TrackedAccountItem(
      nameEn: 'Chase Sapphire Reserve',
      nameAr: 'حساب البنك التجاري CIB',
      typeEn: 'Checking',
      typeAr: 'حساب جاري',
      minorUnits: 842000,
      metaEn: '••4821 · 42 transactions',
      metaAr: '••4821 · 42 معاملة',
      icon: Icons.credit_card_rounded,
      accentColor: AppColors.primaryLight,
    ),
    const _TrackedAccountItem(
      nameEn: 'Savings Vault',
      nameAr: 'خزنة الادخار',
      typeEn: 'Savings',
      typeAr: 'توفير',
      minorUnits: 1230040,
      metaEn: '18 transactions',
      metaAr: '18 معاملة',
      icon: Icons.savings_outlined,
      accentColor: AppColors.mint,
    ),
    const _TrackedAccountItem(
      nameEn: 'Cash Wallet',
      nameAr: 'محفظة الكاش',
      typeEn: 'Cash',
      typeAr: 'نقدي',
      minorUnits: 113000,
      metaEn: '27 transactions',
      metaAr: '27 معاملة',
      icon: Icons.account_balance_wallet_outlined,
      accentColor: AppColors.warning,
    ),
    const _TrackedAccountItem(
      nameEn: 'Emergency Fund',
      nameAr: 'صندوق الطوارئ',
      typeEn: 'Other',
      typeAr: 'أخرى',
      minorUnits: 300000,
      metaEn: '4 transactions',
      metaAr: '4 معاملات',
      icon: Icons.home_outlined,
      accentColor: AppColors.primaryLight,
    ),
  ];

  Future<void> _openCreateAccount() async {
    final result = await context.push<Map<String, dynamic>>(
      AppRoutes.createAccount,
    );
    if (result == null || !mounted) return;
    final name = result['name'] as String? ?? '';
    final minorUnits = result['minorUnits'] as int? ?? 0;
    final typeEn = result['typeEn'] as String? ?? 'Checking';
    final typeAr = result['typeAr'] as String? ?? 'حساب جاري';

    if (name.isEmpty) return;
    setState(() {
      _accounts.add(
        _TrackedAccountItem(
          nameEn: name,
          nameAr: name,
          typeEn: typeEn,
          typeAr: typeAr,
          minorUnits: minorUnits,
          metaEn: '0 transactions',
          metaAr: '0 معاملات',
          icon: _iconForType(typeEn),
          accentColor: _colorForType(typeEn),
        ),
      );
    });
  }

  IconData _iconForType(String typeEn) {
    return switch (typeEn) {
      'Cash' => Icons.account_balance_wallet_outlined,
      'Savings' => Icons.savings_outlined,
      'Other' => Icons.home_outlined,
      _ => Icons.credit_card_rounded,
    };
  }

  Color _colorForType(String typeEn) {
    return switch (typeEn) {
      'Cash' => AppColors.warning,
      'Savings' => AppColors.mint,
      _ => AppColors.primaryLight,
    };
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final localeCode = isArabic ? 'ar' : 'en';

    final totalMinor = _accounts.fold<int>(0, (sum, a) => sum + a.minorUnits);
    final totalBalance = Money.fromMinorUnits(totalMinor);

    return Scaffold(
      backgroundColor: isDark ? AppColors.background : AppColors.lightBackground,
      body: SafeArea(
        child: Column(
          children: [
            FigmaTabHeader(
              subtitle: isArabic ? 'الحسابات' : 'Accounts',
              leadingBack: context.canPop(),
              onBack: () => context.pop(),
              trailing: IconButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        isArabic
                            ? 'جميع أرصدة حساباتك محدّثة'
                            : 'All tracked account balances are up to date',
                      ),
                    ),
                  );
                },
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
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 448),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          isArabic ? 'الحسابات' : 'Accounts',
                          style: TextStyle(
                            fontSize: 28,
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
                              ? 'أرصدتك المتابعة يدوياً في مكان واحد.'
                              : 'Manually tracked balances in one place.',
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark
                                ? AppColors.textSecondary
                                : AppColors.lightTextSecondary,
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Hero Total Tracked Balance Card
                        GlassCard(
                          padding: const EdgeInsets.all(18),
                          borderColor: AppColors.primary.withValues(alpha: 0.25),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isArabic
                                    ? 'إجمالي الرصيد المتابع'
                                    : 'TOTAL TRACKED BALANCE',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.8,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 10,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    totalBalance.format(localeCode),
                                    style: TextStyle(
                                      fontSize: 30,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.6,
                                      color: isDark
                                          ? AppColors.textPrimary
                                          : AppColors.lightTextPrimary,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryContainer,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      isArabic
                                          ? '${_accounts.length} نشطة'
                                          : '${_accounts.length} active',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.primaryLight,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Padding(
                                    padding: EdgeInsets.only(top: 2),
                                    child: Icon(
                                      Icons.info_outline_rounded,
                                      size: 14,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      isArabic
                                          ? 'الرصيد الحالي عبر الحسابات النشطة (الرصيد الافتتاحي + المعاملات). يختلف عن صافي الدخل الشهري.'
                                          : 'Current balance across active accounts (opening balance + transactions). Not the same as monthly income minus expenses.',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        height: 1.45,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        Text(
                          isArabic ? 'الحسابات النشطة' : 'ACTIVE ACCOUNTS',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.8,
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 10),

                        // Active account cards
                        for (final account in _accounts) ...[
                          _AccountTileCard(
                            account: account,
                            isArabic: isArabic,
                            localeCode: localeCode,
                            onTap: () => context.go(AppRoutes.transactions),
                          ),
                          const SizedBox(height: 12),
                        ],

                        // Archived accounts expandable card
                        GlassCard(
                          padding: const EdgeInsets.all(14),
                          onTap: () =>
                              setState(() => _showArchived = !_showArchived),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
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
                                    child: const Icon(
                                      Icons.archive_outlined,
                                      size: 18,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          isArabic
                                              ? 'الحسابات المؤرشفة (1)'
                                              : 'Archived accounts (1)',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: isDark
                                                ? AppColors.textPrimary
                                                : AppColors.lightTextPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          isArabic
                                              ? 'لا تزال مضمّنة في التقارير التاريخية'
                                              : 'Still included in historical reports',
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    _showArchived
                                        ? Icons.keyboard_arrow_down_rounded
                                        : Icons.chevron_right_rounded,
                                    color: AppColors.textMuted,
                                  ),
                                ],
                              ),
                              if (_showArchived) ...[
                                const SizedBox(height: 12),
                                const Divider(color: AppColors.borderSubtle),
                                const SizedBox(height: 10),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      isArabic
                                          ? 'محفظة فودافون كاش قديمة'
                                          : 'Old Vodafone Cash Wallet',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    Text(
                                      Money.fromMinorUnits(0).format(localeCode),
                                      style: AppTypography.mono(
                                        fontSize: 13,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        GradientPrimaryButton(
                          label: isArabic ? 'إضافة حساب' : 'Add Account',
                          leadingIcon: const Icon(
                            Icons.add_rounded,
                            size: 20,
                            color: AppColors.onPrimary,
                          ),
                          onPressed: _openCreateAccount,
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

class _AccountTileCard extends StatelessWidget {
  const _AccountTileCard({
    required this.account,
    required this.isArabic,
    required this.localeCode,
    required this.onTap,
  });

  final _TrackedAccountItem account;
  final bool isArabic;
  final String localeCode;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final money = Money.fromMinorUnits(account.minorUnits);

    return GlassCard(
      padding: const EdgeInsets.all(14),
      onTap: onTap,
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
                color: isDark ? AppColors.border : AppColors.lightBorder,
              ),
            ),
            child: Icon(account.icon, size: 19, color: account.accentColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isArabic ? account.nameAr : account.nameEn,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? AppColors.textPrimary
                        : AppColors.lightTextPrimary,
                  ),
                ),
                const SizedBox(height: 5),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    isArabic ? account.typeAr : account.typeEn,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryLight,
                    ),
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
                money.format(localeCode),
                style: AppTypography.mono(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: isDark
                      ? AppColors.textPrimary
                      : AppColors.lightTextPrimary,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                isArabic ? account.metaAr : account.metaEn,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

final class _TrackedAccountItem {
  const _TrackedAccountItem({
    required this.nameEn,
    required this.nameAr,
    required this.typeEn,
    required this.typeAr,
    required this.minorUnits,
    required this.metaEn,
    required this.metaAr,
    required this.icon,
    required this.accentColor,
  });

  final String nameEn;
  final String nameAr;
  final String typeEn;
  final String typeAr;
  final int minorUnits;
  final String metaEn;
  final String metaAr;
  final IconData icon;
  final Color accentColor;
}
