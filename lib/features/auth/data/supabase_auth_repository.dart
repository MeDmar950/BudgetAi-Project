import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/auth_failure.dart';
import '../domain/auth_repository.dart';
import 'supabase_config.dart';

/// Supabase-backed implementation of [AuthRepository].
///
/// Built on `feat/phase3-supabase-backup` with safe generic error messages,
/// web-compatible network error handling, expired-session refresh recovery,
/// and [updateDisplayName] persisted in Supabase user metadata.
final class SupabaseAuthRepository implements AuthRepository {
  final GoTrueClient _auth;

  SupabaseAuthRepository(this._auth);

  /// Creates a repository backed by the initialized global [Supabase] client.
  ///
  /// Throws [AuthFailure] with [AuthFailureCode.notConfigured] if Supabase has
  /// not been initialized.
  factory SupabaseAuthRepository.fromSupabase() {
    final repo = tryFromSupabase();
    if (repo == null) {
      throw _failureForCode(AuthFailureCode.notConfigured);
    }
    return repo;
  }

  /// Returns a [SupabaseAuthRepository] if [SupabaseConfig.isInitialized] is
  /// true, or `null` otherwise.
  static SupabaseAuthRepository? tryFromSupabase() {
    if (!SupabaseConfig.isInitialized) return null;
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
          // Offline or transient refresh errors must not sign the user out or
          // crash the app with an unhandled stream exception.
          sink.add(currentSession);
        },
      ),
    );
  }

  /// Ensures a persisted session is still valid on startup.
  ///
  /// - If there is no stored session, returns `null`.
  /// - If the stored session is still valid, returns it immediately.
  /// - If the stored session is expired, attempts a refresh:
  ///   - Refresh success returns the updated session.
  ///   - Invalid/expired refresh token signs out cleanly and returns `null`.
  ///   - Network/offline errors preserve the cached session without signing out.
  Future<UserSession?> restoreSession() async {
    final session = _auth.currentSession;
    if (session == null) return null;
    if (!session.isExpired) return _mapUserToSession(session.user);

    try {
      final response = await _auth.refreshSession();
      final refreshed = response.session;
      if (refreshed == null) {
        await _auth.signOut(scope: SignOutScope.local);
        return null;
      }
      return _mapUserToSession(refreshed.user);
    } on AuthRetryableFetchException {
      return _mapUserToSession(session.user);
    } on TimeoutException {
      return _mapUserToSession(session.user);
    } on AuthException {
      try {
        await _auth.signOut(scope: SignOutScope.local);
      } catch (_) {
        // Ignore local cleanup error while returning signed-out state.
      }
      return null;
    } catch (error) {
      if (_isNetworkException(error)) {
        return _mapUserToSession(session.user);
      }
      return _mapUserToSession(session.user);
    }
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
        throw _failureForCode(AuthFailureCode.invalidCredentials);
      }
      return _mapUserToSession(user);
    } on AuthFailure {
      rethrow;
    } on AuthException catch (e) {
      throw mapAuthException(e);
    } catch (e) {
      throw mapGenericError(e);
    }
  }

  @override
  Future<bool> signInWithGoogle() async {
    try {
      var launched = await _auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: SupabaseConfig.oauthRedirectUrl,
        authScreenLaunchMode: kIsWeb
            ? LaunchMode.platformDefault
            : LaunchMode.externalApplication,
      );
      if (!launched && !kIsWeb) {
        launched = await _auth.signInWithOAuth(
          OAuthProvider.google,
          redirectTo: SupabaseConfig.oauthRedirectUrl,
          authScreenLaunchMode: LaunchMode.inAppBrowserView,
        );
      }
      return launched;
    } on AuthFailure {
      rethrow;
    } on AuthException catch (e) {
      final mapped = mapAuthException(e);
      if (mapped.code == AuthFailureCode.networkError ||
          mapped.code == AuthFailureCode.rateLimited ||
          mapped.code == AuthFailureCode.oauthCancelled) {
        throw mapped;
      }
      throw _failureForCode(AuthFailureCode.providerError);
    } catch (e) {
      final mapped = mapGenericError(e);
      if (mapped.code == AuthFailureCode.networkError) {
        throw mapped;
      }
      throw _failureForCode(AuthFailureCode.providerError);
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
        data: (trimmedName != null && trimmedName.isNotEmpty)
            ? {'display_name': trimmedName}
            : null,
      );

      final session = response.session;
      final user = response.user ?? session?.user;
      if (user == null) {
        throw _failureForCode(AuthFailureCode.unknown);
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
      throw mapAuthException(e);
    } catch (e) {
      throw mapGenericError(e);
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
        throw _failureForCode(AuthFailureCode.invalidOtp);
      }
      return _mapUserToSession(user);
    } on AuthFailure {
      rethrow;
    } on AuthException catch (e) {
      throw mapAuthException(e, isOtp: true);
    } catch (e) {
      throw mapGenericError(e);
    }
  }

  @override
  Future<void> resendSignUpConfirmation({required String email}) async {
    try {
      await _auth.resend(email: email.trim(), type: OtpType.signup);
    } on AuthException catch (e) {
      throw mapAuthException(e);
    } catch (e) {
      throw mapGenericError(e);
    }
  }

  @override
  Future<void> resetPasswordForEmail({required String email}) async {
    try {
      await _auth.resetPasswordForEmail(email.trim());
    } on AuthException catch (e) {
      throw mapAuthException(e);
    } catch (e) {
      throw mapGenericError(e);
    }
  }

  @override
  Future<UserSession> updateDisplayName(String displayName) async {
    final trimmed = displayName.trim();
    try {
      final response = await _auth.updateUser(
        UserAttributes(data: {'display_name': trimmed}),
      );
      final user = response.user;
      if (user == null) {
        throw _failureForCode(AuthFailureCode.unknown);
      }
      return _mapUserToSession(user);
    } on AuthFailure {
      rethrow;
    } on AuthException catch (e) {
      throw mapAuthException(e);
    } catch (e) {
      throw mapGenericError(e);
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } on AuthException catch (e) {
      throw mapAuthException(e);
    } catch (e) {
      throw mapGenericError(e);
    }
  }

  /// Maps a Supabase [AuthException] to a domain [AuthFailure] without exposing
  /// raw provider error messages.
  static AuthFailure mapAuthException(
    AuthException error, {
    bool isOtp = false,
  }) {
    if (error is AuthRetryableFetchException) {
      return _failureForCode(AuthFailureCode.networkError);
    }

    final lower = error.message.toLowerCase();
    final code = error.code?.toLowerCase() ?? '';

    if (isOtp ||
        code.contains('otp') ||
        lower.contains('otp') ||
        lower.contains('token has expired') ||
        lower.contains('invalid token')) {
      return _failureForCode(AuthFailureCode.invalidOtp);
    }
    if (code == 'invalid_credentials' ||
        lower.contains('invalid login credentials') ||
        lower.contains('invalid email or password')) {
      return _failureForCode(AuthFailureCode.invalidCredentials);
    }
    if (code == 'email_not_confirmed' ||
        lower.contains('email not confirmed')) {
      return _failureForCode(AuthFailureCode.emailNotConfirmed);
    }
    if (code == 'user_already_exists' ||
        code == 'email_exists' ||
        lower.contains('already registered') ||
        lower.contains('already exists')) {
      return _failureForCode(AuthFailureCode.emailAlreadyInUse);
    }
    if (code == 'weak_password' || lower.contains('password should be')) {
      return _failureForCode(AuthFailureCode.weakPassword);
    }
    if (code == 'email_address_invalid' ||
        code == 'validation_failed' ||
        lower.contains('unable to validate email')) {
      return _failureForCode(AuthFailureCode.invalidEmail);
    }
    if (error.statusCode == '429' ||
        code == 'over_request_rate_limit' ||
        code == 'over_email_send_rate_limit' ||
        lower.contains('rate limit')) {
      return _failureForCode(AuthFailureCode.rateLimited);
    }
    if (code == 'access_denied' ||
        lower.contains('user cancelled') ||
        lower.contains('user canceled') ||
        lower.contains('cancelled by user') ||
        lower.contains('canceled by user')) {
      return _failureForCode(AuthFailureCode.oauthCancelled);
    }
    if (code.startsWith('oauth_') ||
        code == 'provider_disabled' ||
        code == 'bad_oauth_state' ||
        code == 'bad_oauth_callback' ||
        lower.contains('oauth')) {
      return _failureForCode(AuthFailureCode.providerError);
    }
    return _failureForCode(AuthFailureCode.unknown);
  }

  /// Maps non-[AuthException] errors (network, timeout, unexpected) to a safe
  /// domain [AuthFailure].
  static AuthFailure mapGenericError(Object error) {
    if (_isNetworkException(error)) {
      return _failureForCode(AuthFailureCode.networkError);
    }
    return _failureForCode(AuthFailureCode.unknown);
  }

  static bool _isNetworkException(Object error) {
    if (error is TimeoutException || error is AuthRetryableFetchException) {
      return true;
    }
    final typeName = error.runtimeType.toString().toLowerCase();
    return typeName.contains('socketexception') ||
        typeName.contains('clientexception') ||
        typeName.contains('handshakeexception');
  }

  static AuthFailure _failureForCode(AuthFailureCode code) {
    final safeMessage = switch (code) {
      AuthFailureCode.invalidCredentials => 'Invalid email or password.',
      AuthFailureCode.emailAlreadyInUse =>
        'An account with this email already exists.',
      AuthFailureCode.emailNotConfirmed =>
        'Please confirm your email before signing in.',
      AuthFailureCode.weakPassword => 'Password does not meet requirements.',
      AuthFailureCode.invalidEmail => 'Please enter a valid email address.',
      AuthFailureCode.invalidOtp => 'Invalid or expired verification code.',
      AuthFailureCode.rateLimited =>
        'Too many attempts. Please try again later.',
      AuthFailureCode.networkError =>
        'Network unavailable. Please check your connection.',
      AuthFailureCode.oauthCancelled => 'Sign-in was cancelled.',
      AuthFailureCode.providerError =>
        'Could not sign in with Google. Please try again.',
      AuthFailureCode.notConfigured =>
        'Authentication service is not configured.',
      AuthFailureCode.unknown => 'Authentication failed. Please try again.',
    };
    return AuthFailure(code: code, message: safeMessage);
  }

  UserSession _mapUserToSession(User user) {
    final metadata = user.userMetadata;
    final rawName =
        metadata?['display_name'] ??
        metadata?['full_name'] ??
        metadata?['name'];
    final displayName = rawName is String && rawName.trim().isNotEmpty
        ? rawName.trim()
        : null;

    final lastSignIn = user.lastSignInAt != null
        ? DateTime.tryParse(user.lastSignInAt!)
        : null;

    final isGoogleUser = _isGoogleIdentity(user);

    return UserSession(
      userId: user.id,
      email: user.email ?? '',
      displayName: displayName,
      lastSignInAt: lastSignIn,
      emailConfirmed: user.emailConfirmedAt != null || isGoogleUser,
    );
  }

  static bool _isGoogleIdentity(User user) {
    final primaryProvider = user.appMetadata['provider'];
    if (primaryProvider is String && primaryProvider == 'google') return true;
    final providers = user.appMetadata['providers'];
    if (providers is List && providers.contains('google')) return true;
    final identities = user.identities;
    if (identities != null && identities.any((i) => i.provider == 'google')) {
      return true;
    }
    return false;
  }
}
