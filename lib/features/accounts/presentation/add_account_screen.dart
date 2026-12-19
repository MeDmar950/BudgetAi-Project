import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/l10n_extension.dart';
import '../../../core/localization/localization_extensions.dart';
import '../../../core/money/money.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/state/budget_ai_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../domain/account.dart';

/// Add Account screen matching BudgetAI Figma Image 12.
class AddAccountScreen extends StatefulWidget {
  const AddAccountScreen({super.key, this.isFirstTimeSetup = false});

  final bool isFirstTimeSetup;

  @override
  State<AddAccountScreen> createState() => _AddAccountScreenState();
}

class _AddAccountScreenState extends State<AddAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _balanceController = TextEditingController(text: '8420.00');
  AccountType _selectedType = AccountType.checking;
  bool _includeInTotal = true;

  @override
  void dispose() {
    _nameController.dispose();
    _balanceController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final controller = BudgetAiScope.of(context);
    final normalized = _balanceController.text.trim().toWesternArabicDigits();
    final openingBalance = Money.parse(normalized);

    final account = Account(
      id: 'acc_${DateTime.now().millisecondsSinceEpoch}',
      name: _nameController.text.trim(),
      initialBalance: openingBalance,
      createdAt: DateTime.now(),
      type: _selectedType,
      includeInTotal: _includeInTotal,
    );

    controller.addAccount(account);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isArabic
              ? 'تم حفظ الحساب: ${account.name}'
              : 'Account saved: ${account.name}',
        ),
      ),
    );
    if (widget.isFirstTimeSetup || !context.canPop()) {
      context.go(AppRoutes.accountsList);
    } else {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final controller = BudgetAiScope.of(context);
    final textPrimary = AppColors.adaptiveTextPrimary(context);
    final textSecondary = AppColors.adaptiveTextSecondary(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            FigmaSubHeader(
              title: l10n.addAccount,
              onBack: () {
                if (widget.isFirstTimeSetup) {
                  context.go(AppRoutes.accounts);
                } else {
                  Navigator.of(context).maybePop();
                }
              },
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (widget.isFirstTimeSetup) ...[
                        Row(
                          children: [
                            StatusPill(
                              label: isArabic
                                  ? 'الإعداد الأولي'
                                  : 'FIRST-TIME SETUP',
                              color: AppColors.primaryLight,
                              fontSize: 10,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              isArabic ? 'الخطوة 1 من 2' : 'Step 1 of 2',
                              style: TextStyle(
                                color: textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                      ],
                      Text(
                        widget.isFirstTimeSetup
                            ? (isArabic
                                  ? 'أضف حسابك الأول'
                                  : 'Add your first account')
                            : l10n.addAccount,
                        style: TextStyle(
                          color: textPrimary,
                          fontSize: 25,
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isArabic
                            ? 'اختر نوع الحساب وأدخل الرصيد المتاح لديك اليوم.'
                            : 'Choose a type and enter the balance you have today.',
                        style: TextStyle(color: textSecondary, fontSize: 13),
                      ),
                      const SizedBox(height: 18),

                      Text(
                        isArabic ? 'نوع الحساب' : 'ACCOUNT TYPE',
                        style: TextStyle(
                          color: textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.7,
                        ),
                      ),
                      const SizedBox(height: 10),

                      // 2x2 Grid for Account Type
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 1.55,
                        children: [
                          _AccountTypeTile(
                            icon: Icons.account_balance_wallet_outlined,
                            label: isArabic ? 'كاش' : 'Cash',
                            selected: _selectedType == AccountType.cash,
                            onTap: () =>
                                setState(() => _selectedType = AccountType.cash),
                          ),
                          _AccountTypeTile(
                            icon: Icons.credit_card_rounded,
                            label: isArabic ? 'جاري / بنكي' : 'Checking',
                            selected: _selectedType == AccountType.checking,
                            onTap: () => setState(
                              () => _selectedType = AccountType.checking,
                            ),
                          ),
                          _AccountTypeTile(
                            icon: Icons.savings_outlined,
                            label: isArabic ? 'توفير' : 'Savings',
                            selected: _selectedType == AccountType.savings,
                            onTap: () => setState(
                              () => _selectedType = AccountType.savings,
                            ),
                          ),
                          _AccountTypeTile(
                            icon: Icons.home_outlined,
                            label: isArabic ? 'أخرى' : 'Other',
                            selected: _selectedType == AccountType.other,
                            onTap: () => setState(
                              () => _selectedType = AccountType.other,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      Text(
                        l10n.accountName,
                        style: TextStyle(color: textSecondary, fontSize: 12.5),
                      ),
                      const SizedBox(height: 6),
                      AppTextField(
                        controller: _nameController,
                        hintText: isArabic
                            ? 'مثال: البنك التجاري الدولي'
                            : 'e.g. Chase Sapphire Reserve',
                        prefixIcon: const Icon(Icons.credit_card_outlined),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? l10n.fieldRequired
                            : null,
                      ),
                      const SizedBox(height: 14),

                      Text(
                        l10n.initialBalance,
                        style: TextStyle(color: textSecondary, fontSize: 12.5),
                      ),
                      const SizedBox(height: 6),
                      AppTextField(
                        controller: _balanceController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        prefixIcon: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                          child: Text(
                            controller.currencySymbol(isArabic),
                            style: TextStyle(
                              color: textSecondary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return l10n.fieldRequired;
                          }
                          try {
                            final m = Money.parse(
                              v.trim().toWesternArabicDigits(),
                            );
                            if (m.isNegative) return l10n.invalidAmount;
                          } on FormatException {
                            return l10n.invalidAmount;
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),

                      FigmaCard(
                        padding: EdgeInsets.zero,
                        child: SwitchListTile(
                          secondary: Icon(
                            Icons.grid_view_rounded,
                            color: textSecondary,
                          ),
                          title: Text(
                            isArabic
                                ? 'تضمين في إجمالي الرصيد'
                                : 'Include in total balance',
                            style: TextStyle(
                              color: textPrimary,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            isArabic
                                ? 'يُحتسب ضمن رصيدك المتتبع'
                                : 'Counts toward your tracked balance',
                            style: TextStyle(
                              color: textSecondary,
                              fontSize: 11.5,
                            ),
                          ),
                          value: _includeInTotal,
                          activeThumbColor: Colors.white,
                          activeTrackColor: AppColors.primary,
                          onChanged: (v) =>
                              setState(() => _includeInTotal = v),
                        ),
                      ),
                      const SizedBox(height: 14),

                      InfoBanner(
                        message: isArabic
                            ? 'الرصيد الافتتاحي هو نقطة البداية، ويتحدث الرصيد تلقائياً عند إضافة المعاملات.'
                            : 'The opening balance is your starting point. The balance updates automatically as you add transactions.',
                      ),
                      const SizedBox(height: 18),

                      SizedBox(
                        width: double.infinity,
                        child: FigmaGlowButton(
                          label: isArabic ? 'حفظ الحساب' : 'Save Account',
                          icon: const Icon(Icons.check_rounded),
                          onPressed: _save,
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: FigmaOutlineButton(
                          label: isArabic ? 'تخطي الآن' : 'Skip for now',
                          onPressed: () {
                            if (widget.isFirstTimeSetup) {
                              context.go(AppRoutes.accounts);
                            } else {
                              Navigator.of(context).pop();
                            }
                          },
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

class _AccountTypeTile extends StatelessWidget {
  const _AccountTypeTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textPrimary = AppColors.adaptiveTextPrimary(context);
    final textSecondary = AppColors.adaptiveTextSecondary(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primaryContainer.withAlpha(140)
              : AppColors.adaptiveCard(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? AppColors.primary
                : AppColors.adaptiveBorder(context),
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: selected
                    ? AppColors.primary.withAlpha(35)
                    : AppColors.adaptiveElevated(context),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: selected ? AppColors.primaryLight : textSecondary,
                size: 19,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                color: selected ? textPrimary : textSecondary,
                fontSize: 13,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
