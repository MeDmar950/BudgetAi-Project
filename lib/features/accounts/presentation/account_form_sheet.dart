import 'package:flutter/material.dart';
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

/// Action performed by [AccountFormSheet].
enum AccountFormAction { added, updated, deleted, archived, unarchived }

/// Result returned when [AccountFormSheet] completes.
final class AccountFormResult {
  const AccountFormResult({required this.action, this.account});

  final AccountFormAction action;
  final Account? account;
}

/// Opens a modal bottom sheet to add or edit an [Account] and shows a [SnackBar]
/// confirmation after saving through [AccountsController].
Future<AccountFormResult?> showAccountFormSheet(
  BuildContext context, {
  Account? existing,
  AccountsController? controller,
}) async {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final isArabic = Localizations.localeOf(context).languageCode == 'ar';
  final messenger = ScaffoldMessenger.of(context);
  final accountsController = controller ?? context.read<AccountsController>();

  final result = await showModalBottomSheet<AccountFormResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: isDark ? AppColors.surface : AppColors.lightSurface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) =>
        AccountFormSheet(existing: existing, controller: accountsController),
  );

  if (result == null) return null;

  final message = switch (result.action) {
    AccountFormAction.added =>
      isArabic
          ? 'تمت إضافة الحساب "${result.account?.localizedName(true) ?? ''}" بنجاح'
          : 'Account "${result.account?.name ?? ''}" added successfully',
    AccountFormAction.updated =>
      isArabic
          ? 'تم تحديث الحساب "${result.account?.localizedName(true) ?? ''}" بنجاح'
          : 'Account "${result.account?.name ?? ''}" updated successfully',
    AccountFormAction.deleted =>
      isArabic ? 'تم حذف الحساب بنجاح' : 'Account deleted successfully',
    AccountFormAction.archived =>
      isArabic ? 'تمت أرشفة الحساب بنجاح' : 'Account archived successfully',
    AccountFormAction.unarchived =>
      isArabic
          ? 'تم إلغاء أرشفة الحساب بنجاح'
          : 'Account unarchived successfully',
  };

  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  return result;
}

/// Bottom sheet form for adding a new account or editing an [existing] one.
class AccountFormSheet extends StatefulWidget {
  const AccountFormSheet({super.key, this.existing, this.controller});

  final Account? existing;
  final AccountsController? controller;

  @override
  State<AccountFormSheet> createState() => _AccountFormSheetState();
}

