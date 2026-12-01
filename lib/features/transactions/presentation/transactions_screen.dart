import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/l10n_extension.dart';
import '../../../core/money/money.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';

/// Ledger item view model passed between Transactions and Transaction Details.
class LedgerTransactionView {
  const LedgerTransactionView({
    required this.id,
    required this.groupKey,
    required this.merchantEn,
    required this.merchantAr,
    required this.categoryEn,
    required this.categoryAr,
    required this.accountEn,
    required this.accountAr,
    required this.timeEn,
    required this.timeAr,
    required this.dateFullEn,
    required this.dateFullAr,
    required this.minorUnits,
    required this.kind,
    required this.icon,
    this.noteEn = 'Weekly purchase',
    this.noteAr = 'مشتريات أسبوعية',
    this.receiptFile = 'receipt_nov6.jpg',
    this.aiVerified = true,
  });

  final String id;
  final String groupKey; // 'today', 'yesterday', 'nov5'
  final String merchantEn;
  final String merchantAr;
  final String categoryEn;
  final String categoryAr;
  final String accountEn;
  final String accountAr;
  final String timeEn;
  final String timeAr;
  final String dateFullEn;
  final String dateFullAr;
  final int minorUnits;
  final String kind; // 'income', 'expense', 'transfer'
  final IconData icon;
  final String noteEn;
  final String noteAr;
  final String receiptFile;
  final bool aiVerified;
}

