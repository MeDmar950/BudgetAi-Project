import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/l10n_extension.dart';
import '../../../core/money/money.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../data/mock_transactions_repository.dart';
import '../domain/balance_calculator.dart';
import '../domain/transaction_repository.dart';
import 'transaction_view_mapper.dart';
import 'transactions_controller.dart';
import 'transactions_provider.dart';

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
  final String groupKey;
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
  final String kind;
  final IconData icon;
  final String noteEn;
  final String noteAr;
  final String receiptFile;
  final bool aiVerified;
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
                fontSize: AppTypography.fontCaption,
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

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key, this.controller});

  final TransactionsController? controller;

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  MockTransactionsRepository get _mockRepository =>
      MockTransactionsRepository.instance;
  final _searchController = TextEditingController();
  String _selectedCategory = 'all';
  TransactionsController? _controller;
  bool _ownsController = false;
  List<TransactionAccountOption> _accounts = [];

  @override
  void initState() {
    super.initState();
    _controller = TransactionsController(
      repository: _mockRepository,
      ownerId: 'mock-user',
    );
    _ownsController = true;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final inherited = TransactionsProvider.maybeOf(context);
    final next = widget.controller ?? inherited;
    if (next == null) {
      if (_controller == null) {
        _controller = TransactionsController(
          repository: _mockRepository,
          ownerId: 'mock-user',
        );
        _ownsController = true;
      }
      _loadAccounts();
      return;
    }
    if (!identical(next, _controller)) {
      if (_ownsController) _controller?.dispose();
      _controller = next;
      _ownsController = false;
      if (_controller == null) {
        _controller = TransactionsController(
          repository: _mockRepository,
          ownerId: 'mock-user',
        );
        _ownsController = true;
      }
      _loadAccounts();
      setState(() {});
    }
  }

  @override
  void dispose() {
    if (_ownsController) _controller?.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadAccounts() async {
    final controller = _controller;
    if (controller == null) return;
    try {
      final accounts = await controller.getAccountOptions();
      if (!mounted) return;
      setState(() => _accounts = accounts);
    } catch (_) {}
  }

  void _clearFilters() {
    setState(() {
      _selectedCategory = 'all';
      _searchController.clear();
    });
    _controller?.setSearchQuery('');
    _controller?.setTypeFilter(TransactionTypeFilter.all);
  }

  Future<void> _openDetails(LedgerTransactionView tx) async {
    final domainTx = await _controller?.getById(tx.id);
    if (!mounted || domainTx == null) return;
    await context.push(AppRoutes.transactionDetails, extra: domainTx);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final localeCode = isArabic ? 'ar' : 'en';

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.background
          : AppColors.lightBackground,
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
              child: RefreshIndicator(
                onRefresh: _controller!.refresh,
                child: ListenableBuilder(
                  listenable: _controller!,
                  builder: (context, _) {
                    final filteredDomain = _controller!.filteredTransactions;
                    final views = filteredDomain
                        .map(
                          (transaction) =>
                              _controller!.repository
                                  is MockTransactionsRepository
                              ? _mockRepository.toLedgerView(transaction)
                              : transactionToLedgerView(transaction, _accounts),
                        )
                        .toList();

                    final filtered = views.where((tx) {
                      if (_selectedCategory != 'all' &&
                          tx.categoryEn != _selectedCategory) {
                        return false;
                      }
                      return true;
                    }).toList();
                    final cashFlow = BalanceCalculator.calculateCashFlow(
                      transactions: filteredDomain.where((tx) => !tx.isDraft),
                    );

                    final items = <Object>[];
                    final seenGroups = <String>{};
                    final orderedGroups = <String>[];
                    for (final tx in filtered) {
                      if (seenGroups.add(tx.groupKey)) {
                        orderedGroups.add(tx.groupKey);
                      }
                    }
                    for (final group in orderedGroups) {
                      final groupItems = filtered
                          .where((tx) => tx.groupKey == group)
                          .toList();
                      if (groupItems.isEmpty) continue;
                      items.add(group);
                      items.addAll(groupItems);
                    }

                    return Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 448),
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
                          itemCount: filtered.isEmpty ? 6 : items.length + 6,
                          itemBuilder: (context, index) {
                            if (index == 0) {
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    l10n.transactions,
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
                                        ? 'ابحث وصفِّ وراجع كل عمليات الدخل والمصروف.'
                                        : 'Search, filter and review every income and expense.',
                                    style: TextStyle(
                                      fontSize: AppTypography.fontBodySm,
                                      color: isDark
                                          ? AppColors.textSecondary
                                          : AppColors.lightTextSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                ],
                              );
                            }
                            if (index == 1) {
                              return Column(
                                children: [
                                  TextField(
                                    controller: _searchController,
                                    onChanged: _controller!.setSearchQuery,
                                    decoration: InputDecoration(
                                      hintText: isArabic
                                          ? 'ابحث في المعاملات...'
                                          : 'Search transactions',
                                      prefixIcon: const Icon(
                                        Icons.search_rounded,
                                        size: 19,
                                        color: AppColors.textMuted,
                                      ),
                                      filled: true,
                                      fillColor: isDark
                                          ? AppColors.inputSurface
                                          : AppColors.lightSurface,
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                ],
                              );
                            }
                            if (index == 2) {
                              return Column(
                                children: [
                                  SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    child: Row(
                                      children: [
                                        _FilterPillChip(
                                          icon: Icons.calendar_today_outlined,
                                          label: isArabic
                                              ? 'نوفمبر 2026'
                                              : 'Nov 2026',
                                          onTap: () {},
                                        ),
                                        const SizedBox(width: 8),
                                        _FilterPillChip(
                                          label: _selectedCategory == 'all'
                                              ? (isArabic
                                                    ? 'الفئة'
                                                    : 'Category')
                                              : _selectedCategory,
                                          active: _selectedCategory != 'all',
                                          onTap: () => setState(() {
                                            _selectedCategory =
                                                _selectedCategory == 'all'
                                                ? 'Groceries'
                                                : 'all';
                                          }),
                                        ),
                                        const SizedBox(width: 8),
                                        _FilterPillChip(
                                          label: isArabic
                                              ? 'الحساب'
                                              : 'Account',
                                          onTap: () => context.push(
                                            AppRoutes.accountsList,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                ],
                              );
                            }
                            if (index == 3) {
                              return Column(
                                children: [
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
                                          active:
                                              _controller!.typeFilter ==
                                              TransactionTypeFilter.all,
                                          onTap: () =>
                                              _controller!.setTypeFilter(
                                                TransactionTypeFilter.all,
                                              ),
                                        ),
                                        _SegmentTab(
                                          label: l10n.income,
                                          active:
                                              _controller!.typeFilter ==
                                              TransactionTypeFilter.income,
                                          onTap: () =>
                                              _controller!.setTypeFilter(
                                                TransactionTypeFilter.income,
                                              ),
                                        ),
                                        _SegmentTab(
                                          label: l10n.expense,
                                          active:
                                              _controller!.typeFilter ==
                                              TransactionTypeFilter.expense,
                                          onTap: () =>
                                              _controller!.setTypeFilter(
                                                TransactionTypeFilter.expense,
                                              ),
                                        ),
                                        _SegmentTab(
                                          label: l10n.transfer,
                                          active:
                                              _controller!.typeFilter ==
                                              TransactionTypeFilter.transfer,
                                          onTap: () =>
                                              _controller!.setTypeFilter(
                                                TransactionTypeFilter.transfer,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                ],
                              );
                            }
                            if (index == 4) {
                              return Column(
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: GlassCard(
                                          padding: const EdgeInsets.all(14),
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
                                              const SizedBox(height: 6),
                                              FittedBox(
                                                child: Text(
                                                  '+${cashFlow.totalIncome.format(localeCode)}',
                                                  style: AppTypography.mono(
                                                    fontSize:
                                                        AppTypography.fontTitle,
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
                                              const SizedBox(height: 6),
                                              FittedBox(
                                                child: Text(
                                                  '-${cashFlow.totalExpense.format(localeCode)}',
                                                  style: AppTypography.mono(
                                                    fontSize:
                                                        AppTypography.fontTitle,
                                                    fontWeight: FontWeight.w700,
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
                                  const SizedBox(height: 12),
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Icon(
                                        Icons.info_outline_rounded,
                                        size: 14,
                                        color: AppColors.textMuted,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          isArabic
                                              ? 'التحويلات بين حساباتك لا تُحتسب كدخل أو مصروف.'
                                              : 'Transfers between your accounts are not counted as income or expenses.',
                                          style: const TextStyle(
                                            fontSize: AppTypography.fontCaption,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 18),
                                ],
                              );
                            }
                            if (index == 5) {
                              if (filtered.isEmpty) {
                                return EmptyStateWidget(
                                  icon: Icons.receipt_long_outlined,
                                  title: l10n.noTransactionsYet,
                                  subtitle: isArabic
                                      ? 'جرّب تغيير الفلتر أو أضف معاملة جديدة'
                                      : 'Try clearing your filters or add a new transaction.',
                                  actionLabel: isArabic
                                      ? 'مسح الفلاتر'
                                      : 'Clear filters',
                                  onActionPressed: _clearFilters,
                                );
                              }
                              return const SizedBox.shrink();
                            }

                            final item = items[index - 6];
                            if (item is String) {
                              final title = switch (item) {
                                'today' => isArabic ? 'اليوم' : 'TODAY',
                                'yesterday' => isArabic ? 'أمس' : 'YESTERDAY',
                                _ => item,
                              };
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Text(
                                  title,
                                  style: const TextStyle(
                                    fontSize: AppTypography.fontCaptionSm,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.8,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              );
                            }
                            final tx = item as LedgerTransactionView;
                            final formatted = Money.fromMinorUnits(
                              tx.minorUnits,
                            ).format(localeCode);
                            final signed = switch (tx.kind) {
                              'income' => '+$formatted',
                              'expense' => '-$formatted',
                              _ => formatted,
                            };
                            final amountColor = switch (tx.kind) {
                              'income' => AppColors.mint,
                              'expense' => AppColors.expenseSoft,
                              _ =>
                                isDark
                                    ? AppColors.textPrimary
                                    : AppColors.lightTextPrimary,
                            };
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: GlassCard(
                                padding: EdgeInsets.zero,
                                onTap: () => _openDetails(tx),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 13,
                                  ),
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 20,
                                        backgroundColor: isDark
                                            ? AppColors.surfaceElevated
                                            : AppColors.lightBackground,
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
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              isArabic
                                                  ? tx.merchantAr
                                                  : tx.merchantEn,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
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
                                            const SizedBox(height: 3),
                                            Text(
                                              '${isArabic ? tx.categoryAr : tx.categoryEn} · ${isArabic ? tx.accountAr : tx.accountEn}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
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
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          Text(
                                            signed,
                                            style: AppTypography.mono(
                                              fontSize:
                                                  AppTypography.fontBodyLg,
                                              fontWeight: FontWeight.w700,
                                              color: amountColor,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            isArabic ? tx.timeAr : tx.timeEn,
                                            style: const TextStyle(
                                              fontSize:
                                                  AppTypography.fontCaptionSm,
                                              color: AppColors.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
