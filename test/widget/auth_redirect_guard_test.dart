import 'package:budget_ai/core/di/app_dependencies.dart';
import 'package:budget_ai/core/routing/app_routes.dart';
import 'package:budget_ai/core/state/app_settings_controller.dart';
import 'package:budget_ai/features/auth/data/mock_auth_repository.dart';
import 'package:budget_ai/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  group('AuthRedirectGuard & MultiProvider DI integration', () {
    testWidgets(
      'unauthenticated user attempting protected routes is redirected to LoginScreen',
      (tester) async {
        final protectedRoutes = [
          AppRoutes.accounts,
          AppRoutes.transactions,
          AppRoutes.budgets,
          AppRoutes.settings,
          AppRoutes.aiChat,
        ];

        for (final route in protectedRoutes) {
          final authRepo = MockAuthRepository();
          final deps = AppDependencies.forTesting(authRepository: authRepo);

          await tester.pumpWidget(
            BudgetAiApp(
              key: ValueKey('guard-$route'),
              initialLocation: route,
              dependencies: deps,
            ),
          );
          await tester.pumpAndSettle();

          expect(
            find.text('مرحباً بعودتك!'),
            findsOneWidget,
            reason: 'Signed-out user on $route must be redirected to Login',
          );

          deps.dispose();
          authRepo.dispose();
        }
      },
    );

    testWidgets(
      'public auth routes stay accessible when signed out, and signIn unlocks Home',
      (tester) async {
        final authRepo = MockAuthRepository();
        final deps = AppDependencies.forTesting(authRepository: authRepo);

        await tester.pumpWidget(
          BudgetAiApp(
            initialLocation: AppRoutes.register,
            dependencies: deps,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('أنشئ حسابك الجديد'), findsOneWidget);

        final toLogin = find.textContaining('تسجيل الدخول');
        await tester.ensureVisible(toLogin);
        await tester.tap(toLogin);
        await tester.pumpAndSettle();
        expect(find.text('مرحباً بعودتك!'), findsOneWidget);

        final fields = find.byType(TextFormField);
        await tester.enterText(fields.at(0), 'ziad@budgetai.eg');
        await tester.enterText(fields.at(1), '123456');
        final loginBtn = find.byKey(const Key('login_submit_button'));
        await tester.ensureVisible(loginBtn);
        await tester.tap(loginBtn);
        await tester.pumpAndSettle();

        expect(find.text('إجمالي صافي الرصيد'), findsOneWidget);

        // Signing out via AuthController triggers GoRouter refreshListenable
        // and automatically redirects back to LoginScreen.
        await deps.authController.signOut();
        await tester.pumpAndSettle();
        expect(find.text('مرحباً بعودتك!'), findsOneWidget);

        deps.dispose();
        authRepo.dispose();
      },
    );

    testWidgets(
      'MultiProvider exposes AppSettingsController and updates theme/locale reactively',
      (tester) async {
        final authRepo = MockAuthRepository.demo();
        final deps = AppDependencies.forTesting(authRepository: authRepo);

        await tester.pumpWidget(
          BudgetAiApp(
            initialLocation: AppRoutes.accounts,
            dependencies: deps,
          ),
        );
        await tester.pumpAndSettle();

        final ctx = tester.element(find.text('إجمالي صافي الرصيد'));
        final settings = ctx.read<AppSettingsController>();
        expect(settings.isDarkMode, isTrue);
        expect(settings.isArabic, isTrue);

        await settings.toggleLocale();
        await tester.pumpAndSettle();
        expect(find.text('TOTAL NET BALANCE'), findsOneWidget);

        await settings.toggleTheme();
        await tester.pumpAndSettle();
        final updatedCtx = tester.element(find.text('TOTAL NET BALANCE'));
        expect(Theme.of(updatedCtx).brightness, Brightness.light);

        deps.dispose();
        authRepo.dispose();
      },
    );
  });
}
