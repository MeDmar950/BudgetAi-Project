import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'app_button.dart';
import 'app_state_layout.dart';

/// Reusable error state display with a retry action.
///
/// Pass [onRetry] whenever the failure can be recovered from (network/data
/// disconnects, a failed stream, a failed scan, ...): the Retry button is
/// then shown automatically, using [retryLabel] when given and the localized
/// "Retry / إعادة المحاولة" otherwise. [title] likewise defaults to the
/// localized "Something went wrong" when localizations are available.
///
/// Safe both full-screen and inline inside a scrolling column/list; see
/// [AppStateLayout].
class ErrorStateWidget extends StatelessWidget {
  const ErrorStateWidget({
    super.key,
    required this.message,
    this.title,
    this.retryLabel,
    this.onRetry,
  });

  final String message;
  final String? title;
  final String? retryLabel;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final effectiveTitle = title ?? l10n?.somethingWentWrong;
    final effectiveRetryLabel = retryLabel ?? l10n?.retry;

    return AppStateLayout(
      child: Semantics(
        liveRegion: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: const BoxDecoration(
                color: AppColors.expenseContainer,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.error_outline_rounded,
                size: 48,
                color: AppColors.expense,
              ),
            ),
            if (effectiveTitle != null && effectiveTitle.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                effectiveTitle,
                textAlign: TextAlign.center,
                softWrap: true,
                style: textTheme.titleLarge,
              ),
            ],
            const SizedBox(height: AppSpacing.xs),
            Text(
              message,
              textAlign: TextAlign.center,
              softWrap: true,
              style: textTheme.bodyMedium,
            ),
            if (onRetry != null && effectiveRetryLabel != null) ...[
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                label: effectiveRetryLabel,
                onPressed: onRetry,
                variant: AppButtonVariant.outline,
                icon: const Icon(Icons.refresh_rounded, size: 18),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
