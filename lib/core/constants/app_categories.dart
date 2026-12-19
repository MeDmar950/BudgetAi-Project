import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Unified category metadata (icons, colors, bilingual labels) matching Figma screens.
abstract final class AppCategories {
  static const List<String> expenseCategories = [
    'Dining & Drinks',
    'Groceries',
    'Transport',
    'Housing',
    'Tech & Utilities',
    'Entertainment',
    'Shopping',
    'Health & Medical',
    'Other',
  ];

  static const List<String> budgetCategories = [
    'Dining & Drinks',
    'Groceries',
    'Transport',
    'Housing',
    'Tech & Utilities',
    'Entertainment',
  ];

  static IconData iconFor(String category) {
    switch (category) {
      case 'Housing':
      case 'Housing & Utilities':
        return Icons.home_outlined;
      case 'Dining & Drinks':
      case 'Food & Dining':
        return Icons.local_cafe_outlined;
      case 'Groceries':
      case 'Food & Groceries':
        return Icons.shopping_cart_outlined;
      case 'Tech & Utilities':
      case 'Utilities':
        return Icons.bolt_rounded;
      case 'Entertainment':
      case 'Fun':
        return Icons.sports_esports_outlined;
      case 'Transport':
      case 'Transportation':
        return Icons.directions_car_outlined;
      case 'Shopping':
        return Icons.local_offer_outlined;
      case 'Health & Medical':
        return Icons.local_hospital_outlined;
      case 'Freelance':
      case 'Salary':
        return Icons.account_balance_wallet_outlined;
      case 'Savings':
        return Icons.savings_outlined;
      case 'Transfer':
        return Icons.swap_horiz_rounded;
      default:
        return Icons.category_outlined;
    }
  }

  static Color colorFor(String category) {
    switch (category) {
      case 'Housing':
      case 'Housing & Utilities':
        return const Color(0xFFB4B6FF);
      case 'Dining & Drinks':
      case 'Food & Dining':
        return AppColors.primary;
      case 'Groceries':
      case 'Food & Groceries':
        return AppColors.cyan;
      case 'Tech & Utilities':
      case 'Utilities':
        return AppColors.cyan;
      case 'Entertainment':
      case 'Fun':
        return AppColors.expense;
      case 'Transport':
      case 'Transportation':
        return AppColors.warning;
      case 'Freelance':
      case 'Salary':
      case 'Savings':
        return AppColors.mint;
      case 'Transfer':
        return AppColors.transfer;
      default:
        return AppColors.textSecondary;
    }
  }

  static String localizedLabel(String category, {required bool isArabic}) {
    if (!isArabic) return category;
    switch (category) {
      case 'Housing':
      case 'Housing & Utilities':
        return 'السكن والفواتير';
      case 'Dining & Drinks':
      case 'Food & Dining':
        return 'المطاعم والمشروبات';
      case 'Groceries':
      case 'Food & Groceries':
        return 'البقالة والسوبرماركت';
      case 'Tech & Utilities':
      case 'Utilities':
        return 'التقنية والمرافق';
      case 'Entertainment':
      case 'Fun':
        return 'الترفيه';
      case 'Transport':
      case 'Transportation':
        return 'المواصلات';
      case 'Shopping':
        return 'التسوق';
      case 'Health & Medical':
        return 'الصحة والعلاج';
      case 'Freelance':
        return 'عمل حر';
      case 'Salary':
        return 'الراتب';
      case 'Savings':
        return 'المدخرات';
      case 'Transfer':
        return 'تحويل';
      default:
        return 'أخرى';
    }
  }
}
