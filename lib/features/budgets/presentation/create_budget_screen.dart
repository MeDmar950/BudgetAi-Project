import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_categories.dart';
import '../../../core/localization/l10n_extension.dart';
import '../../../core/localization/localization_extensions.dart';
import '../../../core/money/money.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/state/budget_ai_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/figma_components.dart';
import '../domain/budget.dart';

/// Create / Edit Budget screen matching BudgetAI Figma Image 10.
class CreateBudgetScreen extends StatefulWidget {
  const CreateBudgetScreen({super.key, this.existingBudget});

  final Budget? existingBudget;

  @override
  State<CreateBudgetScreen> createState() => _CreateBudgetScreenState();
}

class _CreateBudgetScreenState extends State<CreateBudgetScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late BudgetScope _scope;
  late String _selectedCategory;
  late int _periodOffset;
  late bool _alertAt80;
  late bool _includeRecurring;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingBudget;
    _scope = existing?.scope ?? BudgetScope.category;
    _selectedCategory = existing?.category ?? 'Dining & Drinks';
    _periodOffset = 0;
    _alertAt80 = existing?.alertAt80Percent ?? true;
    _includeRecurring = existing?.includeRecurringBills ?? false;
    _amountController = TextEditingController(
      text: existing != null ? existing.limit.toDecimalString() : '600.00',
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _saveBudget() {
    if (!_formKey.currentState!.validate()) return;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final controller = BudgetAiScope.of(context);
    final normalized = _amountController.text.trim().toWesternArabicDigits();
    final limit = Money.parse(normalized);

    final baseMonth = controller.selectedMonth;
    final targetDate = DateTime(
      baseMonth.year,
      baseMonth.month + _periodOffset,
      1,
    );

    final budget = Budget(
      id:
          widget.existingBudget?.id ??
          'bdg_${DateTime.now().millisecondsSinceEpoch}',
      scope: _scope,
      category: _scope == BudgetScope.category ? _selectedCategory : null,
      limit: limit,
      year: targetDate.year,
      month: targetDate.month,
      alertAt80Percent: _alertAt80,
      includeRecurringBills: _includeRecurring,
    );

    controller.saveBudget(budget);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isArabic ? 'تم حفظ الميزانية بنجاح' : 'Budget saved successfully',
        ),
      ),
    );
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.budgets);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final controller = BudgetAiScope.of(context);
    final textPrimary = AppColors.adaptiveTextPrimary(context);
    final textSecondary = AppColors.adaptiveTextSecondary(context);
    final isEditing = widget.existingBudget != null;

    final baseMonth = controller.selectedMonth;
    final periodOptions = [-1, 0, 1];
    final suggestionMoney = _scope == BudgetScope.overall
        ? Money.fromMajor(4200)
        : Money.fromMajor(412);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            FigmaSubHeader(
              title: isEditing
                  ? (isArabic ? 'تعديل الميزانية' : 'Edit Budget')
                  : (isArabic ? 'إنشاء ميزانية' : 'Create Budget'),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Overall | Category Segmented Pill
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
                            _ScopeTab(
                              label: isArabic ? 'عامة' : 'Overall',
                              selected: _scope == BudgetScope.overall,
                              onTap: () =>
                                  setState(() => _scope = BudgetScope.overall),
                            ),
                            _ScopeTab(
                              label: isArabic ? 'حسب الفئة' : 'Category',
                              selected: _scope == BudgetScope.category,
                              onTap: () =>
                                  setState(() => _scope = BudgetScope.category),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Budget period dropdown
                      Text(
                        isArabic ? 'فترة الميزانية' : 'Budget period',
                        style: TextStyle(color: textSecondary, fontSize: 12.5),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: AppColors.adaptiveCard(context),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.adaptiveBorder(context),
                          ),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<int>(
                            value: _periodOffset,
                            isExpanded: true,
                            dropdownColor: AppColors.adaptiveCard(context),
                            icon: Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: textSecondary,
                            ),
                            items: periodOptions.map((offset) {
                              final dt = DateTime(
                                baseMonth.year,
                                baseMonth.month + offset,
                                1,
                              );
                              return DropdownMenuItem(
                                value: offset,
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.calendar_today_outlined,
                                      size: 16,
                                      color: textSecondary,
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      _monthName(dt, isArabic),
                                      style: TextStyle(
                                        color: textPrimary,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                            onChanged: (v) {
                              if (v != null) setState(() => _periodOffset = v);
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // CATEGORY Chips
                      if (_scope == BudgetScope.category) ...[
                        Text(
                          isArabic ? 'الفئة' : 'CATEGORY',
                          style: TextStyle(
                            color: textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.7,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: AppCategories.budgetCategories.map((cat) {
                            final selected = cat == _selectedCategory;
                            return ChoiceChip(
                              selected: selected,
                              onSelected: (_) =>
                                  setState(() => _selectedCategory = cat),
                              avatar: Icon(
                                AppCategories.iconFor(cat),
                                size: 16,
                                color: selected
                                    ? AppColors.primaryLight
                                    : textSecondary,
                              ),
                              label: Text(
                                AppCategories.localizedLabel(
                                  cat,
                                  isArabic: isArabic,
                                ),
                              ),
                              selectedColor: AppColors.primaryContainer,
                              backgroundColor: AppColors.adaptiveCard(context),
                              side: BorderSide(
                                color: selected
                                    ? AppColors.primary
                                    : AppColors.adaptiveBorder(context),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(999),
                              ),
                              showCheckmark: false,
                              labelStyle: TextStyle(
                                color: selected ? textPrimary : textSecondary,
                                fontSize: 12.5,
                                fontWeight: selected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 18),
                      ],

                      // MONTHLY LIMIT Big Card
                      FigmaCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 18,
                        ),
                        child: Column(
                          children: [
                            Text(
                              isArabic ? 'الحد الشهري' : 'MONTHLY LIMIT',
                              style: TextStyle(
                                color: textSecondary,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.7,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(
                                  controller.currencySymbol(isArabic),
                                  style: TextStyle(
                                    color: textSecondary,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                IntrinsicWidth(
                                  child: TextFormField(
                                    controller: _amountController,
                                    textAlign: TextAlign.center,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                    style: TextStyle(
                                      color: textPrimary,
                                      fontSize: 34,
                                      fontWeight: FontWeight.w700,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                    decoration: const InputDecoration(
                                      border: InputBorder.none,
                                      isDense: true,
                                      contentPadding: EdgeInsets.zero,
                                    ),
                                    validator: (val) {
                                      if (val == null || val.trim().isEmpty) {
                                        return l10n.fieldRequired;
                                      }
                                      try {
                                        final parsed = Money.parse(
                                          val.trim().toWesternArabicDigits(),
                                        );
                                        if (!parsed.isPositive) {
                                          return l10n.amountMustBePositive;
                                        }
                                      } on FormatException {
                                        return l10n.invalidAmount;
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            StatusPill(
                              icon: Icons.auto_awesome,
                              label: isArabic
                                  ? 'اقتراح: متوسط 3 أشهر هو ${controller.formatMoney(suggestionMoney, isArabic: isArabic, showDecimals: false)}'
                                  : 'Suggestion: your 3-month average is ${controller.formatMoney(suggestionMoney, isArabic: isArabic, showDecimals: false)}',
                              color: AppColors.mint,
                              fontSize: 11.5,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Toggles Card
                      FigmaCard(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          children: [
                            SwitchListTile(
                              secondary: Icon(
                                Icons.notifications_none_rounded,
                                color: textSecondary,
                              ),
                              title: Text(
                                isArabic
                                    ? 'تنبيهي عند استهلاك 80%'
                                    : 'Alert me at 80% used',
                                style: TextStyle(
                                  color: textPrimary,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                isArabic
                                    ? 'احصل على إشعار قبل الوصول للحد'
                                    : 'Get notified before you reach the limit',
                                style: TextStyle(
                                  color: textSecondary,
                                  fontSize: 11.5,
                                ),
                              ),
                              value: _alertAt80,
                              activeThumbColor: Colors.white,
                              activeTrackColor: AppColors.primary,
                              onChanged: (v) => setState(() => _alertAt80 = v),
                            ),
                            Divider(
                              height: 1,
                              color: AppColors.adaptiveBorder(context),
                            ),
                            SwitchListTile(
                              secondary: Icon(
                                Icons.shield_outlined,
                                color: textSecondary,
                              ),
                              title: Text(
                                isArabic
                                    ? 'تضمين الفواتير المتكررة'
                                    : 'Include recurring bills',
                                style: TextStyle(
                                  color: textPrimary,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                isArabic
                                    ? 'احتساب الاشتراكات ضمن هذه الميزانية'
                                    : 'Count subscriptions toward this budget',
                                style: TextStyle(
                                  color: textSecondary,
                                  fontSize: 11.5,
                                ),
                              ),
                              value: _includeRecurring,
                              activeThumbColor: Colors.white,
                              activeTrackColor: AppColors.primary,
                              onChanged: (v) =>
                                  setState(() => _includeRecurring = v),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      InfoBanner(
                        message: isArabic
                            ? 'يتم احتساب استهلاك الميزانية من المصروفات فقط. يتم استبعاد الدخل والتحويلات.'
                            : 'Budget usage is calculated from expense transactions only. Income and transfers are excluded.',
                      ),
                      const SizedBox(height: 18),

                      SizedBox(
                        width: double.infinity,
                        child: FigmaGlowButton(
                          label: isArabic ? 'حفظ الميزانية' : 'Save Budget',
                          icon: const Icon(Icons.check_rounded),
                          onPressed: _saveBudget,
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: FigmaOutlineButton(
                          label: l10n.cancel,
                          onPressed: () => Navigator.of(context).pop(),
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

  String _monthName(DateTime dt, bool isArabic) {
    const en = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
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

class _ScopeTab extends StatelessWidget {
  const _ScopeTab({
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
          padding: const EdgeInsets.symmetric(vertical: 10),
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
              fontSize: 13,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
