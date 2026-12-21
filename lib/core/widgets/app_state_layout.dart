import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

/// Shared layout for the unified loading / empty / error states.
///
/// The same state widget is used in two very different places in BudgetAI:
/// full-screen (inside an [Expanded]) and inline (inside a scrolling column
/// or a [ListView] item, where the height is unbounded). A plain
/// `Center(child: SingleChildScrollView(...))` breaks in the second case,
/// and a plain [Column] overflows on short screens in the first case.
///
/// This layout handles both:
/// * bounded height  -> content is centred, and scrolls instead of
///   overflowing when the screen is short or the text scale is large;
/// * unbounded height -> content sizes itself intrinsically, so it can sit
///   inside another scrollable without a viewport error.
///
/// Width is capped so the message stays readable on wide screens, while
/// long Arabic/English text wraps instead of overflowing on narrow ones.
class AppStateLayout extends StatelessWidget {
  const AppStateLayout({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final content = Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(padding: AppSpacing.screenPadding, child: child),
          ),
        );

        if (!constraints.hasBoundedHeight) {
          return content;
        }

        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: content,
          ),
        );
      },
    );
  }
}