/// BudgetAI Transactions screen matching Figma node `4023:2`.
class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedTab = 'all'; // all, income, expense
  String _selectedCategory = 'all';

  final List<LedgerTransactionView> _transactions = [
    const LedgerTransactionView(
      id: 'tx-1',
      groupKey: 'today',
      merchantEn: 'Stripe Payout',
      merchantAr: 'تحويل عمل حر (Stripe)',
      categoryEn: 'Freelance',
      categoryAr: 'عمل حر',
      accountEn: 'Chase ••4821',
      accountAr: 'CIB ••4821',
      timeEn: '09:42 AM',
      timeAr: '09:42 ص',
      dateFullEn: 'Nov 6, 2026 · 09:42 AM',
      dateFullAr: '6 نوفمبر 2026 · 09:42 ص',
      minorUnits: 145000,
      kind: 'income',
      icon: Icons.account_balance_wallet_outlined,
      noteEn: 'Monthly freelance invoice',
      noteAr: 'فاتورة عمل حر شهرية',
      receiptFile: 'stripe_payout_nov6.pdf',
    ),
    const LedgerTransactionView(
      id: 'tx-2',
      groupKey: 'today',
      merchantEn: 'Blue Bottle Coffee',
      merchantAr: 'كافيه بلو بوتل',
      categoryEn: 'Dining & Drinks',
      categoryAr: 'طعام ومشروبات',
      accountEn: 'Chase ••4821',
      accountAr: 'CIB ••4821',
      timeEn: '08:15 AM',
      timeAr: '08:15 ص',
      dateFullEn: 'Nov 6, 2026 · 08:15 AM',
      dateFullAr: '6 نوفمبر 2026 · 08:15 ص',
      minorUnits: 675,
      kind: 'expense',
      icon: Icons.local_cafe_outlined,
      noteEn: 'Morning latte',
      noteAr: 'قهوة الصباح',
      receiptFile: 'coffee_nov6.jpg',
    ),
    const LedgerTransactionView(
      id: 'tx-3',
      groupKey: 'today',
      merchantEn: 'Uber Ride',
      merchantAr: 'رحلة أوبر',
      categoryEn: 'Transport',
      categoryAr: 'مواصلات',
      accountEn: 'Chase ••4821',
      accountAr: 'CIB ••4821',
      timeEn: 'Yesterday',
      timeAr: 'أمس',
      dateFullEn: 'Nov 6, 2026 · 07:30 AM',
      dateFullAr: '6 نوفمبر 2026 · 07:30 ص',
      minorUnits: 1840,
      kind: 'expense',
      icon: Icons.directions_car_outlined,
      noteEn: 'Commute to office',
      noteAr: 'مشوار العمل',
      receiptFile: 'uber_trip_nov6.jpg',
    ),
    const LedgerTransactionView(
      id: 'tx-4',
      groupKey: 'yesterday',
      merchantEn: 'Whole Foods Market',
      merchantAr: 'سوبرماركت كارفور',
      categoryEn: 'Groceries',
      categoryAr: 'بقالة',
      accountEn: 'Chase ••4821',
      accountAr: 'CIB ••4821',
      timeEn: '06:15 PM',
      timeAr: '06:15 م',
      dateFullEn: 'Nov 6, 2026 · 06:15 PM',
      dateFullAr: '6 نوفمبر 2026 · 06:15 م',
      minorUnits: 8420,
      kind: 'expense',
      icon: Icons.shopping_cart_outlined,
      noteEn: 'Weekly groceries',
      noteAr: 'طلبات البيت الأسبوعية',
      receiptFile: 'whole_foods_nov6.jpg',
    ),
    const LedgerTransactionView(
      id: 'tx-5',
      groupKey: 'yesterday',
      merchantEn: 'Netflix',
      merchantAr: 'اشتراك نتفليكس',
      categoryEn: 'Subscriptions',
      categoryAr: 'اشتراكات',
      accountEn: 'Savings Vault',
      accountAr: 'خزنة الادخار',
      timeEn: '11:00 AM',
      timeAr: '11:00 ص',
      dateFullEn: 'Nov 5, 2026 · 11:00 AM',
      dateFullAr: '5 نوفمبر 2026 · 11:00 ص',
      minorUnits: 1549,
      kind: 'expense',
      icon: Icons.tv_rounded,
      noteEn: 'Monthly plan',
      noteAr: 'اشتراك شهري',
      receiptFile: 'netflix_nov5.pdf',
    ),
    const LedgerTransactionView(
      id: 'tx-6',
      groupKey: 'yesterday',
      merchantEn: 'Amazon',
      merchantAr: 'أمازون مصر',
      categoryEn: 'Shopping',
      categoryAr: 'تسوق',
      accountEn: 'Chase ••4821',
      accountAr: 'CIB ••4821',
      timeEn: '09:20 AM',
      timeAr: '09:20 ص',
      dateFullEn: 'Nov 5, 2026 · 09:20 AM',
      dateFullAr: '5 نوفمبر 2026 · 09:20 ص',
      minorUnits: 4299,
      kind: 'expense',
      icon: Icons.local_offer_outlined,
      noteEn: 'Desk accessories',
      noteAr: 'إكسسوارات مكتب',
      receiptFile: 'amazon_nov5.pdf',
    ),
    const LedgerTransactionView(
      id: 'tx-7',
      groupKey: 'nov5',
      merchantEn: 'Rent Payment',
      merchantAr: 'إيجار الشقة',
      categoryEn: 'Housing',
      categoryAr: 'سكن وفواتير',
      accountEn: 'Chase ••4821',
      accountAr: 'CIB ••4821',
      timeEn: '08:00 AM',
      timeAr: '08:00 ص',
      dateFullEn: 'Nov 5, 2026 · 08:00 AM',
      dateFullAr: '5 نوفمبر 2026 · 08:00 ص',
      minorUnits: 145000,
      kind: 'expense',
      icon: Icons.home_outlined,
      noteEn: 'November rent',
      noteAr: 'إيجار شهر نوفمبر',
      receiptFile: 'rent_nov5.pdf',
    ),
    const LedgerTransactionView(
      id: 'tx-8',
      groupKey: 'nov5',
      merchantEn: 'Transfer to Savings',
      merchantAr: 'تحويل إلى الادخار',
      categoryEn: 'Transfer',
      categoryAr: 'تحويل',
      accountEn: 'Cash → Savings Vault',
      accountAr: 'كاش ← خزنة الادخار',
      timeEn: 'Not counted',
      timeAr: 'غير محتسب',
      dateFullEn: 'Nov 5, 2026 · 07:45 AM',
      dateFullAr: '5 نوفمبر 2026 · 07:45 ص',
      minorUnits: 50000,
      kind: 'transfer',
      icon: Icons.swap_horiz_rounded,
      noteEn: 'Internal savings allocation',
      noteAr: 'تحويل داخلي للادخار',
      receiptFile: 'transfer_nov5.pdf',
      aiVerified: false,
    ),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openDetails(LedgerTransactionView tx) async {
    final deleted = await context.push<bool>(
      AppRoutes.transactionDetails,
      extra: tx,
    );
    if (deleted == true && mounted) {
      setState(() {
        _transactions.removeWhere((item) => item.id == tx.id);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final localeCode = isArabic ? 'ar' : 'en';

    final filtered = _transactions.where((tx) {
      if (_selectedTab == 'income' && tx.kind != 'income') return false;
      if (_selectedTab == 'expense' && tx.kind != 'expense') return false;
      if (_selectedCategory != 'all' && tx.categoryEn != _selectedCategory) {
        return false;
      }
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        return tx.merchantEn.toLowerCase().contains(q) ||
            tx.merchantAr.contains(q) ||
            tx.categoryEn.toLowerCase().contains(q) ||
            tx.categoryAr.contains(q);
      }
      return true;
    }).toList();

    final todayItems = filtered.where((t) => t.groupKey == 'today').toList();
    final yesterdayItems =
        filtered.where((t) => t.groupKey == 'yesterday').toList();
    final nov5Items = filtered.where((t) => t.groupKey == 'nov5').toList();

    final monthlyIncome = Money.fromMinorUnits(842000);
    final monthlyExpense = Money.fromMinorUnits(318050);

    return Scaffold(
      backgroundColor: isDark ? AppColors.background : AppColors.lightBackground,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            FigmaTabHeader(
              subtitle: l10n.transactions,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: isArabic ? 'إضافة معاملة' : 'Add Transaction',
                    onPressed: () => context.push(AppRoutes.addTransaction),
                    icon: const Icon(
                      Icons.add_circle_outline_rounded,
                      size: 22,
                      color: AppColors.primaryLight,
                    ),
                  ),
                  IconButton(
                    tooltip: isArabic ? 'مسح إيصال' : 'Scan Receipt',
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
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 448),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l10n.transactions,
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
                              ? 'ابحث وصفِّ وراجع كل عمليات الدخل والمصروف.'
                              : 'Search, filter and review every income and expense.',
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark
                                ? AppColors.textSecondary
                                : AppColors.lightTextSecondary,
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Search bar + filter button
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _searchController,
                                onChanged: (val) =>
                                    setState(() => _searchQuery = val.trim()),
                                style: TextStyle(
                                  fontSize: 14,
                                  color: isDark
                                      ? AppColors.textPrimary
                                      : AppColors.lightTextPrimary,
                                ),
                                decoration: InputDecoration(
                                  hintText: isArabic
                                      ? 'ابحث في المعاملات...'
                                      : 'Search transactions',
                                  hintStyle: const TextStyle(
                                    fontSize: 14,
                                    color: AppColors.textMuted,
                                  ),
                                  prefixIcon: const Icon(
                                    Icons.search_rounded,
                                    size: 19,
                                    color: AppColors.textMuted,
                                  ),
                                  filled: true,
                                  fillColor: isDark
                                      ? AppColors.inputSurface
                                      : AppColors.lightSurface,
                                  isDense: true,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 12,
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: BorderSide(
                                      color: isDark
                                          ? AppColors.border
                                          : AppColors.lightBorder,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: const BorderSide(
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Material(
                              color: isDark
                                  ? AppColors.surfaceElevated
                                  : AppColors.lightSurface,
                              borderRadius: BorderRadius.circular(10),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: () {
                                  setState(() {
                                    _selectedCategory = 'all';
                                    _selectedTab = 'all';
                                    _searchController.clear();
                                    _searchQuery = '';
                                  });
                                },
                                child: Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: isDark
                                          ? AppColors.border
                                          : AppColors.lightBorder,
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.filter_list_rounded,
                                    size: 20,
                                    color: isDark
                                        ? AppColors.textPrimary
                                        : AppColors.lightTextPrimary,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Filter Chips Row
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _FilterPillChip(
                                icon: Icons.calendar_today_outlined,
                                label: isArabic ? 'نوفمبر 2026' : 'Nov 2026',
                                onTap: () {},
                              ),
                              const SizedBox(width: 8),
                              _FilterPillChip(
                                label: _selectedCategory == 'all'
                                    ? (isArabic ? 'الفئة' : 'Category')
                                    : _selectedCategory,
                                active: _selectedCategory != 'all',
                                onTap: () {
                                  setState(() {
                                    _selectedCategory =
                                        _selectedCategory == 'all'
                                        ? 'Groceries'
                                        : 'all';
                                  });
                                },
                              ),
                              const SizedBox(width: 8),
                              _FilterPillChip(
                                label: isArabic ? 'الحساب' : 'Account',
                                onTap: () =>
                                    context.push(AppRoutes.accountsList),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // All / Income / Expense Segmented Control
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.surface
                                : AppColors.lightSurface,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: isDark
                                  ? AppColors.borderSubtle
                                  : AppColors.lightBorder,
                            ),
                          ),
                          child: Row(
                            children: [
                              _SegmentTab(
                                label: isArabic ? 'الكل' : 'All',
                                active: _selectedTab == 'all',
                                onTap: () =>
                                    setState(() => _selectedTab = 'all'),
                              ),
                              _SegmentTab(
                                label: l10n.income,
                                active: _selectedTab == 'income',
                                onTap: () =>
                                    setState(() => _selectedTab = 'income'),
                              ),
                              _SegmentTab(
                                label: l10n.expense,
                                active: _selectedTab == 'expense',
                                onTap: () =>
                                    setState(() => _selectedTab = 'expense'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Income / Expenses Summary Cards
                        Row(
                          children: [
                            Expanded(
                              child: GlassCard(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isArabic ? 'الدخل' : 'INCOME',
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 0.7,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment:
                                          AlignmentDirectional.centerStart,
                                      child: Text(
                                        '+${monthlyIncome.format(localeCode)}',
                                        style: AppTypography.mono(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.mint,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: GlassCard(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isArabic ? 'المصروفات' : 'EXPENSES',
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 0.7,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment:
                                          AlignmentDirectional.centerStart,
                                      child: Text(
                                        '-${monthlyExpense.format(localeCode)}',
                                        style: AppTypography.mono(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.expenseSoft,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Transfer invariant notice
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 1),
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
                                    ? 'التحويلات بين حساباتك لا تُحتسب كدخل أو مصروف.'
                                    : 'Transfers between your accounts are not counted as income or expenses.',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),

                        if (filtered.isEmpty)
                          EmptyStateWidget(
                            icon: Icons.receipt_long_outlined,
                            title: l10n.noTransactionsYet,
                            subtitle: isArabic
                                ? 'جرّب تغيير الفلتر أو أضف معاملة جديدة'
                                : 'Try clearing your filters or add a new transaction.',
                          ),

                        if (todayItems.isNotEmpty) ...[
                          _LedgerGroup(
                            title: isArabic ? 'اليوم' : 'TODAY',
                            items: todayItems,
                            isArabic: isArabic,
                            localeCode: localeCode,
                            onTapItem: _openDetails,
                          ),
                          const SizedBox(height: 16),
                        ],
                        if (yesterdayItems.isNotEmpty) ...[
                          _LedgerGroup(
                            title: isArabic ? 'أمس' : 'YESTERDAY',
                            items: yesterdayItems,
                            isArabic: isArabic,
                            localeCode: localeCode,
                            onTapItem: _openDetails,
                          ),
                          const SizedBox(height: 16),
                        ],
                        if (nov5Items.isNotEmpty) ...[
                          _LedgerGroup(
                            title: isArabic ? '5 نوفمبر' : 'NOV 5',
                            items: nov5Items,
                            isArabic: isArabic,
                            localeCode: localeCode,
                            onTapItem: _openDetails,
                          ),
                        ],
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

class _FilterPillChip extends StatelessWidget {
  const _FilterPillChip({
    this.icon,
    required this.label,
    this.active = false,
    required this.onTap,
  });

  final IconData? icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: active
              ? AppColors.primaryContainer
              : (isDark ? AppColors.surface : AppColors.lightSurface),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: active
                ? AppColors.primary
                : (isDark ? AppColors.border : AppColors.lightBorder),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 13, color: AppColors.textSecondary),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: active
                    ? AppColors.primaryLight
                    : (isDark
                          ? AppColors.textPrimary
                          : AppColors.lightTextPrimary),
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 15,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _SegmentTab extends StatelessWidget {
  const _SegmentTab({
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
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: active
                ? (isDark
                      ? AppColors.surfaceElevated
                      : AppColors.primaryContainer)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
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

class _LedgerGroup extends StatelessWidget {
  const _LedgerGroup({
    required this.title,
    required this.items,
    required this.isArabic,
    required this.localeCode,
    required this.onTapItem,
  });

  final String title;
  final List<LedgerTransactionView> items;
  final bool isArabic;
  final String localeCode;
  final ValueChanged<LedgerTransactionView> onTapItem;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8, left: 2, right: 2),
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.8,
              color: AppColors.textMuted,
            ),
          ),
        ),
        GlassCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: List.generate(items.length, (i) {
              final tx = items[i];
              final formatted = Money.fromMinorUnits(tx.minorUnits).format(
                localeCode,
              );
              final signedAmount = switch (tx.kind) {
                'income' => '+$formatted',
                'expense' => '-$formatted',
                _ => formatted,
              };
              final amountColor = switch (tx.kind) {
                'income' => AppColors.mint,
                'expense' => AppColors.expenseSoft,
                _ =>
                  isDark ? AppColors.textPrimary : AppColors.lightTextPrimary,
              };

              return Column(
                children: [
                  if (i > 0)
                    Divider(
                      height: 1,
                      color: isDark
                          ? AppColors.borderSubtle
                          : AppColors.lightBorder,
                    ),
                  InkWell(
                    onTap: () => onTapItem(tx),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 13,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: tx.kind == 'income'
                                  ? AppColors.mint.withValues(alpha: 0.14)
                                  : (isDark
                                        ? AppColors.surfaceElevated
                                        : AppColors.lightBackground),
                              border: Border.all(
                                color: tx.kind == 'income'
                                    ? AppColors.mintBorder
                                    : (isDark
                                          ? AppColors.borderHeader
                                          : AppColors.lightBorder),
                              ),
                            ),
                            child: Icon(
                              tx.icon,
                              size: 18,
                              color: tx.kind == 'income'
                                  ? AppColors.mint
                                  : AppColors.primaryLight,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isArabic ? tx.merchantAr : tx.merchantEn,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: isDark
                                        ? AppColors.textPrimary
                                        : AppColors.lightTextPrimary,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${isArabic ? tx.categoryAr : tx.categoryEn} · ${isArabic ? tx.accountAr : tx.accountEn}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.textMuted,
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
                                signedAmount,
                                style: AppTypography.mono(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: amountColor,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                isArabic ? tx.timeAr : tx.timeEn,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            }),
          ),
        ),
      ],
    );
  }
}
