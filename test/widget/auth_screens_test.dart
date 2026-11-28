import 'dart:async';

import 'package:budget_ai/core/routing/app_routes.dart';
import 'package:budget_ai/core/theme/app_theme.dart';
import 'package:budget_ai/features/auth/domain/auth_failure.dart';
import 'package:budget_ai/features/auth/domain/auth_repository.dart';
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
  Future<void> signOut() async {
    _session = null;
    _controller.add(null);
  }

  Future<void> dispose() => _controller.close();
}

Widget _buildRouterApp({
  required AuthRepository authRepository,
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
            LoginScreen(authRepository: authRepository),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) =>
            RegisterScreen(authRepository: authRepository),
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
  group('Auth Screens Widget Tests', () {
    late _FakeAuthRepository fakeRepo;

    setUp(() {
      fakeRepo = _FakeAuthRepository();
    });

    tearDown(() async {
      await fakeRepo.dispose();
    });

    testWidgets('LoginScreen validates input and signs in successfully', (
      tester,
    ) async {
      await tester.pumpWidget(
        _buildRouterApp(
          authRepository: fakeRepo,
          initialLocation: AppRoutes.login,
        ),
      );
      await tester.pumpAndSettle();

      // Submit empty form -> validation messages
      await tester.tap(find.byKey(const Key('login_submit_button')));
      await tester.pumpAndSettle();
      expect(find.text('Please enter your email address.'), findsOneWidget);
      expect(find.text('Please enter your password.'), findsOneWidget);

      // Enter valid credentials
      await tester.enterText(
        find.byKey(const Key('login_email_field')),
        'ahmed@budget.eg',
      );
      await tester.enterText(
        find.byKey(const Key('login_password_field')),
        'Secret123!',
      );
      await tester.tap(find.byKey(const Key('login_submit_button')));
      await tester.pumpAndSettle();

      expect(fakeRepo.lastSignInEmail, 'ahmed@budget.eg');
      expect(find.text('Accounts Home'), findsOneWidget);
    });

    testWidgets(
      'LoginScreen displays error banner and supports password reset',
      (tester) async {
        fakeRepo.signInError = const AuthFailure(
          code: AuthFailureCode.invalidCredentials,
          message: 'Invalid credentials',
        );

        await tester.pumpWidget(
          _buildRouterApp(
            authRepository: fakeRepo,
            initialLocation: AppRoutes.login,
            locale: const Locale('ar'),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('login_email_field')),
          'ahmed@budget.eg',
        );
        await tester.enterText(
          find.byKey(const Key('login_password_field')),
          'WrongPass1',
        );
        await tester.tap(find.byKey(const Key('login_submit_button')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('login_error_banner')), findsOneWidget);

        // Trigger forgot password dialog
        await tester.tap(find.byKey(const Key('login_forgot_password_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('reset_send_button')));
        await tester.pumpAndSettle();

        expect(fakeRepo.resetRequested, isTrue);
        expect(find.byKey(const Key('login_status_banner')), findsOneWidget);
      },
    );

    testWidgets('RegisterScreen handles OTP confirmation flow', (tester) async {
      fakeRepo.nextSignUpResult = const SignUpResult(
        session: null,
        requiresEmailConfirmation: true,
      );

      await tester.pumpWidget(
        _buildRouterApp(
          authRepository: fakeRepo,
          initialLocation: AppRoutes.register,
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('register_name_field')),
        'Mariam',
      );
      await tester.enterText(
        find.byKey(const Key('register_email_field')),
        'mariam@budget.eg',
      );
      await tester.enterText(
        find.byKey(const Key('register_password_field')),
        'Password123',
      );
      await tester.enterText(
        find.byKey(const Key('register_confirm_password_field')),
        'Password123',
      );

      await tester.tap(find.byKey(const Key('register_submit_button')));
      await tester.pumpAndSettle();

      // Should now be on OTP step
      expect(find.byKey(const Key('register_otp_field')), findsOneWidget);

      await tester.tap(find.byKey(const Key('register_resend_otp_button')));
      await tester.pumpAndSettle();
      expect(fakeRepo.resendRequested, isTrue);

      await tester.enterText(
        find.byKey(const Key('register_otp_field')),
        '654321',
      );
      await tester.tap(find.byKey(const Key('register_verify_otp_button')));
      await tester.pumpAndSettle();

      expect(fakeRepo.lastOtpCode, '654321');
      expect(find.text('Accounts Home'), findsOneWidget);
    });
  });
}
