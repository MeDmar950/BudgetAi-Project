import 'dart:async';

import 'package:flutter/foundation.dart';

import '../domain/auth_failure.dart';
import '../domain/auth_repository.dart';

/// State coordinator for authentication flows and GoRouter refresh notifications.
///
/// Depends strictly on the [AuthRepository] interface so tests and feature
/// screens never couple directly to Supabase or mock implementations.
final class AuthController extends ChangeNotifier {
  final AuthRepository _repository;
  final bool _isConfigured;
  StreamSubscription<UserSession?>? _authSubscription;

  UserSession? _session;
  bool _isLoading = false;
  bool _awaitingOAuth = false;
  AuthFailure? _failure;
  String? _pendingConfirmationEmail;

  AuthController({required this._repository, this._isConfigured = true}) {
    _session = _repository.currentSession;
    if (!_isConfigured) {
      _failure = _notConfiguredFailure;
    }
    _authSubscription = _repository.watchAuthState().listen(
      (nextSession) {
        _session = nextSession;
        if (_awaitingOAuth) {
          _awaitingOAuth = false;
          _isLoading = false;
          _failure = null;
        }
        notifyListeners();
      },
      onError: (_) {
        // Keep the current session snapshot when a background refresh fails
        // while offline so connectivity loss does not sign the user out.
        if (_awaitingOAuth) {
          _awaitingOAuth = false;
          _isLoading = false;
          _failure = const AuthFailure(
            code: AuthFailureCode.providerError,
            message: 'Could not sign in with Google. Please try again.',
          );
          notifyListeners();
        }
      },
    );
  }

  static const AuthFailure _notConfiguredFailure = AuthFailure(
    code: AuthFailureCode.notConfigured,
    message: 'Authentication service is not configured.',
  );

  static const AuthFailure _unknownFailure = AuthFailure(
    code: AuthFailureCode.unknown,
    message: 'Authentication failed. Please try again.',
  );

  bool get isConfigured => _isConfigured;
  UserSession? get session => _session;
  bool get isAuthenticated => _session != null;
  bool get isLoading => _isLoading;
  bool get isAwaitingOAuth => _awaitingOAuth;
  AuthFailure? get failure => _failure;
  AuthFailureCode? get failureCode => _failure?.code;
  String? get errorMessage => _failure?.message;
  String? get pendingConfirmationEmail => _pendingConfirmationEmail;

  /// Clears loading state when the user returns from the external OAuth browser
  /// without completing sign-in. Cancellation is never shown as an error.
  void cancelPendingOAuth() {
    if (!_awaitingOAuth && !_isLoading) return;
    if (_session != null) {
      _awaitingOAuth = false;
      _isLoading = false;
      notifyListeners();
      return;
    }
    _awaitingOAuth = false;
    _isLoading = false;
    _failure = null;
    notifyListeners();
  }

  /// Launches browser-based Google OAuth (PKCE).
  ///
  /// Success arrives asynchronously through `watchAuthState()`. Returning
  /// `false` or cancelling resets loading with no error banner.
  Future<bool> signInWithGoogle() async {
    if (!_ensureConfigured()) return false;

    _awaitingOAuth = true;
    _setLoading(true);
    try {
      final launched = await _repository.signInWithGoogle();
      if (!launched) {
        _awaitingOAuth = false;
        _failure = null;
        _setLoading(false);
        return false;
      }
      // If a synchronous/mock implementation already delivered a session,
      // clear loading immediately; otherwise wait for onAuthStateChange.
      if (_session != null) {
        _awaitingOAuth = false;
        _setLoading(false);
      }
      return true;
    } on AuthFailure catch (e) {
      _awaitingOAuth = false;
      if (e.code == AuthFailureCode.oauthCancelled) {
        _failure = null;
      } else {
        _failure = e;
      }
      _setLoading(false);
      return false;
    } catch (_) {
      _awaitingOAuth = false;
      _failure = const AuthFailure(
        code: AuthFailureCode.providerError,
        message: 'Could not sign in with Google. Please try again.',
      );
      _setLoading(false);
      return false;
    }
  }

  void clearError() {
    if (_failure == null) return;
    _failure = null;
    notifyListeners();
  }

  Future<bool> signIn({required String email, required String password}) async {
    if (!_ensureConfigured()) return false;

    _setLoading(true);
    try {
      _session = await _repository.signInWithEmail(
        email: email,
        password: password,
      );
      _pendingConfirmationEmail = null;
      return true;
    } on AuthFailure catch (e) {
      _failure = e;
      if (e.code == AuthFailureCode.emailNotConfirmed) {
        _pendingConfirmationEmail = email.trim();
      }
      return false;
    } catch (_) {
      _failure = _unknownFailure;
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<SignUpResult?> signUp({
    required String email,
    required String password,
    String? displayName,
  }) async {
    if (!_ensureConfigured()) return null;

    _setLoading(true);
    try {
      final result = await _repository.signUpWithEmail(
        email: email,
        password: password,
        displayName: displayName,
      );
      _session = result.session;
      _pendingConfirmationEmail = result.requiresEmailConfirmation
          ? email.trim()
          : null;
      return result;
    } on AuthFailure catch (e) {
      _failure = e;
      return null;
    } catch (_) {
      _failure = _unknownFailure;
      return null;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> verifyEmailOtp({
    required String email,
    required String token,
  }) async {
    if (!_ensureConfigured()) return false;

    _setLoading(true);
    try {
      _session = await _repository.verifyEmailOtp(email: email, token: token);
      _pendingConfirmationEmail = null;
      return true;
    } on AuthFailure catch (e) {
      _failure = e;
      return false;
    } catch (_) {
      _failure = _unknownFailure;
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> resendConfirmation({required String email}) async {
    if (!_ensureConfigured()) return false;

    _setLoading(true);
    try {
      await _repository.resendSignUpConfirmation(email: email);
      return true;
    } on AuthFailure catch (e) {
      _failure = e;
      return false;
    } catch (_) {
      _failure = _unknownFailure;
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> resetPassword({required String email}) async {
    if (!_ensureConfigured()) return false;

    _setLoading(true);
    try {
      await _repository.resetPasswordForEmail(email: email);
      return true;
    } on AuthFailure catch (e) {
      _failure = e;
      return false;
    } catch (_) {
      _failure = _unknownFailure;
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> updateDisplayName(String displayName) async {
    if (!_ensureConfigured()) return false;

    _setLoading(true);
    try {
      _session = await _repository.updateDisplayName(displayName);
      return true;
    } on AuthFailure catch (e) {
      _failure = e;
      return false;
    } catch (_) {
      _failure = _unknownFailure;
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> signOut() async {
    if (!_ensureConfigured()) return false;

    _setLoading(true);
    try {
      await _repository.signOut();
      _session = null;
      _pendingConfirmationEmail = null;
      return true;
    } on AuthFailure catch (e) {
      _failure = e;
      return false;
    } catch (_) {
      _failure = _unknownFailure;
      return false;
    } finally {
      _setLoading(false);
    }
  }

  bool _ensureConfigured() {
    if (_isConfigured) return true;
    _failure = _notConfiguredFailure;
    notifyListeners();
    return false;
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    if (loading) {
      _failure = null;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}
