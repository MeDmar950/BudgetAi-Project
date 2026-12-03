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
  group('AuthController & AuthValidators', () {
    late _FakeAuthRepository fakeRepo;
    late AuthController controller;

    setUp(() {
      fakeRepo = _FakeAuthRepository();
      controller = AuthController(repository: fakeRepo);
    });

    tearDown(() async {
      controller.dispose();
      await fakeRepo.dispose();
    });

    test('validates emails and passwords', () {
      expect(AuthValidators.validateEmail('', isArabic: false), isNotNull);
      expect(
        AuthValidators.validateEmail('bad-email', isArabic: false),
        isNotNull,
      );
      expect(
        AuthValidators.validateEmail('ahmed@budget.eg', isArabic: false),
        isNull,
      );
      expect(AuthValidators.validatePassword('123', isArabic: false), isNotNull);
      expect(
        AuthValidators.validatePassword('Secret123!', isArabic: false),
        isNull,
      );
    });

    test('signs in, verifies OTP, and requests password reset', () async {
      final ok = await controller.signIn(
        email: 'ahmed@budget.eg',
        password: 'Secret123!',
      );
      expect(ok, isTrue);
      expect(fakeRepo.lastSignInEmail, 'ahmed@budget.eg');

      await controller.verifyEmailOtp(
        email: 'ahmed@budget.eg',
        token: '123456',
      );
      expect(fakeRepo.lastOtpCode, '123456');

      await controller.resetPassword(email: 'ahmed@budget.eg');
      expect(fakeRepo.resetRequested, isTrue);
    });
  });

  group('Auth Screens with AuthRepository interface', () {
    late _FakeAuthRepository fakeRepo;

    setUp(() {
      fakeRepo = _FakeAuthRepository();
    });

    tearDown(() async {
      await fakeRepo.dispose();
    });

    testWidgets('LoginScreen signs in via AuthRepository and navigates home', (
      tester,
    ) async {
      await tester.pumpWidget(
        _buildRouterApp(
          authRepository: fakeRepo,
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

    testWidgets('RegisterScreen renders cleanly with AuthRepository', (
      tester,
    ) async {
      await tester.pumpWidget(
        _buildRouterApp(
          authRepository: fakeRepo,
          initialLocation: AppRoutes.register,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(TextFormField), findsNWidgets(4));
    });
  });
}
