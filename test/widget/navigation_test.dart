import 'package:budget_ai/core/routing/app_routes.dart';
import 'package:budget_ai/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Bottom navigation switches across all 5 Figma tabs cleanly',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const BudgetAiApp(initialLocation: AppRoutes.accounts),
      );
      await tester.pumpAndSettle();

      // Tab 0: Home Dashboard
      expect(find.text('إجمالي الرصيد الصافي'), findsOneWidget);

      // Tab 1: Smart Analytics
      await tester.tap(find.byIcon(Icons.show_chart_rounded).first);
      await tester.pumpAndSettle();
      expect(find.text('التحليلات الذكية'), findsOneWidget);

      // Tab 2: Budgets
      await tester.tap(find.byIcon(Icons.center_focus_weak_rounded));
      await tester.pumpAndSettle();
      expect(find.text('الميزانيات'), findsWidgets);

      // Tab 3: Transactions
      await tester.tap(find.byIcon(Icons.receipt_long_outlined));
      await tester.pumpAndSettle();
      expect(find.text('المعاملات'), findsWidgets);

      // Tab 4: Settings
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();
      expect(find.text('الإعدادات'), findsWidgets);
      expect(find.text('العربية (RTL)'), findsOneWidget);
    },
  );
}
