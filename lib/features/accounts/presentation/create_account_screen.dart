import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/localization/egyptian_number_formatter.dart';
import '../../../core/localization/l10n_extension.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../domain/account.dart';
import 'account_type_ui.dart';
import 'accounts_controller.dart';

/// BudgetAI Create/Edit Account screen matching Figma node `4024:2`.
class CreateAccountScreen extends StatefulWidget {
  const CreateAccountScreen({super.key, this.existing, this.controller});

  final Account? existing;
  final AccountsController? controller;

  @override
  State<CreateAccountScreen> createState() => _CreateAccountScreenState();
}

class _CreateAccountScreenState extends State<CreateAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _balanceController = TextEditingController(text: '8420.00');
  AccountType _selectedType = AccountType.bank;
  bool _includeInTotal = true;
  bool _isSaving = false;
  String? _saveError;

  AccountsController get _controller =>
      widget.controller ?? context.read<AccountsController>();

  static const _types = <AccountType>[
    AccountType.bank,
    AccountType.cash,
    AccountType.vodafoneCash,
    AccountType.instaPay,
  ];

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      _nameController.text = existing.name;
      _balanceController.text = existing.initialBalance.toDecimalString();
      _selectedType = existing.type;
      _includeInTotal = existing.includeInTotal;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _balanceController.dispose();
    super.dispose();
  }

  static Money? _tryParseMoney(String raw) {
    final normalized = EgyptianNumberFormatter.toWesternArabicDigits(raw)
        .replaceAll(',', '')
        .trim();
    if (normalized.isEmpty) return null;
    try {
      return Money.parse(normalized);
    } on FormatException {
      return null;
    }
  }

  Future<void> _saveAccount() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    final name = _nameController.text.trim();
    final balance =
        _tryParseMoney(_balanceController.text) ?? const Money.zero();
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    setState(() {
      _isSaving = true;
      _saveError = null;
    });

    final saved = _isEdit
        ? await _controller.updateAccount(
            widget.existing!.copyWith(
              name: name,
              nameAr: name,
              type: _selectedType,
              initialBalance: balance,
              includeInTotal: _includeInTotal,
            ),
          )
        : await _controller.addAccount(
            name: name,
            nameAr: name,
            type: _selectedType,
            initialBalance: balance,
            includeInTotal: _includeInTotal,
          );

    if (!mounted) return;
    if (saved == null) {
      setState(() {
        _isSaving = false;
        _saveError = isArabic
            ? 'تعذر حفظ الحساب. حاول مرة أخرى.'
            : 'Could not save the account. Please try again.';
      });
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? (_isEdit ? 'تم تحديث الحساب بنجاح' : 'تم حفظ الحساب بنجاح')
                : (_isEdit
                      ? 'Account updated successfully'
                      : 'Account saved successfully'),
          ),
        ),
      );
    context.pop(saved);
  }

  Future<void> _toggleArchive() async {
    final existing = widget.existing;
    if (existing == null || _isSaving) return;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    setState(() {
      _isSaving = true;
      _saveError = null;
    });
    final updated = existing.isArchived
        ? await _controller.unarchiveAccount(existing.id)
        : await _controller.archiveAccount(existing.id);
    if (!mounted) return;
    if (updated == null) {
      setState(() {
        _isSaving = false;
        _saveError = isArabic
            ? 'تعذر تحديث حالة الأرشفة. حاول مرة أخرى.'
            : 'Could not update archive status. Please try again.';
      });
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          updated.isArchived
              ? (isArabic
                    ? 'تمت أرشفة الحساب بنجاح'
                    : 'Account archived successfully')
              : (isArabic
                    ? 'تم إلغاء أرشفة الحساب بنجاح'
                    : 'Account unarchived successfully'),
        ),
      ),
    );
    context.pop(updated);
  }

  Future<void> _deleteAccount() async {
    final existing = widget.existing;
    if (existing == null || _isSaving) return;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    setState(() {
      _isSaving = true;
      _saveError = null;
    });
    final deleted = await _controller.deleteAccount(existing.id);
    if (!mounted) return;
    if (!deleted) {
      setState(() {
        _isSaving = false;
        _saveError = isArabic
            ? 'تعذر حذف الحساب. حاول مرة أخرى.'
            : 'Could not delete the account. Please try again.';
      });
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isArabic ? 'تم حذف الحساب بنجاح' : 'Account deleted successfully',
        ),
      ),
    );
    context.pop(existing);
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
              title: _isEdit ? l10n.editAccount : l10n.addAccount,
              onBack: _isSaving ? () {} : () => context.pop(),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 448),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryContainer,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  isArabic
                                      ? 'إعداد الحساب'
                                      : 'FIRST-TIME SETUP',
                                  style: const TextStyle(
                                    fontSize: AppTypography.fontCaptionSm,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.6,
                                    color: AppColors.primaryLight,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                isArabic ? 'الخطوة 1 من 2' : 'Step 1 of 2',
                                style: const TextStyle(
                                  fontSize: AppTypography.fontCaption,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _isEdit
                                ? l10n.editAccount
                                : (isArabic
                                      ? 'أضف حسابك الأول'
                                      : 'Add your first account'),
                            style: TextStyle(
                              fontSize: AppTypography.fontDisplaySm,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.5,
                              color: isDark
                                  ? AppColors.textPrimary
                                  : AppColors.lightTextPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            isArabic
                                ? 'اختر نوع الحساب وأدخل الرصيد الموجود لديك اليوم.'
                                : 'Choose a type and enter the balance you have today.',
                            style: TextStyle(
                              fontSize: AppTypography.fontBodySm,
                              color: isDark
                                  ? AppColors.textSecondary
                                  : AppColors.lightTextSecondary,
                            ),
                          ),
                          const SizedBox(height: 20),

                          Text(
                            isArabic ? 'نوع الحساب' : 'ACCOUNT TYPE',
                            style: const TextStyle(
                              fontSize: AppTypography.fontCaptionSm,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.8,
                              color: AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 10),

                          // 2x2 Account Type Grid
                          GridView.count(
                            crossAxisCount: 2,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 1.55,
                            children: _types.map((type) {
                              final selected = type == _selectedType;
                              return GlassCard(
                                padding: const EdgeInsets.all(14),
                                borderColor: selected
                                    ? AppColors.primary
                                    : (isDark
                                          ? AppColors.glassBorder
                                          : AppColors.lightBorder),
                                gradient: selected && isDark
                                    ? LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          AppColors.primary.withValues(
                                            alpha: 0.18,
                                          ),
                                          AppColors.primaryDark.withValues(
                                            alpha: 0.08,
                                          ),
                                        ],
                                      )
                                    : null,
                                onTap: _isSaving
                                    ? null
                                    : () =>
                                          setState(() => _selectedType = type),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      width: 38,
                                      height: 38,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: isDark
                                            ? AppColors.surfaceElevated
                                            : AppColors.lightBackground,
                                        border: Border.all(
                                          color: selected
                                              ? AppColors.primary.withValues(
                                                  alpha: 0.4,
                                                )
                                              : AppColors.border,
                                        ),
                                      ),
                                      child: Icon(
                                        type.icon,
                                        size: 18,
                                        color: selected
                                            ? AppColors.primaryLight
                                            : type.accentColor,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      type.label(isArabic),
                                      style: TextStyle(
                                        fontSize: AppTypography.fontBodySm,
                                        fontWeight: FontWeight.w600,
                                        color: selected
                                            ? AppColors.primaryLight
                                            : (isDark
                                                  ? AppColors.textPrimary
                                                  : AppColors.lightTextPrimary),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 18),

                          FigmaInputField(
                            controller: _nameController,
                            label: l10n.accountName,
                            hintText: isArabic
                                ? 'مثال: بنك CIB'
                                : 'e.g. CIB Bank',
                            prefixIcon: const Icon(
                              Icons.credit_card_outlined,
                              size: 18,
                              color: AppColors.textMuted,
                            ),
                            validator: (v) {
                              if ((v?.trim() ?? '').isEmpty) {
                                return l10n.fieldRequired;
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          FigmaInputField(
                            controller: _balanceController,
                            label: isArabic
                                ? 'الرصيد الافتتاحي (${l10n.currencyEGP})'
                                : 'Opening balance (${l10n.currencyEGP})',
                            hintText: '0.00',
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            prefixIcon: const Icon(
                              Icons.account_balance_wallet_outlined,
                              size: 18,
                              color: AppColors.textMuted,
                            ),
                            validator: (v) {
                              final raw = (v ?? '').trim();
                              if (raw.isEmpty) return l10n.fieldRequired;
                              final parsed = _tryParseMoney(raw);
                              if (parsed == null || parsed.isNegative) {
                                return l10n.invalidAmount;
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          // Include in total balance switch card
                          GlassCard(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.grid_view_rounded,
                                  size: 18,
                                  color: AppColors.primaryLight,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        isArabic
                                            ? 'تضمين في إجمالي الرصيد'
                                            : 'Include in total balance',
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
                                        isArabic
                                            ? 'يُحتسب ضمن رصيدك الإجمالي المتابع'
                                            : 'Counts toward your tracked balance',
                                        style: const TextStyle(
                                          fontSize: AppTypography.fontCaption,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Switch(
                                  value: _includeInTotal,
                                  activeThumbColor: AppColors.primaryDark,
                                  activeTrackColor: AppColors.primary,
                                  onChanged: _isSaving
                                      ? null
                                      : (val) => setState(
                                          () => _includeInTotal = val,
                                        ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Info note
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.surfaceElevated.withValues(
                                      alpha: 0.55,
                                    )
                                  : AppColors.lightSurface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isDark
                                    ? AppColors.borderSubtle
                                    : AppColors.lightBorder,
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Padding(
                                  padding: EdgeInsets.only(top: 1),
                                  child: Icon(
                                    Icons.info_outline_rounded,
                                    size: 15,
                                    color: AppColors.primaryLight,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    isArabic
                                        ? 'الرصيد الافتتاحي هو نقطة البداية، وسيتحدث الرصيد تلقائياً مع كل معاملة تضيفها.'
                                        : 'The opening balance is your starting point. The balance updates automatically as you add transactions.',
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
                          if (_saveError != null) ...[
                            const SizedBox(height: 14),
                            Text(
                              _saveError!,
                              key: const Key('create_account_error'),
                              style: const TextStyle(
                                color: AppColors.error,
                                fontSize: AppTypography.fontCaption,
                              ),
                            ),
                          ],
                          const SizedBox(height: 20),

                          GradientPrimaryButton(
                            label: isArabic ? 'حفظ الحساب' : 'Save Account',
                            leadingIcon: const Icon(
                              Icons.check_rounded,
                              size: 18,
                              color: AppColors.onPrimary,
                            ),
                            isLoading: _isSaving,
                            onPressed: _isSaving ? null : _saveAccount,
                          ),
                          if (_isEdit) ...[
                            const SizedBox(height: 10),
                            TextButton.icon(
                              key: const Key('create_account_archive_btn'),
                              onPressed: _isSaving ? null : _toggleArchive,
                              icon: Icon(
                                widget.existing!.isArchived
                                    ? Icons.unarchive_outlined
                                    : Icons.archive_outlined,
                                size: 18,
                              ),
                              label: Text(
                                widget.existing!.isArchived
                                    ? (isArabic
                                          ? 'إلغاء الأرشفة'
                                          : 'Unarchive Account')
                                    : (isArabic
                                          ? 'أرشفة الحساب'
                                          : 'Archive Account'),
                              ),
                            ),
                            TextButton.icon(
                              key: const Key('create_account_delete_btn'),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.error,
                              ),
                              onPressed: _isSaving ? null : _deleteAccount,
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 18,
                              ),
                              label: Text(l10n.deleteAccount),
                            ),
                          ],
                          const SizedBox(height: 12),

                          GlassCard(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            onTap: _isSaving ? null : () => context.pop(),
                            child: Center(
                              child: Text(
                                isArabic ? 'تخطي الآن' : 'Skip for now',
                                style: TextStyle(
                                  fontSize: AppTypography.fontBody,
                                  fontWeight: FontWeight.w600,
                                  color: isDark
                                      ? AppColors.textPrimary
                                      : AppColors.lightTextPrimary,
                                ),
                              ),
                            ),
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
