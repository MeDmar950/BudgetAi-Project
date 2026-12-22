import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/localization/l10n_extension.dart';
import '../../../core/money/money.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../../accounts/data/accounts_repository.dart';
import '../../accounts/data/accounts_storage.dart';
import '../../accounts/presentation/accounts_controller.dart';
import '../../transactions/data/mock_transactions_repository.dart';
import '../../transactions/domain/balance_calculator.dart';
import '../../transactions/domain/transaction.dart';
import '../../transactions/presentation/transactions_controller.dart';

/// BudgetAI Smart Analytics & Advisor screen matching Figma node `1:2`.
class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({
    super.key,
    this.transactionsController,
    this.accountsController,
  });

  /// Optional injected controllers; the screen creates its own when null.
  final TransactionsController? transactionsController;
  final AccountsController? accountsController;

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  TransactionsController? _ownedTransactions;
  AccountsController? _ownedAccounts;
  TransactionsController? _resolvedTransactions;
  AccountsController? _resolvedAccounts;
  int _timeframeIndex = 1; // Index into AnalyticsPeriod.values
  bool _showAdvisor = true;

  static const _projectedByFrame = [98000, 412000, 1185000];
  static const _deltaByFrame = ['-4.2%', '-8.4%', '-6.1%'];

  TransactionsController get _transactions => _resolvedTransactions!;
  AccountsController get _accounts => _resolvedAccounts!;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_resolvedTransactions == null) {
      TransactionsController? fromProvider;
      try {
        fromProvider = context.read<TransactionsController>();
      } catch (_) {
        fromProvider = null;
      }
      _resolvedTransactions =
          widget.transactionsController ??
          fromProvider ??
          (_ownedTransactions ??= TransactionsController(
            repository: MockTransactionsRepository.instance,
            ownerId: 'mock-user',
          ));
    }

    if (_resolvedAccounts == null) {
      AccountsController? fromProvider;
      try {
        fromProvider = context.read<AccountsController>();
      } catch (_) {
        fromProvider = null;
      }
      _resolvedAccounts =
          widget.accountsController ??
          fromProvider ??
          (_ownedAccounts ??=
              (AccountsController(
                AccountsRepository(storage: InMemoryAccountsStorage()),
              )..load()));
    }
  }

  @override
  void dispose() {
    _ownedTransactions?.dispose();
    _ownedAccounts?.dispose();
    super.dispose();
  }

  List<_AnalyticsCategory> _buildLiveCategories(
    List<Transaction> transactions,
  ) {
    final totalsByCategory = <String, int>{};
    var totalExpenseMinor = 0;

    for (final tx in transactions) {
      if (tx.isDraft || tx.type != TransactionType.expense) continue;
      totalsByCategory.update(
        tx.category,
        (current) => current + tx.amount.minorUnits,
        ifAbsent: () => tx.amount.minorUnits,
      );
      totalExpenseMinor += tx.amount.minorUnits;
    }

    if (totalsByCategory.isEmpty || totalExpenseMinor == 0) {
      return const [];
    }

    final sorted = totalsByCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    const palette = [
      AppColors.primary,
      AppColors.mint,
      AppColors.warning,
      AppColors.expense,
      AppColors.primaryLight,
    ];

    return List.generate(sorted.length, (index) {
      final entry = sorted[index];
      final share = entry.value / totalExpenseMinor;
      return _AnalyticsCategory(
        nameEn: entry.key,
        nameAr: _categoryArabicLabel(entry.key),
        minorUnits: entry.value,
        share: share,
        color: palette[index % palette.length],
        icon: _categoryIcon(entry.key),
      );
    });
  }

  static String _categoryArabicLabel(String category) => switch (category) {
    'Housing' => 'سكن وفواتير',
    'Dining & Drinks' => 'طعام ومشروبات',
    'Groceries' => 'بقالة',
    'Transport' => 'مواصلات',
    'Shopping' => 'تسوق',
    'Subscriptions' => 'اشتراكات',
    'Utilities' => 'مرافق',
    'Entertainment' => 'ترفيه',
    'Health & Medical' => 'صحة وعلاج',
    _ => category,
  };

  static IconData _categoryIcon(String category) => switch (category) {
    'Housing' => Icons.home_outlined,
    'Dining & Drinks' => Icons.restaurant_outlined,
    'Groceries' => Icons.shopping_cart_outlined,
    'Transport' => Icons.directions_car_outlined,
    'Shopping' => Icons.shopping_bag_outlined,
    'Subscriptions' => Icons.tv_rounded,
    'Utilities' => Icons.bolt_rounded,
    'Entertainment' => Icons.sports_esports_outlined,
    _ => Icons.category_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final localeCode = isArabic ? 'ar' : 'en';

    final timeframes = isArabic
        ? ['أسبوع', 'شهر', '3 شهور']
        : ['Week', 'Month', '3 Months'];

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.background
          : AppColors.lightBackground,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            FigmaTabHeader(
              subtitle: l10n.analytics,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: isArabic ? 'الفواتير والأقساط' : 'Bills Tracker',
                    onPressed: () => context.push(AppRoutes.billsTracker),
                    icon: const Icon(
                      Icons.event_repeat_rounded,
                      size: 20,
                      color: AppColors.primaryLight,
                    ),
                  ),
                  IconButton(
                    onPressed: () => context.push(AppRoutes.ocrScan),
                    icon: Icon(
                      Icons.document_scanner_outlined,
                      size: 20,
                      color: isDark
                          ? AppColors.textPrimary
                          : AppColors.lightTextPrimary,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListenableBuilder(
                listenable: Listenable.merge([_transactions, _accounts]),
                builder: (context, _) {
                  if (_transactions.error != null) {
                    return ErrorStateWidget(
                      message: isArabic
                          ? 'تعذر تحميل التحليلات'
                          : 'Could not load analytics',
                      retryLabel: isArabic ? 'إعادة المحاولة' : 'Retry',
                      onRetry: _transactions.load,
                    );
                  }
                  if (_transactions.isLoading) {
                    return const LoadingStateWidget();
                  }
                  final transactions = _transactions.inPeriod(
                    AnalyticsPeriod.values[_timeframeIndex],
                  );
                  final cashFlow = BalanceCalculator.calculateCashFlow(
                    transactions: transactions,
                  );
                  final categories = _buildLiveCategories(transactions);
                  final balance = _accounts.totalBalance(
                    _transactions.transactions,
                  );
                  final income = cashFlow.totalIncome.minorUnits;
                  final savingsRate = income > 0
                      ? (cashFlow.netSavings.minorUnits * 100 / income).round()
                      : null;

                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 448),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Sub-Header + Live Badge
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        l10n.analytics,
                                        style: TextStyle(
                                          fontSize: AppTypography.fontDisplaySm,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -0.5,
                                          color: isDark
                                              ? AppColors.textPrimary
                                              : AppColors.lightTextPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        isArabic
                                            ? 'توقعات الإنفاق والمستشار المالي الذكي'
                                            : 'Predictive spend trajectory & AI advisor',
                                        style: TextStyle(
                                          fontSize: AppTypography.fontBodySm,
                                          color: isDark
                                              ? AppColors.textSecondary
                                              : AppColors.lightTextSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                CopilotStatusChip(
                                  label: isArabic ? 'مباشر' : 'LIVE',
                                  compact: true,
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // Timeframe Segmented Control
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
                                children: List.generate(timeframes.length, (i) {
                                  final active = i == _timeframeIndex;
                                  return Expanded(
                                    child: GestureDetector(
                                      onTap: () =>
                                          setState(() => _timeframeIndex = i),
                                      child: AnimatedContainer(
                                        duration: const Duration(
                                          milliseconds: 180,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 7,
                                        ),
                                        decoration: BoxDecoration(
                                          color: active
                                              ? (isDark
                                                    ? AppColors.surfaceElevated
                                                    : AppColors
                                                          .primaryContainer)
                                              : Colors.transparent,
                                          borderRadius: BorderRadius.circular(
                                            7,
                                          ),
                                        ),
                                        child: Text(
                                          timeframes[i],
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: AppTypography.fontCaption,
                                            fontWeight: active
                                                ? FontWeight.w600
                                                : FontWeight.w500,
                                            color: active
                                                ? (isDark
                                                      ? AppColors.textPrimary
                                                      : AppColors.primaryDark)
                                                : AppColors.textMuted,
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              ),
                            ),
                            const SizedBox(height: 16),

                            if (transactions.isEmpty)
                              EmptyStateWidget(
                                icon: Icons.insights_rounded,
                                title: isArabic
                                    ? 'لا توجد معاملات في هذه الفترة'
                                    : 'No transactions in this period',
                                subtitle: isArabic
                                    ? 'اختر فترة أطول أو أضف معاملة'
                                    : 'Pick a longer period or add a transaction',
                              )
                            else ...[
                              // Live Cash Flow Overview (via BalanceCalculator)
                              GlassCard(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            isArabic
                                                ? 'ملخص التدفق النقدي'
                                                : 'Cash Flow Overview',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleMedium,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Flexible(
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            alignment:
                                                AlignmentDirectional.centerEnd,
                                            child: Text(
                                              isArabic
                                                  ? 'صافي: ${cashFlow.netSavings.format(localeCode)}'
                                                  : 'Net: ${cashFlow.netSavings.format(localeCode)}',
                                              style: AppTypography.mono(
                                                fontSize:
                                                    AppTypography.fontBodySm,
                                                fontWeight: FontWeight.w700,
                                                color:
                                                    cashFlow
                                                        .netSavings
                                                        .isNegative
                                                    ? AppColors.expenseSoft
                                                    : AppColors.mint,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Container(
                                            padding: const EdgeInsets.all(12),
                                            decoration: BoxDecoration(
                                              color: AppColors.mintContainer,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              border: Border.all(
                                                color: AppColors.mintBorder,
                                              ),
                                            ),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  isArabic ? 'الدخل' : 'INCOME',
                                                  style: const TextStyle(
                                                    fontSize: AppTypography
                                                        .fontCaptionSm,
                                                    color: AppColors.textMuted,
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                FittedBox(
                                                  child: Text(
                                                    '+${cashFlow.totalIncome.format(localeCode)}',
                                                    style: AppTypography.mono(
                                                      fontSize: AppTypography
                                                          .fontBodyLg,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: AppColors.mint,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Container(
                                            padding: const EdgeInsets.all(12),
                                            decoration: BoxDecoration(
                                              color: AppColors
                                                  .expenseSoftContainer,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              border: Border.all(
                                                color:
                                                    AppColors.expenseSoftBorder,
                                              ),
                                            ),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  isArabic
                                                      ? 'المصروفات'
                                                      : 'EXPENSES',
                                                  style: const TextStyle(
                                                    fontSize: AppTypography
                                                        .fontCaptionSm,
                                                    color: AppColors.textMuted,
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                FittedBox(
                                                  child: Text(
                                                    '-${cashFlow.totalExpense.format(localeCode)}',
                                                    style: AppTypography.mono(
                                                      fontSize: AppTypography
                                                          .fontBodyLg,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color:
                                                          AppColors.expenseSoft,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      isArabic
                                          ? 'رصيد الحسابات: ${balance.format(localeCode)}'
                                          : 'Account balance: ${balance.format(localeCode)}',
                                    ),
                                    if (savingsRate != null)
                                      Text(
                                        isArabic
                                            ? 'نسبة التوفير: $savingsRate%'
                                            : 'Savings rate: $savingsRate%',
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Section 1: Forecast & Predictive Spending Card
                              GlassCard(
                                padding: const EdgeInsets.all(17),
                                showTopAmbientGlow: true,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                isArabic
                                                    ? 'الإنفاق المتوقع (بيانات تجريبية)'
                                                    : 'PROJECTED SPEND (SAMPLE)',
                                                style: const TextStyle(
                                                  fontSize: AppTypography
                                                      .fontCaptionSm,
                                                  fontWeight: FontWeight.w600,
                                                  letterSpacing: 0.7,
                                                  color: AppColors.textMuted,
                                                ),
                                              ),
                                              const SizedBox(height: 6),
                                              Wrap(
                                                spacing: 8,
                                                crossAxisAlignment:
                                                    WrapCrossAlignment.center,
                                                children: [
                                                  Text(
                                                    Money.fromMinorUnits(
                                                      _projectedByFrame[_timeframeIndex],
                                                    ).format(localeCode),
                                                    style: AppTypography.mono(
                                                      fontSize: AppTypography
                                                          .fontHeadingLg,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: isDark
                                                          ? AppColors
                                                                .textPrimary
                                                          : AppColors
                                                                .lightTextPrimary,
                                                    ),
                                                  ),
                                                  Text(
                                                    _deltaByFrame[_timeframeIndex],
                                                    style: AppTypography.mono(
                                                      fontSize: AppTypography
                                                          .fontBodySm,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: AppColors.mint,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 9,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.primaryContainer,
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                          ),
                                          child: Text(
                                            '92% AI',
                                            style: AppTypography.mono(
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

                                    // Confidence Band Info
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isDark
                                            ? AppColors.inputSurface.withValues(
                                                alpha: 0.7,
                                              )
                                            : AppColors.lightBackground,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: AppColors.borderSubtle,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.insights_rounded,
                                            size: 15,
                                            color: AppColors.mint,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              isArabic
                                                  ? 'نطاق الثقة ±145 ج.م · ضمن السقف الشهري الآمن'
                                                  : 'Confidence band ±EGP 145 · Safely under monthly cap',
                                              style: const TextStyle(
                                                fontSize:
                                                    AppTypography.fontCaption,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 14),

                                    // Trajectory Curve CustomPainter
                                    SizedBox(
                                      height: 156,
                                      width: double.infinity,
                                      child: CustomPaint(
                                        painter: _SpendTrajectoryPainter(
                                          timeframeIndex: _timeframeIndex,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: isArabic
                                          ? const [
                                              _AxisLabel('1 نوف'),
                                              _AxisLabel('8 نوف'),
                                              _AxisLabel(
                                                'اليوم',
                                                highlight: true,
                                              ),
                                              _AxisLabel('22 نوف'),
                                              _AxisLabel('30 نوف'),
                                            ]
                                          : const [
                                              _AxisLabel('Nov 1'),
                                              _AxisLabel('Nov 8'),
                                              _AxisLabel(
                                                'Today',
                                                highlight: true,
                                              ),
                                              _AxisLabel('Nov 22'),
                                              _AxisLabel('Nov 30'),
                                            ],
                                    ),
                                    const SizedBox(height: 12),
                                    const Divider(
                                      color: AppColors.borderSubtle,
                                    ),
                                    const SizedBox(height: 10),
                                    Wrap(
                                      spacing: 14,
                                      runSpacing: 6,
                                      children: [
                                        _ChartLegendItem(
                                          color: AppColors.primary,
                                          label: isArabic
                                              ? 'الإنفاق الفعلي'
                                              : 'Actual Spend',
                                        ),
                                        _ChartLegendItem(
                                          color: AppColors.mint,
                                          label: isArabic
                                              ? 'توقع الذكاء الاصطناعي'
                                              : 'AI Forecast',
                                        ),
                                        _ChartLegendItem(
                                          color: AppColors.expense,
                                          label: isArabic
                                              ? 'السقف الشهري'
                                              : 'Monthly Cap',
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Section 2: Spending Breakdown by Category
                              GlassCard(
                                padding: const EdgeInsets.all(17),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                l10n.spendingByCategory,
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .titleLarge,
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                isArabic
                                                    ? 'توزيع مصروفات الفترة المختارة'
                                                    : 'Verified distribution excluding internal transfers',
                                                style: const TextStyle(
                                                  fontSize:
                                                      AppTypography.fontCaption,
                                                  color: AppColors.textMuted,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        GestureDetector(
                                          onTap: () =>
                                              context.go(AppRoutes.budgets),
                                          child: Text(
                                            isArabic ? 'الميزانيات' : 'Budgets',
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
                                    const SizedBox(height: 14),

                                    // Macro Stacked Distribution Bar
                                    if (categories.isNotEmpty) ...[
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                        child: SizedBox(
                                          height: 10,
                                          child: Row(
                                            children: categories.map((c) {
                                              return Expanded(
                                                flex: (c.share * 100)
                                                    .round()
                                                    .clamp(1, 100),
                                                child: Container(
                                                  margin:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 1,
                                                      ),
                                                  color: c.color,
                                                ),
                                              );
                                            }).toList(),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 14),
                                    ],

                                    // Category Breakdown Rows
                                    for (
                                      var i = 0;
                                      i < categories.length;
                                      i++
                                    ) ...[
                                      if (i > 0)
                                        const Divider(
                                          color: AppColors.borderSubtle,
                                          height: 18,
                                        ),
                                      _CategoryBreakdownRow(
                                        cat: categories[i],
                                        isArabic: isArabic,
                                        localeCode: localeCode,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Section 3: AI Financial Advisor Card
                              if (_showAdvisor) ...[
                                GlassCard(
                                  padding: const EdgeInsets.all(16),
                                  gradient: isDark
                                      ? AppColors.aiCardGradient
                                      : null,
                                  borderColor: AppColors.aiCardBorder,
                                  boxShadow: const [
                                    BoxShadow(
                                      color: AppColors.aiCardGlow,
                                      blurRadius: 28,
                                      spreadRadius: -4,
                                    ),
                                  ],
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            width: 40,
                                            height: 40,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: AppColors.primaryContainer,
                                              border: Border.all(
                                                color: AppColors.aiCardBorder,
                                              ),
                                            ),
                                            child: const Icon(
                                              Icons.psychology_outlined,
                                              size: 20,
                                              color: AppColors.primaryLight,
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Flexible(
                                                      child: Text(
                                                        isArabic
                                                            ? 'المستشار المالي الذكي'
                                                            : 'AI Financial Advisor',
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: TextStyle(
                                                          fontSize:
                                                              AppTypography
                                                                  .fontBodyLg,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          color: isDark
                                                              ? AppColors
                                                                    .textPrimary
                                                              : AppColors
                                                                    .lightTextPrimary,
                                                        ),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 6),
                                                    Container(
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                            horizontal: 7,
                                                            vertical: 2,
                                                          ),
                                                      decoration: BoxDecoration(
                                                        color: AppColors
                                                            .mintContainer,
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              999,
                                                            ),
                                                      ),
                                                      child: Text(
                                                        isArabic
                                                            ? 'إرشادي'
                                                            : 'Assistive',
                                                        style: const TextStyle(
                                                          fontSize:
                                                              AppTypography
                                                                  .fontMicro,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color: AppColors.mint,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  l10n.aiDisclaimer,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: AppTypography
                                                        .fontCaptionSm,
                                                    color: AppColors.textMuted,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: isDark
                                              ? AppColors.inputSurface
                                                    .withValues(alpha: 0.72)
                                              : AppColors.lightBackground,
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          border: Border.all(
                                            color: AppColors.borderHeader,
                                          ),
                                        ),
                                        child: Text(
                                          isArabic
                                              ? 'توصية التدفق النقدي: نقل 450 ج.م من فائض الطعام غير المستخدم إلى خزنة الادخار يرفع معدل ادخارك إلى 47% هذا الشهر.'
                                              : 'Cash Flow Recommendation: Moving EGP 450 from your unused dining buffer to Savings Vault lifts your monthly savings rate to 47%.',
                                          style: TextStyle(
                                            fontSize: AppTypography.fontBodySm,
                                            height: 1.45,
                                            color: isDark
                                                ? AppColors.textPrimary
                                                : AppColors.lightTextPrimary,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: GradientPrimaryButton(
                                              label: isArabic
                                                  ? 'مراجعة التوصية'
                                                  : 'Review Suggestion',
                                              height: 40,
                                              fontSize:
                                                  AppTypography.fontBodySm,
                                              foregroundColor:
                                                  AppColors.onPrimaryLight,
                                              onPressed: () => context.push(
                                                AppRoutes.addTransaction,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          TextButton(
                                            onPressed: () => setState(
                                              () => _showAdvisor = false,
                                            ),
                                            child: Text(
                                              isArabic ? 'تجاهل' : 'Dismiss',
                                              style: const TextStyle(
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                              ],

                              // Section 4: Weekly Anomaly Alert Card
                              GlassCard(
                                padding: const EdgeInsets.all(15),
                                borderColor: AppColors.warning.withValues(
                                  alpha: 0.35,
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      width: 36,
                                      height: 36,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: AppColors.warningContainer,
                                      ),
                                      child: const Icon(
                                        Icons.warning_amber_rounded,
                                        size: 18,
                                        color: AppColors.warning,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  isArabic
                                                      ? 'تنبيه انحراف أسبوعي'
                                                      : 'Weekly Anomaly Alert',
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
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
                                              ),
                                              const SizedBox(width: 8),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 2,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: AppColors
                                                      .warningContainer,
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        999,
                                                      ),
                                                ),
                                                child: Text(
                                                  '+24%',
                                                  style: AppTypography.mono(
                                                    fontSize: AppTypography
                                                        .fontCaptionSm,
                                                    fontWeight: FontWeight.w700,
                                                    color: AppColors.warning,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            isArabic
                                                ? 'مصاريف الكافيهات والمطاعم ارتفعت بنسبة 24% مقارنة بمتوسط آخر 4 أسابيع.'
                                                : 'Dining & coffee spend rose 24% above your 4-week rolling baseline.',
                                            style: const TextStyle(
                                              fontSize:
                                                  AppTypography.fontCaption,
                                              height: 1.4,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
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

class _AxisLabel extends StatelessWidget {
  const _AxisLabel(this.text, {this.highlight = false});

  final String text;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: AppTypography.fontCaptionSm,
        fontWeight: highlight ? FontWeight.w600 : FontWeight.w400,
        color: highlight ? AppColors.primaryLight : AppColors.textMuted,
      ),
    );
  }
}

class _ChartLegendItem extends StatelessWidget {
  const _ChartLegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 3,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: AppTypography.fontCaptionSm,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}

class _CategoryBreakdownRow extends StatelessWidget {
  const _CategoryBreakdownRow({
    required this.cat,
    required this.isArabic,
    required this.localeCode,
  });

  final _AnalyticsCategory cat;
  final bool isArabic;
  final String localeCode;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            color: cat.color.withValues(alpha: 0.14),
            border: Border.all(color: cat.color.withValues(alpha: 0.28)),
          ),
          child: Icon(cat.icon, size: 17, color: cat.color),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isArabic ? cat.nameAr : cat.nameEn,
                style: TextStyle(
                  fontSize: AppTypography.fontBody,
                  fontWeight: FontWeight.w600,
                  color: isDark
                      ? AppColors.textPrimary
                      : AppColors.lightTextPrimary,
                ),
              ),
              const SizedBox(height: 5),
              SizedBox(
                width: 96,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: cat.share,
                    minHeight: 5,
                    backgroundColor: isDark
                        ? AppColors.surfaceElevated
                        : AppColors.lightBorder,
                    valueColor: AlwaysStoppedAnimation<Color>(cat.color),
                  ),
                ),
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              Money.fromMinorUnits(cat.minorUnits).format(localeCode),
              style: AppTypography.mono(
                fontSize: AppTypography.fontBody,
                fontWeight: FontWeight.w700,
                color: isDark
                    ? AppColors.textPrimary
                    : AppColors.lightTextPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${(cat.share * 100).round()}%',
              style: AppTypography.mono(
                fontSize: AppTypography.fontCaptionSm,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SpendTrajectoryPainter extends CustomPainter {
  const _SpendTrajectoryPainter({required this.timeframeIndex});

  final int timeframeIndex;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = AppColors.borderSubtle
      ..strokeWidth = 1;

    // 4 horizontal gridlines
    for (var i = 0; i < 4; i++) {
      final y = size.height * (0.15 + i * 0.26);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Monthly Cap reference line (coral)
    final capY = size.height * 0.18;
    final capPaint = Paint()
      ..color = AppColors.expense.withValues(alpha: 0.45)
      ..strokeWidth = 1.2;
    canvas.drawLine(Offset(0, capY), Offset(size.width, capY), capPaint);

    final bump = (timeframeIndex - 1) * 0.04;
    final midX = size.width * 0.54;
    final midY = size.height * (0.48 - bump);

    // Actual curve (Indigo)
    final actualPath = Path()
      ..moveTo(0, size.height * 0.88)
      ..cubicTo(
        size.width * 0.18,
        size.height * 0.78,
        size.width * 0.34,
        size.height * (0.62 - bump),
        midX,
        midY,
      );

    // Soft area fill under actual curve
    final fillPath = Path.from(actualPath)
      ..lineTo(midX, size.height * 0.93)
      ..lineTo(0, size.height * 0.93)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppColors.primary.withValues(alpha: 0.28),
          AppColors.primary.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(fillPath, fillPaint);

    final actualPaint = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(actualPath, actualPaint);

    // Forecast confidence band (Mint)
    final bandPath = Path()
      ..moveTo(midX, midY)
      ..lineTo(size.width, size.height * (0.20 - bump))
      ..lineTo(size.width, size.height * (0.38 - bump))
      ..close();
    canvas.drawPath(
      bandPath,
      Paint()..color = AppColors.mint.withValues(alpha: 0.12),
    );

    // Forecast trajectory line (Mint)
    final forecastPath = Path()
      ..moveTo(midX, midY)
      ..cubicTo(
        size.width * 0.70,
        size.height * (0.38 - bump),
        size.width * 0.86,
        size.height * (0.32 - bump),
        size.width,
        size.height * (0.28 - bump),
      );
    final forecastPaint = Paint()
      ..color = AppColors.mint
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(forecastPath, forecastPaint);

    // Glowing "Today" anchor dot
    canvas.drawCircle(
      Offset(midX, midY),
      7,
      Paint()..color = AppColors.primaryLight.withValues(alpha: 0.3),
    );
    canvas.drawCircle(
      Offset(midX, midY),
      4,
      Paint()..color = AppColors.primaryLight,
    );
  }

  @override
  bool shouldRepaint(covariant _SpendTrajectoryPainter oldDelegate) =>
      oldDelegate.timeframeIndex != timeframeIndex;
}

final class _AnalyticsCategory {
  const _AnalyticsCategory({
    required this.nameEn,
    required this.nameAr,
    required this.minorUnits,
    required this.share,
    required this.color,
    required this.icon,
  });

  final String nameEn;
  final String nameAr;
  final int minorUnits;
  final double share;
  final Color color;
  final IconData icon;
}
