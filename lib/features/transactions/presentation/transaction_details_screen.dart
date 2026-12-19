import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_categories.dart';
import '../../../core/localization/l10n_extension.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/state/budget_ai_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/figma_components.dart';
import '../domain/transaction.dart';

/// Transaction Details screen matching BudgetAI Figma Image 15.
class TransactionDetailsScreen extends StatelessWidget {
  const TransactionDetailsScreen({super.key, required this.transaction});

  final Transaction transaction;

  Future<void> _confirmDelete(
    BuildContext context,
    BudgetAiController controller,
    Transaction tx,
    bool isArabic,
  ) async {
    final l10n = context.l10n;
    final formatted = controller.formatMoney(tx.amount, isArabic: isArabic);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.deleteTransaction),
        content: Text(
          isArabic
              ? 'حذف هذه المعاملة سيعيد مبلغ $formatted إلى رصيد حسابك وميزانيتك مرة واحدة فقط.'
              : 'Deleting this transaction restores $formatted to your account balance and budget exactly once.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              l10n.delete,
              style: const TextStyle(color: AppColors.expense),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    controller.deleteTransaction(tx.id);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isArabic
              ? 'تم حذف المعاملة واستعادة الرصيد'
              : 'Transaction deleted and balance restored',
        ),
      ),
    );
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.transactions);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final controller = BudgetAiScope.of(context);
    final textPrimary = AppColors.adaptiveTextPrimary(context);
    final textSecondary = AppColors.adaptiveTextSecondary(context);

    // Fetch latest version from store if updated
    final tx = controller.transactions.firstWhere(
      (t) => t.id == transaction.id,
      orElse: () => transaction,
    );

    final isIncome = tx.type == TransactionType.income;
    final isTransfer = tx.type == TransactionType.transfer;
    final account = controller.accountById(tx.accountId);
    final accountLabel = account?.last4 != null
        ? '${account!.name} ••${account.last4}'
        : (account?.name ?? tx.accountId);

    final matchingBudget = tx.type == TransactionType.expense
        ? controller
              .categoryBudgetsForMonth(tx.dateTime.year, tx.dateTime.month)
              .where((b) => b.category == tx.category)
              .firstOrNull
        : null;
    final usage =
        matchingBudget != null ? controller.budgetUsage(matchingBudget) : null;

    final amountStr = isTransfer
        ? controller.formatMoney(tx.amount, isArabic: isArabic)
        : controller.formatMoney(
            isIncome ? tx.amount : -tx.amount,
            isArabic: isArabic,
            showPlusSign: true,
          );

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            FigmaSubHeader(
              title: l10n.transactionDetails,
              trailing: InkWell(
                onTap: () =>
                    context.push(AppRoutes.addTransaction, extra: tx),
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.adaptiveCard(context),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.adaptiveBorder(context),
                    ),
                  ),
                  child: Icon(
                    Icons.edit_outlined,
                    color: textPrimary,
                    size: 18,
                  ),
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: Column(
                  children: [
                    // 1. Hero Summary Card
                    FigmaCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 22,
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: AppColors.adaptiveElevated(context),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.adaptiveBorder(context),
                              ),
                            ),
                            child: Icon(
                              AppCategories.iconFor(tx.category),
                              color: AppColors.primaryLight,
                              size: 26,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            tx.displayTitle,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: textPrimary,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            amountStr,
                            style: TextStyle(
                              color: isIncome
                                  ? AppColors.mint
                                  : (isTransfer
                                        ? textPrimary
                                        : AppColors.expense),
                              fontSize: 32,
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            children: [
                              StatusPill(
                                icon: Icons.swap_horiz_rounded,
                                label: isIncome
                                    ? l10n.income
                                    : (isTransfer
                                          ? l10n.transfer
                                          : l10n.expense),
                                color: isIncome
                                    ? AppColors.mint
                                    : (isTransfer
                                          ? AppColors.transfer
                                          : AppColors.expense),
                              ),
                              if (tx.aiVerified)
                                StatusPill(
                                  icon: Icons.auto_awesome,
                                  label: isArabic ? 'تم التحقق' : 'AI Verified',
                                  color: AppColors.mint,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // 2. Metadata Card
                    FigmaCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          _DetailRow(
                            icon: Icons.calendar_today_outlined,
                            label: isArabic ? 'التاريخ والوقت' : 'Date & time',
                            value: _formatDateTime(tx.dateTime, isArabic),
                          ),
                          Divider(
                            height: 20,
                            color: AppColors.adaptiveBorder(context),
                          ),
                          _DetailRow(
                            icon: Icons.credit_card_outlined,
                            label: isArabic ? 'الحساب' : 'Account',
                            value: accountLabel,
                          ),
                          Divider(
                            height: 20,
                            color: AppColors.adaptiveBorder(context),
                          ),
                          _DetailRow(
                            icon: Icons.sell_outlined,
                            label: l10n.category,
                            value: AppCategories.localizedLabel(
                              tx.category,
                              isArabic: isArabic,
                            ),
                          ),
                          Divider(
                            height: 20,
                            color: AppColors.adaptiveBorder(context),
                          ),
                          _DetailRow(
                            icon: Icons.swap_horiz_rounded,
                            label: isArabic ? 'النوع' : 'Type',
                            value: isIncome
                                ? l10n.income
                                : (isTransfer ? l10n.transfer : l10n.expense),
                          ),
                          if (tx.description.isNotEmpty) ...[
                            Divider(
                              height: 20,
                              color: AppColors.adaptiveBorder(context),
                            ),
                            _DetailRow(
                              icon: Icons.edit_note_rounded,
                              label: l10n.note,
                              value: tx.description,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // 3. Budget impact Card
                    if (usage != null) ...[
                      FigmaCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.sell_outlined,
                                      size: 16,
                                      color: AppColors.primaryLight,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      isArabic
                                          ? 'الأثر على الميزانية'
                                          : 'Budget impact',
                                      style: TextStyle(
                                        color: textPrimary,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                                StatusPill(
                                  label: isArabic
                                      ? '${usage.percentage}% مستهلك'
                                      : '${usage.percentage}% used',
                                  color: usage.isOverBudget
                                      ? AppColors.expense
                                      : (usage.isNearLimit
                                            ? AppColors.warning
                                            : AppColors.mint),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              '${AppCategories.localizedLabel(tx.category, isArabic: isArabic)} · ${controller.formatMoney(usage.spent, isArabic: isArabic, showDecimals: false)} ${isArabic ? 'من' : 'of'} ${controller.formatMoney(usage.budget.limit, isArabic: isArabic, showDecimals: false)} ${isArabic ? 'هذا الشهر' : 'this month'}',
                              style: TextStyle(
                                color: textSecondary,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: usage.ratio.clamp(0.0, 1.0),
                                minHeight: 6,
                                backgroundColor: AppColors.adaptiveElevated(
                                  context,
                                ),
                                color: usage.isOverBudget
                                    ? AppColors.expense
                                    : (usage.isNearLimit
                                          ? AppColors.warning
                                          : AppColors.mint),
                              ),
                            ),
                            const SizedBox(height: 12),
                            InfoBanner(
                              message: isArabic
                                  ? 'حذف هذه المعاملة يعيد ${controller.formatMoney(tx.amount, isArabic: isArabic)} إلى رصيد حسابك وميزانيتك مرة واحدة فقط.'
                                  : 'Deleting this transaction restores ${controller.formatMoney(tx.amount, isArabic: isArabic)} to your account balance and budget exactly once.',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    // 4. Receipt Attached Card
                    if (tx.receiptAttachment != null) ...[
                      FigmaCard(
                        onTap: () {
                          showDialog<void>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: Text(
                                isArabic ? 'الفاتورة المرفقة' : 'Receipt Image',
                              ),
                              content: Text(tx.receiptAttachment!),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.of(ctx).pop(),
                                  child: Text(l10n.close),
                                ),
                              ],
                            ),
                          );
                        },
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
                                Icons.description_outlined,
                                color: AppColors.primaryLight,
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
                                        ? 'فاتورة مرفقة'
                                        : 'Receipt attached',
                                    style: TextStyle(
                                      color: textPrimary,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    tx.receiptAttachment!,
                                    style: TextStyle(
                                      color: textSecondary,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: textSecondary,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                    ],

                    // 5. Edit & Delete Buttons
                    SizedBox(
                      width: double.infinity,
                      child: FigmaGlowButton(
                        label: l10n.editTransaction,
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () =>
                            context.push(AppRoutes.addTransaction, extra: tx),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: FigmaOutlineButton(
                        label: l10n.deleteTransaction,
                        icon: const Icon(Icons.delete_outline_rounded),
                        color: AppColors.expense,
                        borderColor: AppColors.expense.withAlpha(110),
                        onPressed: () =>
                            _confirmDelete(context, controller, tx, isArabic),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDateTime(DateTime dt, bool isArabic) {
    const months = [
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
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final min = dt.minute.toString().padLeft(2, '0');
    final amPm = dt.hour >= 12 ? (isArabic ? 'م' : 'PM') : (isArabic ? 'ص' : 'AM');
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year} · $hour:$min $amPm';
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.adaptiveTextSecondary(context)),
        const SizedBox(width: 10),
        Text(
          label,
          style: TextStyle(
            color: AppColors.adaptiveTextSecondary(context),
            fontSize: 12.5,
          ),
        ),
        const Spacer(),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              color: AppColors.adaptiveTextPrimary(context),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
