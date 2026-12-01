import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/l10n_extension.dart';
import '../../../core/money/money.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';

/// BudgetAI Manual Entry & Budgets screen matching Figma node `1:1017`.
class ManualEntryScreen extends StatefulWidget {
  const ManualEntryScreen({super.key});

  @override
  State<ManualEntryScreen> createState() => _ManualEntryScreenState();
}

class _ManualEntryScreenState extends State<ManualEntryScreen> {
  String _txType = 'expense'; // expense, income, transfer
  final TextEditingController _amountController = TextEditingController(
    text: '124.50',
  );
  final TextEditingController _merchantController = TextEditingController(
    text: 'Blue Bottle Coffee',
  );
  final TextEditingController _noteController = TextEditingController();
  String _selectedCategory = 'Dining & Drinks';
  String _sourceAccount = 'CIB Checking ••4821';
  bool _isRecurring = false;
  bool _trackInBudget = true;
  double _envelopeLimit = 600.0;

  static const _quickMerchants = ['Carrefour', 'Uber', 'Talabat', 'Vodafone'];
  static const _categories = [
    ('Dining & Drinks', 'طعام ومشروبات', Icons.local_cafe_outlined),
    ('Groceries', 'بقالة', Icons.shopping_cart_outlined),
    ('Transport', 'مواصلات', Icons.directions_car_outlined),
    ('Housing', 'سكن', Icons.home_outlined),
    ('Utilities', 'مرافق', Icons.bolt_rounded),
  ];

