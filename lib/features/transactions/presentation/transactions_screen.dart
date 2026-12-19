import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_categories.dart';
import '../../../core/localization/l10n_extension.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/state/budget_ai_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/figma_components.dart';
import '../domain/transaction.dart';

enum _TxTypeFilter { all, income, expense }

/// Transactions ledger screen matching BudgetAI Figma Image 14.
class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({
    super.key,
    this.initialCategoryFilter,
    this.initialAccountFilter,
  });

  final String? initialCategoryFilter;
  final String? initialAccountFilter;

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final TextEditingController _searchController = TextEditingController();
  _TxTypeFilter _typeFilter = _TxTypeFilter.all;
  String? _categoryFilter;
  String? _accountFilter;

  @override
  void initState() {
    super.initState();
    _categoryFilter = widget.initialCategoryFilter;
    _accountFilter = widget.initialAccountFilter;
  }

  @override
  void didUpdateWidget(covariant TransactionsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialCategoryFilter != oldWidget.initialCategoryFilter &&
        widget.initialCategoryFilter != null) {
      _categoryFilter = widget.initialCategoryFilter;
    }
    if (widget.initialAccountFilter != oldWidget.initialAccountFilter &&
        widget.initialAccountFilter != null) {
      _accountFilter = widget.initialAccountFilter;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final controller = BudgetAiScope.of(context);
    final textPrimary = AppColors.adaptiveTextPrimary(context);
    final textSecondary = AppColors.adaptiveTextSecondary(context);

    final month = controller.selectedMonth;
    final monthTx = controller.transactionsForMonth(month.year, month.month);
    final query = _searchController.text.trim().toLowerCase();

    final filtered = monthTx.where((tx) {
      if (_typeFilter == _TxTypeFilter.income &&
          tx.type != TransactionType.income) {
        return false;
      }
      if (_typeFilter == _TxTypeFilter.expense &&
          tx.type != TransactionType.expense) {
        return false;
      }
      if (_categoryFilter != null && tx.category != _categoryFilter) {
        return false;
      }
      if (_accountFilter != null &&
          tx.accountId != _accountFilter &&
          tx.destinationAccountId != _accountFilter) {
        return false;
      }
      if (query.isNotEmpty) {
        final hay =
            '${tx.displayTitle} ${tx.category} ${tx.description}'.toLowerCase();
        if (!hay.contains(query)) return false;
      }
      return true;
    }).toList();

    final cashFlow = controller.cashFlowForMonth(month.year, month.month);

    // Group filtered transactions by day label
    final grouped = <String, List<Transaction>>{};
    for (final tx in filtered) {
      final label = _dateSectionLabel(tx.dateTime, isArabic);
      grouped.putIfAbsent(label, () => []).add(tx);
    }

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push(AppRoutes.addTransaction),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        child: const Icon(Icons.add_rounded),
      ),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: BudgetAiHeader(
                subtitle: l10n.transactions,
                extraAction: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: l10n.ocrScannerTitle,
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        Icons.document_scanner_outlined,
                        color: textSecondary,
                        size: 20,
                      ),
                      onPressed: () => context.push(AppRoutes.ocrScan),
                    ),
                    IconButton(
                      tooltip: l10n.recurringBills,
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        Icons.repeat_rounded,
                        color: textSecondary,
                        size: 20,
                      ),
                      onPressed: () => context.push(AppRoutes.recurringBills),
                    ),
                  ],
                ),
                onNotificationsTap: () {},
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
              sliver: SliverList.list(
                children: [
                  Text(
                    l10n.transactions,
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
                        ? 'ابحث وصفّ وراجع كل دخل ومصروف.'
                        : 'Search, filter and review every income and expense.',
                    style: TextStyle(color: textSecondary, fontSize: 12.5),
                  ),
                  const SizedBox(height: 14),

                  // Search bar + Reset filter button
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          onChanged: (_) => setState(() {}),
                          style: TextStyle(color: textPrimary, fontSize: 14),
                          decoration: InputDecoration(
                            hintText: isArabic
                                ? 'ابحث في المعاملات'
                                : 'Search transactions',
                            hintStyle: TextStyle(
                              color: AppColors.adaptiveTextMuted(context),
                              fontSize: 13.5,
                            ),
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              color: textSecondary,
                              size: 20,
                            ),
                            filled: true,
                            fillColor: AppColors.adaptiveCard(context),
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 11,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: AppColors.adaptiveBorder(context),
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: () {
                          setState(() {
                            _typeFilter = _TxTypeFilter.all;
                            _categoryFilter = null;
                            _accountFilter = null;
                            _searchController.clear();
                          });
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.adaptiveCard(context),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: (_categoryFilter != null ||
                                      _accountFilter != null)
                                  ? AppColors.primary
                                  : AppColors.adaptiveBorder(context),
                            ),
                          ),
                          child: Icon(
                            Icons.filter_list_rounded,
                            color: (_categoryFilter != null ||
                                    _accountFilter != null)
                                ? AppColors.primaryLight
                                : textPrimary,
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Filter Chips Row: Month | Category | Account
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _FilterChipPill(
                          icon: Icons.calendar_today_outlined,
                          label: _shortMonth(month, isArabic),
                          active: false,
                          onTap: () => controller.shiftSelectedMonth(-1),
                        ),
                        const SizedBox(width: 8),
                        _FilterChipPill(
                          label: _categoryFilter != null
                              ? AppCategories.localizedLabel(
                                  _categoryFilter!,
                                  isArabic: isArabic,
                                )
                              : l10n.category,
                          active: _categoryFilter != null,
                          onTap: () => _pickCategoryFilter(isArabic),
                        ),
                        const SizedBox(width: 8),
                        _FilterChipPill(
                          label: _accountFilter != null
                              ? (controller.accountById(_accountFilter!)?.name ??
                                    l10n.accounts)
                              : (isArabic ? 'الحساب' : 'Account'),
                          active: _accountFilter != null,
                          onTap: () => _pickAccountFilter(controller, isArabic),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Segmented Control: All | Income | Expense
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
                        _SegmentPill(
                          label: isArabic ? 'الكل' : 'All',
                          selected: _typeFilter == _TxTypeFilter.all,
                          onTap: () =>
                              setState(() => _typeFilter = _TxTypeFilter.all),
                        ),
                        _SegmentPill(
                          label: l10n.income,
                          selected: _typeFilter == _TxTypeFilter.income,
                          onTap: () => setState(
                            () => _typeFilter = _TxTypeFilter.income,
                          ),
                        ),
                        _SegmentPill(
                          label: l10n.expense,
                          selected: _typeFilter == _TxTypeFilter.expense,
                          onTap: () => setState(
                            () => _typeFilter = _TxTypeFilter.expense,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Income & Expenses Summary Pair
                  Row(
                    children: [
                      Expanded(
                        child: FigmaCard(
                          padding: const EdgeInsets.all(13),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isArabic ? 'الدخل' : 'INCOME',
                                style: TextStyle(
                                  color: textSecondary,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.7,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                controller.formatMoney(
                                  cashFlow.totalIncome,
                                  isArabic: isArabic,
                                  showPlusSign: true,
                                ),
                                style: const TextStyle(
                                  color: AppColors.mint,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FigmaCard(
                          padding: const EdgeInsets.all(13),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isArabic ? 'المصروفات' : 'EXPENSES',
                                style: TextStyle(
                                  color: textSecondary,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.7,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                controller.formatMoney(
                                  -cashFlow.totalExpense,
                                  isArabic: isArabic,
                                ),
                                style: const TextStyle(
                                  color: AppColors.expense,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  InfoBanner(
                    message: isArabic
                        ? 'التحويلات بين حساباتك لا تُحتسب كدخل أو مصروف.'
                        : 'Transfers between your accounts are not counted as income or expenses.',
                  ),
                  const SizedBox(height: 16),

                  if (grouped.isEmpty)
                    FigmaCard(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          Icon(
                            Icons.receipt_long_outlined,
                            size: 40,
                            color: textSecondary,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            l10n.noTransactionsYet,
                            style: TextStyle(
                              color: textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ...grouped.entries.map((entry) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              entry.key,
                              style: TextStyle(
                                color: textSecondary,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.8,
                              ),
                            ),
                            const SizedBox(height: 8),
                            FigmaCard(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Column(
                                children: [
                                  for (
                                    var i = 0;
                                    i < entry.value.length;
                                    i++
                                  ) ...[
                                    _LedgerRow(
                                      tx: entry.value[i],
                                      controller: controller,
                                      isArabic: isArabic,
                                      onTap: () => context.push(
                                        AppRoutes.transactionDetails,
                                        extra: entry.value[i],
                                      ),
                                    ),
                                    if (i < entry.value.length - 1)
                                      Divider(
                                        height: 1,
                                        indent: 62,
                                        color: AppColors.adaptiveBorder(
                                          context,
                                        ),
                                      ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickCategoryFilter(bool isArabic) async {
    final cats = <String?>[null, ...AppCategories.expenseCategories];
    final picked = await showModalBottomSheet<String?>(
      context: context,
      backgroundColor: AppColors.adaptiveCard(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(16),
        children: cats.map((cat) {
          return ListTile(
            title: Text(
              cat == null
                  ? (isArabic ? 'كل الفئات' : 'All Categories')
                  : AppCategories.localizedLabel(cat, isArabic: isArabic),
              style: TextStyle(
                color: AppColors.adaptiveTextPrimary(context),
              ),
            ),
            trailing: _categoryFilter == cat
                ? const Icon(Icons.check, color: AppColors.primary)
                : null,
            onTap: () => Navigator.of(ctx).pop(cat ?? '__ALL__'),
          );
        }).toList(),
      ),
    );
    if (picked == null) return;
    setState(() {
      _categoryFilter = picked == '__ALL__' ? null : picked;
    });
  }

  Future<void> _pickAccountFilter(
    BudgetAiController controller,
    bool isArabic,
  ) async {
    final picked = await showModalBottomSheet<String?>(
      context: context,
      backgroundColor: AppColors.adaptiveCard(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(16),
        children: [
          ListTile(
            title: Text(
              isArabic ? 'كل الحسابات' : 'All Accounts',
              style: TextStyle(color: AppColors.adaptiveTextPrimary(context)),
            ),
            trailing: _accountFilter == null
                ? const Icon(Icons.check, color: AppColors.primary)
                : null,
            onTap: () => Navigator.of(ctx).pop('__ALL__'),
          ),
          ...controller.accounts.map((acc) {
            return ListTile(
              title: Text(
                acc.name,
                style: TextStyle(color: AppColors.adaptiveTextPrimary(context)),
              ),
              trailing: _accountFilter == acc.id
                  ? const Icon(Icons.check, color: AppColors.primary)
                  : null,
              onTap: () => Navigator.of(ctx).pop(acc.id),
            );
          }),
        ],
      ),
    );
    if (picked == null) return;
    setState(() {
      _accountFilter = picked == '__ALL__' ? null : picked;
    });
  }

  String _dateSectionLabel(DateTime dt, bool isArabic) {
    final now = DateTime.now();
    final day = DateTime(dt.year, dt.month, dt.day);
    final today = DateTime(now.year, now.month, now.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return isArabic ? 'اليوم' : 'TODAY';
    if (diff == 1) return isArabic ? 'أمس' : 'YESTERDAY';
    const months = [
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MAY',
      'JUN',
      'JUL',
      'AUG',
      'SEP',
      'OCT',
      'NOV',
      'DEC',
    ];
    return '${months[dt.month - 1]} ${dt.day}';
  }

  String _shortMonth(DateTime dt, bool isArabic) {
    const en = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    const ar = [
      'يناير',
      'فبراير',
      'مارس',
      'أبريل',
      'مايو',
      'يونيو',
      'يوليو',
      'أغسطس',
      'سبتمبر',
      'أكتوبر',
      'نوفمبر',
      'ديسمبر',
    ];
    return '${isArabic ? ar[dt.month - 1] : en[dt.month - 1]} ${dt.year}';
  }
}

class _FilterChipPill extends StatelessWidget {
  const _FilterChipPill({
    this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData? icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: active
              ? AppColors.primaryContainer
              : AppColors.adaptiveCard(context),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: active
                ? AppColors.primary
                : AppColors.adaptiveBorder(context),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 13,
                color: AppColors.adaptiveTextSecondary(context),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                color: AppColors.adaptiveTextPrimary(context),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 15,
              color: AppColors.adaptiveTextSecondary(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _SegmentPill extends StatelessWidget {
  const _SegmentPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.adaptiveElevated(context)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: selected
                  ? AppColors.adaptiveTextPrimary(context)
                  : AppColors.adaptiveTextSecondary(context),
              fontSize: 12.5,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _LedgerRow extends StatelessWidget {
  const _LedgerRow({
    required this.tx,
    required this.controller,
    required this.isArabic,
    required this.onTap,
  });

  final Transaction tx;
  final BudgetAiController controller;
  final bool isArabic;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textPrimary = AppColors.adaptiveTextPrimary(context);
    final textSecondary = AppColors.adaptiveTextSecondary(context);
    final isIncome = tx.type == TransactionType.income;
    final isTransfer = tx.type == TransactionType.transfer;

    final acc = controller.accountById(tx.accountId);
    final destAcc = tx.destinationAccountId != null
        ? controller.accountById(tx.destinationAccountId!)
        : null;
    final accDisplay = isTransfer && destAcc != null
        ? '${acc?.name ?? ''} → ${destAcc.name}'
        : (acc?.last4 != null ? '${acc!.name} ••${acc.last4}' : (acc?.name ?? ''));

    final amountStr = isTransfer
        ? controller.formatMoney(tx.amount, isArabic: isArabic)
        : controller.formatMoney(
            isIncome ? tx.amount : -tx.amount,
            isArabic: isArabic,
            showPlusSign: true,
          );

    final amountColor = isIncome
        ? AppColors.mint
        : (isTransfer ? textPrimary : AppColors.expense);

    final hour = tx.dateTime.hour % 12 == 0 ? 12 : tx.dateTime.hour % 12;
    final min = tx.dateTime.minute.toString().padLeft(2, '0');
    final amPm = tx.dateTime.hour >= 12 ? 'PM' : 'AM';
    final subRight = isTransfer
        ? (isArabic ? 'غير محتسب' : 'Not counted')
        : '$hour:$min $amPm';

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: isIncome
                    ? AppColors.mintContainer
                    : AppColors.adaptiveElevated(context),
                shape: BoxShape.circle,
                border: Border.all(
                  color: isIncome
                      ? AppColors.mint.withAlpha(80)
                      : AppColors.adaptiveBorder(context),
                ),
              ),
              child: Icon(
                AppCategories.iconFor(tx.category),
                color: isIncome
                    ? AppColors.mint
                    : AppCategories.colorFor(tx.category),
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tx.displayTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: textPrimary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${AppCategories.localizedLabel(tx.category, isArabic: isArabic)} · $accDisplay',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: textSecondary, fontSize: 11.5),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  amountStr,
                  style: TextStyle(
                    color: amountColor,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subRight,
                  style: TextStyle(color: textSecondary, fontSize: 10.5),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
