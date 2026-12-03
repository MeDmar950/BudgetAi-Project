import 'package:budget_ai/core/theme/app_theme.dart';
import 'package:budget_ai/features/analytics/presentation/analytics_screen.dart';
import 'package:budget_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child, {Locale locale = const Locale('en')}) {
  return MaterialApp(
    locale: locale,
    theme: AppTheme.darkTheme,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: child,
  );
}

void main() {
  testWidgets(
    'AnalyticsScreen renders live BalanceCalculator cashflow and omits transfers from categories',
    (tester) async {
      await tester.pumpWidget(_wrap(const AnalyticsScreen()));
      await tester.pumpAndSettle();

      // Cash Flow Overview card computed from MockTransactionsRepository
      expect(find.text('Cash Flow Overview'), findsOneWidget);
      expect(find.text('INCOME'), findsOneWidget);
      expect(find.text('EXPENSES'), findsOneWidget);

      // Expense categories appear, while Transfer is strictly omitted
      expect(find.text('Housing'), findsOneWidget);
      expect(find.text('Transfer'), findsNothing);
    },
  );
}
