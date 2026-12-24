import 'package:flutter/material.dart';

import '../../../core/localization/l10n_extension.dart';
import '../../../core/localization/localization_extensions.dart';
import '../../../core/money/money.dart';
import '../../../core/state/budget_ai_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/figma_components.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/receipt_draft.dart';

/// Draft Review & Confirm screen for OCR receipts stored in `receipt_drafts` (`is_draft = true`).
///
/// Only when the user taps Confirm does this promote the draft (`is_draft = false`)
/// and insert a real live [Transaction] into the ledger.
class DraftReviewScreen extends StatefulWidget {
  final ReceiptDraft draft;

  const DraftReviewScreen({super.key, required this.draft});

  @override
  State<DraftReviewScreen> createState() => _DraftReviewScreenState();
}

class _DraftReviewScreenState extends State<DraftReviewScreen> {
  late final TextEditingController _amountController;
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

  String _localizedCategory(AppLocalizations l10n, String key) {
    switch (key) {
      case 'Food & Dining':
        return l10n.categoryFood;
      case 'Groceries':
        return l10n.categoryGroceries;
      case 'Transportation':
        return l10n.categoryTransportation;
      case 'Housing & Utilities':
        return l10n.categoryHousing;
      case 'Shopping':
        return l10n.categoryShopping;
      case 'Entertainment':
        return l10n.categoryEntertainment;
      case 'Health & Medical':
        return l10n.categoryHealth;
      case 'Education':
        return l10n.categoryEducation;
      default:
        return l10n.categoryOther;
    }
  }

  String _canonicalStoreCategory(String key) {
    switch (key) {
      case 'Food & Dining':
        return 'Dining & Drinks';
      case 'Transportation':
        return 'Transport';
      case 'Housing & Utilities':
        return 'Tech & Utilities';
      default:
        return key;
    }
  }

