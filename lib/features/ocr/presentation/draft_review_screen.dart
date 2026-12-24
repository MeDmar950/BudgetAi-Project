import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/localization/l10n_extension.dart';
import '../../../core/localization/localization_extensions.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/gradient_primary_button.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/presentation/accounts_controller.dart';
import '../../transactions/presentation/transactions_controller.dart';
import '../../transactions/presentation/transactions_provider.dart';
import '../data/receipt_draft_repository_impl.dart';
import '../domain/receipt_draft.dart';

/// Draft Review & Confirm screen for OCR receipts stored in `receipt_drafts` (`status = 'draft'`).
///
/// Only when the user taps Confirm does this promote the draft (`status = 'confirmed'`)
/// and insert a real live [Transaction] into the ledger via [TransactionsController].
class DraftReviewScreen extends StatefulWidget {
  final ReceiptDraft draft;
  final ReceiptDraftRepository? draftRepository;

  const DraftReviewScreen({
    super.key,
    required this.draft,
    this.draftRepository,
  });

  @override
  State<DraftReviewScreen> createState() => _DraftReviewScreenState();
}

class _DraftReviewScreenState extends State<DraftReviewScreen> {
  late final TextEditingController _amountController;
  late final ReceiptDraftRepository _draftRepository;
  late String _merchant;
  late String _selectedCategory;
  String? _selectedAccountId;
  bool _isSaving = false;
  final _formKey = GlobalKey<FormState>();

  static const List<String> _categories = [
    'Food & Dining',
    'Groceries',
    'Transportation',
    'Housing & Utilities',
    'Shopping',
    'Entertainment',
    'Health & Medical',
    'Education',
    'Other',
  ];

  static const Map<String, IconData> _categoryIcons = {
    'Food & Dining': Icons.restaurant_outlined,
    'Groceries': Icons.shopping_cart_outlined,
    'Transportation': Icons.directions_car_outlined,
    'Housing & Utilities': Icons.home_outlined,
    'Shopping': Icons.shopping_bag_outlined,
    'Entertainment': Icons.movie_outlined,
    'Health & Medical': Icons.local_hospital_outlined,
    'Education': Icons.school_outlined,
    'Other': Icons.category_outlined,
  };

  String _localizedCategory(bool isArabic, String key) {
    if (!isArabic) return key;
    switch (key) {
      case 'Food & Dining':
        return 'طعام ومطاعم';
      case 'Groceries':
        return 'بقالة وسوبرماركت';
      case 'Transportation':
        return 'مواصلات';
      case 'Housing & Utilities':
        return 'سكن وفواتير';
      case 'Shopping':
        return 'تسوق';
      case 'Entertainment':
        return 'ترفيه';
      case 'Health & Medical':
        return 'صحة وعلاج';
      case 'Education':
        return 'تعليم';
      default:
        return 'أخرى';
    }
  }

