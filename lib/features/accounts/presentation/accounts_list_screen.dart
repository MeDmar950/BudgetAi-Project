import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/localization/l10n_extension.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../../transactions/data/mock_transactions_repository.dart';
import '../../transactions/domain/transaction.dart';
import '../../transactions/presentation/transactions_controller.dart';
import '../domain/account.dart';
import 'account_form_sheet.dart';
import 'account_type_ui.dart';
import 'accounts_controller.dart';

/// BudgetAI Accounts List screen matching Figma node `4023:281`.
class AccountsListScreen extends StatefulWidget {
  const AccountsListScreen({
    super.key,
    this.accountsController,
    this.transactionsRepository,
  });

  final AccountsController? accountsController;
  final MockTransactionsRepository? transactionsRepository;

  @override
  State<AccountsListScreen> createState() => _AccountsListScreenState();
}

class _AccountsListScreenState extends State<AccountsListScreen> {
  bool _showArchived = false;

  MockTransactionsRepository get _transactionsRepo =>
      widget.transactionsRepository ?? MockTransactionsRepository.instance;

  Future<void> _openForm(
    AccountsController controller, [
    Account? existing,
  ]) async {
    await showAccountFormSheet(
      context,
      existing: existing,
      controller: controller,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final localeCode = isArabic ? 'ar' : 'en';
    final accountsController =
        widget.accountsController ?? context.watch<AccountsController>();

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.background
          : AppColors.lightBackground,
      body: SafeArea(
        child: Column(
          children: [
            FigmaTabHeader(
              subtitle: l10n.accounts,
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
              child: ListenableBuilder(
                listenable: accountsController,
                builder: (context, _) {
                  if (accountsController.isLoading &&
                      !accountsController.isLoaded) {
                    return LoadingStateWidget(
                      message: isArabic
                          ? 'جارٍ تحميل الحسابات...'
                          : 'Loading accounts...',
                    );
                  }
                  if (accountsController.hasError &&
                      !accountsController.isLoaded) {
                    return ErrorStateWidget(
                      title: isArabic
                          ? 'تعذر تحميل الحسابات'
                          : 'Could not load accounts',
                      message: isArabic
                          ? 'حدث خطأ أثناء قراءة بيانات الحسابات المحفوظة.'
                          : 'Something went wrong while reading saved accounts.',
                      retryLabel: isArabic ? 'إعادة المحاولة' : 'Retry',
                      onRetry: accountsController.load,
                    );
                  }
                  TransactionsController? liveTxController;
                  try {
                    liveTxController = context.watch<TransactionsController>();
                  } catch (_) {
                    liveTxController = null;
                  }

                  Widget buildList(List<Transaction> transactions) {
                    final accounts = accountsController.accounts;
                    final archivedAccounts =
                        accountsController.archivedAccounts;
                    final totalBalance = accountsController.totalBalance(
                      transactions,
                    );

                    return SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 448),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                l10n.accounts,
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
                                    ? 'أرصدتك المتابعة يدوياً في مكان واحد.'
                                    : 'Manually tracked balances in one place.',
                                  style: TextStyle(
                                    fontSize: AppTypography.fontBodySm,
                                    color: isDark
                                        ? AppColors.textSecondary
                                        : AppColors.lightTextSecondary,
                                  ),
                                ),
                                const SizedBox(height: 18),

                                // Hero Total Tracked Balance Card
                                GlassCard(
                                  padding: const EdgeInsets.all(18),
                                  borderColor: AppColors.primary.withValues(
                                    alpha: 0.25,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        isArabic
                                            ? 'إجمالي الرصيد المتابع'
                                            : 'TOTAL TRACKED BALANCE',
                                        style: const TextStyle(
                                          fontSize: AppTypography.fontCaptionSm,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: 0.8,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Wrap(
                                        spacing: 10,
                                        runSpacing: 6,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          Text(
                                            totalBalance.format(localeCode),
                                            style: TextStyle(
                                              fontSize:
                                                  AppTypography.fontDisplay,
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
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            child: Text(
                                              isArabic
                                                  ? '${accounts.length} نشطة'
                                                  : '${accounts.length} active',
                                              style: const TextStyle(
                                                fontSize:
                                                    AppTypography.fontCaptionSm,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.primaryLight,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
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
                                                fontSize:
                                                    AppTypography.fontCaption,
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
                                  isArabic
                                      ? 'الحسابات النشطة'
                                      : 'ACTIVE ACCOUNTS',
                                  style: const TextStyle(
                                    fontSize: AppTypography.fontCaptionSm,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.8,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                                const SizedBox(height: 10),

                                if (accounts.isEmpty)
                                  EmptyStateWidget(
                                    title: isArabic
                                        ? 'لا توجد حسابات نشطة'
                                        : 'No active accounts',
                                    subtitle: isArabic
                                        ? 'أضف حساباً جديداً لتتبّع أرصدتك.'
                                        : 'Add a new account to track your balances.',
                                    icon: Icons.account_balance_wallet_outlined,
                                  )
                                else
                                  ListView.builder(
                                    key: const Key('accounts_list_view'),
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    itemCount: accounts.length,
                                    itemBuilder: (context, index) {
                                      final account = accounts[index];
                                      final balance = accountsController
                                          .balanceForAccount(
                                            account,
                                            transactions,
                                          );
                                      return Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 12,
                                        ),
                                        child: _AccountTileCard(
                                          account: account,
                                          balance: balance,
                                          isArabic: isArabic,
                                          localeCode: localeCode,
                                          onTap: () => _openForm(
                                            accountsController,
                                            account,
                                          ),
                                        ),
                                      );
                                    },
                                  ),

                                // Archived accounts expandable card
                                if (archivedAccounts.isNotEmpty) ...[
                                  GlassCard(
                                    padding: const EdgeInsets.all(14),
                                    onTap: () => setState(
                                      () => _showArchived = !_showArchived,
                                    ),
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
                                                        ? 'الحسابات المؤرشفة (${archivedAccounts.length})'
                                                        : 'Archived accounts (${archivedAccounts.length})',
                                                    style: TextStyle(
                                                      fontSize: AppTypography
                                                          .fontBody,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: isDark
                                                          ? AppColors
                                                                .textPrimary
                                                          : AppColors
                                                                .lightTextPrimary,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    isArabic
                                                        ? 'لا تزال مضمّنة في التقارير التاريخية'
                                                        : 'Still included in historical reports',
                                                    style: const TextStyle(
                                                      fontSize: AppTypography
                                                          .fontCaption,
                                                      color:
                                                          AppColors.textMuted,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Icon(
                                              _showArchived
                                                  ? Icons
                                                        .keyboard_arrow_down_rounded
                                                  : Icons.chevron_right_rounded,
                                              color: AppColors.textMuted,
                                            ),
                                          ],
                                        ),
                                        if (_showArchived) ...[
                                          const SizedBox(height: 12),
                                          const Divider(
                                            color: AppColors.borderSubtle,
                                          ),
                                          const SizedBox(height: 6),
                                          for (final archived
                                              in archivedAccounts)
                                            Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    vertical: 6,
                                                  ),
                                              child: GestureDetector(
                                                behavior:
                                                    HitTestBehavior.opaque,
                                                onTap: () => _openForm(
                                                  accountsController,
                                                  archived,
                                                ),
                                                child: Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment
                                                          .spaceBetween,
                                                  children: [
                                                    Flexible(
                                                      child: Text(
                                                        archived.localizedName(
                                                          isArabic,
                                                        ),
                                                        style: const TextStyle(
                                                          fontSize:
                                                              AppTypography
                                                                  .fontBodySm,
                                                          color: AppColors
                                                              .textSecondary,
                                                        ),
                                                      ),
                                                    ),
                                                    Text(
                                                      accountsController
                                                          .balanceForAccount(
                                                            archived,
                                                            transactions,
                                                          )
                                                          .format(localeCode),
                                                      style: AppTypography.mono(
                                                        fontSize: AppTypography
                                                            .fontBodySm,
                                                        color:
                                                            AppColors.textMuted,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                ],

                                GradientPrimaryButton(
                                  key: const Key('accounts_list_add_btn'),
                                  label: l10n.addAccount,
                                  leadingIcon: const Icon(
                                    Icons.add_rounded,
                                    size: 20,
                                    color: AppColors.onPrimary,
                                  ),
                                  onPressed: () =>
                                      _openForm(accountsController),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }

                    if (liveTxController != null) {
                      return buildList(liveTxController.transactions);
                    }
                    return StreamBuilder<List<Transaction>>(
                      initialData: _transactionsRepo.getCurrentTransactions(
                        ownerId: 'mock-user',
                      ),
                      stream: _transactionsRepo.watchTransactions(
                        ownerId: 'mock-user',
                      ),
                      builder: (context, txSnapshot) =>
                          buildList(txSnapshot.data ?? const []),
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

class _AccountTileCard extends StatelessWidget {
  const _AccountTileCard({
    required this.account,
    required this.balance,
    required this.isArabic,
    required this.localeCode,
    required this.onTap,
  });

  final Account account;
  final Money balance;
  final bool isArabic;
  final String localeCode;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final subtitle = account.localizedSubtitle(isArabic);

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
            child: Icon(
              account.type.icon,
              size: 19,
              color: account.type.accentColor,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  account.localizedName(isArabic),
                  style: TextStyle(
                    fontSize: AppTypography.fontBodyLg,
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
                    account.type.label(isArabic),
                    style: const TextStyle(
                      fontSize: AppTypography.fontCaptionSm,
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
                balance.format(localeCode),
                style: AppTypography.mono(
                  fontSize: AppTypography.fontBodyLg,
                  fontWeight: FontWeight.w700,
                  color: isDark
                      ? AppColors.textPrimary
                      : AppColors.lightTextPrimary,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: AppTypography.fontCaptionSm,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
