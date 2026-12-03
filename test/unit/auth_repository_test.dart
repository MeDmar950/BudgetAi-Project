import 'dart:async';
import 'dart:io';

import 'package:budget_ai/features/auth/data/supabase_auth_repository.dart';
import 'package:budget_ai/features/auth/domain/auth_failure.dart';
import 'package:budget_ai/features/auth/domain/auth_repository.dart';
import 'package:budget_ai/features/auth/presentation/auth_controller.dart';
import 'package:budget_ai/features/auth/presentation/auth_validators.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeGoTrueClient implements GoTrueClient {
  final StreamController<AuthState> _controller =
      StreamController<AuthState>.broadcast();

  Session? _session;
  AuthResponse? nextSignInResponse;
  AuthResponse? nextSignUpResponse;
  AuthResponse? nextVerifyOtpResponse;
  Object? nextError;

  String? lastEmail;
  String? lastPassword;
  Map<String, dynamic>? lastData;
  String? lastOtpToken;
  OtpType? lastOtpType;
  bool signedOutCalled = false;
  bool resetPasswordCalled = false;
  bool resendCalled = false;

  void emitAuthState(AuthState state) => _controller.add(state);
  void emitAuthError(Object error) => _controller.addError(error);

  @override
  Session? get currentSession => _session;

  @override
  Stream<AuthState> get onAuthStateChange => _controller.stream;

  @override
  Future<AuthResponse> signInWithPassword({
    String? email,
    String? phone,
    required String password,
    String? captchaToken,
  }) async {
    lastEmail = email;
    lastPassword = password;
    if (nextError != null) throw nextError!;
    final response = nextSignInResponse!;
    _session = response.session;
    return response;
  }

  @override
  Future<AuthResponse> signUp({
    String? email,
    String? phone,
    required String password,
    String? emailRedirectTo,
    Map<String, dynamic>? data,
    String? captchaToken,
    OtpChannel channel = OtpChannel.sms,
  }) async {
    lastEmail = email;
    lastPassword = password;
    lastData = data;
    if (nextError != null) throw nextError!;
    final response = nextSignUpResponse!;
    _session = response.session;
    return response;
  }

  @override
  Future<AuthResponse> verifyOTP({
    String? email,
    String? phone,
    String? token,
    required OtpType type,
    String? redirectTo,
    String? captchaToken,
    String? tokenHash,
  }) async {
    lastEmail = email;
    lastOtpToken = token;
    lastOtpType = type;
    if (nextError != null) throw nextError!;
    final response = nextVerifyOtpResponse!;
    _session = response.session;
    return response;
  }

  @override
  Future<ResendResponse> resend({
    String? email,
    String? phone,
    required OtpType type,
    String? emailRedirectTo,
    String? captchaToken,
  }) async {
    lastEmail = email;
    lastOtpType = type;
    resendCalled = true;
    if (nextError != null) throw nextError!;
    return ResendResponse();
  }

  @override
  Future<void> resetPasswordForEmail(
    String email, {
    String? redirectTo,
    String? captchaToken,
  }) async {
    lastEmail = email;
    resetPasswordCalled = true;
    if (nextError != null) throw nextError!;
  }

  @override
  Future<void> signOut({SignOutScope scope = SignOutScope.local}) async {
    signedOutCalled = true;
    if (nextError != null) throw nextError!;
    _session = null;
  }

  Future<void> close() => _controller.close();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Session _makeSession({
  String userId = 'user-123',
  String email = 'ahmed@example.com',
  String? displayName = 'Ahmed',
  String? emailConfirmedAt = '2026-11-26T10:00:00Z',
}) {
  final user = User(
    id: userId,
    appMetadata: const {},
    userMetadata: displayName == null ? null : {'display_name': displayName},
    aud: 'authenticated',
    email: email,
    createdAt: '2026-11-26T09:00:00Z',
    emailConfirmedAt: emailConfirmedAt,
    lastSignInAt: '2026-11-26T10:05:00Z',
  );
  return Session(
    accessToken: 'test-access-token',
    tokenType: 'bearer',
    user: user,
  );
}

