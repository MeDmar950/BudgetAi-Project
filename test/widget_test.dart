import 'package:budget_ai/core/routing/app_routes.dart';
import 'package:budget_ai/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('BudgetAiApp renders Home Dashboard and can toggle locale', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const BudgetAiApp(initialLocation: AppRoutes.accounts),
    );
    await tester.pumpAndSettle();

    // Verify Arabic default strings on Home Dashboard
    expect(find.text('BudgetAI'), findsOneWidget);
    expect(find.text('إجمالي الرصيد الصافي'), findsOneWidget);
    expect(find.text('الدخل الشهري'), findsOneWidget);
    expect(find.text('المصروف الشهري'), findsOneWidget);

    // Switch language to English via header globe button
    final switchLangBtn = find.byIcon(Icons.language);
    expect(switchLangBtn, findsOneWidget);
    await tester.tap(switchLangBtn);
    await tester.pumpAndSettle();

    // Verify English strings are rendered
    expect(find.text('TOTAL NET BALANCE'), findsOneWidget);
    expect(find.text('Monthly In'), findsOneWidget);
    expect(find.text('Monthly Out'), findsOneWidget);
  });
}
