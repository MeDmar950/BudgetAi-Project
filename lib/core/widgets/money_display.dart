import 'package:flutter/material.dart';
import 'package:budget_ai/core/money/money.dart';
import 'package:budget_ai/core/theme/app_colors.dart';

/// Displays a Money value with its currency symbol.
class MoneyDisplay extends StatelessWidget {
  const MoneyDisplay({
    super.key,
    required this.money,
    this.locale = 'en',
    this.style,
    this.color,
    this.showSign = false,
    this.textAlign = TextAlign.start,
  });

  final Money money;
  final String locale;
  final TextStyle? style;
  final Color? color;
  final bool showSign;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final isNegative = money.isNegative;
    final isPositive = money.isPositive;

    final amount = money.abs().format(locale);
    final sign = showSign
        ? (isNegative
              ? '-'
              : isPositive
              ? '+'
              : '')
        : (isNegative ? '-' : '');

    return Text(
      '$sign$amount',
      textAlign: textAlign,
      style: (style ?? Theme.of(context).textTheme.titleMedium)?.copyWith(
        color: color ?? _defaultColor,
      ),
    );
  }

  Color get _defaultColor {
    if (money.isNegative) return AppColors.expense;
    if (money.isPositive) return AppColors.income;
    return AppColors.textPrimary;
  }
}
