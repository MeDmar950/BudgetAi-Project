import 'package:budget_ai/core/constants/app_assets.dart';
import 'package:budget_ai/core/theme/app_theme.dart';
import 'package:budget_ai/core/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('State Widgets & Assets', () {
    testWidgets(
      'EmptyStateWidget displays title, subtitle, and triggers action',
      (tester) async {
        var tapped = false;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: Scaffold(
              body: EmptyStateWidget(
                icon: Icons.receipt_long_rounded,
                title: 'No Transactions',
                subtitle: 'Add your first transaction to get started.',
                actionLabel: 'Add Transaction',
                onActionPressed: () => tapped = true,
              ),
            ),
          ),
        );

        expect(find.byIcon(Icons.receipt_long_rounded), findsOneWidget);
        expect(find.text('No Transactions'), findsOneWidget);
        expect(
          find.text('Add your first transaction to get started.'),
          findsOneWidget,
        );

        await tester.tap(find.text('Add Transaction'));
        await tester.pump();
        expect(tapped, isTrue);
      },
    );

    testWidgets('ErrorStateWidget displays message and triggers retry', (
      tester,
    ) async {
      var retried = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: ErrorStateWidget(
              title: 'Something went wrong',
              message: 'Could not load your budgets.',
              retryLabel: 'Retry',
              onRetry: () => retried = true,
            ),
          ),
        ),
      );

      expect(find.text('Something went wrong'), findsOneWidget);
      expect(find.text('Could not load your budgets.'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pump();
      expect(retried, isTrue);
    });

    testWidgets('LoadingStateWidget displays indicator and optional message', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const Scaffold(
            body: LoadingStateWidget(message: 'Loading accounts...'),
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Loading accounts...'), findsOneWidget);
    });

    testWidgets('AppAssets renders registered logo image cleanly', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: Center(
              child: Image.asset(AppAssets.logo, width: 64, height: 64),
            ),
          ),
        ),
      );

      expect(find.byType(Image), findsOneWidget);
    });
  });
}
