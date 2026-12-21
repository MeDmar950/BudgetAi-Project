import 'package:flutter/material.dart';
import 'package:budget_ai/core/theme/app_colors.dart';
import 'package:budget_ai/core/theme/app_spacing.dart';

/// The available visual styles for AppButton.
enum AppButtonVariant { primary, secondary, outline }

/// A reusable button following the BudgetAI design system.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.isLoading = false,
    this.isDisabled = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final bool isLoading;
  final bool isDisabled;
  final Widget? icon;

  @override
  Widget build(BuildContext context) {
    final isEnabled = !isDisabled && !isLoading && onPressed != null;

    final child = _buildChild();

    final buttonStyle = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size(0, 48)),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        ),
      ),
      elevation: const WidgetStatePropertyAll(0),
      textStyle: const WidgetStatePropertyAll(
        TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    );

    switch (variant) {
      case AppButtonVariant.primary:
        return FilledButton(
          onPressed: isEnabled ? onPressed : null,
          style: buttonStyle.copyWith(
            backgroundColor: WidgetStatePropertyAll(AppColors.primary),
            foregroundColor: WidgetStatePropertyAll(AppColors.onPrimary),
          ),
          child: child,
        );

      case AppButtonVariant.secondary:
        return FilledButton(
          onPressed: isEnabled ? onPressed : null,
          style: buttonStyle.copyWith(
            backgroundColor: WidgetStatePropertyAll(AppColors.surfaceElevated),
            foregroundColor: WidgetStatePropertyAll(AppColors.textPrimary),
          ),
          child: child,
        );

      case AppButtonVariant.outline:
        return OutlinedButton(
          onPressed: isEnabled ? onPressed : null,
          style: buttonStyle.copyWith(
            foregroundColor: WidgetStatePropertyAll(AppColors.primary),
            side: const WidgetStatePropertyAll(
              BorderSide(color: AppColors.primary, width: 1),
            ),
          ),
          child: child,
        );
    }
  }

  Widget _buildChild() {
    if (isLoading) {
      return const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    }

    if (icon == null) {
      return Text(label, textAlign: TextAlign.center, softWrap: true);
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        icon!,
        const SizedBox(width: AppSpacing.xs),
        // Flexible so a long Arabic/English label wraps on narrow screens
        // instead of overflowing the button row.
        Flexible(
          child: Text(label, textAlign: TextAlign.center, softWrap: true),
        ),
      ],
    );
  }
}
