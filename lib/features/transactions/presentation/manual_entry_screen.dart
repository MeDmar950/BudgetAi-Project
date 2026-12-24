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
import 'transactions_controller.dart';
import 'transactions_provider.dart';

class ManualEntryScreen extends StatefulWidget {
  const ManualEntryScreen({super.key, this.transaction, this.controller});

  final Transaction? transaction;
  final TransactionsController? controller;

  @override
  State<ManualEntryScreen> createState() => _ManualEntryScreenState();
}

class _ManualEntryScreenState extends State<ManualEntryScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _merchantController = TextEditingController();
  final _noteController = TextEditingController();
  TransactionsController? _controller;
  List<TransactionAccountOption> _accounts = [];
  bool _ownsController = false;

  late TransactionType _type;
  late String _sourceAccount;
  String? _destinationAccount;
  late String _category;
  late DateTime _dateTime;
  bool _isRecurring = false;
  bool _trackInBudget = true;
  bool _isSaving = false;

  static const _categories = [
    ('Dining & Drinks', 'طعام ومشروبات', Icons.local_cafe_outlined),
    ('Groceries', 'بقالة', Icons.shopping_cart_outlined),
    ('Transport', 'مواصلات', Icons.directions_car_outlined),
    ('Housing', 'سكن', Icons.home_outlined),
    ('Utilities', 'مرافق', Icons.bolt_rounded),
    ('Shopping', 'تسوق', Icons.local_offer_outlined),
    ('Subscriptions', 'اشتراكات', Icons.tv_rounded),
    ('Freelance', 'عمل حر', Icons.work_outline_rounded),
    ('Salary', 'راتب', Icons.payments_outlined),
    ('Other', 'أخرى', Icons.category_outlined),
  ];

  bool get _isEdit => widget.transaction != null;

  @override
  void initState() {
    super.initState();
    final tx = widget.transaction;
    _type = tx?.type ?? TransactionType.expense;
    _sourceAccount = tx?.accountId ?? '';
    _destinationAccount = tx?.destinationAccountId;
    _category = tx?.category ?? 'Dining & Drinks';
    _dateTime = tx?.dateTime ?? DateTime.now();
    _amountController.text = tx == null ? '' : tx.amount.toDecimalString();
    final rawDesc = tx?.description ?? '';
    if (rawDesc.contains(' · ')) {
      final parts = rawDesc.split(' · ');
      _merchantController.text = parts.first;
      _noteController.text = parts.sublist(1).join(' · ');
    } else {
      _merchantController.text = rawDesc;
    }
  }

  @override
  void dispose() {
    if (_ownsController) _controller?.dispose();
    _amountController.dispose();
    _merchantController.dispose();
    _noteController.dispose();
    super.dispose();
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
      _loadAccounts();
    }
  }

  Future<void> _loadAccounts() async {
    try {
      final accounts = await _controller?.getAccountOptions();
      if (!mounted || accounts == null) return;
      setState(() => _accounts = accounts);
    } catch (_) {}
  }

  Future<void> _pickAccount({required bool source}) async {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final selected = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final account in _accounts)
              if (!(_type == TransactionType.transfer &&
                  (source
                      ? account.id == _destinationAccount
                      : account.id == _sourceAccount)))
                ListTile(
                  leading: const Icon(Icons.account_balance_wallet_outlined),
                  title: Text(account.localizedName(isArabic)),
                  trailing:
                      (source ? _sourceAccount : _destinationAccount) ==
                          account.id
                      ? const Icon(Icons.check_circle, color: AppColors.primary)
                      : null,
                  onTap: () => Navigator.of(sheetContext).pop(account.id),
                ),
          ],
        ),
      ),
    );
    if (selected == null) return;
    setState(() {
      if (source) {
        _sourceAccount = selected;
        if (_destinationAccount == selected) _destinationAccount = null;
      } else {
        _destinationAccount = selected;
      }
    });
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _dateTime,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dateTime),
    );
    if (time == null) return;
    setState(() {
      _dateTime = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_isSaving || _controller == null) return;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    if (_sourceAccount.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic ? 'اختر الحساب المصدر' : 'Select a source account',
          ),
        ),
      );
      return;
    }
    if (_type == TransactionType.transfer &&
        (_destinationAccount == null ||
            _destinationAccount!.isEmpty ||
            _destinationAccount == _sourceAccount)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'يجب أن يختلف الحساب الوجهة عن الحساب المصدر'
                : 'Destination must differ from the source account',
          ),
        ),
      );
      return;
    }

    try {
      final amount = Money.parse(
        _amountController.text.replaceAll(',', '').trim(),
      );
      if (!amount.isPositive) throw const FormatException();
      if (_accounts.isEmpty) {
        throw ArgumentError(
          isArabic
              ? 'لا توجد حسابات نشطة متاحة'
              : 'No active accounts are available',
        );
      }
      setState(() => _isSaving = true);
      final merchantText = _merchantController.text.trim();
      final noteText = _noteController.text.trim();
      final combinedDescription = [
        if (merchantText.isNotEmpty) merchantText,
        if (noteText.isNotEmpty) noteText,
      ].join(' · ');
      final transaction = Transaction(
        id:
            widget.transaction?.id ??
            'tx-${DateTime.now().microsecondsSinceEpoch}',
        ownerId: _controller!.ownerId,
        amount: amount,
        type: _type,
        accountId: _sourceAccount,
        destinationAccountId: _type == TransactionType.transfer
            ? _destinationAccount
            : null,
        category: _type == TransactionType.transfer ? 'Transfer' : _category,
        description: combinedDescription,
        dateTime: _dateTime,
        isDraft: false,
      );
      bool saved;
      if (_type == TransactionType.transfer) {
        saved = await _controller!.createTransfer(
          sourceAccountId: _sourceAccount,
          destinationAccountId: _destinationAccount!,
          amountMinor: amount.minorUnits,
          category: 'Transfer',
          description: combinedDescription,
          occurredAt: _dateTime,
          currencyCode: amount.currency.code,
        );
      } else if (_isEdit) {
        saved = await _controller!.update(transaction);
      } else {
        saved = await _controller!.create(transaction);
      }
      if (!mounted) return;
      if (!saved) {
        throw StateError(
          _controller!.error ??
              (isArabic ? 'تعذر حفظ المعاملة' : 'Unable to save transaction'),
        );
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? (_isEdit
                      ? 'تم تعديل المعاملة بنجاح'
                      : 'تم تسجيل المعاملة بنجاح')
                : (_isEdit
                      ? 'Transaction updated successfully'
                      : 'Transaction saved successfully'),
          ),
        ),
      );
      context.pop();
    } on FormatException {
      if (mounted) setState(() => _isSaving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l10n.invalidAmount)));
    } on ArgumentError catch (error) {
      if (mounted) setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'تعذر حفظ المعاملة: ${error.message}'
                : 'Unable to save: ${error.message}',
          ),
        ),
      );
    } catch (error) {
      if (mounted) setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic ? 'تعذر حفظ المعاملة' : 'Unable to save transaction',
          ),
        ),
      );
    }
  }

  String _accountName(String id, bool isArabic) {
    for (final account in _accounts) {
      if (account.id == id) return account.localizedName(isArabic);
    }
    return id;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.background
          : AppColors.lightBackground,
      body: SafeArea(
        child: Column(
          children: [
            FigmaSubHeader(
              title: _isEdit
                  ? (isArabic ? 'تعديل المعاملة' : 'Edit Transaction')
                  : (isArabic ? 'إدخال يدوي وميزانية' : 'Manual Entry'),
              onBack: () => context.pop(),
            ),
            Expanded(
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 448),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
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
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const Icon(
                                          Icons.edit_note_rounded,
                                          size: 16,
                                          color: AppColors.primaryLight,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          isArabic
                                              ? 'إدخال يدوي'
                                              : 'Manual Entry',
                                          style: const TextStyle(
                                            fontSize: AppTypography.fontBodySm,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () => context.pushReplacement(
                                      AppRoutes.ocrScan,
                                    ),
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
                                              fontSize:
                                                  AppTypography.fontBodySm,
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
                          GlassCard(
                            padding: const EdgeInsets.all(16),
                            showTopAmbientGlow: true,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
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
                                        active:
                                            _type == TransactionType.expense,
                                        activeColor: AppColors.expense,
                                        onTap: () => setState(() {
                                          _type = TransactionType.expense;
                                          _destinationAccount = null;
                                        }),
                                      ),
                                      _TypeChip(
                                        label: l10n.income,
                                        active: _type == TransactionType.income,
                                        activeColor: AppColors.mint,
                                        onTap: () => setState(() {
                                          _type = TransactionType.income;
                                          _destinationAccount = null;
                                        }),
                                      ),
                                      _TypeChip(
                                        label: l10n.transfer,
                                        active:
                                            _type == TransactionType.transfer,
                                        activeColor: AppColors.primaryLight,
                                        onTap: () => setState(() {
                                          _type = TransactionType.transfer;
                                          if (_destinationAccount ==
                                              _sourceAccount) {
                                            _destinationAccount = null;
                                          }
                                        }),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 18),
                                FigmaInputField(
                                  controller: _amountController,
                                  label: isArabic ? 'المبلغ' : 'Amount',
                                  hintText: '0.00',
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  prefixIcon: const Icon(
                                    Icons.payments_outlined,
                                    size: 18,
                                    color: AppColors.textMuted,
                                  ),
                                  validator: (value) {
                                    final raw =
                                        value?.replaceAll(',', '').trim() ?? '';
                                    if (raw.isEmpty) {
                                      return isArabic
                                          ? 'المبلغ مطلوب'
                                          : 'Amount is required';
                                    }
                                    try {
                                      final amount = Money.parse(raw);
                                      if (!amount.isPositive) {
                                        return context
                                            .l10n
                                            .amountMustBePositive;
                                      }
                                    } on FormatException {
                                      return context.l10n.invalidAmount;
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 16),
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
                                const SizedBox(height: 16),
                                if (_type != TransactionType.transfer) ...[
                                  Text(
                                    isArabic ? 'الفئة' : 'Category',
                                    style: const TextStyle(
                                      fontSize: AppTypography.fontCaption,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    child: Row(
                                      children: _categories.map((category) {
                                        final active = category.$1 == _category;
                                        return GestureDetector(
                                          onTap: () => setState(
                                            () => _category = category.$1,
                                          ),
                                          child: Container(
                                            margin:
                                                const EdgeInsetsDirectional.only(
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
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              border: Border.all(
                                                color: active
                                                    ? AppColors.primary
                                                    : AppColors.border,
                                              ),
                                            ),
                                            child: Text(
                                              isArabic
                                                  ? category.$2
                                                  : category.$1,
                                              style: TextStyle(
                                                fontSize:
                                                    AppTypography.fontCaption,
                                                color: active
                                                    ? AppColors.primaryLight
                                                    : AppColors.textSecondary,
                                              ),
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                ],
                                Text(
                                  isArabic ? 'الحساب المصدر' : 'Source Account',
                                  style: const TextStyle(
                                    fontSize: AppTypography.fontCaption,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                _AccountTile(
                                  label: _sourceAccount.isEmpty
                                      ? (isArabic
                                            ? 'اختر الحساب'
                                            : 'Select account')
                                      : _accountName(_sourceAccount, isArabic),
                                  onTap: () => _pickAccount(source: true),
                                ),
                                if (_type == TransactionType.transfer) ...[
                                  const SizedBox(height: 12),
                                  Text(
                                    isArabic
                                        ? 'الحساب الوجهة'
                                        : 'Destination Account',
                                    style: const TextStyle(
                                      fontSize: AppTypography.fontCaption,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  _AccountTile(
                                    label:
                                        _destinationAccount == null ||
                                            _destinationAccount!.isEmpty
                                        ? (isArabic
                                              ? 'اختر الحساب الوجهة'
                                              : 'Select destination')
                                        : _accountName(
                                            _destinationAccount!,
                                            isArabic,
                                          ),
                                    onTap: () => _pickAccount(source: false),
                                  ),
                                ],
                                const SizedBox(height: 16),
                                FigmaInputField(
                                  controller: _noteController,
                                  label: isArabic
                                      ? 'ملاحظة (اختياري)'
                                      : 'Note (Optional)',
                                  hintText: isArabic
                                      ? 'أضف ملاحظة'
                                      : 'Add a note',
                                ),
                                const SizedBox(height: 14),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      isArabic
                                          ? 'تكرار شهرياً'
                                          : 'Repeat monthly',
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    Switch(
                                      value: _isRecurring,
                                      onChanged: (value) =>
                                          setState(() => _isRecurring = value),
                                    ),
                                  ],
                                ),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        isArabic
                                            ? 'تضمين في متابعة الميزانية'
                                            : 'Include in budget envelope',
                                        style: const TextStyle(
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                    Switch(
                                      value: _trackInBudget,
                                      onChanged: (value) => setState(
                                        () => _trackInBudget = value,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          GlassCard(
                            padding: const EdgeInsets.all(16),
                            onTap: _pickDate,
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.calendar_today_outlined,
                                  size: 18,
                                  color: AppColors.primaryLight,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    '${isArabic ? 'التاريخ والوقت' : 'Date & time'}: ${_dateTime.day}/${_dateTime.month}/${_dateTime.year} ${TimeOfDay.fromDateTime(_dateTime).format(context)}',
                                    style: const TextStyle(
                                      fontSize: AppTypography.fontCaption,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_type != TransactionType.transfer) ...[
                            const SizedBox(height: 16),
                            GlassCard(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isArabic
                                        ? 'ظرف ميزانية الفئة'
                                        : 'Category Budget Envelope',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    isArabic
                                        ? 'معاينة مباشرة للميزانية'
                                        : 'Live budget preview',
                                    style: const TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: AppTypography.fontCaptionSm,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 18),
                          GradientPrimaryButton(
                            label: _isEdit
                                ? (isArabic ? 'حفظ التعديل' : 'Save Edit')
                                : (isArabic ? 'حفظ وتأكيد' : 'Save & Confirm'),
                            leadingIcon: const Icon(
                              Icons.check_rounded,
                              size: 18,
                              color: AppColors.onPrimary,
                            ),
                            onPressed: _isSaving ? null : _save,
                          ),
                          const SizedBox(height: 14),
                          FigmaPrivacyFooter(
                            text: isArabic
                                ? 'تُحفظ التغييرات بدقة مالية كاملة.'
                                : 'All entries are stored in exact integer minor units.',
                          ),
                        ],
                      ),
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

class _AccountTile extends StatelessWidget {
  const _AccountTile({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDark ? AppColors.inputSurface : AppColors.lightBackground,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isDark ? AppColors.border : AppColors.lightBorder,
          ),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.credit_card_rounded,
              size: 18,
              color: AppColors.primaryLight,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: AppTypography.fontBodySm,
                  fontWeight: FontWeight.w600,
                ),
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
              fontSize: AppTypography.fontCaption,
              fontWeight: active ? FontWeight.w600 : FontWeight.w500,
              color: active ? activeColor : AppColors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}
