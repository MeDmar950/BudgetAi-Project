import 'package:budget_ai/core/theme/app_theme.dart';
import 'package:budget_ai/core/widgets/empty_state_widget.dart';
import 'package:budget_ai/features/transactions/presentation/transactions_screen.dart';
import 'package:budget_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child, {Locale locale = const Locale('ar')}) {
  return MaterialApp(
    locale: locale,
    theme: AppTheme.darkTheme,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: child,
  );
}

void main() {
  group('Dev 5: TransactionsScreen Search, Filters & EmptyState', () {
    testWidgets(
      'shows EmptyStateWidget on unmatched search and clears filters',
      (tester) async {
        await tester.pumpWidget(_wrap(const TransactionsScreen()));
        await tester.pumpAndSettle();

        // Seeded transactions render immediately without flicker
        expect(find.text('تحويل عمل حر (Stripe)'), findsOneWidget);

        // Search for a non-existent query
        await tester.enterText(find.byType(TextField), 'xyz-not-found-999');
        await tester.pumpAndSettle();

        expect(find.byType(EmptyStateWidget), findsOneWidget);
        expect(find.text('مسح الفلاتر'), findsOneWidget);

        // Clear filters restores list
        await tester.ensureVisible(find.text('مسح الفلاتر'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('مسح الفلاتر'));
        await tester.pumpAndSettle();

        expect(find.byType(EmptyStateWidget), findsNothing);
        expect(find.text('تحويل عمل حر (Stripe)'), findsOneWidget);
      },
    );

    testWidgets('filters transactions by Income and Transfer tabs', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(const TransactionsScreen(), locale: const Locale('en')),
      );
      await tester.pumpAndSettle();

      // Filter by Income
      await tester.tap(find.text('Income'));
      await tester.pumpAndSettle();
      expect(find.text('Stripe Payout'), findsOneWidget);
      expect(find.text('Blue Bottle Coffee'), findsNothing);

      // Filter by Transfer
      await tester.tap(find.text('Transfer'));
      await tester.pumpAndSettle();
      expect(find.text('Transfer to Savings'), findsOneWidget);
      expect(find.text('Stripe Payout'), findsNothing);
    });
  });
}
