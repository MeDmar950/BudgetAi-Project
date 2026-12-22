import 'dart:async';

import 'package:budget_ai/core/routing/app_routes.dart';
import 'package:budget_ai/core/theme/app_theme.dart';
import 'package:budget_ai/features/auth/domain/auth_failure.dart';
import 'package:budget_ai/features/auth/domain/auth_repository.dart';
import 'package:budget_ai/features/auth/presentation/auth_controller.dart';
import 'package:budget_ai/features/auth/presentation/auth_validators.dart';
import 'package:budget_ai/features/auth/presentation/login_screen.dart';
import 'package:budget_ai/features/auth/presentation/register_screen.dart';
import 'package:budget_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _FakeAuthRepository implements AuthRepository {
  final _controller = StreamController<UserSession?>.broadcast();
  UserSession? _session;

  AuthFailure? signInError;
  bool nextGoogleResult = true;
  Object? googleError;
  SignUpResult nextSignUpResult = const SignUpResult(
    session: UserSession(userId: 'u1', email: 'test@budget.eg'),
    requiresEmailConfirmation: false,
  );
  bool resetRequested = false;
  bool resendRequested = false;
  String? lastSignInEmail;
  String? lastOtpCode;

  @override
  UserSession? get currentSession => _session;

  @override
  Stream<UserSession?> watchAuthState() => _controller.stream;

  @override
  Future<UserSession> signInWithEmail({
    required String email,
    required String password,
  }) async {
    lastSignInEmail = email;
    if (signInError != null) throw signInError!;
    _session = UserSession(userId: 'u1', email: email.trim());
    _controller.add(_session);
    return _session!;
  }

  @override
  Future<bool> signInWithGoogle() async {
    if (googleError != null) throw googleError!;
    return nextGoogleResult;
  }

  void emitSession(UserSession? session) {
    _session = session;
    _controller.add(session);
  }

  @override
  Future<SignUpResult> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    _session = nextSignUpResult.session;
    if (_session != null) {
      _controller.add(_session);
    }
    return nextSignUpResult;
  }

  @override
  Future<UserSession> verifyEmailOtp({
    required String email,
    required String token,
  }) async {
    lastOtpCode = token;
    _session = UserSession(
      userId: 'u1',
      email: email.trim(),
      emailConfirmed: true,
    );
    _controller.add(_session);
    return _session!;
  }

  @override
  Future<void> resendSignUpConfirmation({required String email}) async {
    resendRequested = true;
  }

  @override
  Future<void> resetPasswordForEmail({required String email}) async {
    resetRequested = true;
  }

  @override
  Future<UserSession> updateDisplayName(String displayName) async {
    _session = UserSession(
      userId: _session?.userId ?? 'u1',
      email: _session?.email ?? 'test@budget.eg',
      displayName: displayName.trim(),
      emailConfirmed: true,
    );
    _controller.add(_session);
    return _session!;
  }

  @override
  Future<void> signOut() async {
    _session = null;
    _controller.add(null);
  }

  Future<void> dispose() => _controller.close();
}

Widget _buildRouterApp({
  required AuthController authController,
  required String initialLocation,
  Locale locale = const Locale('en'),
}) {
  final router = GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: AppRoutes.accounts,
        builder: (context, state) =>
            const Scaffold(body: Center(child: Text('Accounts Home'))),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) =>
            LoginScreen(authController: authController),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) =>
            RegisterScreen(authController: authController),
      ),
    ],
  );

  return MaterialApp.router(
    theme: AppTheme.darkTheme,
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    routerConfig: router,
  );
}

