import 'package:budget_ai/core/config/supabase_config.dart';
import 'package:budget_ai/core/di/app_dependencies.dart';
import 'package:budget_ai/core/routing/app_routes.dart';
import 'package:budget_ai/core/routing/auth_redirect_guard.dart';
import 'package:budget_ai/core/state/app_settings_controller.dart';
import 'package:budget_ai/features/auth/data/mock_auth_repository.dart';
import 'package:budget_ai/features/auth/domain/auth_failure.dart';
import 'package:budget_ai/features/auth/domain/auth_repository.dart';
import 'package:budget_ai/features/auth/presentation/auth_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FailingAuthRepository extends MockAuthRepository {
  _FailingAuthRepository() : super();

  @override
  Future<UserSession> signInWithEmail({
    required String email,
    required String password,
  }) async {
    throw const AuthFailure(
      code: AuthFailureCode.invalidCredentials,
      message: 'Invalid login credentials',
    );
  }
}

void main() {
  group('AppSettingsController', () {
    test('has Egypt-first defaults and notifies on toggle', () async {
      final controller = AppSettingsController();
      var notifications = 0;
      controller.addListener(() => notifications++);

      expect(controller.locale, const Locale('ar'));
      expect(controller.isArabic, isTrue);
      expect(controller.themeMode, ThemeMode.dark);
      expect(controller.isDarkMode, isTrue);
      expect(controller.onboardingCompleted, isFalse);
      expect(controller.dataSourceMode, DataSourceMode.localOnly);

      await controller.toggleLocale();
      expect(controller.locale, const Locale('en'));
      expect(controller.isArabic, isFalse);

      await controller.toggleTheme();
      expect(controller.themeMode, ThemeMode.light);
      expect(controller.isDarkMode, isFalse);

      await controller.markOnboardingCompleted();
      expect(controller.onboardingCompleted, isTrue);
      expect(notifications, 3);

      controller.dispose();
    });

    test(
      'persists and reloads locale, themeMode, and onboardingCompleted',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();

        final controller = AppSettingsController(prefs: prefs);
        await controller.setLocale(const Locale('en'));
        await controller.setThemeMode(ThemeMode.light);
        await controller.markOnboardingCompleted();
        controller.dispose();

        final reloaded = AppSettingsController(prefs: prefs)..loadFromStorage();
        expect(reloaded.locale, const Locale('en'));
        expect(reloaded.themeMode, ThemeMode.light);
        expect(reloaded.onboardingCompleted, isTrue);
        reloaded.dispose();
      },
    );
  });

  group('AuthController', () {
    test('tracks session lifecycle and notifies listeners', () async {
      final repo = MockAuthRepository();
      final controller = AuthController(repository: repo);
      var notifications = 0;
      controller.addListener(() => notifications++);

      expect(controller.isAuthenticated, isFalse);
      expect(controller.session, isNull);

      final signedIn = await controller.signIn(
        email: 'ziad@budgetai.eg',
        password: 'password123',
      );
      expect(signedIn, isTrue);
      expect(controller.isAuthenticated, isTrue);
      expect(controller.session?.email, 'ziad@budgetai.eg');

      final updated = await controller.updateDisplayName('Ziad Lead');
      expect(updated, isTrue);
      expect(controller.session?.displayName, 'Ziad Lead');

      await controller.signOut();
      expect(controller.isAuthenticated, isFalse);
      expect(controller.session, isNull);
      expect(notifications, greaterThanOrEqualTo(3));

      controller.dispose();
      repo.dispose();
    });

    test('captures AuthFailure cleanly without throwing', () async {
      final repo = _FailingAuthRepository();
      final controller = AuthController(repository: repo);

      final result = await controller.signIn(
        email: 'wrong@budgetai.eg',
        password: 'bad',
      );
      expect(result, isFalse);
      expect(controller.isAuthenticated, isFalse);
      expect(controller.failure?.code, AuthFailureCode.invalidCredentials);
      expect(controller.errorMessage, 'Invalid login credentials');

      controller.clearError();
      expect(controller.failure, isNull);

      controller.dispose();
      repo.dispose();
    });
  });

  group('AuthRedirectGuard', () {
    test('redirects unauthenticated users away from protected routes', () {
      const protectedRoutes = [
        AppRoutes.accounts,
        AppRoutes.transactions,
        AppRoutes.budgets,
        AppRoutes.analytics,
        AppRoutes.settings,
        AppRoutes.aiChat,
        AppRoutes.accountsList,
        '${AppRoutes.addTransaction}?mode=new',
      ];

      for (final route in protectedRoutes) {
        expect(
          AuthRedirectGuard.evaluate(
            isAuthenticated: false,
            matchedLocation: route,
          ),
          AppRoutes.login,
          reason: '$route should redirect unauthenticated users to login',
        );
      }
    });

    test('allows public routes when unauthenticated', () {
      for (final route in AuthRedirectGuard.publicRoutes) {
        expect(
          AuthRedirectGuard.evaluate(
            isAuthenticated: false,
            matchedLocation: route,
          ),
          isNull,
          reason: '$route should remain accessible when signed out',
        );
      }
    });

    test('allows protected routes when authenticated and optionally redirects auth screens', () {
      expect(
        AuthRedirectGuard.evaluate(
          isAuthenticated: true,
          matchedLocation: AppRoutes.accounts,
        ),
        isNull,
      );
      expect(
        AuthRedirectGuard.evaluate(
          isAuthenticated: true,
          matchedLocation: AppRoutes.login,
          redirectAuthenticatedFromAuth: false,
        ),
        isNull,
      );
      expect(
        AuthRedirectGuard.evaluate(
          isAuthenticated: true,
          matchedLocation: AppRoutes.login,
          redirectAuthenticatedFromAuth: true,
        ),
        AppRoutes.accounts,
      );
      expect(
        AuthRedirectGuard.evaluate(
          isAuthenticated: true,
          matchedLocation: AppRoutes.register,
          redirectAuthenticatedFromAuth: true,
        ),
        AppRoutes.accounts,
      );
    });
  });

  group('AppDependencies', () {
    test('defaults and forTesting wire local fallback cleanly', () {
      final deps = AppDependencies.defaults();
      expect(deps.dataSourceMode, DataSourceMode.localOnly);
      expect(deps.authController.isAuthenticated, isTrue);
      expect(deps.accountsRepository, isNotNull);
      expect(deps.transactionsRepository, isNotNull);
      expect(deps.budgetsRepository, isNotNull);
      expect(deps.aiClient, isNotNull);
      deps.dispose();
    });
  });
}