  @override
  void initState() {
    super.initState();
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
            hintText: l10n.ocrMerchant,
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

  Future<void> _pickAccountSheet(BudgetAiController controller, bool isArabic) async {
    final accounts = controller.activeAccounts;
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.adaptiveCard(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(16),
        children: accounts.map((acc) {
          final bal = controller.accountBalance(acc);
          final selected = acc.id == (_selectedAccountId ?? accounts.first.id);
          return ListTile(
            leading: Icon(
              Icons.account_balance_wallet_outlined,
              color: selected
                  ? AppColors.primaryLight
                  : AppColors.adaptiveTextSecondary(ctx),
            ),
            title: Text(
              acc.name,
              style: TextStyle(color: AppColors.adaptiveTextPrimary(ctx)),
            ),
            subtitle: Text(
              controller.formatMoney(bal, isArabic: isArabic),
              style: TextStyle(color: AppColors.adaptiveTextSecondary(ctx)),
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

    final l10n = context.l10n;
    final normalizedAmount = _amountController.text
        .trim()
        .toWesternArabicDigits();
    final confirmedAmount = Money.parse(normalizedAmount);
    final resolvedMerchant = _merchant.trim().isNotEmpty
        ? _merchant.trim()
        : (widget.draft.detectedMerchant ?? 'Scanned Receipt');

    final controller = BudgetAiScope.maybeOf(context);
    if (controller != null) {
      final targetAccountId =
          _selectedAccountId ?? controller.activeAccounts.first.id;
      await controller.confirmReceiptDraft(
        draft: widget.draft,
        accountId: targetAccountId,
        confirmedCategory: _canonicalStoreCategory(_selectedCategory),
        confirmedAmount: confirmedAmount,
        confirmedMerchant: resolvedMerchant,
      );
    } else {
      // Standalone mode (e.g., isolated widget test without BudgetAiScope)
      final confirmedDraft = widget.draft.copyWith(
        status: ReceiptDraftStatus.confirmed,
        isDraft: false,
        detectedMerchant: resolvedMerchant,
      );
      confirmedDraft.toTransaction(
        accountId: 'default-account',
        confirmedCategory: _canonicalStoreCategory(_selectedCategory),
        confirmedAmount: confirmedAmount,
      );
    }

    if (!mounted) return;
    final categoryLabel = _localizedCategory(l10n, _selectedCategory);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${l10n.ocrDraftConfirmed} — '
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
    final controller = BudgetAiScope.maybeOf(context);
    await controller?.discardReceiptDraft(widget.draft.id);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.l10n.ocrDraftDiscarded),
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
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final controller = BudgetAiScope.maybeOf(context);
    final draft = widget.draft;
    final textPrimary = AppColors.adaptiveTextPrimary(context);
    final textSecondary = AppColors.adaptiveTextSecondary(context);

    final activeAccount = controller != null
        ? (controller.accountById(
                _selectedAccountId ?? controller.activeAccounts.first.id,
              ) ??
              controller.activeAccounts.first)
        : null;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            FigmaSubHeader(
              title: l10n.ocrDraftReview,
              trailing: StatusPill(
                label: draft.isDraft ? 'is_draft' : 'confirmed',
                color: draft.isDraft ? AppColors.warning : AppColors.mint,
                fontSize: 10,
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Notice Banner
                      InfoBanner(
                        icon: Icons.info_outline_rounded,
                        color: AppColors.warning,
                        message: l10n.ocrDraftNotice,
                      ),
                      const SizedBox(height: 14),

                      // Attached receipt image preview (when picked with image_picker)
                      if (draft.imageBytes != null || draft.imageName != null) ...[
                        FigmaCard(
                          padding: const EdgeInsets.all(10),
                          child: Row(
                            children: [
                              if (draft.imageBytes != null)
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Image.memory(
                                    draft.imageBytes!,
                                    width: 58,
                                    height: 58,
                                    fit: BoxFit.cover,
                                  ),
                                )
                              else
                                Container(
                                  width: 52,
                                  height: 52,
                                  decoration: BoxDecoration(
                                    color: AppColors.adaptiveElevated(context),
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
                                          ? 'صورة الفاتورة المرفقة'
                                          : 'Attached Receipt Image',
                                      style: TextStyle(
                                        color: textPrimary,
                                        fontSize: 13,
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
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const StatusPill(
                                label: 'is_draft',
                                color: AppColors.warning,
                                fontSize: 10,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],

                      // Raw OCR Text Card
                      Text(
                        l10n.ocrRawText,
                        style: TextStyle(
                          color: textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      FigmaCard(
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
                                  l10n.ocrExtractedText,
                                  style: const TextStyle(
                                    color: AppColors.primaryLight,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            Divider(
                              height: 18,
                              color: AppColors.adaptiveBorder(context),
                            ),
                            Text(
                              draft.rawOcrText,
                              style: TextStyle(
                                fontFamily: 'Cairo',
                                height: 1.75,
                                color: textPrimary,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Detected Info Card (tappable merchant edit)
                      FigmaCard(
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
                                    '${l10n.ocrMerchant}: ',
                                    style: TextStyle(
                                      color: textSecondary,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      _merchant.isNotEmpty
                                          ? _merchant
                                          : (isArabic
                                                ? 'غير محدد'
                                                : 'Unknown'),
                                      textAlign: TextAlign.end,
                                      style: TextStyle(
                                        color: textPrimary,
                                        fontSize: 13,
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
                            Divider(
                              height: 18,
                              color: AppColors.adaptiveBorder(context),
                            ),
                            _InfoRow(
                              icon: Icons.calendar_today_outlined,
                              label: l10n.date,
                              value: context.formatDate(draft.detectedDate),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Editable Amount (kept as the single TextFormField for validation & tests)
                      Text(
                        l10n.amount,
                        style: TextStyle(
                          color: textSecondary,
                          fontSize: 12,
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
                            return l10n.fieldRequired;
                          }
                          try {
                            final amount = Money.parse(
                              value.trim().toWesternArabicDigits(),
                            );
                            if (!amount.isPositive) {
                              return l10n.amountMustBePositive;
                            }
                          } on FormatException {
                            return l10n.invalidAmount;
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Category Dropdown
                      Text(
                        l10n.category,
                        style: TextStyle(
                          color: textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: AppColors.adaptiveCard(context),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.adaptiveBorder(context),
                          ),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedCategory,
                            isExpanded: true,
                            dropdownColor: AppColors.adaptiveCard(context),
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
                                      _categoryIcons[cat] ??
                                          Icons.category_outlined,
                                      size: 20,
                                      color: AppColors.primaryLight,
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      _localizedCategory(l10n, cat),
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

                      // Account Selector (when connected to BudgetAiScope)
                      if (controller != null && activeAccount != null) ...[
                        const SizedBox(height: 16),
                        Text(
                          isArabic ? 'الحساب المخصوم منه' : 'Payment Account',
                          style: TextStyle(
                            color: textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        FigmaCard(
                          onTap: () => _pickAccountSheet(controller, isArabic),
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
                                  activeAccount.name,
                                  style: TextStyle(
                                    color: textPrimary,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Text(
                                controller.formatMoney(
                                  controller.accountBalance(activeAccount),
                                  isArabic: isArabic,
                                ),
                                style: const TextStyle(
                                  color: AppColors.mint,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                Icons.keyboard_arrow_down_rounded,
                                color: textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 22),

                      SizedBox(
                        width: double.infinity,
                        child: FigmaGlowButton(
                          label: l10n.ocrConfirmDraft,
                          isLoading: _isSaving,
                          onPressed: _isSaving ? null : _confirmDraft,
                          icon: const Icon(Icons.check_circle_outline),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: FigmaOutlineButton(
                          label: l10n.ocrDiscardDraft,
                          onPressed: _isSaving ? null : _discardDraft,
                          color: AppColors.expense,
                          borderColor: AppColors.expense.withAlpha(110),
                          icon: const Icon(Icons.delete_outline),
                        ),
                      ),
                    ],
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

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 17, color: AppColors.adaptiveTextSecondary(context)),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: TextStyle(
            color: AppColors.adaptiveTextSecondary(context),
            fontSize: 13,
          ),
        ),
        Expanded(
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
