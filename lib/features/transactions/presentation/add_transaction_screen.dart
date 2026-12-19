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
import '../../transactions/domain/transaction.dart';

/// Log Expense / Add or Edit Transaction screen matching BudgetAI Figma Image 5.
class AddTransactionScreen extends StatefulWidget {
  const AddTransactionScreen({super.key, this.existingTransaction});

  final Transaction? existingTransaction;

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _merchantController;
  late final TextEditingController _noteController;

  late TransactionType _type;
  late String _selectedCategory;
  String? _selectedAccountId;
  String? _destinationAccountId;
  bool _isRecurring = false;
  bool _taxDeductible = true;
  bool _split5050 = false;
  double _envelopeTargetSlider = 450;

  static const _recentMerchants = [
    'Whole Foods',
    'Uber',
    'Amazon',
    'Blue Bottle Coffee',
  ];

  @override
  void initState() {
    super.initState();
    final tx = widget.existingTransaction;
    _type = tx?.type ?? TransactionType.expense;
    _selectedCategory = tx?.category ?? 'Dining & Drinks';
    _selectedAccountId = tx?.accountId;
    _destinationAccountId = tx?.destinationAccountId;
    _isRecurring = tx?.isRecurring ?? false;
    _taxDeductible = tx?.taxDeductible ?? false;
    _amountController = TextEditingController(
      text: tx != null ? tx.amount.toDecimalString() : '124.50',
    );
    _merchantController = TextEditingController(
      text: tx?.merchant ?? 'Blue Bottle Coffee',
    );
    _noteController = TextEditingController(text: tx?.description ?? '');
  }

