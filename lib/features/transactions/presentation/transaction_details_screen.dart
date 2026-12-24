import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/l10n_extension.dart';
import '../../../core/money/money.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../data/mock_transactions_repository.dart';
import '../domain/transaction.dart';
import '../domain/transaction_repository.dart';
import 'transactions_screen.dart';
import 'transaction_view_mapper.dart';
import 'transactions_controller.dart';
import 'transactions_provider.dart';

/// BudgetAI Transaction Details screen matching Figma node `4023:186`.
class TransactionDetailsScreen extends StatefulWidget {
  const TransactionDetailsScreen({
    super.key,
    this.transaction,
    this.ledgerView,
    this.controller,
  });

  final Transaction? transaction;
  final LedgerTransactionView? ledgerView;
  final TransactionsController? controller;

  @override
  State<TransactionDetailsScreen> createState() =>
      _TransactionDetailsScreenState();
}

class _TransactionDetailsScreenState extends State<TransactionDetailsScreen> {
  Transaction? _currentTransaction;
  TransactionsController? _controller;
  bool _ownsController = false;
  List<TransactionAccountOption> _accounts = [];

  @override
  void initState() {
    super.initState();
    _currentTransaction = widget.transaction;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final inherited = TransactionsProvider.maybeOf(context);
    final next = widget.controller ?? inherited;
    if (!identical(next, _controller)) {
      if (_ownsController) _controller?.dispose();
      _controller = next;
      _ownsController = false;
      if (_controller == null) {
        _controller = TransactionsController(
          repository: MockTransactionsRepository.instance,
          ownerId: 'mock-user',
        );
        _ownsController = true;
      }
      _load();
    }
  }

  @override
  void dispose() {
    if (_ownsController) _controller?.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final id = _currentTransaction?.id ?? widget.ledgerView?.id;
    if (id == null) return;
    try {
      final accounts = await _controller!.getAccountOptions();
      final refreshed = await _controller!.getById(id);
      if (!mounted) return;
      setState(() {
        _accounts = accounts;
        if (refreshed != null) _currentTransaction = refreshed;
      });
    } catch (_) {}
  }

  static const _fallback = LedgerTransactionView(
    id: 'tx-4',
    groupKey: 'yesterday',
    merchantEn: 'Whole Foods Market',
    merchantAr: 'سوبرماركت كارفور',
    categoryEn: 'Food & Groceries',
    categoryAr: 'طعام وبقالة',
    accountEn: 'Chase Sapphire ••4821',
    accountAr: 'حساب CIB ••4821',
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
    aiVerified: true,
  );

