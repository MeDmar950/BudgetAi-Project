import 'package:flutter/material.dart';
import 'package:budget_ai/core/theme/app_colors.dart';
import 'package:budget_ai/core/theme/app_spacing.dart';

/// A reusable card following the BudgetAI design system.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = AppSpacing.cardPadding,
    this.backgroundColor = AppColors.surfaceCard,
    this.borderRadius = AppSpacing.radiusLg,
    this.borderColor,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color backgroundColor;
  final double borderRadius;
  final Color? borderColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(borderRadius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Ink(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(borderRadius),
            border: borderColor == null
                ? null
                : Border.all(color: borderColor!),
          ),
          child: child,
        ),
      ),
    );
  }
}