  @override
  void initState() {
    super.initState();
    _draftRepository = widget.draftRepository ?? ReceiptDraftRepository();
    _amountController = TextEditingController(
      text: widget.draft.extractedAmount.isPositive
          ? widget.draft.extractedAmount.toDecimalString()
          : '',
    );
    _merchant = widget.draft.detectedMerchant ?? '';
    _selectedCategory =
        widget.draft.suggestedCategory != null &&
            _categories.contains(widget.draft.suggestedCategory)
        ? widget.draft.suggestedCategory!
        : _categories.last;
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _editMerchantDialog() async {
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final controller = TextEditingController(text: _merchant);
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isArabic ? 'تعديل اسم التاجر' : 'Edit Merchant'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            hintText: isArabic ? 'اسم المتجر / التاجر' : 'Merchant name',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: Text(l10n.save),
          ),
        ],
      ),
    );
    controller.dispose();
    if (updated != null && updated.isNotEmpty && mounted) {
      setState(() => _merchant = updated);
    }
  }

  Future<void> _pickAccountSheet(List<Account> accounts, bool isArabic) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(16),
        children: accounts.map((acc) {
          final selected = acc.id == (_selectedAccountId ?? accounts.first.id);
          return ListTile(
            leading: Icon(
              Icons.account_balance_wallet_outlined,
              color: selected
                  ? AppColors.primaryLight
                  : AppColors.textSecondary,
            ),
            title: Text(
              acc.localizedName(isArabic),
              style: const TextStyle(color: AppColors.textPrimary),
            ),
            trailing: selected
                ? const Icon(Icons.check_circle, color: AppColors.mint)
                : null,
            onTap: () => Navigator.of(ctx).pop(acc.id),
          );
        }).toList(),
      ),
    );
    if (picked != null && mounted) {
      setState(() => _selectedAccountId = picked);
    }
  }

  Future<void> _confirmDraft() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final normalizedAmount = _amountController.text
        .trim()
        .toWesternArabicDigits();
    final confirmedAmount = Money.parse(normalizedAmount);
    final resolvedMerchant = _merchant.trim().isNotEmpty
        ? _merchant.trim()
        : (widget.draft.detectedMerchant ??
              (isArabic ? 'فاتورة ممسوحة' : 'Scanned receipt'));

    String accountId = _selectedAccountId ?? 'acc-cib';
    String resolvedOwnerId = widget.draft.ownerId;
    TransactionsController? txController = TransactionsProvider.maybeOf(
      context,
    );
    try {
      final accounts = context.read<AccountsController>().accounts;
      if (_selectedAccountId == null && accounts.isNotEmpty) {
        accountId = accounts.first.id;
      }
      txController ??= context.read<TransactionsController>();
    } catch (_) {
      // Standalone widget test without Provider.
    }
    if (txController != null && txController.ownerId.isNotEmpty) {
      resolvedOwnerId = txController.ownerId;
    }

    final confirmedDraft = widget.draft.copyWith(
      ownerId: resolvedOwnerId,
      detectedMerchant: resolvedMerchant,
      suggestedCategory: _selectedCategory,
      status: ReceiptDraftStatus.confirmed,
    );

    final txId = ReceiptDraftRepository.generateUuid();
    final transaction = confirmedDraft.toTransaction(
      accountId: accountId,
      confirmedCategory: _selectedCategory,
      confirmedAmount: confirmedAmount,
      transactionId: txId,
      merchantOverride: resolvedMerchant,
    );

    var linkedTxId = txId;
    bool created = true;
    if (txController != null) {
      created = await txController.create(transaction);
      if (created && txController.transactions.isNotEmpty) {
        final matched = txController.transactions.where(
          (t) =>
              t.accountId == accountId &&
              t.amount == confirmedAmount &&
              t.category == _selectedCategory &&
              t.description == resolvedMerchant,
        );
        if (matched.isNotEmpty) {
          linkedTxId = matched.first.id;
        }
      }
    }

    if (created) {
      await _draftRepository.markConfirmed(
        draft: widget.draft.copyWith(ownerId: resolvedOwnerId),
        transactionId: linkedTxId,
        merchant: resolvedMerchant,
        category: _selectedCategory,
      );
    }

    if (!mounted) return;
    if (!created) {
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            txController?.error ??
                (isArabic
                    ? 'تعذر حفظ المعاملة من المسودة'
                    : 'Could not save transaction from draft'),
          ),
          backgroundColor: AppColors.expense,
        ),
      );
      return;
    }

    final categoryLabel = _localizedCategory(isArabic, _selectedCategory);
    final confirmedPrefix = isArabic
        ? 'تم تأكيد المسودة وحفظ المعاملة'
        : 'Draft confirmed and saved';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '$confirmedPrefix — '
          '${context.formatMoney(confirmedAmount)} ($categoryLabel)',
        ),
        backgroundColor: AppColors.primaryDark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        ),
        duration: const Duration(seconds: 3),
      ),
    );

    await Navigator.of(context).maybePop(true);
  }

  Future<void> _discardDraft() async {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    await _draftRepository.markDiscarded(draft: widget.draft);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(isArabic ? 'تم تجاهل المسودة' : 'Draft discarded'),
        backgroundColor: AppColors.expense,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        ),
      ),
    );
    await Navigator.of(context).maybePop(false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final draft = widget.draft;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    final cardColor = isDark
        ? AppColors.surfaceCard
        : AppColors.lightSurfaceCard;
    final borderColor = isDark ? AppColors.border : AppColors.lightBorder;
    final textPrimary = isDark
        ? AppColors.textPrimary
        : AppColors.lightTextPrimary;
    final textSecondary = isDark
        ? AppColors.textSecondary
        : AppColors.lightTextSecondary;

    List<Account> accounts = const [];
    try {
      accounts = context.watch<AccountsController>().accounts;
    } catch (_) {}

    Account? activeAccount;
    if (accounts.isNotEmpty) {
      final targetId = _selectedAccountId ?? accounts.first.id;
      activeAccount = accounts.firstWhere(
        (a) => a.id == targetId,
        orElse: () => accounts.first,
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isArabic ? 'مراجعة وتأكيد المسودة' : 'Review & Confirm Draft',
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Notice Banner
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.warningContainer,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    border: Border.all(
                      color: AppColors.warning.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        color: AppColors.warning,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          l10n.ocrDraftNotice,
                          style: TextStyle(
                            color: textPrimary,
                            fontSize: AppTypography.fontBodySm,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Attached receipt image preview (if captured via image_picker)
                if (draft.imageBytes != null || draft.imageName != null) ...[
                  GlassCard(
                    padding: const EdgeInsets.all(10),
                    child: Row(
                      children: [
                        if (draft.imageBytes != null)
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.memory(
                              draft.imageBytes!,
                              width: 56,
                              height: 56,
                              fit: BoxFit.cover,
                            ),
                          )
                        else
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: AppColors.surfaceElevated,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.image_outlined,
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
                                    ? 'صورة الفاتورة الملتقطة'
                                    : 'Captured Receipt Image',
                                style: TextStyle(
                                  color: textPrimary,
                                  fontSize: AppTypography.fontBodySm,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                draft.imageName ?? draft.imagePath ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: textSecondary,
                                  fontSize: AppTypography.fontCaptionSm,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // Raw OCR Text Card
                Text(
                  isArabic ? 'النص المستخرج من الفاتورة' : 'Raw OCR Text',
                  style: TextStyle(
                    color: textSecondary,
                    fontSize: AppTypography.fontCaption,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                GlassCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.document_scanner_outlined,
                            size: 16,
                            color: AppColors.primaryLight,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            isArabic ? 'البيانات المقروءة' : 'Extracted Text',
                            style: const TextStyle(
                              color: AppColors.primaryLight,
                              fontSize: AppTypography.fontCaption,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      Divider(height: 18, color: borderColor),
                      Text(
                        draft.rawOcrText,
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          height: 1.75,
                          color: textPrimary,
                          fontSize: AppTypography.fontBodySm,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Detected Info Card (tappable merchant editing)
                GlassCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      InkWell(
                        onTap: _editMerchantDialog,
                        borderRadius: BorderRadius.circular(8),
                        child: Row(
                          children: [
                            Icon(
                              Icons.store_outlined,
                              size: 17,
                              color: textSecondary,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${isArabic ? 'التاجر' : 'Merchant'}: ',
                              style: TextStyle(
                                color: textSecondary,
                                fontSize: AppTypography.fontBodySm,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                _merchant.isNotEmpty
                                    ? _merchant
                                    : (isArabic
                                          ? 'اضغط للتحديد'
                                          : 'Tap to set'),
                                textAlign: TextAlign.end,
                                style: TextStyle(
                                  color: textPrimary,
                                  fontSize: AppTypography.fontBodySm,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.edit_outlined,
                              size: 15,
                              color: AppColors.primaryLight,
                            ),
                          ],
                        ),
                      ),
                      Divider(height: 18, color: borderColor),
                      _InfoRow(
                        icon: Icons.calendar_today_outlined,
                        label: isArabic ? 'التاريخ' : 'Date',
                        value: context.formatDate(draft.detectedDate),
                        textPrimary: textPrimary,
                        textSecondary: textSecondary,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Editable Amount
                Text(
                  isArabic ? 'المبلغ' : 'Amount',
                  style: TextStyle(
                    color: textSecondary,
                    fontSize: AppTypography.fontCaption,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                AppTextField(
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  prefixIcon: const Icon(
                    Icons.payments_outlined,
                    color: AppColors.primaryLight,
                  ),
                  hintText: '0.00',
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return isArabic
                          ? 'هذا الحقل مطلوب'
                          : 'This field is required';
                    }
                    try {
                      final amount = Money.parse(
                        value.trim().toWesternArabicDigits(),
                      );
                      if (!amount.isPositive) {
                        return isArabic
                            ? 'يجب أن يكون المبلغ أكبر من صفر'
                            : 'Amount must be greater than zero';
                      }
                    } on FormatException {
                      return isArabic ? 'مبلغ غير صالح' : 'Invalid amount';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Category Dropdown
                Text(
                  isArabic ? 'الفئة' : 'Category',
                  style: TextStyle(
                    color: textSecondary,
                    fontSize: AppTypography.fontCaption,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: borderColor),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedCategory,
                      isExpanded: true,
                      dropdownColor: cardColor,
                      icon: Icon(
                        Icons.keyboard_arrow_down,
                        color: textSecondary,
                      ),
                      items: _categories.map((cat) {
                        return DropdownMenuItem(
                          value: cat,
                          child: Row(
                            children: [
                              Icon(
                                _categoryIcons[cat] ?? Icons.category_outlined,
                                size: 20,
                                color: AppColors.primaryLight,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                _localizedCategory(isArabic, cat),
                                style: TextStyle(color: textPrimary),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _selectedCategory = value);
                        }
                      },
                    ),
                  ),
                ),

                if (activeAccount != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    isArabic ? 'الحساب المخصوم منه' : 'Payment Account',
                    style: TextStyle(
                      color: textSecondary,
                      fontSize: AppTypography.fontCaption,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  GlassCard(
                    onTap: () => _pickAccountSheet(accounts, isArabic),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.account_balance_wallet_outlined,
                          size: 20,
                          color: AppColors.primaryLight,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            activeAccount.localizedName(isArabic),
                            style: TextStyle(
                              color: textPrimary,
                              fontSize: AppTypography.fontBody,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: textSecondary,
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 22),

                GradientPrimaryButton(
                  label: isArabic ? 'تأكيد وحفظ المعاملة' : 'Confirm & Save',
                  isLoading: _isSaving,
                  onPressed: _isSaving ? null : _confirmDraft,
                  leadingIcon: const Icon(
                    Icons.check_circle_outline,
                    size: 20,
                    color: AppColors.onPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: _isSaving ? null : _discardDraft,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.expense,
                      side: BorderSide(
                        color: AppColors.expense.withValues(alpha: 0.45),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusMd,
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.delete_outline, size: 20),
                    label: Text(isArabic ? 'تجاهل المسودة' : 'Discard Draft'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color textPrimary;
  final Color textSecondary;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.textPrimary,
    required this.textSecondary,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 17, color: textSecondary),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: TextStyle(
            color: textSecondary,
            fontSize: AppTypography.fontBodySm,
          ),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              color: textPrimary,
              fontSize: AppTypography.fontBodySm,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