  @override
  void dispose() {
    _amountController.dispose();
    _merchantController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final controller = BudgetAiScope.of(context);

    final activeAccounts = controller.activeAccounts;
    final sourceId = _selectedAccountId ?? activeAccounts.first.id;

    if (_type == TransactionType.transfer) {
      final destId = _destinationAccountId;
      if (destId == null || destId == sourceId) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isArabic
                  ? 'يجب اختيار حساب وجهة مختلف عن حساب المصدر'
                  : 'Destination account must differ from source account',
            ),
          ),
        );
        return;
      }
    }

    final normalized = _amountController.text.trim().toWesternArabicDigits();
    var amount = Money.parse(normalized);
    if (_split5050 && amount.minorUnits >= 2) {
      amount = Money.fromMinorUnits((amount.minorUnits / 2).round());
    }

    final tx = Transaction(
      id:
          widget.existingTransaction?.id ??
          'tx_${DateTime.now().millisecondsSinceEpoch}',
      ownerId: 'demo-user-001',
      amount: amount,
      type: _type,
      accountId: sourceId,
      destinationAccountId: _type == TransactionType.transfer
          ? _destinationAccountId
          : null,
      category: _type == TransactionType.transfer
          ? 'Transfer'
          : (_type == TransactionType.income &&
                    _selectedCategory == 'Dining & Drinks'
                ? 'Salary'
                : _selectedCategory),
      merchant: _merchantController.text.trim().isNotEmpty
          ? _merchantController.text.trim()
          : _selectedCategory,
      description: _noteController.text.trim(),
      dateTime: widget.existingTransaction?.dateTime ?? DateTime.now(),
      aiVerified: true,
      isRecurring: _isRecurring,
      taxDeductible: _taxDeductible,
    );

    if (widget.existingTransaction != null) {
      controller.updateTransaction(tx);
    } else {
      controller.addTransaction(tx);
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${l10n.save}: ${tx.displayTitle} (${controller.formatMoney(tx.amount, isArabic: isArabic)})',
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

    final accounts = controller.activeAccounts;
    final sourceId = _selectedAccountId ?? accounts.first.id;
    final sourceAccount =
        controller.accountById(sourceId) ?? accounts.first;
    final sourceBalance = controller.accountBalance(sourceAccount);

    if (_type == TransactionType.transfer &&
        (_destinationAccountId == null || _destinationAccountId == sourceId) &&
        accounts.length > 1) {
      _destinationAccountId =
          accounts.firstWhere((a) => a.id != sourceId).id;
    }

    final matchingBudget = controller.categoryBudgetsForMonth(
      controller.selectedMonth.year,
      controller.selectedMonth.month,
    ).where((b) => b.category == _selectedCategory).firstOrNull;
    final matchingUsage =
        matchingBudget != null ? controller.budgetUsage(matchingBudget) : null;

    final parsedInput = _tryParseInput();
    final remainingAfterTx = matchingUsage != null && parsedInput != null
        ? matchingUsage.remaining - parsedInput
        : (matchingUsage?.remaining ?? Money.fromMajor(185));

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            BudgetAiHeader(
              subtitle: isArabic
                  ? 'تسجيل يدوي وميزانيات مخصصة'
                  : 'Manual Entry & Custom Budgets',
              extraAction: IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => Navigator.of(context).maybePop(),
                icon: Icon(Icons.close_rounded, color: textSecondary),
              ),
              onNotificationsTap: () {},
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Top Switcher: Log Expense | Manage Budgets
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AppColors.adaptiveCard(context),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.adaptiveBorder(context),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 9,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.adaptiveElevated(context),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.receipt_long_rounded,
                                      size: 15,
                                      color: AppColors.primaryLight,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      widget.existingTransaction != null
                                          ? l10n.editTransaction
                                          : (isArabic
                                                ? 'تسجيل مصروف'
                                                : 'Log Expense'),
                                      style: TextStyle(
                                        color: textPrimary,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  final router = GoRouter.maybeOf(context);
                                  if (router != null) {
                                    if (router.canPop()) {
                                      router.pop();
                                    }
                                    router.go(AppRoutes.budgets);
                                  } else {
                                    Navigator.of(context).maybePop();
                                  }
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 9,
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.pie_chart_outline_rounded,
                                        size: 15,
                                        color: textSecondary,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        isArabic
                                            ? 'إدارة الميزانيات'
                                            : 'Manage Budgets',
                                        style: TextStyle(
                                          color: textSecondary,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w500,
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
                      const SizedBox(height: 14),

                      // Main Form Card
                      FigmaCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Expense | Income | Transfer tabs
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: AppColors.adaptiveSurface(context),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppColors.adaptiveBorder(context),
                                ),
                              ),
                              child: Row(
                                children: [
                                  _TxTypeTab(
                                    icon: Icons.call_made_rounded,
                                    label: l10n.expense,
                                    selected: _type == TransactionType.expense,
                                    activeColor: AppColors.expense,
                                    activeBg: AppColors.expenseContainer,
                                    onTap: () => setState(
                                      () => _type = TransactionType.expense,
                                    ),
                                  ),
                                  _TxTypeTab(
                                    icon: Icons.call_received_rounded,
                                    label: l10n.income,
                                    selected: _type == TransactionType.income,
                                    activeColor: AppColors.mint,
                                    activeBg: AppColors.mintContainer,
                                    onTap: () => setState(
                                      () => _type = TransactionType.income,
                                    ),
                                  ),
                                  _TxTypeTab(
                                    icon: Icons.swap_horiz_rounded,
                                    label: l10n.transfer,
                                    selected: _type == TransactionType.transfer,
                                    activeColor: AppColors.transfer,
                                    activeBg: AppColors.transferContainer,
                                    onTap: () => setState(
                                      () => _type = TransactionType.transfer,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),

                            // Currency & Zero fee conversion row
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                InkWell(
                                  onTap: () {
                                    controller.setCurrencyFormat(
                                      controller.currencyFormat ==
                                              DisplayCurrencyFormat.egp
                                          ? DisplayCurrencyFormat.usd
                                          : DisplayCurrencyFormat.egp,
                                    );
                                  },
                                  borderRadius: BorderRadius.circular(999),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.adaptiveElevated(
                                        context,
                                      ),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: AppColors.adaptiveBorder(
                                          context,
                                        ),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          controller.currencyFormat ==
                                                  DisplayCurrencyFormat.usd
                                              ? 'USD (\$)'
                                              : 'EGP (ج.م)',
                                          style: TextStyle(
                                            color: textPrimary,
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(width: 2),
                                        Icon(
                                          Icons.keyboard_arrow_down_rounded,
                                          size: 14,
                                          color: textSecondary,
                                        ),
                                      ],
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
                                    color: AppColors.adaptiveElevated(context),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    isArabic
                                        ? 'بدون رسوم تحويل'
                                        : 'Zero fee conversion',
                                    style: TextStyle(
                                      color: textSecondary,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),

                            // Prominent Amount Input
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Text(
                                  controller.currencySymbol(isArabic),
                                  style: TextStyle(
                                    color: textSecondary,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                SizedBox(
                                  width: 170,
                                  child: TextFormField(
                                    controller: _amountController,
                                    textAlign: TextAlign.center,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                    onChanged: (_) => setState(() {}),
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
                                    validator: (value) {
                                      if (value == null ||
                                          value.trim().isEmpty) {
                                        return l10n.fieldRequired;
                                      }
                                      try {
                                        final parsed = Money.parse(
                                          value.trim().toWesternArabicDigits(),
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
                                IconButton(
                                  onPressed: () {
                                    _amountController.clear();
                                    setState(() {});
                                  },
                                  icon: Icon(
                                    Icons.backspace_outlined,
                                    size: 18,
                                    color: textSecondary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),

                            // Merchant / Payee
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  isArabic ? 'التاجر / الجهة' : 'Merchant / Payee',
                                  style: TextStyle(
                                    color: textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.auto_awesome,
                                      size: 13,
                                      color: AppColors.primaryLight,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      isArabic ? 'تحقق ذكي' : 'AI Verified',
                                      style: const TextStyle(
                                        color: AppColors.primaryLight,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: _merchantController,
                              style: TextStyle(color: textPrimary, fontSize: 14),
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: AppColors.adaptiveSurface(context),
                                prefixIcon: Icon(
                                  Icons.storefront_outlined,
                                  size: 18,
                                  color: textSecondary,
                                ),
                                suffixIcon: Icon(
                                  Icons.check_circle_outline_rounded,
                                  size: 18,
                                  color: textSecondary,
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 12,
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(
                                    color: AppColors.adaptiveBorder(context),
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),

                            // Recent merchant chips
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  Text(
                                    isArabic ? 'حديثاً: ' : 'Recent: ',
                                    style: TextStyle(
                                      color: textSecondary,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                  ..._recentMerchants.map((m) {
                                    return Padding(
                                      padding: const EdgeInsetsDirectional.only(
                                        end: 6,
                                      ),
                                      child: InkWell(
                                        onTap: () => setState(
                                          () => _merchantController.text = m,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.adaptiveElevated(
                                              context,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                            border: Border.all(
                                              color: AppColors.adaptiveBorder(
                                                context,
                                              ),
                                            ),
                                          ),
                                          child: Text(
                                            m,
                                            style: TextStyle(
                                              color: textSecondary,
                                              fontSize: 11,
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  }),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),

                            // Expense Category Chips
                            if (_type != TransactionType.transfer) ...[
                              Text(
                                _type == TransactionType.income
                                    ? (isArabic ? 'فئة الدخل' : 'Income Category')
                                    : (isArabic
                                          ? 'فئة المصروف'
                                          : 'Expense Category'),
                                style: TextStyle(
                                  color: textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 8),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: AppCategories.expenseCategories
                                      .take(6)
                                      .map((cat) {
                                        final selected =
                                            cat == _selectedCategory;
                                        return Padding(
                                          padding:
                                              const EdgeInsetsDirectional.only(
                                                end: 8,
                                              ),
                                          child: ChoiceChip(
                                            selected: selected,
                                            onSelected: (_) => setState(
                                              () => _selectedCategory = cat,
                                            ),
                                            avatar: Icon(
                                              AppCategories.iconFor(cat),
                                              size: 15,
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
                                            selectedColor:
                                                AppColors.primaryContainer,
                                            backgroundColor:
                                                AppColors.adaptiveSurface(
                                                  context,
                                                ),
                                            side: BorderSide(
                                              color: selected
                                                  ? AppColors.primary
                                                  : AppColors.adaptiveBorder(
                                                      context,
                                                    ),
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            showCheckmark: false,
                                            labelStyle: TextStyle(
                                              color: selected
                                                  ? textPrimary
                                                  : textSecondary,
                                              fontSize: 12,
                                            ),
                                          ),
                                        );
                                      })
                                      .toList(),
                                ),
                              ),
                              const SizedBox(height: 14),
                            ],

                            // Source Account Card
                            Text(
                              _type == TransactionType.transfer
                                  ? l10n.fromAccount
                                  : (isArabic ? 'الحساب' : 'Source Account'),
                              style: TextStyle(
                                color: textSecondary,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.adaptiveSurface(context),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: AppColors.adaptiveBorder(context),
                                ),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: sourceId,
                                  isExpanded: true,
                                  dropdownColor: AppColors.adaptiveCard(
                                    context,
                                  ),
                                  items: accounts.map((acc) {
                                    final bal = controller.accountBalance(acc);
                                    return DropdownMenuItem(
                                      value: acc.id,
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 34,
                                            height: 34,
                                            decoration: BoxDecoration(
                                              color: AppColors.adaptiveElevated(
                                                context,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Icon(
                                              Icons.credit_card_rounded,
                                              size: 18,
                                              color: textSecondary,
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  acc.last4 != null
                                                      ? '${acc.name} (••${acc.last4})'
                                                      : acc.name,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    color: textPrimary,
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                                Text(
                                                  '● ${isArabic ? 'المتاح' : 'Available'}: ${controller.formatMoney(bal, isArabic: isArabic)}',
                                                  style: const TextStyle(
                                                    color: AppColors.mint,
                                                    fontSize: 11,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: (v) {
                                    if (v != null) {
                                      setState(() => _selectedAccountId = v);
                                    }
                                  },
                                ),
                              ),
                            ),

                            if (_type == TransactionType.transfer &&
                                accounts.length > 1) ...[
                              const SizedBox(height: 12),
                              Text(
                                l10n.toAccount,
                                style: TextStyle(
                                  color: textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.adaptiveSurface(context),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: AppColors.adaptiveBorder(context),
                                  ),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: _destinationAccountId,
                                    isExpanded: true,
                                    dropdownColor: AppColors.adaptiveCard(
                                      context,
                                    ),
                                    items: accounts
                                        .where((a) => a.id != sourceId)
                                        .map((acc) {
                                          return DropdownMenuItem(
                                            value: acc.id,
                                            child: Text(
                                              acc.name,
                                              style: TextStyle(
                                                color: textPrimary,
                                                fontSize: 13.5,
                                              ),
                                            ),
                                          );
                                        })
                                        .toList(),
                                    onChanged: (v) => setState(
                                      () => _destinationAccountId = v,
                                    ),
                                  ),
                                ),
                              ),
                            ],

                            const SizedBox(height: 14),

                            // Smart AI Note & Split Assistant
                            Row(
                              children: [
                                const Icon(
                                  Icons.auto_awesome,
                                  size: 14,
                                  color: AppColors.primaryLight,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  isArabic
                                      ? 'ملاحظة ذكية ومساعد التقسيم'
                                      : 'Smart AI Note & Split Assistant',
                                  style: TextStyle(
                                    color: textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.adaptiveSurface(context),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: AppColors.adaptiveBorder(context),
                                ),
                              ),
                              child: Column(
                                children: [
                                  TextField(
                                    controller: _noteController,
                                    maxLines: 2,
                                    style: TextStyle(
                                      color: textPrimary,
                                      fontSize: 12.5,
                                    ),
                                    decoration: InputDecoration(
                                      hintText: isArabic
                                          ? 'اختياري: أضف ملاحظة سريعة...'
                                          : 'Optional: Enter quick note e.g. Lunch with Sarah — AI will categorize & split automatically',
                                      hintStyle: TextStyle(
                                        color: AppColors.adaptiveTextMuted(
                                          context,
                                        ),
                                        fontSize: 12,
                                      ),
                                      border: InputBorder.none,
                                      isDense: true,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      _MiniActionButton(
                                        icon: Icons.document_scanner_outlined,
                                        label: isArabic
                                            ? 'إرفاق فاتورة'
                                            : 'Attach Receipt',
                                        onTap: () =>
                                            context.push(AppRoutes.ocrScan),
                                      ),
                                      const SizedBox(width: 8),
                                      _MiniActionButton(
                                        icon: Icons.call_split_rounded,
                                        label: _split5050
                                            ? (isArabic
                                                  ? 'تقسيم 50/50 ✓'
                                                  : 'Split 50/50 ✓')
                                            : (isArabic
                                                  ? 'تقسيم 50/50'
                                                  : 'Split 50/50'),
                                        selected: _split5050,
                                        onTap: () => setState(
                                          () => _split5050 = !_split5050,
                                        ),
                                      ),
                                      const Spacer(),
                                      Text(
                                        isArabic ? 'جاهز بالذكاء' : 'AI Ready',
                                        style: TextStyle(
                                          color: textSecondary,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),

                            // Recurring & Tax Deductible toggles
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              dense: true,
                              secondary: Icon(
                                Icons.calendar_today_outlined,
                                size: 18,
                                color: textSecondary,
                              ),
                              title: Text(
                                isArabic
                                    ? 'فاتورة شهرية متكررة'
                                    : 'Recurring Monthly Bill',
                                style: TextStyle(
                                  color: textPrimary,
                                  fontSize: 13,
                                ),
                              ),
                              value: _isRecurring,
                              activeThumbColor: Colors.white,
                              activeTrackColor: AppColors.primary,
                              onChanged: (v) =>
                                  setState(() => _isRecurring = v),
                            ),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              dense: true,
                              secondary: Icon(
                                Icons.work_outline_rounded,
                                size: 18,
                                color: textSecondary,
                              ),
                              title: Text(
                                isArabic
                                    ? 'مصروف عمل قابل للخصم الضريبي'
                                    : 'Tax Deductible Business Expense',
                                style: TextStyle(
                                  color: textPrimary,
                                  fontSize: 13,
                                ),
                              ),
                              value: _taxDeductible,
                              activeThumbColor: Colors.white,
                              activeTrackColor: AppColors.primary,
                              onChanged: (v) =>
                                  setState(() => _taxDeductible = v),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Envelope Preview Card
                      if (_type == TransactionType.expense) ...[
                        FigmaCard(
                          padding: const EdgeInsets.all(15),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 34,
                                    height: 34,
                                    decoration: BoxDecoration(
                                      color: AppColors.adaptiveElevated(
                                        context,
                                      ),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      AppCategories.iconFor(_selectedCategory),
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
                                          '${AppCategories.localizedLabel(_selectedCategory, isArabic: isArabic)} ${isArabic ? 'مظروف' : 'Envelope'}',
                                          style: TextStyle(
                                            color: textPrimary,
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        Text(
                                          isArabic
                                              ? 'الحد الشهري المستهدف النشط'
                                              : 'Active monthly target threshold',
                                          style: TextStyle(
                                            color: textSecondary,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  StatusPill(
                                    label: remainingAfterTx.isNegative
                                        ? (isArabic ? 'تجاوز' : 'Over Cap')
                                        : (isArabic
                                              ? 'رصيد صحي'
                                              : 'Healthy Buffer'),
                                    color: remainingAfterTx.isNegative
                                        ? AppColors.expense
                                        : AppColors.mint,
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
                                        style: TextStyle(
                                          color: textSecondary,
                                          fontSize: 11,
                                        ),
                                      ),
                                      Text(
                                        controller.formatMoney(
                                          matchingBudget?.limit ??
                                              Money.fromMajor(
                                                _envelopeTargetSlider.round(),
                                              ),
                                          isArabic: isArabic,
                                        ),
                                        style: TextStyle(
                                          color: textPrimary,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        isArabic
                                            ? 'المتبقي الآمن'
                                            : 'Remaining Buffer',
                                        style: TextStyle(
                                          color: textSecondary,
                                          fontSize: 11,
                                        ),
                                      ),
                                      Text(
                                        controller.formatMoney(
                                          remainingAfterTx.abs(),
                                          isArabic: isArabic,
                                        ),
                                        style: TextStyle(
                                          color: remainingAfterTx.isNegative
                                              ? AppColors.expense
                                              : AppColors.mint,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              SliderTheme(
                                data: SliderTheme.of(context).copyWith(
                                  activeTrackColor: AppColors.primary,
                                  inactiveTrackColor:
                                      AppColors.adaptiveElevated(context),
                                  thumbColor: AppColors.primaryLight,
                                ),
                                child: Slider(
                                  min: 100,
                                  max: 800,
                                  value: _envelopeTargetSlider,
                                  onChanged: (v) =>
                                      setState(() => _envelopeTargetSlider = v),
                                ),
                              ),
                              InfoBanner(
                                icon: remainingAfterTx.isNegative
                                    ? Icons.warning_amber_rounded
                                    : Icons.check_circle_outline_rounded,
                                color: remainingAfterTx.isNegative
                                    ? AppColors.expense
                                    : AppColors.mint,
                                message: remainingAfterTx.isNegative
                                    ? (isArabic
                                          ? 'هذه المعاملة تتجاوز حد المظروف المحدد.'
                                          : 'This transaction exceeds the selected category envelope.')
                                    : (isArabic
                                          ? 'المعاملة بمبلغ ${controller.formatMoney(parsedInput ?? Money.zero(), isArabic: isArabic)} تقع ضمن الحد الآمن.'
                                          : 'Transaction of ${controller.formatMoney(parsedInput ?? Money.zero(), isArabic: isArabic)} fits within your safe envelope.'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      FigmaGlowButton(
                        label: widget.existingTransaction != null
                            ? (isArabic ? 'تحديث المعاملة' : 'Update Transaction')
                            : (isArabic ? 'حفظ المعاملة' : 'Save Transaction'),
                        icon: const Icon(Icons.check_circle_outline_rounded),
                        onPressed: _save,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.lock_outline_rounded,
                            size: 13,
                            color: AppColors.mint,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            isArabic
                                ? 'حفظ دقيق وآمن لأرصدتك: الرصيد الحالي ${controller.formatMoney(sourceBalance, isArabic: isArabic)}'
                                : 'Deterministic ledger sync • Account balance ${controller.formatMoney(sourceBalance, isArabic: isArabic)}',
                            style: TextStyle(
                              color: AppColors.adaptiveTextMuted(context),
                              fontSize: 11,
                            ),
                          ),
                        ],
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

  Money? _tryParseInput() {
    try {
      final norm = _amountController.text.trim().toWesternArabicDigits();
      if (norm.isEmpty) return null;
      return Money.parse(norm);
    } on FormatException {
      return null;
    }
  }
}

class _TxTypeTab extends StatelessWidget {
  const _TxTypeTab({
    required this.icon,
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.activeBg,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final Color activeColor;
  final Color activeBg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? activeBg : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            border: selected
                ? Border.all(color: activeColor.withAlpha(100))
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 14,
                color: selected
                    ? activeColor
                    : AppColors.adaptiveTextSecondary(context),
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  color: selected
                      ? activeColor
                      : AppColors.adaptiveTextSecondary(context),
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniActionButton extends StatelessWidget {
  const _MiniActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primaryContainer
              : AppColors.adaptiveElevated(context),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected
                ? AppColors.primary
                : AppColors.adaptiveBorder(context),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 13,
              color: selected
                  ? AppColors.primaryLight
                  : AppColors.adaptiveTextPrimary(context),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                color: selected
                    ? AppColors.primaryLight
                    : AppColors.adaptiveTextPrimary(context),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
