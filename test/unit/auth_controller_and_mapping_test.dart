import 'dart:async';

import 'package:budget_ai/core/routing/app_router.dart';
import 'package:budget_ai/core/routing/app_routes.dart';
import 'package:budget_ai/features/auth/data/supabase_auth_repository.dart';
import 'package:budget_ai/features/auth/data/unconfigured_auth_repository.dart';
import 'package:budget_ai/features/auth/domain/auth_failure.dart';
import 'package:budget_ai/features/auth/domain/auth_repository.dart';
import 'package:budget_ai/features/auth/presentation/auth_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeAuthRepository implements AuthRepository {
  final _controller = StreamController<UserSession?>.broadcast();
  UserSession? _session;
  Object? nextError;
  SignUpResult? nextSignUpResult;

  @override
  UserSession? get currentSession => _session;

  @override
  Stream<UserSession?> watchAuthState() => _controller.stream;

  void emitSession(UserSession? session) {
    _session = session;
    _controller.add(session);
  }

  void emitError(Object error) => _controller.addError(error);

  @override
  Future<UserSession> signInWithEmail({
    required String email,
    required String password,
  }) async {
    if (nextError != null) throw nextError!;
    _session = UserSession(
      userId: 'u-1',
      email: email.trim(),
      displayName: 'Sara',
      emailConfirmed: true,
    );
    _controller.add(_session);
    return _session!;
  }

  @override
  Future<bool> signInWithGoogle() async {
    if (nextError != null) throw nextError!;
    return true;
  }

  @override
  Future<SignUpResult> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    if (nextError != null) throw nextError!;
    final result =
        nextSignUpResult ??
        SignUpResult(
          session: UserSession(
            userId: 'u-1',
            email: email.trim(),
            displayName: displayName,
            emailConfirmed: true,
          ),
          requiresEmailConfirmation: false,
        );
    _session = result.session;
    if (_session != null) _controller.add(_session);
    return result;
  }

  @override
  Future<UserSession> verifyEmailOtp({
    required String email,
    required String token,
  }) async {
    if (nextError != null) throw nextError!;
    _session = UserSession(
      userId: 'u-1',
      email: email.trim(),
      emailConfirmed: true,
    );
    _controller.add(_session);
    return _session!;
  }

  @override
  Future<void> resendSignUpConfirmation({required String email}) async {
    if (nextError != null) throw nextError!;
  }

  @override
  Future<void> resetPasswordForEmail({required String email}) async {
    if (nextError != null) throw nextError!;
  }

  @override
  Future<UserSession> updateDisplayName(String displayName) async {
    if (nextError != null) throw nextError!;
    _session = UserSession(
      userId: _session?.userId ?? 'u-1',
      email: _session?.email ?? 'sara@budgetai.eg',
      displayName: displayName.trim(),
      emailConfirmed: true,
    );
    _controller.add(_session);
    return _session!;
  }

  @override
  Future<void> signOut() async {
    if (nextError != null) throw nextError!;
    _session = null;
    _controller.add(null);
  }

  Future<void> dispose() => _controller.close();
}