  @override
  void dispose() {
    _amountController.dispose();
    _merchantController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _confirmEntry() {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final raw = _amountController.text.replaceAll(',', '').trim();
    try {
      final parsed = Money.parse(raw);
      if (parsed.minorUnits <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.amountMustBePositive)),
        );
        return;
      }
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.invalidAmount)),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isArabic
              ? 'تم تسجيل المعاملة وتحديث الميزانية بنجاح'
              : 'Transaction saved and budget envelope updated',
        ),
      ),
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final localeCode = isArabic ? 'ar' : 'en';

    final entryAmount =
        double.tryParse(_amountController.text.replaceAll(',', '').trim()) ??
        0.0;
    final remainingAfter = (_envelopeLimit - 350.0 - entryAmount).clamp(
      0.0,
      99999.0,
    );

    return Scaffold(
      backgroundColor: isDark ? AppColors.background : AppColors.lightBackground,
      body: SafeArea(
        child: Column(
          children: [
            FigmaSubHeader(
              title: isArabic ? 'إدخال يدوي وميزانية' : 'Manual Entry & Budgets',
              onBack: () => context.pop(),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 448),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Top View Switch: Manual Entry vs Scan Receipt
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
                            children: [
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? AppColors.surfaceElevated
                                        : AppColors.primaryContainer,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(
                                        Icons.edit_note_rounded,
                                        size: 16,
                                        color: AppColors.primaryLight,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        isArabic ? 'إدخال يدوي' : 'Manual Entry',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: isDark
                                              ? AppColors.textPrimary
                                              : AppColors.primaryDark,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Expanded(
                                child: GestureDetector(
                                  onTap: () =>
                                      context.pushReplacement(AppRoutes.ocrScan),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8,
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const Icon(
                                          Icons.document_scanner_outlined,
                                          size: 15,
                                          color: AppColors.textMuted,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          isArabic
                                              ? 'مسح الإيصال'
                                              : 'Scan Receipt',
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w500,
                                            color: AppColors.textMuted,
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
                        const SizedBox(height: 16),

                        // Main Manual Entry Card
                        GlassCard(
                          padding: const EdgeInsets.all(16),
                          showTopAmbientGlow: true,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Expense / Income / Transfer Selector
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? AppColors.inputSurface
                                      : AppColors.lightBackground,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: isDark
                                        ? AppColors.borderSubtle
                                        : AppColors.lightBorder,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    _TypeChip(
                                      label: l10n.expense,
                                      active: _txType == 'expense',
                                      activeColor: AppColors.expense,
                                      onTap: () =>
                                          setState(() => _txType = 'expense'),
                                    ),
                                    _TypeChip(
                                      label: l10n.income,
                                      active: _txType == 'income',
                                      activeColor: AppColors.mint,
                                      onTap: () =>
                                          setState(() => _txType = 'income'),
                                    ),
                                    _TypeChip(
                                      label: l10n.transfer,
                                      active: _txType == 'transfer',
                                      activeColor: AppColors.primaryLight,
                                      onTap: () =>
                                          setState(() => _txType = 'transfer'),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 18),

                              // Large Numeric Display Area
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceElevated,
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: AppColors.border,
                                      ),
                                    ),
                                    child: Text(
                                      l10n.currencyEGP,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.mintContainer,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      isArabic
                                          ? 'دقة بالقرش'
                                          : 'Exact Minor Units',
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.mint,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  IntrinsicWidth(
                                    child: TextField(
                                      controller: _amountController,
                                      textAlign: TextAlign.center,
                                      onChanged: (_) => setState(() {}),
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                            decimal: true,
                                          ),
                                      style: AppTypography.mono(
                                        fontSize: 34,
                                        fontWeight: FontWeight.w700,
                                        color: isDark
                                            ? AppColors.textPrimary
                                            : AppColors.lightTextPrimary,
                                      ),
                                      decoration: const InputDecoration(
                                        border: InputBorder.none,
                                        isDense: true,
                                        contentPadding: EdgeInsets.zero,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () {
                                      _amountController.clear();
                                      setState(() {});
                                    },
                                    icon: const Icon(
                                      Icons.backspace_outlined,
                                      size: 18,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),

                              // Merchant + Autocomplete pills
                              FigmaInputField(
                                controller: _merchantController,
                                label: isArabic
                                    ? 'التاجر / المستفيد'
                                    : 'Merchant / Payee',
                                hintText: isArabic
                                    ? 'مثال: كارفور، أوبر...'
                                    : 'e.g. Blue Bottle Coffee',
                                prefixIcon: const Icon(
                                  Icons.storefront_outlined,
                                  size: 18,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 8),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: [
                                    Text(
                                      isArabic ? 'سريع:' : 'Quick:',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    for (final m in _quickMerchants) ...[
                                      GestureDetector(
                                        onTap: () => setState(
                                          () => _merchantController.text = m,
                                        ),
                                        child: Container(
                                          margin: const EdgeInsetsDirectional.only(
                                            end: 6,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.surfaceElevated,
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                            border: Border.all(
                                              color: AppColors.border,
                                            ),
                                          ),
                                          child: Text(
                                            m,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Category Picker Pill Carousel
                              Text(
                                isArabic ? 'فئة المصروف' : 'Expense Category',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 8),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: _categories.map((c) {
                                    final active = c.$1 == _selectedCategory;
                                    return GestureDetector(
                                      onTap: () => setState(
                                        () => _selectedCategory = c.$1,
                                      ),
                                      child: Container(
                                        margin: const EdgeInsetsDirectional.only(
                                          end: 8,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 7,
                                        ),
                                        decoration: BoxDecoration(
                                          color: active
                                              ? AppColors.primaryContainer
                                              : AppColors.inputSurface,
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                          border: Border.all(
                                            color: active
                                                ? AppColors.primary
                                                : AppColors.border,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              c.$3,
                                              size: 13,
                                              color: active
                                                  ? AppColors.primaryLight
                                                  : AppColors.textSecondary,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              isArabic ? c.$2 : c.$1,
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w500,
                                                color: active
                                                    ? AppColors.primaryLight
                                                    : AppColors.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Source Account Tile
                              Text(
                                isArabic ? 'الحساب المصدر' : 'Source Account',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _sourceAccount =
                                        _sourceAccount.contains('CIB')
                                        ? 'Cash Wallet'
                                        : 'CIB Checking ••4821';
                                  });
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? AppColors.inputSurface
                                        : AppColors.lightBackground,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: isDark
                                          ? AppColors.border
                                          : AppColors.lightBorder,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 34,
                                        height: 34,
                                        decoration: BoxDecoration(
                                          color: AppColors.primaryContainer,
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: const Icon(
                                          Icons.credit_card_rounded,
                                          size: 18,
                                          color: AppColors.primaryLight,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              _sourceAccount,
                                              style: TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w600,
                                                color: isDark
                                                    ? AppColors.textPrimary
                                                    : AppColors
                                                          .lightTextPrimary,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              isArabic
                                                  ? 'الرصيد المتاح: ${Money.fromMinorUnits(842000).format('ar')}'
                                                  : 'Available: ${Money.fromMinorUnits(842000).format('en')}',
                                              style: const TextStyle(
                                                fontSize: 11.5,
                                                color: AppColors.mint,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const Icon(
                                        Icons.unfold_more_rounded,
                                        size: 18,
                                        color: AppColors.textMuted,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Smart AI Note field
                              FigmaInputField(
                                controller: _noteController,
                                label: isArabic
                                    ? 'ملاحظة ذكية (اختياري)'
                                    : 'Smart AI Note (Optional)',
                                hintText: isArabic
                                    ? 'مثال: غداء مع الأصدقاء — للتصنيف السريع'
                                    : 'e.g. Lunch with Sarah — quick note',
                              ),
                              const SizedBox(height: 14),

                              // Quick toggles
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    isArabic
                                        ? 'تكرار شهرياً'
                                        : 'Repeat monthly',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  Switch(
                                    value: _isRecurring,
                                    activeThumbColor: AppColors.primaryDark,
                                    activeTrackColor: AppColors.primary,
                                    onChanged: (v) =>
                                        setState(() => _isRecurring = v),
                                  ),
                                ],
                              ),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    isArabic
                                        ? 'تضمين في متابعة الميزانية'
                                        : 'Include in budget envelope',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  Switch(
                                    value: _trackInBudget,
                                    activeThumbColor: AppColors.primaryDark,
                                    activeTrackColor: AppColors.primary,
                                    onChanged: (v) =>
                                        setState(() => _trackInBudget = v),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Budget Allocation Slider Card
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
                                          ? 'ظرف ميزانية الطعام والترفيه'
                                          : 'Dining & Entertainment Envelope',
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w600,
                                        color: isDark
                                            ? AppColors.textPrimary
                                            : AppColors.lightTextPrimary,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.mintContainer,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      isArabic ? 'تحديث مباشر' : 'Live Preview',
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.mint,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        isArabic
                                            ? 'الحد الشهري'
                                            : 'Monthly Limit',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        Money.fromMinorUnits(
                                          (_envelopeLimit * 100).round(),
                                        ).format(localeCode),
                                        style: AppTypography.mono(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: isDark
                                              ? AppColors.textPrimary
                                              : AppColors.lightTextPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        isArabic
                                            ? 'المتبقي بعد الإضافة'
                                            : 'Remaining Buffer',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        Money.fromMinorUnits(
                                          (remainingAfter * 100).round(),
                                        ).format(localeCode),
                                        style: AppTypography.mono(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.mint,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              Slider(
                                value: _envelopeLimit,
                                min: 300,
                                max: 2000,
                                divisions: 34,
                                activeColor: AppColors.primary,
                                inactiveColor: AppColors.surfaceElevated,
                                onChanged: (v) =>
                                    setState(() => _envelopeLimit = v),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),

                        GradientPrimaryButton(
                          label: isArabic ? 'حفظ وتأكيد' : 'Save & Confirm',
                          leadingIcon: const Icon(
                            Icons.check_rounded,
                            size: 18,
                            color: AppColors.onPrimary,
                          ),
                          onPressed: _confirmEntry,
                        ),
                        const SizedBox(height: 14),
                        FigmaPrivacyFooter(
                          text: isArabic
                              ? 'تُحفظ التغييرات بدقة مالية كاملة بدون تقريب عشري.'
                              : 'All entries are stored in exact integer minor units.',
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

class _TypeChip extends StatelessWidget {
  const _TypeChip({
    required this.label,
    required this.active,
    required this.activeColor,
    required this.onTap,
  });

  final String label;
  final bool active;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(
            color: active
                ? activeColor.withValues(alpha: 0.16)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
            border: active
                ? Border.all(color: activeColor.withValues(alpha: 0.4))
                : null,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: active ? FontWeight.w600 : FontWeight.w500,
              color: active ? activeColor : AppColors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}
