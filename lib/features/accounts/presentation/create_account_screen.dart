import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/l10n_extension.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';

/// BudgetAI Create Account screen matching Figma node `4024:2`.
class CreateAccountScreen extends StatefulWidget {
  const CreateAccountScreen({super.key});

  @override
  State<CreateAccountScreen> createState() => _CreateAccountScreenState();
}

class _CreateAccountScreenState extends State<CreateAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _balanceController = TextEditingController(text: '8420.00');
  String _selectedType = 'Checking';
  bool _includeInTotal = true;

  static const _types = <_AccountTypeOption>[
    _AccountTypeOption(
      id: 'Cash',
      labelEn: 'Cash',
      labelAr: 'نقدي',
      icon: Icons.account_balance_wallet_outlined,
    ),
    _AccountTypeOption(
      id: 'Checking',
      labelEn: 'Checking',
      labelAr: 'حساب جاري',
      icon: Icons.credit_card_rounded,
    ),
    _AccountTypeOption(
      id: 'Savings',
      labelEn: 'Savings',
      labelAr: 'حساب توفير',
      icon: Icons.savings_outlined,
    ),
    _AccountTypeOption(
      id: 'Other',
      labelEn: 'Other',
      labelAr: 'أخرى',
      icon: Icons.home_outlined,
    ),
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _balanceController.dispose();
    super.dispose();
  }

  void _saveAccount() {
    if (!_formKey.currentState!.validate()) return;
    final raw = _balanceController.text.replaceAll(',', '').trim();
    int minorUnits = 0;
    try {
      minorUnits = Money.parse(raw).minorUnits;
    } catch (_) {
      minorUnits = 0;
    }
    final selected = _types.firstWhere((t) => t.id == _selectedType);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isArabic ? 'تم حفظ الحساب بنجاح' : 'Account saved successfully',
        ),
      ),
    );
    context.pop({
      'name': _nameController.text.trim(),
      'minorUnits': minorUnits,
      'typeEn': selected.labelEn,
      'typeAr': selected.labelAr,
      'includeInTotal': _includeInTotal,
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.background : AppColors.lightBackground,
      body: SafeArea(
        child: Column(
          children: [
            FigmaSubHeader(
              title: isArabic ? 'إضافة حساب' : 'Add Account',
              onBack: () => context.pop(),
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
                                  isArabic ? 'إعداد الحساب' : 'FIRST-TIME SETUP',
                                  style: const TextStyle(
                                    fontSize: 10.5,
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
                                  fontSize: 12,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            isArabic
                                ? 'أضف حسابك الأول'
                                : 'Add your first account',
                            style: TextStyle(
                              fontSize: 28,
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
                              fontSize: 13,
                              color: isDark
                                  ? AppColors.textSecondary
                                  : AppColors.lightTextSecondary,
                            ),
                          ),
                          const SizedBox(height: 20),

                          Text(
                            isArabic ? 'نوع الحساب' : 'ACCOUNT TYPE',
                            style: const TextStyle(
                              fontSize: 11,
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
                              final selected = type.id == _selectedType;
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
                                onTap: () =>
                                    setState(() => _selectedType = type.id),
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
                                            : AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      isArabic ? type.labelAr : type.labelEn,
                                      style: TextStyle(
                                        fontSize: 13,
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
                            label: isArabic ? 'اسم الحساب' : 'Account name',
                            hintText: isArabic
                                ? 'مثال: حساب البنك التجاري CIB'
                                : 'e.g. Chase Sapphire Reserve',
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
                              final raw = (v ?? '').replaceAll(',', '').trim();
                              if (raw.isEmpty) return l10n.fieldRequired;
                              try {
                                Money.parse(raw);
                                return null;
                              } catch (_) {
                                return l10n.invalidAmount;
                              }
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
                                          fontSize: 13.5,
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
                                          fontSize: 11.5,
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
                                  onChanged: (val) =>
                                      setState(() => _includeInTotal = val),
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
                                      fontSize: 11.5,
                                      height: 1.45,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),

                          GradientPrimaryButton(
                            label: isArabic ? 'حفظ الحساب' : 'Save Account',
                            leadingIcon: const Icon(
                              Icons.check_rounded,
                              size: 18,
                              color: AppColors.onPrimary,
                            ),
                            onPressed: _saveAccount,
                          ),
                          const SizedBox(height: 12),

                          GlassCard(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            onTap: () => context.pop(),
                            child: Center(
                              child: Text(
                                isArabic ? 'تخطي الآن' : 'Skip for now',
                                style: TextStyle(
                                  fontSize: 14,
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

final class _AccountTypeOption {
  const _AccountTypeOption({
    required this.id,
    required this.labelEn,
    required this.labelAr,
    required this.icon,
  });

  final String id;
  final String labelEn;
  final String labelAr;
  final IconData icon;
}