void main() {
  group('SupabaseAuthRepository', () {
    late _FakeGoTrueClient fakeClient;
    late SupabaseAuthRepository repository;

    setUp(() {
      fakeClient = _FakeGoTrueClient();
      repository = SupabaseAuthRepository(fakeClient);
    });

    tearDown(() async {
      await fakeClient.close();
    });

    test('currentSession returns null when unauthenticated', () {
      expect(repository.currentSession, isNull);
    });

    test('signInWithEmail trims email and maps UserSession', () async {
      final session = _makeSession();
      fakeClient.nextSignInResponse = AuthResponse(
        session: session,
        user: session.user,
      );

      final result = await repository.signInWithEmail(
        email: '  ahmed@example.com  ',
        password: 'password123',
      );

      expect(fakeClient.lastEmail, 'ahmed@example.com');
      expect(result.userId, 'user-123');
      expect(result.email, 'ahmed@example.com');
      expect(result.displayName, 'Ahmed');
      expect(result.emailConfirmed, isTrue);
      expect(repository.currentSession, result);
    });

    test('signInWithEmail maps AuthException and SocketException', () async {
      fakeClient.nextError = const AuthException(
        'Invalid login credentials',
        code: 'invalid_credentials',
      );

      await expectLater(
        () => repository.signInWithEmail(email: 'a@b.com', password: 'wrong'),
        throwsA(
          isA<AuthFailure>().having(
            (f) => f.code,
            'code',
            AuthFailureCode.invalidCredentials,
          ),
        ),
      );

      fakeClient.nextError = const SocketException('No internet');
      await expectLater(
        () => repository.signInWithEmail(
          email: 'a@b.com',
          password: 'password123',
        ),
        throwsA(
          isA<AuthFailure>().having(
            (f) => f.code,
            'code',
            AuthFailureCode.networkError,
          ),
        ),
      );
    });

    test('signUpWithEmail handles email confirmation required vs immediate session', () async {
      final pendingUser = User(
        id: 'user-pending',
        appMetadata: const {},
        userMetadata: const {'display_name': 'Nour'},
        aud: 'authenticated',
        email: 'nour@example.com',
        createdAt: '2026-11-26T09:00:00Z',
      );
      fakeClient.nextSignUpResponse = AuthResponse(
        session: null,
        user: pendingUser,
      );

      final pendingResult = await repository.signUpWithEmail(
        email: 'nour@example.com',
        password: 'password123',
        displayName: '  Nour  ',
      );

      expect(fakeClient.lastData, {'display_name': 'Nour'});
      expect(pendingResult.requiresEmailConfirmation, isTrue);
      expect(pendingResult.session, isNull);

      final confirmedSession = _makeSession(
        userId: 'user-confirmed',
        email: 'salma@example.com',
        displayName: 'Salma',
      );
      fakeClient.nextSignUpResponse = AuthResponse(
        session: confirmedSession,
        user: confirmedSession.user,
      );

      final confirmedResult = await repository.signUpWithEmail(
        email: 'salma@example.com',
        password: 'password123',
      );

      expect(confirmedResult.requiresEmailConfirmation, isFalse);
      expect(confirmedResult.session?.userId, 'user-confirmed');
    });

    test('verifyEmailOtp, resendSignUpConfirmation, resetPassword, and signOut work', () async {
      final session = _makeSession();
      fakeClient.nextVerifyOtpResponse = AuthResponse(
        session: session,
        user: session.user,
      );

      final verified = await repository.verifyEmailOtp(
        email: ' ahmed@example.com ',
        token: ' 123456 ',
      );
      expect(fakeClient.lastOtpType, OtpType.signup);
      expect(fakeClient.lastOtpToken, '123456');
      expect(verified.userId, 'user-123');

      await repository.resendSignUpConfirmation(email: 'ahmed@example.com');
      expect(fakeClient.resendCalled, isTrue);

      await repository.resetPasswordForEmail(email: 'ahmed@example.com');
      expect(fakeClient.resetPasswordCalled, isTrue);

      await repository.signOut();
      expect(fakeClient.signedOutCalled, isTrue);
      expect(repository.currentSession, isNull);
    });

    test(
      'watchAuthState maps sessions and absorbs stream errors safely',
      () async {
        final session = _makeSession();
        final emitted = <UserSession?>[];
        final sub = repository.watchAuthState().listen(emitted.add);

        fakeClient.emitAuthState(AuthState(AuthChangeEvent.signedIn, session));
        fakeClient.emitAuthError(const SocketException('Offline'));
        fakeClient.emitAuthState(
          const AuthState(AuthChangeEvent.signedOut, null),
        );

        await Future<void>.delayed(Duration.zero);
        await sub.cancel();

        expect(emitted.length, 3);
        expect(emitted[0]?.userId, 'user-123');
        expect(emitted[1], isNull);
        expect(emitted[2], isNull);
      },
    );
  });

  group('AuthController & AuthValidators', () {
    test(
      'AuthController without repository reports notConfigured cleanly',
      () async {
        final controller = AuthController(repository: null);
        expect(controller.isConfigured, isFalse);

        final ok = await controller.signIn(
          email: 'user@example.com',
          password: 'password123',
        );

        expect(ok, isFalse);
        expect(controller.failure?.code, AuthFailureCode.notConfigured);
        controller.dispose();
      },
    );

    test('AuthValidators validate email, password, confirm, and OTP', () {
      expect(AuthValidators.validateEmail('', isArabic: false), isNotNull);
      expect(
        AuthValidators.validateEmail('invalid-email', isArabic: true),
        isNotNull,
      );
      expect(
        AuthValidators.validateEmail('user@budget.eg', isArabic: false),
        isNull,
      );

      expect(
        AuthValidators.validatePassword('1234567', isArabic: false),
        isNotNull,
      );
      expect(
        AuthValidators.validatePassword('12345678', isArabic: true),
        isNull,
      );

      expect(
        AuthValidators.validateConfirmPassword(
          'different',
          '12345678',
          isArabic: false,
        ),
        isNotNull,
      );
      expect(
        AuthValidators.validateConfirmPassword(
          '12345678',
          '12345678',
          isArabic: false,
        ),
        isNull,
      );

      expect(AuthValidators.validateOtp('12345', isArabic: true), isNotNull);
      expect(AuthValidators.validateOtp('123456', isArabic: false), isNull);
    });
  });
}
