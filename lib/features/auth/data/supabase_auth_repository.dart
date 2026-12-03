import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/auth_failure.dart';
import '../domain/auth_repository.dart';
import 'supabase_config.dart';

/// Supabase-backed implementation of [AuthRepository].
final class SupabaseAuthRepository implements AuthRepository {
  final GoTrueClient _auth;

  SupabaseAuthRepository(this._auth);

  /// Creates a repository backed by the initialized global [Supabase] client.
  ///
  /// Throws [AuthFailure] with [AuthFailureCode.notConfigured] if Supabase has
  /// not been initialized yet.
  factory SupabaseAuthRepository.fromSupabase() {
    final repo = tryFromSupabase();
    if (repo == null) {
      throw const AuthFailure(
        code: AuthFailureCode.notConfigured,
        message: 'Supabase is not initialized. Provide SUPABASE_URL and SUPABASE_ANON_KEY.',
      );
    }
    return repo;
  }

  /// Returns a [SupabaseAuthRepository] if [SupabaseConfig.isInitialized] is
  /// true, or `null` otherwise.
  static SupabaseAuthRepository? tryFromSupabase() {
    if (!SupabaseConfig.isInitialized) {
      return null;
    }
    return SupabaseAuthRepository(Supabase.instance.client.auth);
  }

  @override
  UserSession? get currentSession {
    final session = _auth.currentSession;
    if (session == null) return null;
    return _mapUserToSession(session.user);
  }

  @override
  Stream<UserSession?> watchAuthState() {
    return _auth.onAuthStateChange.transform(
      StreamTransformer<AuthState, UserSession?>.fromHandlers(
        handleData: (authState, sink) {
          final user = authState.session?.user;
          sink.add(user == null ? null : _mapUserToSession(user));
        },
        handleError: (error, stackTrace, sink) {
          // Absorb transient offline refresh errors on the auth stream rather
          // than crashing the app with an unhandled zone exception.
          sink.add(currentSession);
        },
      ),
    );
  }

