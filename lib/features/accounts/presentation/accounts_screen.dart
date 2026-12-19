import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/l10n_extension.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/state/budget_ai_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/figma_components.dart';
import '../domain/account.dart';

/// Accounts management screen matching BudgetAI Figma Image 13.
class AccountsScreen extends StatefulWidget {
  const AccountsScreen({
    super.key,
    this.onToggleLanguage,
    this.currentLocale,
  });

  final VoidCallback? onToggleLanguage;
  final Locale? currentLocale;

  @override
  State<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends State<AccountsScreen> {
  bool _showArchived = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final controller = BudgetAiScope.of(context);
    final textPrimary = AppColors.adaptiveTextPrimary(context);
    final textSecondary = AppColors.adaptiveTextSecondary(context);

    final active = controller.activeAccounts;
    final archived = controller.archivedAccounts;
    final totalBalance = controller.totalTrackedBalance;

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: context.canPop()
                  ? FigmaSubHeader(title: l10n.accounts)
                  : BudgetAiHeader(
                      subtitle: l10n.accounts,
                      onNotificationsTap: () {},
                    ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              sliver: SliverList.list(
                children: [
                  Text(
                    l10n.accounts,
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
                        ? 'أرصدتك المتتبعة يدوياً في مكان واحد.'
                        : 'Manually tracked balances in one place.',
                    style: TextStyle(color: textSecondary, fontSize: 12.5),
                  ),
                  const SizedBox(height: 14),

                  // TOTAL TRACKED BALANCE Card
                  FigmaCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isArabic
                              ? 'إجمالي الرصيد المتتبع'
                              : 'TOTAL TRACKED BALANCE',
                          style: TextStyle(
                            color: textSecondary,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.7,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                controller.formatMoney(
                                  totalBalance,
                                  isArabic: isArabic,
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
                            ),
                            const SizedBox(width: 10),
                            StatusPill(
                              label: isArabic
                                  ? '${active.length} نشطة'
                                  : '${active.length} active',
                              color: AppColors.textSecondary,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              size: 15,
                              color: textSecondary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                isArabic
                                    ? 'الرصيد الحالي عبر الحسابات النشطة (الرصيد الافتتاحي + المعاملات). يختلف عن صافي الدخل والمصروفات الشهرية.'
                                    : 'Current balance across active accounts (opening balance + transactions). Not the same as monthly income minus expenses.',
                                style: TextStyle(
                                  color: textSecondary,
                                  fontSize: 11.5,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  Text(
                    isArabic ? 'الحسابات النشطة' : 'ACTIVE ACCOUNTS',
                    style: TextStyle(
                      color: textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.7,
                    ),
                  ),
                  const SizedBox(height: 10),

                  ...active.map((acc) {
                    final balance = controller.accountBalance(acc);
                    final txCount = controller.transactionCountForAccount(
                      acc.id,
                    );
                    final color = _colorForType(acc.type);
                    final icon = _iconForType(acc.type);

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: FigmaCard(
                        onTap: () => _showAccountActions(
                          context,
                          controller,
                          acc,
                          isArabic,
                        ),
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: color.withAlpha(22),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: color.withAlpha(70)),
                              ),
                              child: Icon(icon, color: color, size: 20),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    acc.name,
                                    style: TextStyle(
                                      color: textPrimary,
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  StatusPill(
                                    label: _labelForType(acc.type, isArabic),
                                    color: AppColors.primaryLight,
                                    fontSize: 10,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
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
                                  controller.formatMoney(
                                    balance,
                                    isArabic: isArabic,
                                  ),
                                  style: TextStyle(
                                    color: textPrimary,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  acc.last4 != null
                                      ? '••${acc.last4} · $txCount ${isArabic ? 'معاملة' : 'transactions'}'
                                      : '$txCount ${isArabic ? 'معاملة' : 'transactions'}',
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

                  // Archived Accounts Toggle Card
                  if (archived.isNotEmpty) ...[
                    FigmaCard(
                      onTap: () =>
                          setState(() => _showArchived = !_showArchived),
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppColors.adaptiveElevated(context),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              Icons.inventory_2_outlined,
                              color: textSecondary,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isArabic
                                      ? 'الحسابات المؤرشفة (${archived.length})'
                                      : 'Archived accounts (${archived.length})',
                                  style: TextStyle(
                                    color: textPrimary,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  isArabic
                                      ? 'تبقى مشمولة في التقارير التاريخية'
                                      : 'Still included in historical reports',
                                  style: TextStyle(
                                    color: textSecondary,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            _showArchived
                                ? Icons.keyboard_arrow_down_rounded
                                : Icons.chevron_right_rounded,
                            color: textSecondary,
                          ),
                        ],
                      ),
                    ),
                    if (_showArchived) ...[
                      const SizedBox(height: 8),
                      ...archived.map((acc) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: FigmaCard(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    acc.name,
                                    style: TextStyle(
                                      color: textSecondary,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () =>
                                      controller.toggleArchiveAccount(acc.id),
                                  child: Text(
                                    isArabic ? 'استعادة' : 'Restore',
                                    style: const TextStyle(
                                      color: AppColors.primaryLight,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                  ],
                  const SizedBox(height: 16),

                  FigmaGlowButton(
                    label: '+ ${l10n.addAccount}',
                    onPressed: () => context.push(AppRoutes.addAccount),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAccountActions(
    BuildContext context,
    BudgetAiController controller,
    Account account,
    bool isArabic,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.adaptiveCard(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(
                Icons.receipt_long_outlined,
                color: AppColors.primaryLight,
              ),
              title: Text(
                isArabic ? 'عرض معاملات الحساب' : 'View account transactions',
                style: TextStyle(
                  color: AppColors.adaptiveTextPrimary(context),
                ),
              ),
              onTap: () {
                Navigator.of(ctx).pop();
                context.go(AppRoutes.transactions);
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.archive_outlined,
                color: AppColors.warning,
              ),
              title: Text(
                isArabic ? 'أرشفة الحساب' : 'Archive account',
                style: TextStyle(
                  color: AppColors.adaptiveTextPrimary(context),
                ),
              ),
              onTap: () {
                Navigator.of(ctx).pop();
                controller.toggleArchiveAccount(account.id);
              },
            ),
          ],
        ),
      ),
    );
  }

  IconData _iconForType(AccountType type) {
    switch (type) {
      case AccountType.cash:
        return Icons.account_balance_wallet_outlined;
      case AccountType.checking:
        return Icons.credit_card_rounded;
      case AccountType.savings:
        return Icons.savings_outlined;
      case AccountType.other:
        return Icons.home_outlined;
    }
  }

  Color _colorForType(AccountType type) {
    switch (type) {
      case AccountType.cash:
        return AppColors.warning;
      case AccountType.checking:
        return AppColors.primaryLight;
      case AccountType.savings:
        return AppColors.mint;
      case AccountType.other:
        return AppColors.textSecondary;
    }
  }

  String _labelForType(AccountType type, bool isArabic) {
    switch (type) {
      case AccountType.cash:
        return isArabic ? 'كاش' : 'Cash';
      case AccountType.checking:
        return isArabic ? 'حساب جاري' : 'Checking';
      case AccountType.savings:
        return isArabic ? 'توفير' : 'Savings';
      case AccountType.other:
        return isArabic ? 'أخرى' : 'Other';
    }
  }
}
