import 'package:budget_ai/core/routing/app_routes.dart';
import 'package:budget_ai/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('BudgetAiApp renders Figma dashboard and can toggle locale', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const BudgetAiApp(initialLocation: AppRoutes.accounts),
    );
    await tester.pumpAndSettle();

    // Verify Arabic default Figma Dashboard strings are rendered
    expect(find.text('BudgetAI'), findsOneWidget);
    expect(find.text('إجمالي صافي الرصيد'), findsOneWidget);
    expect(find.text('الدخل الشهري'), findsOneWidget);
    expect(find.text('المصروف الشهري'), findsOneWidget);

    // Switch language to English via top bar toggle
    final switchLangButton = find.byKey(const Key('dashboard_lang_toggle'));
    expect(switchLangButton, findsOneWidget);
    await tester.tap(switchLangButton);
    await tester.pumpAndSettle();

    // Verify English Figma Dashboard strings are rendered
    expect(find.text('TOTAL NET BALANCE'), findsOneWidget);
    expect(find.text('Monthly In'), findsOneWidget);
    expect(find.text('Monthly Out'), findsOneWidget);
  });
}