class _AccountFormSheetState extends State<AccountFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _balanceController = TextEditingController();
  final _subtitleController = TextEditingController();

  late AccountType _selectedType;
  late bool _includeInTotal;

  bool get _isEdit => widget.existing != null;

  AccountsController get _controller =>
      widget.controller ?? context.read<AccountsController>();

  bool _isSaving = false;
  String? _saveError;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      _nameController.text = existing.name;
      _balanceController.text = existing.initialBalance.toDecimalString();
      _subtitleController.text = existing.subtitle ?? '';
      _selectedType = existing.type;
      _includeInTotal = existing.includeInTotal;
    } else {
      _selectedType = AccountType.bank;
      _includeInTotal = true;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _balanceController.dispose();
    _subtitleController.dispose();
    super.dispose();
  }

  static Money? _tryParseMoney(String rawInput) {
    final normalized = EgyptianNumberFormatter.toWesternArabicDigits(rawInput)
        .replaceAll(',', '')
        .trim();
    if (normalized.isEmpty) return null;
    try {
      return Money.parse(normalized);
    } on FormatException {
      return null;
    }
  }

  String? _validateName(String? value, bool isArabic) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return context.l10n.fieldRequired;
    }
    if (trimmed.length < 2) {
      return isArabic
          ? 'اسم الحساب يجب أن يكون حرفين على الأقل'
          : 'Account name must be at least 2 characters';
    }
    return null;
  }

  String? _validateBalance(String? value, bool isArabic) {
    final raw = (value ?? '').trim();
    if (raw.isEmpty) {
      return context.l10n.fieldRequired;
    }
    final money = _tryParseMoney(raw);
    if (money == null) {
      return context.l10n.invalidAmount;
    }
    if (money.isNegative) {
      return isArabic
          ? 'لا يمكن أن يكون الرصيد سالباً'
          : 'Balance cannot be negative';
    }
    return null;
  }

  Future<void> _submit() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final name = _nameController.text.trim();
    final balance = _tryParseMoney(_balanceController.text)!;
    final subtitle = _subtitleController.text.trim();

    setState(() {
      _isSaving = true;
      _saveError = null;
    });

    final Account? saved;
    if (_isEdit) {
      saved = await _controller.updateAccount(
        widget.existing!.copyWith(
          name: name,
          nameAr: name,
          type: _selectedType,
          initialBalance: balance,
          subtitle: subtitle.isEmpty ? null : subtitle,
          subtitleAr: subtitle.isEmpty ? null : subtitle,
          includeInTotal: _includeInTotal,
        ),
      );
    } else {
      saved = await _controller.addAccount(
        name: name,
        nameAr: name,
        type: _selectedType,
        initialBalance: balance,
        subtitle: subtitle.isEmpty ? null : subtitle,
        subtitleAr: subtitle.isEmpty ? null : subtitle,
        includeInTotal: _includeInTotal,
      );
    }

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

    Navigator.of(context).pop(
      AccountFormResult(
        action: _isEdit ? AccountFormAction.updated : AccountFormAction.added,
        account: saved,
      ),
    );
  }

  Future<void> _delete() async {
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
    Navigator.of(context).pop(
      AccountFormResult(action: AccountFormAction.deleted, account: existing),
    );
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
    Navigator.of(context).pop(
      AccountFormResult(
        action: updated.isArchived
            ? AccountFormAction.archived
            : AccountFormAction.unarchived,
        account: updated,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.border : AppColors.lightBorder,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _isEdit ? l10n.editAccount : l10n.addAccount,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  IconButton(
                    tooltip: l10n.close,
                    onPressed: _isSaving
                        ? null
                        : () => Navigator.of(context).pop(),
                    icon: Icon(
                      Icons.close_rounded,
                      color: isDark
                          ? AppColors.textSecondary
                          : AppColors.lightTextSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                l10n.accountType,
                style: TextStyle(
                  fontSize: AppTypography.fontCaption,
                  fontWeight: FontWeight.w500,
                  color: isDark
                      ? AppColors.textSecondary
                      : AppColors.lightTextSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: AccountType.values.map((type) {
                  final selected = type == _selectedType;
                  return ChoiceChip(
                    selected: selected,
                    onSelected: _isSaving
                        ? null
                        : (_) => setState(() => _selectedType = type),
                    avatar: Icon(
                      type.icon,
                      size: 16,
                      color: selected
                          ? AppColors.primaryLight
                          : type.accentColor,
                    ),
                    label: Text(type.label(isArabic)),
                    selectedColor: AppColors.primaryContainer,
                    backgroundColor: isDark
                        ? AppColors.inputSurface
                        : AppColors.lightBackground,
                    side: BorderSide(
                      color: selected
                          ? AppColors.primary
                          : (isDark ? AppColors.border : AppColors.lightBorder),
                    ),
                    labelStyle: TextStyle(
                      fontSize: AppTypography.fontCaption,
                      fontWeight: FontWeight.w600,
                      color: selected
                          ? AppColors.primaryLight
                          : (isDark
                                ? AppColors.textPrimary
                                : AppColors.lightTextPrimary),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              FigmaInputField(
                key: const Key('account_form_name_field'),
                controller: _nameController,
                label: l10n.accountName,
                hintText: isArabic
                    ? 'مثال: CIB Bank أو فودافون كاش'
                    : 'e.g. CIB Bank or Vodafone Cash',
                textInputAction: TextInputAction.next,
                prefixIcon: Icon(
                  _selectedType.icon,
                  size: 18,
                  color: _selectedType.accentColor,
                ),
                validator: (value) => _validateName(value, isArabic),
              ),
              const SizedBox(height: 14),
              FigmaInputField(
                key: const Key('account_form_balance_field'),
                controller: _balanceController,
                label: isArabic
                    ? 'الرصيد (${l10n.currencyEGP})'
                    : 'Balance (${l10n.currencyEGP})',
                hintText: '0.00',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textInputAction: TextInputAction.next,
                prefixIcon: const Icon(
                  Icons.account_balance_wallet_outlined,
                  size: 18,
                  color: AppColors.textMuted,
                ),
                validator: (value) => _validateBalance(value, isArabic),
              ),
              const SizedBox(height: 14),
              FigmaInputField(
                key: const Key('account_form_subtitle_field'),
                controller: _subtitleController,
                label: isArabic
                    ? 'تفاصيل إضافية (اختياري)'
                    : 'Identifier / Note (optional)',
                hintText: isArabic
                    ? 'مثال: ••4821 أو @instapay'
                    : 'e.g. ••4821 or @instapay',
                textInputAction: TextInputAction.done,
                prefixIcon: const Icon(
                  Icons.tag_rounded,
                  size: 18,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 14),
              GlassCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.grid_view_rounded,
                      size: 18,
                      color: AppColors.primaryLight,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        isArabic
                            ? 'تضمين في إجمالي الرصيد'
                            : 'Include in total balance',
                        style: TextStyle(
                          fontSize: AppTypography.fontBody,
                          fontWeight: FontWeight.w500,
                          color: isDark
                              ? AppColors.textPrimary
                              : AppColors.lightTextPrimary,
                        ),
                      ),
                    ),
                    Switch(
                      value: _includeInTotal,
                      activeThumbColor: AppColors.primaryDark,
                      activeTrackColor: AppColors.primary,
                      onChanged: _isSaving
                          ? null
                          : (value) => setState(() => _includeInTotal = value),
                    ),
                  ],
                ),
              ),
              if (_saveError != null) ...[
                const SizedBox(height: 14),
                Text(
                  _saveError!,
                  key: const Key('account_form_error'),
                  style: const TextStyle(
                    color: AppColors.error,
                    fontSize: AppTypography.fontCaption,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              GradientPrimaryButton(
                key: const Key('account_form_submit_btn'),
                label: _isEdit
                    ? (isArabic ? 'حفظ التعديلات' : 'Save Changes')
                    : l10n.addAccount,
                leadingIcon: const Icon(
                  Icons.check_rounded,
                  size: 18,
                  color: AppColors.onPrimary,
                ),
                isLoading: _isSaving,
                onPressed: _isSaving ? null : _submit,
              ),
              if (_isEdit) ...[
                const SizedBox(height: 10),
                TextButton.icon(
                  key: const Key('account_form_archive_btn'),
                  onPressed: _isSaving ? null : _toggleArchive,
                  icon: Icon(
                    widget.existing!.isArchived
                        ? Icons.unarchive_outlined
                        : Icons.archive_outlined,
                    size: 18,
                  ),
                  label: Text(
                    widget.existing!.isArchived
                        ? (isArabic ? 'إلغاء الأرشفة' : 'Unarchive Account')
                        : (isArabic ? 'أرشفة الحساب' : 'Archive Account'),
                  ),
                ),
                TextButton.icon(
                  key: const Key('account_form_delete_btn'),
                  style: TextButton.styleFrom(foregroundColor: AppColors.error),
                  onPressed: _isSaving ? null : _delete,
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: Text(l10n.deleteAccount),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
