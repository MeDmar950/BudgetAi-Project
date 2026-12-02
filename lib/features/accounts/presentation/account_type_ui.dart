import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../domain/account.dart';

/// UI metadata and localized labels for [AccountType].
extension AccountTypeUi on AccountType {
  String label(bool isArabic) => switch (this) {
    AccountType.bank => isArabic ? 'حساب بنكي' : 'Bank Account',
    AccountType.cash => isArabic ? 'كاش' : 'Cash',
    AccountType.vodafoneCash => isArabic ? 'فودافون كاش' : 'Vodafone Cash',
    AccountType.instaPay => isArabic ? 'إنستاباي' : 'InstaPay',
    AccountType.savings => isArabic ? 'حساب توفير' : 'Savings',
    AccountType.other => isArabic ? 'أخرى' : 'Other',
  };

  IconData get icon => switch (this) {
    AccountType.bank => Icons.account_balance_rounded,
    AccountType.cash => Icons.account_balance_wallet_outlined,
    AccountType.vodafoneCash => Icons.phone_android_rounded,
    AccountType.instaPay => Icons.bolt_rounded,
    AccountType.savings => Icons.savings_outlined,
    AccountType.other => Icons.credit_card_rounded,
  };

  Color get accentColor => switch (this) {
    AccountType.bank => AppColors.primaryLight,
    AccountType.cash => AppColors.warning,
    AccountType.vodafoneCash => AppColors.expense,
    AccountType.instaPay => AppColors.mint,
    AccountType.savings => AppColors.mint,
    AccountType.other => AppColors.primaryLight,
  };
}