void main() {
  group('SupabaseAuthRepository error mapping', () {
    test('maps AuthException codes without leaking raw provider messages', () {
      const rawSecret = 'raw-provider-internal-detail-xyz';

      final cases = <(AuthException, AuthFailureCode, bool)>[
        (
          const AuthException(rawSecret, code: 'invalid_credentials'),
          AuthFailureCode.invalidCredentials,
          false,
        ),
        (
          const AuthException(rawSecret, code: 'email_not_confirmed'),
          AuthFailureCode.emailNotConfirmed,
          false,
        ),
        (
          const AuthException(rawSecret, code: 'user_already_exists'),
          AuthFailureCode.emailAlreadyInUse,
          false,
        ),
        (
          const AuthException(rawSecret, code: 'weak_password'),
          AuthFailureCode.weakPassword,
          false,
        ),
        (
          const AuthException(rawSecret, code: 'email_address_invalid'),
          AuthFailureCode.invalidEmail,
          false,
        ),
        (
          const AuthException(rawSecret, code: 'otp_expired'),
          AuthFailureCode.invalidOtp,
          true,
        ),
        (
          const AuthException(rawSecret, statusCode: '429'),
          AuthFailureCode.rateLimited,
          false,
        ),
        (
          AuthRetryableFetchException(message: rawSecret),
          AuthFailureCode.networkError,
          false,
        ),
        (
          const AuthException(rawSecret, code: 'something_weird'),
          AuthFailureCode.unknown,
          false,
        ),
      ];

      for (final (exception, expectedCode, isOtp) in cases) {
        final mapped = SupabaseAuthRepository.mapAuthException(
          exception,
          isOtp: isOtp,
        );
        expect(mapped.code, expectedCode);
        expect(mapped.message.contains(rawSecret), isFalse);
      }
    });

    test('maps TimeoutException to networkError and unknown safely', () {
      final timeoutFailure = SupabaseAuthRepository.mapGenericError(
        TimeoutException('timed out'),
      );
      expect(timeoutFailure.code, AuthFailureCode.networkError);

      final unknownFailure = SupabaseAuthRepository.mapGenericError(
        StateError('internal stack secret'),
      );
      expect(unknownFailure.code, AuthFailureCode.unknown);
      expect(unknownFailure.message.contains('secret'), isFalse);
    });
  });

  group('UnconfiguredAuthRepository', () {
    test('fails closed with notConfigured', () async {
      const repo = UnconfiguredAuthRepository();
      expect(repo.currentSession, isNull);
      await expectLater(
        () => repo.signInWithEmail(email: 'a@b.eg', password: 'secret'),
        throwsA(
          isA<AuthFailure>().having(
            (e) => e.code,
            'code',
            AuthFailureCode.notConfigured,
          ),
        ),
      );
    });
  });

  group('AuthController', () {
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

    test('tracks loading, success, and failure states on signIn', () async {
      final loadingStates = <bool>[];
      controller.addListener(() => loadingStates.add(controller.isLoading));

      fakeRepo.nextError = const AuthFailure(
        code: AuthFailureCode.invalidCredentials,
        message: 'Invalid email or password.',
      );
      final failed = await controller.signIn(
        email: 'user@budgetai.eg',
        password: 'wrong',
      );
      expect(failed, isFalse);
      expect(controller.isAuthenticated, isFalse);
      expect(controller.isLoading, isFalse);
      expect(controller.failureCode, AuthFailureCode.invalidCredentials);

      fakeRepo.nextError = null;
      final succeeded = await controller.signIn(
        email: 'user@budgetai.eg',
        password: 'correct',
      );
      expect(succeeded, isTrue);
      expect(controller.isAuthenticated, isTrue);
      expect(controller.isLoading, isFalse);
      expect(controller.failure, isNull);
      expect(loadingStates, containsAllInOrder([true, false, true, false]));
    });

    test('handles email confirmation on signUp without signing in', () async {
      fakeRepo.nextSignUpResult = const SignUpResult(
        session: null,
        requiresEmailConfirmation: true,
      );

      final result = await controller.signUp(
        email: 'new@budgetai.eg',
        password: 'Password123',
        displayName: 'New User',
      );

      expect(result?.requiresEmailConfirmation, isTrue);
      expect(controller.isAuthenticated, isFalse);
      expect(controller.pendingConfirmationEmail, 'new@budgetai.eg');
    });

    test('catches unexpected errors so spinner never hangs', () async {
      fakeRepo.nextError = Exception('boom');
      final ok = await controller.signIn(
        email: 'user@budgetai.eg',
        password: 'secret',
      );
      expect(ok, isFalse);
      expect(controller.isLoading, isFalse);
      expect(controller.failureCode, AuthFailureCode.unknown);
    });

    test('updates display name and signs out', () async {
      await controller.signIn(email: 'user@budgetai.eg', password: 'secret');
      final updated = await controller.updateDisplayName('Mona Ali');
      expect(updated, isTrue);
      expect(controller.session?.displayName, 'Mona Ali');

      final signedOut = await controller.signOut();
      expect(signedOut, isTrue);
      expect(controller.isAuthenticated, isFalse);
    });

    test(
      'retains current session when watchAuthState emits an error',
      () async {
        fakeRepo.emitSession(
          const UserSession(userId: 'u-1', email: 'offline@budgetai.eg'),
        );
        await Future<void>.delayed(Duration.zero);
        expect(controller.isAuthenticated, isTrue);

        fakeRepo.emitError(TimeoutException('offline'));
        await Future<void>.delayed(Duration.zero);
        expect(controller.isAuthenticated, isTrue);
        expect(controller.session?.email, 'offline@budgetai.eg');
      },
    );

    test(
      'exposes notConfigured immediately when isConfigured is false',
      () async {
        final unconfiguredController = AuthController(
          repository: const UnconfiguredAuthRepository(),
          isConfigured: false,
        );
        addTearDown(unconfiguredController.dispose);

        expect(unconfiguredController.isConfigured, isFalse);
        expect(
          unconfiguredController.failureCode,
          AuthFailureCode.notConfigured,
        );
        final ok = await unconfiguredController.signIn(
          email: 'a@b.eg',
          password: 'secret',
        );
        expect(ok, isFalse);
        expect(
          unconfiguredController.failureCode,
          AuthFailureCode.notConfigured,
        );
      },
    );
  });

  group('resolveAuthRedirect', () {
    test('redirects signed-out users away from protected routes', () {
      expect(
        resolveAuthRedirect(
          isAuthenticated: false,
          location: AppRoutes.accounts,
        ),
        AppRoutes.login,
      );
      expect(
        resolveAuthRedirect(
          isAuthenticated: false,
          location: AppRoutes.settings,
        ),
        AppRoutes.login,
      );
      expect(
        resolveAuthRedirect(
          isAuthenticated: false,
          location: AppRoutes.transactions,
        ),
        AppRoutes.login,
      );
    });

    test('allows signed-out users on splash and public auth routes', () {
      for (final route in [
        AppRoutes.splash,
        AppRoutes.onboarding,
        AppRoutes.login,
        AppRoutes.register,
        AppRoutes.forgotPassword,
      ]) {
        expect(
          resolveAuthRedirect(isAuthenticated: false, location: route),
          isNull,
        );
      }
    });

    test('redirects signed-in users away from onboarding, login, register', () {
      for (final route in [
        AppRoutes.onboarding,
        AppRoutes.login,
        AppRoutes.register,
      ]) {
        expect(
          resolveAuthRedirect(isAuthenticated: true, location: route),
          AppRoutes.accounts,
        );
      }
      expect(
        resolveAuthRedirect(isAuthenticated: true, location: AppRoutes.splash),
        isNull,
      );
      expect(
        resolveAuthRedirect(
          isAuthenticated: true,
          location: AppRoutes.settings,
        ),
        isNull,
      );
    });
  });
}
