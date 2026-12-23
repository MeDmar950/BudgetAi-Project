import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../data/ai_client.dart';
import '../../domain/ai_insight.dart';

/// Displays a single chat bubble (user or AI) with optional embedded [AiInsight].
class AiInsightBubble extends StatelessWidget {
  const AiInsightBubble({super.key, required this.message});

  final AiChatMessage message;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final textPrimary = isDark
        ? AppColors.textPrimary
        : AppColors.lightTextPrimary;
    final textSecondary = isDark
        ? AppColors.textSecondary
        : AppColors.lightTextSecondary;
    final maxBubbleWidth = math.min(
      360.0,
      MediaQuery.sizeOf(context).width * 0.84,
    );

    if (message.isUser) {
      return Align(
        alignment: AlignmentDirectional.centerEnd,
        child: Container(
          constraints: BoxConstraints(maxWidth: maxBubbleWidth),
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: const BoxDecoration(
            gradient: AppColors.primaryGradient,
            borderRadius: BorderRadiusDirectional.only(
              topStart: Radius.circular(16),
              topEnd: Radius.circular(16),
              bottomStart: Radius.circular(16),
              bottomEnd: Radius.circular(4),
            ),
          ),
          child: Text(
            message.text,
            style: const TextStyle(
              color: AppColors.onPrimary,
              fontSize: AppTypography.fontBody,
              fontWeight: FontWeight.w600,
              height: 1.45,
            ),
          ),
        ),
      );
    }

    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        constraints: BoxConstraints(maxWidth: maxBubbleWidth),
        margin: const EdgeInsets.only(bottom: 12),
        child: GlassCard(
          padding: const EdgeInsets.all(14),
          borderColor: AppColors.aiCardBorder,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(5),
                    decoration: const BoxDecoration(
                      color: AppColors.primaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.auto_awesome_rounded,
                      size: 14,
                      color: AppColors.primaryLight,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      isArabic ? 'مساعد BudgetAI' : 'BudgetAI Assistant',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: textSecondary,
                        fontSize: AppTypography.fontCaption,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                message.text,
                style: TextStyle(
                  color: textPrimary,
                  fontSize: AppTypography.fontBody,
                  height: 1.5,
                ),
              ),
              if (message.insight != null) ...[
                const SizedBox(height: 10),
                _EmbeddedInsightCard(
                  insight: message.insight!,
                  isArabic: isArabic,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _EmbeddedInsightCard extends StatelessWidget {
  const _EmbeddedInsightCard({required this.insight, required this.isArabic});

  final AiInsight insight;
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark
        ? AppColors.textPrimary
        : AppColors.lightTextPrimary;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.mintContainer,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        border: Border.all(color: AppColors.mintBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.lightbulb_outline_rounded,
                size: 15,
                color: AppColors.mint,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  insight.title,
                  style: const TextStyle(
                    color: AppColors.mint,
                    fontSize: AppTypography.fontCaption,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (insight.actionableCategory != null) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                  ),
                  child: Text(
                    insight.actionableCategory!,
                    style: const TextStyle(
                      color: AppColors.primaryLight,
                      fontSize: AppTypography.fontMicro,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 4),
          Text(
            insight.message,
            style: TextStyle(
              color: textPrimary,
              fontSize: AppTypography.fontCaption,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
