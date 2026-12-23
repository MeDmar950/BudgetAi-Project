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
      expect(find.text('اعرف أين يذهب كل جنيه'), findsOneWidget);

      // Tap Skip -> Login Screen
      await tester.tap(find.text('تخطي'));
      await tester.pumpAndSettle();

      expect(find.text('مرحباً بعودتك!'), findsOneWidget);
      expect(find.byKey(const Key('login_submit_button')), findsOneWidget);
    });

    testWidgets(
      'LoginScreen validates empty fields, navigates to ForgotPassword, and logs in',
      (tester) async {
        await tester.pumpWidget(
          const BudgetAiApp(initialLocation: AppRoutes.login),
        );
        await tester.pumpAndSettle();

        // Submit empty form -> shows validation error
        await tester.tap(find.byKey(const Key('login_submit_button')));
        await tester.pumpAndSettle();
        expect(find.text('هذا الحقل مطلوب'), findsWidgets);

        // Navigate to Forgot Password screen and back
        await tester.tap(find.text('نسيت كلمة المرور؟'));
        await tester.pumpAndSettle();
        expect(find.text('إعادة تعيين كلمة المرور'), findsOneWidget);
        final backToLogin = find.text('العودة لتسجيل الدخول');
        await tester.ensureVisible(backToLogin);
        await tester.tap(backToLogin);
        await tester.pumpAndSettle();

        // Fill valid credentials and sign in
        final fields = find.byType(TextFormField);
        await tester.enterText(fields.at(0), 'ahmed@budgetai.eg');
        await tester.enterText(fields.at(1), '123456');

        await tester.tap(find.byKey(const Key('login_submit_button')));
        await tester.pumpAndSettle();

        // Lands on Dashboard
        expect(find.text('إجمالي صافي الرصيد'), findsOneWidget);
      },
    );

    testWidgets('Settings toggles Dark/Light theme and handles Logout dialog', (
      tester,
    ) async {
      await tester.pumpWidget(
        const BudgetAiApp(initialLocation: AppRoutes.settings),
      );
      await tester.pumpAndSettle();

      expect(find.text('الوضع الداكن'), findsOneWidget);
      expect(find.text('أحمد محمد'), findsOneWidget);

      // Toggle Light Mode
      final themeSwitch = find.byType(Switch);
      await tester.ensureVisible(themeSwitch);
      await tester.pumpAndSettle();
      await tester.tap(themeSwitch);
      await tester.pumpAndSettle();
      expect(find.text('الوضع الفاتح'), findsOneWidget);

      // Trigger Logout confirmation dialog
      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pumpAndSettle();
      final logoutButton = find.text('تسجيل الخروج');
      await tester.ensureVisible(logoutButton);
      await tester.pumpAndSettle();
      await tester.tap(logoutButton);
      await tester.pumpAndSettle();
      expect(find.text('هل أنت متأكد من تسجيل الخروج؟'), findsOneWidget);

      // Confirm logout -> redirects to Login
      await tester.tap(find.text('تأكيد'));
      await tester.pumpAndSettle();
      expect(find.text('مرحباً بعودتك!'), findsOneWidget);
    });

    testWidgets(
      'Settings Edit Profile Name dialog saves and cancels without disposed controller errors',
      (tester) async {
        await tester.pumpWidget(
          const BudgetAiApp(initialLocation: AppRoutes.settings),
        );
        await tester.pumpAndSettle();

        // Open Edit Profile Name dialog and cancel during exit animation
        await tester.tap(find.byIcon(Icons.edit_outlined));
        await tester.pumpAndSettle();
        expect(find.text('تعديل الاسم'), findsOneWidget);

        await tester.tap(find.text('إلغاء'));
        // Pump intermediate frames while dialog exit transition animates
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Re-open, edit name, and save
        await tester.tap(find.byIcon(Icons.edit_outlined));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextFormField), 'سارة علي');
        await tester.tap(find.text('حفظ'));
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('سارة علي'), findsOneWidget);
      },
    );
  });
}