  Future<void> _confirmDelete(BuildContext context, bool isArabic) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(isArabic ? 'حذف المعاملة' : 'Delete Transaction'),
        content: Text(
          isArabic
              ? 'سيتم استرداد المبلغ إلى رصيد الحساب والميزانية مرة واحدة فقط.'
              : 'This will restore the amount to your account balance and budget exactly once.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              l10n.delete,
              style: const TextStyle(color: AppColors.expenseSoft),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      final id = widget.transaction?.id ?? widget.ledgerView?.id;
      if (id == null) return;
      final deleted = await _controller?.delete(id) ?? false;
      if (deleted && context.mounted) context.pop(true);
    }
  }

  Future<void> _openEdit(BuildContext context) async {
    final id = _currentTransaction?.id ?? widget.ledgerView?.id;
    final transaction =
        _currentTransaction ??
        (id == null ? null : await _controller?.getById(id));
    if (!context.mounted || transaction == null) return;
    await context.push(AppRoutes.addTransaction, extra: transaction);
    if (!mounted) return;
    final refreshed = await _controller?.getById(transaction.id);
    if (!mounted || refreshed == null) return;
    setState(() => _currentTransaction = refreshed);
  }

  @override
  Widget build(BuildContext context) {
    final tx = _currentTransaction != null
        ? (_controller?.repository is MockTransactionsRepository
              ? MockTransactionsRepository.instance.toLedgerView(
                  _currentTransaction!,
                )
              : transactionToLedgerView(_currentTransaction!, _accounts))
        : (widget.ledgerView ?? _fallback);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final localeCode = isArabic ? 'ar' : 'en';

    final amountStr = Money.fromMinorUnits(tx.minorUnits).format(localeCode);
    final signed = switch (tx.kind) {
      'income' => '+$amountStr',
      'expense' => '-$amountStr',
      _ => amountStr,
    };
    final amountColor = switch (tx.kind) {
      'income' => AppColors.mint,
      'expense' => AppColors.expenseSoft,
      _ => isDark ? AppColors.textPrimary : AppColors.lightTextPrimary,
    };
    final typeLabel = switch (tx.kind) {
      'income' => isArabic ? 'دخل' : 'Income',
      'transfer' => isArabic ? 'تحويل' : 'Transfer',
      _ => isArabic ? 'مصروف' : 'Expense',
    };

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.background
          : AppColors.lightBackground,
      body: SafeArea(
        child: Column(
          children: [
            FigmaSubHeader(
              title: isArabic ? 'تفاصيل المعاملة' : 'Transaction Details',
              onBack: () => context.pop(),
              trailing: Material(
                color: isDark
                    ? AppColors.surfaceElevated
                    : AppColors.lightBackground,
                shape: const CircleBorder(),
                child: InkWell(
                  onTap: () => _openEdit(context),
                  customBorder: const CircleBorder(),
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isDark
                            ? AppColors.border
                            : AppColors.lightBorder,
                      ),
                    ),
                    child: Icon(
                      Icons.edit_outlined,
                      size: 16,
                      color: isDark
                          ? AppColors.textPrimary
                          : AppColors.lightTextPrimary,
                    ),
                  ),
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
                        // Hero Amount Card
                        GlassCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 22,
                          ),
                          child: Column(
                            children: [
                              Container(
                                width: 56,
                                height: 56,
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
                                child: Icon(
                                  tx.icon,
                                  size: 26,
                                  color: AppColors.primaryLight,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                isArabic ? tx.merchantAr : tx.merchantEn,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: AppTypography.fontTitle,
                                  fontWeight: FontWeight.w600,
                                  color: isDark
                                      ? AppColors.textPrimary
                                      : AppColors.lightTextPrimary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                signed,
                                style: AppTypography.mono(
                                  fontSize: AppTypography.fontDisplay,
                                  fontWeight: FontWeight.w700,
                                  color: amountColor,
                                  letterSpacing: -0.8,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: tx.kind == 'income'
                                          ? AppColors.mintContainer
                                          : AppColors.expenseSoftContainer,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.swap_horiz_rounded,
                                          size: 13,
                                          color: amountColor,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          typeLabel,
                                          style: TextStyle(
                                            fontSize: AppTypography.fontCaption,
                                            fontWeight: FontWeight.w600,
                                            color: amountColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (tx.aiVerified)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.mintContainer,
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.auto_awesome_rounded,
                                            size: 12,
                                            color: AppColors.mint,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            isArabic
                                                ? 'مؤكد بالذكاء الاصطناعي'
                                                : 'AI Verified',
                                            style: const TextStyle(
                                              fontSize:
                                                  AppTypography.fontCaption,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.mint,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Metadata Rows Card
                        GlassCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 6,
                          ),
                          child: Column(
                            children: [
                              _DetailKeyValueRow(
                                icon: Icons.calendar_today_outlined,
                                label: isArabic
                                    ? 'التاريخ والوقت'
                                    : 'Date & time',
                                value: isArabic ? tx.dateFullAr : tx.dateFullEn,
                              ),
                              const Divider(color: AppColors.borderSubtle),
                              _DetailKeyValueRow(
                                icon: Icons.credit_card_outlined,
                                label: isArabic ? 'الحساب' : 'Account',
                                value: isArabic ? tx.accountAr : tx.accountEn,
                              ),
                              const Divider(color: AppColors.borderSubtle),
                              _DetailKeyValueRow(
                                icon: Icons.local_offer_outlined,
                                label: isArabic ? 'الفئة' : 'Category',
                                value: isArabic ? tx.categoryAr : tx.categoryEn,
                              ),
                              const Divider(color: AppColors.borderSubtle),
                              _DetailKeyValueRow(
                                icon: Icons.swap_horiz_rounded,
                                label: isArabic ? 'النوع' : 'Type',
                                value: typeLabel,
                              ),
                              const Divider(color: AppColors.borderSubtle),
                              _DetailKeyValueRow(
                                icon: Icons.edit_note_rounded,
                                label: isArabic ? 'ملاحظة' : 'Note',
                                value: isArabic ? tx.noteAr : tx.noteEn,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Budget Impact Card
                        if (tx.kind != 'transfer')
                          GlassCard(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.local_offer_outlined,
                                          size: 16,
                                          color: AppColors.primaryLight,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          isArabic
                                              ? 'تأثير الميزانية'
                                              : 'Budget impact',
                                          style: TextStyle(
                                            fontSize: AppTypography.fontBodyLg,
                                            fontWeight: FontWeight.w600,
                                            color: isDark
                                                ? AppColors.textPrimary
                                                : AppColors.lightTextPrimary,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 9,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.mintContainer,
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                      child: Text(
                                        isArabic ? '69% مستخدم' : '69% used',
                                        style: const TextStyle(
                                          fontSize: AppTypography.fontCaptionSm,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.mint,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  isArabic
                                      ? '${tx.categoryAr} · ${Money.fromMinorUnits(31000).format('ar')} من ${Money.fromMinorUnits(45000).format('ar')} هذا الشهر'
                                      : '${tx.categoryEn} · ${Money.fromMinorUnits(31000).format('en')} of ${Money.fromMinorUnits(45000).format('en')} this month',
                                  style: const TextStyle(
                                    fontSize: AppTypography.fontCaption,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: LinearProgressIndicator(
                                    value: 0.69,
                                    minHeight: 7,
                                    backgroundColor: isDark
                                        ? AppColors.surfaceElevated
                                        : AppColors.lightBorder,
                                    valueColor:
                                        const AlwaysStoppedAnimation<Color>(
                                          AppColors.mint,
                                        ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? AppColors.inputSurface.withValues(
                                            alpha: 0.65,
                                          )
                                        : AppColors.lightBackground,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: isDark
                                          ? AppColors.borderSubtle
                                          : AppColors.lightBorder,
                                    ),
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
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
                                          isArabic
                                              ? 'حذف هذه المعاملة يعيد $amountStr إلى رصيد حسابك وميزانيتك مرة واحدة بدقة.'
                                              : 'Deleting this transaction restores $amountStr to your account balance and budget exactly once.',
                                          style: const TextStyle(
                                            fontSize: AppTypography.fontCaption,
                                            height: 1.45,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 14),

                        // Receipt Attached Card
                        GlassCard(
                          padding: const EdgeInsets.all(14),
                          onTap: () => context.push(AppRoutes.ocrScan),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isDark
                                      ? AppColors.surfaceElevated
                                      : AppColors.lightBackground,
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: const Icon(
                                  Icons.description_outlined,
                                  size: 18,
                                  color: AppColors.primaryLight,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isArabic
                                          ? 'إيصال مرفق'
                                          : 'Receipt attached',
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
                                      tx.receiptFile,
                                      style: const TextStyle(
                                        fontSize: AppTypography.fontCaption,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: AppColors.textMuted,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        GradientPrimaryButton(
                          label: isArabic
                              ? 'تعديل المعاملة'
                              : 'Edit Transaction',
                          leadingIcon: const Icon(
                            Icons.edit_outlined,
                            size: 18,
                            color: AppColors.onPrimary,
                          ),
                          onPressed: () => _openEdit(context),
                        ),
                        const SizedBox(height: 12),

                        GlassCard(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          borderColor: AppColors.expenseSoftBorder,
                          onTap: () => _confirmDelete(context, isArabic),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.delete_outline_rounded,
                                size: 18,
                                color: AppColors.expenseSoft,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                isArabic
                                    ? 'حذف المعاملة'
                                    : 'Delete Transaction',
                                style: const TextStyle(
                                  fontSize: AppTypography.fontBodyLg,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.expenseSoft,
                                ),
                              ),
                            ],
                          ),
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

class _DetailKeyValueRow extends StatelessWidget {
  const _DetailKeyValueRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.textMuted),
          const SizedBox(width: 10),
          Text(
            label,
            style: const TextStyle(
              fontSize: AppTypography.fontBodySm,
              color: AppColors.textMuted,
            ),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: AppTypography.fontBody,
                fontWeight: FontWeight.w600,
                color: isDark
                    ? AppColors.textPrimary
                    : AppColors.lightTextPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
