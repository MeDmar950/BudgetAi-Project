import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Glassmorphic card matching the BudgetAI Figma Obsidian surface specification.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = AppSpacing.radiusMd,
    this.borderColor,
    this.gradient,
    this.boxShadow,
    this.showTopAmbientGlow = false,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? borderColor;
  final Gradient? gradient;
  final List<BoxShadow>? boxShadow;
  final bool showTopAmbientGlow;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(borderRadius);

    final effectiveBorderColor =
        borderColor ?? (isDark ? AppColors.glassBorder : AppColors.lightBorder);

    final effectiveGradient =
        gradient ?? (isDark ? AppColors.glassGradient : null);

    final effectiveShadows =
        boxShadow ??
        (isDark
            ? const [
                BoxShadow(
                  color: Color(0x40000000),
                  blurRadius: 32,
                  offset: Offset(0, 16),
                  spreadRadius: -8,
                ),
              ]
            : const [
                BoxShadow(
                  color: Color(0x0D0F131C),
                  blurRadius: 16,
                  offset: Offset(0, 6),
                ),
              ]);

    Widget content = Padding(padding: padding, child: child);

    if (showTopAmbientGlow && isDark) {
      content = Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            top: -48,
            left: 56,
            right: 56,
            child: IgnorePointer(
              child: Container(
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.rectangle,
                  borderRadius: BorderRadius.circular(999),
                  gradient: RadialGradient(
                    colors: [
                      AppColors.primaryLight.withValues(alpha: 0.22),
                      AppColors.primaryLight.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          content,
        ],
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.surface : AppColors.lightSurfaceCard,
        gradient: effectiveGradient,
        borderRadius: radius,
        border: Border.all(color: effectiveBorderColor, width: 1),
        boxShadow: effectiveShadows,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: onTap != null
            ? Material(
                color: Colors.transparent,
                child: InkWell(onTap: onTap, child: content),
              )
            : content,
      ),
    );
  }
}
