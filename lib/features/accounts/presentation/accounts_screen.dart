import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/localization/l10n_extension.dart';
import '../../../core/money/money.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/domain/auth_repository.dart';
import '../../budgets/presentation/budgets_controller.dart';
import '../../transactions/data/mock_transactions_repository.dart';
import '../../transactions/domain/balance_calculator.dart';
import '../../transactions/domain/transaction.dart';
import '../../transactions/domain/transaction_repository.dart';
import '../../transactions/presentation/transaction_view_mapper.dart';
import '../../transactions/presentation/transactions_controller.dart';
import '../../transactions/presentation/transactions_screen.dart';
import '../domain/account.dart';
import 'account_form_sheet.dart';
import 'account_type_ui.dart';
import 'accounts_controller.dart';

/// BudgetAI Dashboard & Accounts Home screen matching Figma node `1:478`.
class AccountsScreen extends StatefulWidget {
  final VoidCallback onToggleLanguage;
  final Locale currentLocale;
  final AuthRepository? authRepository;
  final AccountsController? accountsController;
  final MockTransactionsRepository? transactionsRepository;

  const AccountsScreen({
    super.key,
    required this.onToggleLanguage,
    required this.currentLocale,
    this.authRepository,
    this.accountsController,
    this.transactionsRepository,
  });

