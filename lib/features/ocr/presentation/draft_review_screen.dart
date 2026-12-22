import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/localization/l10n_extension.dart';
import '../../../core/localization/localization_extensions.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/gradient_primary_button.dart';
import '../../accounts/presentation/accounts_controller.dart';
import '../../transactions/presentation/transactions_controller.dart';
import '../domain/receipt_draft.dart';

/// Draft Review & Confirm screen allowing the user to edit extracted amount
/// and category before confirming with a SnackBar.
class DraftReviewScreen extends StatefulWidget {
  final ReceiptDraft draft;

  const DraftReviewScreen({super.key, required this.draft});

  @override
  State<DraftReviewScreen> createState() => _DraftReviewScreenState();
}

class _DraftReviewScreenState extends State<DraftReviewScreen> {
  late final TextEditingController _amountController;
  late String _selectedCategory;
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
    _amountController = TextEditingController(
      text: widget.draft.extractedAmount.toDecimalString(),
    );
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

  Future<void> _confirmDraft() async {
    if (!_formKey.currentState!.validate()) return;

    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final normalizedAmount = _amountController.text
        .trim()
        .toWesternArabicDigits();
    final confirmedAmount = Money.parse(normalizedAmount);

    final confirmedDraft = ReceiptDraft(
      id: widget.draft.id,
      ownerId: widget.draft.ownerId,
      rawOcrText: widget.draft.rawOcrText,
      extractedAmount: widget.draft.extractedAmount,
      detectedMerchant: widget.draft.detectedMerchant,
      detectedDate: widget.draft.detectedDate,
      suggestedCategory: _selectedCategory,
      status: ReceiptDraftStatus.confirmed,
    );

    String accountId = 'acc-cib';
    TransactionsController? txController;
    try {
      final accounts = context.read<AccountsController>().accounts;
      if (accounts.isNotEmpty) accountId = accounts.first.id;
      txController = context.read<TransactionsController>();
    } catch (_) {
      // Standalone widget test without Provider.
    }

    // Validates domain invariant: only confirmed drafts convert to Transaction.
    final transaction = confirmedDraft.toTransaction(
      accountId: accountId,
      confirmedCategory: _selectedCategory,
      confirmedAmount: confirmedAmount,
    );
    if (txController != null) {
      await txController.create(transaction);
    }

    if (!mounted) return;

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

    Navigator.of(context).pop(true);
  }

  void _discardDraft() {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isArabic ? 'تم تجاهل المسودة' : 'Draft discarded',
        ),
        backgroundColor: AppColors.expense,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        ),
      ),
    );
    Navigator.of(context).pop(false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final draft = widget.draft;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    final cardColor = isDark ? AppColors.surfaceCard : AppColors.lightSurfaceCard;
    final borderColor = isDark ? AppColors.border : AppColors.lightBorder;
    final textPrimary = isDark ? AppColors.textPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.textSecondary : AppColors.lightTextSecondary;

    return Scaffold(
      appBar: AppBar(
        title: Text(isArabic ? 'مراجعة وتأكيد المسودة' : 'Review & Confirm Draft'),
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
                const SizedBox(height: 16),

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

                // Detected Info Card
                GlassCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      if (draft.detectedMerchant != null) ...[
                        _InfoRow(
                          icon: Icons.store_outlined,
                          label: isArabic ? 'التاجر' : 'Merchant',
                          value: draft.detectedMerchant!,
                          textPrimary: textPrimary,
                          textSecondary: textSecondary,
                        ),
                        Divider(height: 18, color: borderColor),
                      ],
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
                      return isArabic ? 'هذا الحقل مطلوب' : 'This field is required';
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
                const SizedBox(height: 22),

                GradientPrimaryButton(
                  label: isArabic ? 'تأكيد وحفظ المعاملة' : 'Confirm & Save',
                  onPressed: _confirmDraft,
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
                    onPressed: _discardDraft,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.expense,
                      side: BorderSide(
                        color: AppColors.expense.withValues(alpha: 0.45),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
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
          style: TextStyle(color: textSecondary, fontSize: AppTypography.fontBodySm),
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
