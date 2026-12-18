import 'package:budget_ai/core/routing/app_routes.dart';
import 'package:budget_ai/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets(
    'Floating glassmorphic bottom dock switches tabs and shows Figma screens',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const BudgetAiApp(initialLocation: AppRoutes.accounts),
      );
      await tester.pumpAndSettle();

      // Default tab is Dashboard (Arabic)
      expect(find.text('إجمالي صافي الرصيد'), findsOneWidget);

      // Switch to Transactions tab
      await tester.tap(find.byKey(const Key('nav_tab_1')));
      await tester.pumpAndSettle();
      expect(find.text('المعاملات'), findsWidgets);
      expect(find.text('اليوم'), findsOneWidget);

      // Switch to Budgets tab
      await tester.tap(find.byKey(const Key('nav_tab_2')));
      await tester.pumpAndSettle();
      expect(find.text('الميزانيات'), findsWidgets);
      expect(find.text('الميزانية الشهرية الإجمالية'), findsOneWidget);

      // Switch to Analytics tab
      await tester.tap(find.byKey(const Key('nav_tab_3')));
      await tester.pumpAndSettle();
      expect(find.text('التحليلات'), findsWidgets);
      expect(find.text('الإنفاق المتوقع بنهاية الفترة'), findsOneWidget);

      // Switch to Settings tab
      await tester.tap(find.byKey(const Key('nav_tab_4')));
      await tester.pumpAndSettle();
      expect(find.text('الإعدادات'), findsWidgets);
      expect(find.text('العربية (مصر)'), findsOneWidget);
    },
  );

  testWidgets('All Figma deep-flow routes render cleanly without errors', (
    WidgetTester tester,
  ) async {
    final routes = [
      (AppRoutes.accountsList, 'إجمالي الرصيد المتابع'),
      (AppRoutes.createAccount, 'أضف حسابك الأول'),
      (AppRoutes.transactionDetails, 'تفاصيل المعاملة'),
      (AppRoutes.addTransaction, 'إدخال يدوي وميزانية'),
      (AppRoutes.createBudget, 'إنشاء ميزانية'),
      (AppRoutes.billsTracker, 'الفواتير والأقساط'),
      (AppRoutes.ocrScan, 'الماسح الذكي للإيصالات'),
      (AppRoutes.importCsv, 'استيراد CSV'),
      (AppRoutes.forgotPassword, 'إعادة تعيين كلمة المرور'),
    ];

    for (final (route, expectedText) in routes) {
      await tester.pumpWidget(
        BudgetAiApp(key: ValueKey(route), initialLocation: route),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(expectedText),
        findsWidgets,
        reason: 'Route $route should display "$expectedText"',
      );
    }
  });
}