void main() {
  group('AuthValidators', () {
    test('validates emails, passwords, confirm password, and OTP', () {
      expect(AuthValidators.validateEmail('', isArabic: false), isNotNull);
      expect(
        AuthValidators.validateEmail('bad-email', isArabic: false),
        isNotNull,
      );
      expect(
        AuthValidators.validateEmail('ahmed@budget.eg', isArabic: false),
        isNull,
      );
      expect(
        AuthValidators.validatePassword('123', isArabic: false),
        isNotNull,
      );
      expect(
        AuthValidators.validatePassword('Secret123!', isArabic: false),
        isNull,
      );
      expect(
        AuthValidators.validateConfirmPassword(
          'Different1!',
          'Secret123!',
          isArabic: false,
        ),
        isNotNull,
      );
      expect(AuthValidators.validateOtp('123456', isArabic: false), isNull);
    });
  });

  group('Auth Screens with AuthController', () {
    late _FakeAuthRepository fakeRepo;
    late AuthController authController;

    setUp(() {
      fakeRepo = _FakeAuthRepository();
      authController = AuthController(repository: fakeRepo);
    });

    tearDown(() async {
      authController.dispose();
      await fakeRepo.dispose();
    });

    testWidgets('LoginScreen signs in via AuthController and navigates home', (
      tester,
    ) async {
      await tester.pumpWidget(
        _buildRouterApp(
          authController: authController,
          initialLocation: AppRoutes.login,
        ),
      );
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'ahmed@budget.eg');
      await tester.enterText(fields.at(1), 'Secret123!');
      final submitButton = find.byKey(const Key('login_submit_button'));
      await tester.ensureVisible(submitButton);
      await tester.tap(submitButton);
      await tester.pumpAndSettle();

      expect(fakeRepo.lastSignInEmail, 'ahmed@budget.eg');
      expect(find.text('Accounts Home'), findsOneWidget);
    });

    testWidgets(
      'LoginScreen keeps user on screen and shows localized error on failure',
      (tester) async {
        fakeRepo.signInError = const AuthFailure(
          code: AuthFailureCode.invalidCredentials,
          message: 'raw secret should not show',
        );

        await tester.pumpWidget(
          _buildRouterApp(
            authController: authController,
            initialLocation: AppRoutes.login,
          ),
        );
        await tester.pumpAndSettle();

        final fields = find.byType(TextFormField);
        await tester.enterText(fields.at(0), 'ahmed@budget.eg');
        await tester.enterText(fields.at(1), 'WrongPass1');
        final submitButton = find.byKey(const Key('login_submit_button'));
        await tester.ensureVisible(submitButton);
        await tester.tap(submitButton);
        await tester.pumpAndSettle();

        expect(find.text('Accounts Home'), findsNothing);
        expect(find.byKey(const Key('auth_error_banner')), findsOneWidget);
        expect(
          find.text('Invalid email or password. Please try again.'),
          findsOneWidget,
        );
        expect(find.text('raw secret should not show'), findsNothing);
      },
    );

    testWidgets('Google sign-in button renders on both Login and Register', (
      tester,
    ) async {
      await tester.pumpWidget(
        _buildRouterApp(
          authController: authController,
          initialLocation: AppRoutes.login,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('google_sign_in_button')), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.byKey(const Key('google_sign_in_disabled')), findsNothing);

      await tester.pumpWidget(
        _buildRouterApp(
          authController: authController,
          initialLocation: AppRoutes.register,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('google_sign_in_button')), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
    });

    testWidgets(
      'RegisterScreen redirects to login when email confirmation is required',
      (tester) async {
        fakeRepo.nextSignUpResult = const SignUpResult(
          session: null,
          requiresEmailConfirmation: true,
        );

        await tester.pumpWidget(
          _buildRouterApp(
            authController: authController,
            initialLocation: AppRoutes.register,
          ),
        );
        await tester.pumpAndSettle();

        final fields = find.byType(TextFormField);
        await tester.enterText(fields.at(0), 'Ahmed');
        await tester.enterText(fields.at(1), 'new@budget.eg');
        await tester.enterText(fields.at(2), 'Secret123!');
        await tester.enterText(fields.at(3), 'Secret123!');

        final termsText = find.textContaining('I agree to the');
        await tester.ensureVisible(termsText);
        await tester.tap(termsText);
        await tester.pumpAndSettle();

        final submitButton = find.byKey(const Key('register_submit_button'));
        await tester.ensureVisible(submitButton);
        await tester.tap(submitButton);
        await tester.pumpAndSettle();

        expect(authController.isAuthenticated, isFalse);
        expect(find.byKey(const Key('login_submit_button')), findsOneWidget);
        expect(
          find.text(
            'Account created! Please check your email to confirm your account before signing in.',
          ),
          findsOneWidget,
        );
      },
    );
  });
}
