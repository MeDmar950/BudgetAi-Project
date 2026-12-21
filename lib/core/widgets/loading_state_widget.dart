import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'app_state_layout.dart';

/// Reusable loading indicator with an optional descriptive message.
///
/// When [message] is omitted the localized "loading your data" text is used
/// (falling back to no message when localizations are not available, e.g. in
/// a bare widget test). Use [compact] for inline spots such as the splash
/// screen or a chat "typing" row, where the full-screen layout would expand.
class LoadingStateWidget extends StatelessWidget {
  const LoadingStateWidget({super.key, this.message, this.compact = false});

  final String? message;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final effectiveMessage =
        message ?? AppLocalizations.of(context)?.loadingData;

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CircularProgressIndicator(color: AppColors.primary),
        if (effectiveMessage != null && effectiveMessage.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            effectiveMessage,
            textAlign: TextAlign.center,
            softWrap: true,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ],
    );

    final semantics = Semantics(
      liveRegion: true,
      label: effectiveMessage,
      child: content,
    );

    if (compact) {
      return Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: semantics,
      );
    }

    return AppStateLayout(child: semantics);
  }
}
