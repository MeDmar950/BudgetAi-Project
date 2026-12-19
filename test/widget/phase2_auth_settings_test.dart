import 'package:budget_ai/core/routing/app_routes.dart';
import 'package:budget_ai/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Phase 2 Core Flows: Splash, Onboarding, Mock Auth & Settings', () {
    testWidgets('Splash navigates to Onboarding and Skip goes to Login', (
      tester,
    ) async {
      await tester.pumpWidget(
        const BudgetAiApp(initialLocation: AppRoutes.splash),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('BudgetAI'), findsOneWidget);

      // Wait for auto-navigation timer to Onboarding
      await tester.pump(const Duration(milliseconds: 2000));
      await tester.pumpAndSettle();

      expect(find.text('تخطي'), findsOneWidget);

      // Tap Skip -> Login Screen
      await tester.tap(find.text('تخطي'));
      await tester.pumpAndSettle();

      expect(find.text('أهلاً بك في BudgetAI'), findsOneWidget);
      expect(find.text('تسجيل الدخول'), findsWidgets);
    });

    testWidgets(
      'LoginScreen validates empty fields and logs in with mock auth',
      (tester) async {
        await tester.pumpWidget(
          const BudgetAiApp(initialLocation: AppRoutes.login),
        );
        await tester.pumpAndSettle();

        // Submit empty form -> shows validation error
        await tester.tap(find.widgetWithText(FilledButton, 'تسجيل الدخول'));
        await tester.pumpAndSettle();
        expect(find.text('هذا الحقل مطلوب'), findsWidgets);

        // Fill valid credentials and sign in
        final fields = find.byType(TextFormField);
        await tester.enterText(fields.at(0), 'ahmed@budgetai.eg');
        await tester.enterText(fields.at(1), '123456');

        await tester.tap(find.widgetWithText(FilledButton, 'تسجيل الدخول'));
        await tester.pumpAndSettle();

        // Lands on Home Dashboard
        expect(find.text('إجمالي الرصيد الصافي'), findsOneWidget);
      },
    );

    testWidgets('Settings toggles Dark/Light theme and handles Logout dialog', (
      tester,
    ) async {
      await tester.pumpWidget(
        const BudgetAiApp(initialLocation: AppRoutes.settings),
      );
      await tester.pumpAndSettle();

      expect(find.text('المظهر'), findsOneWidget);
      expect(find.text('داكن'), findsOneWidget);
      expect(find.text('أحمد محمد'), findsOneWidget);

      // Toggle Light Mode via Theme tile
      await tester.tap(find.text('المظهر'));
      await tester.pumpAndSettle();
      expect(find.text('فاتح'), findsOneWidget);

      // Trigger Logout confirmation dialog
      await tester.scrollUntilVisible(
        find.text('تسجيل الخروج'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('تسجيل الخروج'));
      await tester.pumpAndSettle();
      expect(find.text('هل أنت متأكد من تسجيل الخروج؟'), findsOneWidget);

      // Confirm logout -> redirects to Login
      await tester.tap(find.text('تأكيد'));
      await tester.pumpAndSettle();
      expect(find.text('أهلاً بك في BudgetAI'), findsOneWidget);
    });
  });
}