  @override
  Future<UserSession> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final user = response.user ?? response.session?.user;
      if (user == null || response.session == null) {
        throw const AuthFailure(
          code: AuthFailureCode.invalidCredentials,
          message: 'Sign in did not return an active session.',
        );
      }
      return _mapUserToSession(user);
    } on AuthFailure {
      rethrow;
    } on AuthException catch (e) {
      throw _mapAuthException(e);
    } on SocketException {
      throw const AuthFailure(
        code: AuthFailureCode.networkError,
        message: 'Network unavailable. Please check your connection.',
      );
    } catch (e) {
      throw AuthFailure(
        code: AuthFailureCode.unknown,
        message: 'Unable to sign in: $e',
      );
    }
  }

  @override
  Future<SignUpResult> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final trimmedName = displayName?.trim();
    try {
      final response = await _auth.signUp(
        email: email.trim(),
        password: password,
        emailRedirectTo: SupabaseConfig.redirectUrl,
        data: (trimmedName != null && trimmedName.isNotEmpty)
            ? {'display_name': trimmedName}
            : null,
      );

      final session = response.session;
      final user = response.user ?? session?.user;
      if (user == null) {
        throw const AuthFailure(
          code: AuthFailureCode.unknown,
          message: 'Registration did not return user details.',
        );
      }

      if (session == null) {
        return const SignUpResult(
          session: null,
          requiresEmailConfirmation: true,
        );
      }

      return SignUpResult(
        session: _mapUserToSession(user),
        requiresEmailConfirmation: false,
      );
    } on AuthFailure {
      rethrow;
    } on AuthException catch (e) {
      throw _mapAuthException(e);
    } on SocketException {
      throw const AuthFailure(
        code: AuthFailureCode.networkError,
        message: 'Network unavailable. Please check your connection.',
      );
    } catch (e) {
      throw AuthFailure(
        code: AuthFailureCode.unknown,
        message: 'Unable to create account: $e',
      );
    }
  }

  @override
  Future<UserSession> verifyEmailOtp({
    required String email,
    required String token,
  }) async {
    try {
      final response = await _auth.verifyOTP(
        email: email.trim(),
        token: token.trim(),
        type: OtpType.signup,
      );
      final user = response.user ?? response.session?.user;
      if (user == null || response.session == null) {
        throw const AuthFailure(
          code: AuthFailureCode.invalidOtp,
          message: 'Invalid or expired verification code.',
        );
      }
      return _mapUserToSession(user);
    } on AuthFailure {
      rethrow;
    } on AuthException catch (e) {
      throw _mapAuthException(e, isOtp: true);
    } on SocketException {
      throw const AuthFailure(
        code: AuthFailureCode.networkError,
        message: 'Network unavailable. Please check your connection.',
      );
    } catch (e) {
      throw AuthFailure(
        code: AuthFailureCode.unknown,
        message: 'Unable to verify code: $e',
      );
    }
  }

  @override
  Future<void> resendSignUpConfirmation({required String email}) async {
    try {
      await _auth.resend(
        email: email.trim(),
        type: OtpType.signup,
        emailRedirectTo: SupabaseConfig.redirectUrl,
      );
    } on AuthException catch (e) {
      throw _mapAuthException(e);
    } on SocketException {
      throw const AuthFailure(
        code: AuthFailureCode.networkError,
        message: 'Network unavailable. Please check your connection.',
      );
    } catch (e) {
      throw AuthFailure(
        code: AuthFailureCode.unknown,
        message: 'Unable to resend confirmation: $e',
      );
    }
  }

  @override
  Future<void> resetPasswordForEmail({required String email}) async {
    try {
      await _auth.resetPasswordForEmail(
        email.trim(),
        redirectTo: SupabaseConfig.redirectUrl,
      );
    } on AuthException catch (e) {
      throw _mapAuthException(e);
    } on SocketException {
      throw const AuthFailure(
        code: AuthFailureCode.networkError,
        message: 'Network unavailable. Please check your connection.',
      );
    } catch (e) {
      throw AuthFailure(
        code: AuthFailureCode.unknown,
        message: 'Unable to send password reset email: $e',
      );
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } on AuthException catch (e) {
      throw _mapAuthException(e);
    } on SocketException {
      throw const AuthFailure(
        code: AuthFailureCode.networkError,
        message: 'Network unavailable. Please check your connection.',
      );
    } catch (e) {
      throw AuthFailure(
        code: AuthFailureCode.unknown,
        message: 'Unable to sign out: $e',
      );
    }
  }

  UserSession _mapUserToSession(User user) {
    final metadata = user.userMetadata;
    final rawName = metadata?['display_name'] ?? metadata?['full_name'];
    final displayName = rawName is String && rawName.trim().isNotEmpty
        ? rawName.trim()
        : null;

    final lastSignIn = user.lastSignInAt != null
        ? DateTime.tryParse(user.lastSignInAt!)
        : null;

    return UserSession(
      userId: user.id,
      email: user.email ?? '',
      displayName: displayName,
      lastSignInAt: lastSignIn,
      emailConfirmed: user.emailConfirmedAt != null,
    );
  }

  AuthFailure _mapAuthException(AuthException error, {bool isOtp = false}) {
    final msg = error.message;
    final lower = msg.toLowerCase();
    final code = error.code?.toLowerCase() ?? '';

    if (isOtp ||
        code.contains('otp') ||
        lower.contains('otp') ||
        lower.contains('token has expired') ||
        lower.contains('invalid token')) {
      return AuthFailure(code: AuthFailureCode.invalidOtp, message: msg);
    }
    if (code == 'invalid_credentials' ||
        lower.contains('invalid login credentials') ||
        lower.contains('invalid email or password')) {
      return AuthFailure(
        code: AuthFailureCode.invalidCredentials,
        message: msg,
      );
    }
    if (code == 'email_not_confirmed' ||
        lower.contains('email not confirmed')) {
      return AuthFailure(code: AuthFailureCode.emailNotConfirmed, message: msg);
    }
    if (code == 'user_already_exists' ||
        code == 'email_exists' ||
        lower.contains('already registered') ||
        lower.contains('already exists')) {
      return AuthFailure(code: AuthFailureCode.emailAlreadyInUse, message: msg);
    }
    if (code == 'weak_password' || lower.contains('password should be')) {
      return AuthFailure(code: AuthFailureCode.weakPassword, message: msg);
    }
    if (code == 'validation_failed' ||
        lower.contains('unable to validate email')) {
      return AuthFailure(code: AuthFailureCode.invalidEmail, message: msg);
    }
    if (error.statusCode == '429' ||
        code == 'over_request_rate_limit' ||
        lower.contains('rate limit')) {
      return AuthFailure(code: AuthFailureCode.rateLimited, message: msg);
    }
    return AuthFailure(code: AuthFailureCode.unknown, message: msg);
  }
}