  @override
  State<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends State<AccountsScreen> {
  bool _showAiCard = true;
  bool _sweepApproved = false;

  MockTransactionsRepository get _transactionsRepo =>
      widget.transactionsRepository ?? MockTransactionsRepository.instance;

  String _userFirstName(bool isArabic) {
    final fullName = widget.authRepository?.currentSession?.displayName?.trim();
    if (fullName != null && fullName.isNotEmpty) {
      return fullName.split(' ').first;
    }
    return isArabic ? 'بك' : 'there';
  }

  Future<void> _openAccountForm(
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
    final firstName = _userFirstName(isArabic);
    final accountsController =
        widget.accountsController ?? context.watch<AccountsController>();

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.background
          : AppColors.lightBackground,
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
              onTapCopilot: () => context.push(AppRoutes.aiChat),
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

                  BudgetsController? budgetsController;
                  try {
                    budgetsController = context.watch<BudgetsController>();
                  } catch (_) {
                    budgetsController = null;
                  }

                  Widget buildDashboard(List<Transaction> transactions) {
                    final accounts = accountsController.accounts;
                    final totalBalance = accountsController.totalBalance(
                      transactions,
                    );
                    final cashFlow = BalanceCalculator.calculateCashFlow(
                      transactions: transactions,
                    );
                    final totalBudgetLimitMinor =
                        budgetsController?.budgets.fold<int>(
                          0,
                          (sum, b) => sum + b.limit.minorUnits,
                        ) ??
                        0;
                    final monthlyCapLimit = totalBudgetLimitMinor > 0
                        ? Money.fromMinorUnits(totalBudgetLimitMinor)
                        : const Money.zero();
                    final monthlyBuffer =
                        monthlyCapLimit - cashFlow.totalExpense;

                    final accountOptions = accountsController.allAccounts
                        .map(
                          (a) => TransactionAccountOption(
                            id: a.id,
                            name: a.name,
                            nameAr: a.nameAr,
                            currencyCode: a.initialBalance.currency.code,
                            isArchived: a.isArchived,
                          ),
                        )
                        .toList(growable: false);

                    final recentViews = transactions
                        .take(4)
                        .map(
                          (tx) => liveTxController != null &&
                                  liveTxController.repository
                                      is! MockTransactionsRepository
                              ? transactionToLedgerView(tx, accountOptions)
                              : _transactionsRepo.toLedgerView(tx),
                        )
                        .toList(growable: false);

                    return SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 112),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 448),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // 1. HERO CARD: Total Net Balance & Cashflow Split
                              GestureDetector(
                                onTap: () =>
                                    context.push(AppRoutes.accountsList),
                                child: _HeroBalanceCard(
                                  label: isArabic
                                      ? 'إجمالي صافي الرصيد'
                                      : 'TOTAL NET BALANCE',
                                  balanceValue: totalBalance.format(
                                    localeCode,
                                  ),
                                  currencyCode: l10n.currencyEGP,
                                  deltaText: transactions.isEmpty ? '0%' : '',
                                  monthlyInLabel: isArabic
                                      ? 'الدخل الشهري'
                                      : 'Monthly In',
                                  monthlyInAmount: cashFlow.totalIncome
                                      .format(localeCode),
                                  monthlyInDelta: '',
                                  monthlyOutLabel: isArabic
                                      ? 'المصروف الشهري'
                                      : 'Monthly Out',
                                  monthlyOutAmount: cashFlow.totalExpense
                                      .format(localeCode),
                                  monthlyOutDelta: '',
                                ),
                              ),
                                const SizedBox(height: 16),

                                // 2. QUICK ACTIONS
                                _QuickActionsRow(
                                  isArabic: isArabic,
                                  onAddAccount: () =>
                                      _openAccountForm(accountsController),
                                  onAddTransaction: () =>
                                      context.push(AppRoutes.addTransaction),
                                  onScanReceipt: () =>
                                      context.push(AppRoutes.ocrScan),
                                  onViewAllAccounts: () =>
                                      context.push(AppRoutes.accountsList),
                                ),
                                const SizedBox(height: 18),

                                // 3. ACCOUNTS LIST (ListView.builder)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            l10n.accounts,
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleLarge,
                                          ),
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.primaryContainer,
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            child: Text(
                                              '${accounts.length}',
                                              style: const TextStyle(
                                                fontSize:
                                                    AppTypography.fontCaptionSm,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.primaryLight,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          TextButton.icon(
                                            key: const Key(
                                              'dashboard_add_account_btn',
                                            ),
                                            onPressed: () => _openAccountForm(
                                              accountsController,
                                            ),
                                            icon: const Icon(
                                              Icons.add_rounded,
                                              size: 16,
                                              color: AppColors.primaryLight,
                                            ),
                                            label: Text(
                                              l10n.add,
                                              style: const TextStyle(
                                                fontSize:
                                                    AppTypography.fontCaption,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.primaryLight,
                                              ),
                                            ),
                                            style: TextButton.styleFrom(
                                              visualDensity:
                                                  VisualDensity.compact,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                  ),
                                            ),
                                          ),
                                          GestureDetector(
                                            onTap: () => context.push(
                                              AppRoutes.accountsList,
                                            ),
                                            child: Text(
                                              isArabic ? 'عرض الكل' : 'Manage',
                                              style: const TextStyle(
                                                fontSize:
                                                    AppTypography.fontCaption,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.primaryLight,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 10),
                                if (accounts.isEmpty)
                                  EmptyStateWidget(
                                    title: isArabic
                                        ? 'لا توجد حسابات بعد'
                                        : 'No accounts yet',
                                    subtitle: isArabic
                                        ? 'أضف أول حساب بنكي أو محفظة لمتابعة رصيدك.'
                                        : 'Add your first bank account or wallet to start tracking.',
                                    icon: Icons.account_balance_wallet_outlined,
                                    actionLabel: l10n.addAccount,
                                    onActionPressed: () =>
                                        _openAccountForm(accountsController),
                                  )
                                else
                                  ListView.builder(
                                    key: const Key('dashboard_accounts_list'),
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    itemCount: accounts.length,
                                    itemBuilder: (context, index) {
                                      final account = accounts[index];
                                      final liveBalance = accountsController
                                          .balanceForAccount(
                                            account,
                                            transactions,
                                          );
                                      return Padding(
                                        padding: EdgeInsets.only(
                                          bottom: index == accounts.length - 1
                                              ? 0
                                              : 10,
                                        ),
                                        child: _DashboardAccountCard(
                                          account: account,
                                          balance: liveBalance,
                                          isArabic: isArabic,
                                          localeCode: localeCode,
                                          onTap: () => _openAccountForm(
                                            accountsController,
                                            account,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                const SizedBox(height: 18),

                                // 4. RECENT TRANSACTIONS
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        l10n.recentTransactions,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleLarge,
                                      ),
                                      GestureDetector(
                                        onTap: () =>
                                            context.go(AppRoutes.transactions),
                                        child: Text(
                                          isArabic ? 'عرض الكل' : 'View All',
                                          style: const TextStyle(
                                            fontSize: AppTypography.fontCaption,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.primaryLight,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 10),
                                if (recentViews.isEmpty)
                                  EmptyStateWidget(
                                    title: l10n.noTransactionsYet,
                                    subtitle: isArabic
                                        ? 'ابدأ بإضافة أول معاملة لتظهر هنا.'
                                        : 'Add your first transaction to see activity here.',
                                    icon: Icons.receipt_long_outlined,
                                  )
                                else
                                  GlassCard(
                                    padding: EdgeInsets.zero,
                                    borderColor: isDark
                                        ? AppColors.glassBorderSubtle
                                        : AppColors.lightBorder,
                                    child: Column(
                                      children: List.generate(
                                        recentViews.length,
                                        (i) {
                                          final tx = recentViews[i];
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
                                                tx: tx,
                                                isArabic: isArabic,
                                                localeCode: localeCode,
                                                onTap: () => context.push(
                                                  AppRoutes.transactionDetails,
                                                  extra: tx,
                                                ),
                                              ),
                                            ],
                                          );
                                        },
                                      ),
                                    ),
                                  ),
                                const SizedBox(height: 16),

                                // 5. AI COPILOT RECOMMENDATION
                                if (_showAiCard) ...[
                                  _AiCopilotRecommendationCard(
                                    isArabic: isArabic,
                                    sweepApproved: _sweepApproved,
                                    onApprove: () {
                                      setState(() => _sweepApproved = true);
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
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

                                // 6. FINANCIAL HEALTH SCORE & VITALS
                                _FinancialHealthCard(
                                  isArabic: isArabic,
                                  score: 88,
                                ),
                                const SizedBox(height: 16),

                                // 7. MONTHLY CAP SEGMENTED PROGRESS
                                _MonthlyCapCard(
                                  isArabic: isArabic,
                                  spentFormatted: cashFlow.totalExpense.format(
                                    localeCode,
                                  ),
                                  limitFormatted: monthlyCapLimit.format(
                                    localeCode,
                                  ),
                                  bufferFormatted:
                                      (monthlyBuffer.isNegative
                                              ? const Money.zero()
                                              : monthlyBuffer)
                                          .format(localeCode),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }

                    if (liveTxController != null) {
                      return buildDashboard(liveTxController.transactions);
                    }
                    return StreamBuilder<List<Transaction>>(
                      initialData: _transactionsRepo.getCurrentTransactions(
                        ownerId: 'mock-user',
                      ),
                      stream: _transactionsRepo.watchTransactions(
                        ownerId: 'mock-user',
                      ),
                      builder: (context, txSnapshot) =>
                          buildDashboard(txSnapshot.data ?? const []),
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

class _QuickActionsRow extends StatelessWidget {
  const _QuickActionsRow({
    required this.isArabic,
    required this.onAddAccount,
    required this.onAddTransaction,
    required this.onScanReceipt,
    required this.onViewAllAccounts,
  });

  final bool isArabic;
  final VoidCallback onAddAccount;
  final VoidCallback onAddTransaction;
  final VoidCallback onScanReceipt;
  final VoidCallback onViewAllAccounts;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _QuickActionButton(
            key: const Key('quick_action_add_account'),
            icon: Icons.add_card_rounded,
            label: isArabic ? 'إضافة حساب' : 'Add Account',
            accentColor: AppColors.primaryLight,
            onTap: onAddAccount,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _QuickActionButton(
            key: const Key('quick_action_add_transaction'),
            icon: Icons.add_circle_outline_rounded,
            label: isArabic ? 'إضافة معاملة' : 'Add Tx',
            accentColor: AppColors.mint,
            onTap: onAddTransaction,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _QuickActionButton(
            key: const Key('quick_action_scan_receipt'),
            icon: Icons.document_scanner_outlined,
            label: isArabic ? 'مسح فاتورة' : 'Scan',
            accentColor: AppColors.warning,
            onTap: onScanReceipt,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _QuickActionButton(
            key: const Key('quick_action_accounts'),
            icon: Icons.account_balance_wallet_outlined,
            label: isArabic ? 'الحسابات' : 'Wallets',
            accentColor: AppColors.primaryLight,
            onTap: onViewAllAccounts,
          ),
        ),
      ],
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  const _QuickActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.accentColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
      borderColor: isDark ? AppColors.glassBorderSubtle : AppColors.lightBorder,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accentColor.withValues(alpha: 0.14),
            ),
            child: Icon(icon, size: 17, color: accentColor),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: AppTypography.fontCaptionSm,
              fontWeight: FontWeight.w600,
              color: isDark
                  ? AppColors.textPrimary
                  : AppColors.lightTextPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardAccountCard extends StatelessWidget {
  const _DashboardAccountCard({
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
      key: Key('account_card_${account.id}'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      borderColor: isDark ? AppColors.glassBorderSubtle : AppColors.lightBorder,
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: account.type.accentColor.withValues(alpha: 0.14),
              border: Border.all(
                color: account.type.accentColor.withValues(alpha: 0.30),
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
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: AppTypography.fontBody,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? AppColors.textPrimary
                        : AppColors.lightTextPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryContainer,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          account.type.label(isArabic),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: AppTypography.fontMicro,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryLight,
                          ),
                        ),
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: AppTypography.fontCaptionSm,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              MoneyDisplay(
                money: balance,
                locale: localeCode,
                color: isDark
                    ? AppColors.textPrimary
                    : AppColors.lightTextPrimary,
                style: AppTypography.mono(
                  fontSize: AppTypography.fontBodyLg,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.edit_outlined,
                    size: 12,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    isArabic ? 'تعديل' : 'Edit',
                    style: const TextStyle(
                      fontSize: AppTypography.fontCaptionSm,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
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
                  errorBuilder: (_, _, _) =>
                      Image.asset(AppAssets.logo, fit: BoxFit.cover),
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
                        fontSize: AppTypography.fontTitle,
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
                        fontSize: AppTypography.fontCaption,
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
                  fontSize: AppTypography.fontCaptionSm,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.55,
                  color: isDark
                      ? AppColors.textSecondary
                      : AppColors.lightTextSecondary,
                ),
              ),
              if (deltaText.isNotEmpty)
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
                          fontSize: AppTypography.fontCaption,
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
                    fontSize: AppTypography.fontDisplay,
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
                    fontSize: AppTypography.fontCaption,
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
                  color: isDark
                      ? AppColors.borderSubtle
                      : AppColors.lightBorder,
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
                    fontSize: AppTypography.fontCaption,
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
                      fontSize: AppTypography.fontTitleSm,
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
                  fontSize: AppTypography.fontCaptionSm,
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
                          fontSize: AppTypography.fontCaptionSm,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.55,
                          color: AppColors.primaryLight,
                        ),
                      ),
                    ),
                    Text(
                      isArabic ? 'الآن' : 'Now',
                      style: AppTypography.mono(
                        fontSize: AppTypography.fontCaption,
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
                      fontSize: AppTypography.fontBody,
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
                              text: ' تحت حد المطاعم هذا الأسبوع. هل تقترح تحويل ',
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
                              text: ' under your dining limit this week. Auto-sweep ',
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
                      fontSize: AppTypography.fontCaption,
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
                              fontSize: AppTypography.fontCaption,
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
  const _FinancialHealthCard({required this.isArabic, required this.score});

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
              Expanded(
                child: Row(
                  children: [
                    const Icon(
                      Icons.monitor_heart_outlined,
                      size: 18,
                      color: AppColors.primaryLight,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        isArabic ? 'الصحة المالية' : 'Financial Health',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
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
                    fontSize: AppTypography.fontCaptionSm,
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
                            fontSize: AppTypography.fontHeading,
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
                            fontSize: AppTypography.fontCaption,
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
                  color: isDark
                      ? AppColors.borderSubtle
                      : AppColors.lightBorder,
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
                fontSize: AppTypography.fontCaption,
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
                  fontSize: AppTypography.fontBodySm,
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
                      fontSize: AppTypography.fontCaption,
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
                          fontSize: AppTypography.fontTitle,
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
                          fontSize: AppTypography.fontCaption,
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
                  fontSize: AppTypography.fontCaptionSm,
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
                  fontSize: AppTypography.fontCaptionSm,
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
    required this.tx,
    required this.isArabic,
    required this.localeCode,
    required this.onTap,
  });

  final LedgerTransactionView tx;
  final bool isArabic;
  final String localeCode;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isIncome = tx.kind == 'income';
    final isTransfer = tx.kind == 'transfer';
    final amountMoney = Money.fromMinorUnits(tx.minorUnits);
    final sign = isIncome ? '+' : (isTransfer ? '' : '-');
    final amountText = '$sign${amountMoney.format(localeCode)}';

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
                  color: isIncome
                      ? AppColors.mint.withValues(alpha: 0.15)
                      : (isDark
                            ? AppColors.surfaceElevated.withValues(alpha: 0.7)
                            : AppColors.lightBackground),
                  border: Border.all(
                    color: isIncome
                        ? AppColors.mint.withValues(alpha: 0.25)
                        : (isDark
                              ? AppColors.borderHeader
                              : AppColors.lightBorder),
                  ),
                ),
                child: Icon(
                  tx.icon,
                  size: 18,
                  color: isIncome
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
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          isArabic ? tx.merchantAr : tx.merchantEn,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: AppTypography.fontBody,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? AppColors.textPrimary
                                : AppColors.lightTextPrimary,
                          ),
                        ),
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
                            isArabic ? tx.categoryAr : tx.categoryEn,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: AppTypography.fontMicro,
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
                      isArabic ? tx.dateFullAr : tx.dateFullEn,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: AppTypography.fontCaption,
                        color: isDark
                            ? AppColors.textSecondary
                            : AppColors.lightTextSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 132),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      amountText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.mono(
                        fontSize: AppTypography.fontBodyLg,
                        fontWeight: FontWeight.w700,
                        color: isIncome
                            ? AppColors.mint
                            : (isTransfer
                                  ? AppColors.primaryLight
                                  : (isDark
                                        ? AppColors.textPrimary
                                        : AppColors.lightTextPrimary)),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      isArabic ? tx.accountAr : tx.accountEn,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.mono(
                        fontSize: AppTypography.fontCaptionSm,
                        color: isIncome
                            ? AppColors.mint.withValues(alpha: 0.75)
                            : (isDark
                                  ? AppColors.textSecondary
                                  : AppColors.lightTextSecondary),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
