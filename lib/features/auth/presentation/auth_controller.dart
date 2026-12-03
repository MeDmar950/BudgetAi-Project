import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/supabase_auth_repository.dart';
import '../domain/auth_failure.dart';
import '../domain/auth_repository.dart';

/// State coordinator for authentication flows and GoRouter refresh notifications.
final class AuthController extends ChangeNotifier {
  final AuthRepository? _repository;
  StreamSubscription<UserSession?>? _authSubscription;

  UserSession? _session;
  bool _isLoading = false;
  AuthFailure? _failure;
  String? _pendingConfirmationEmail;

  AuthController({AuthRepository? repository})
    : _repository = repository ?? SupabaseAuthRepository.tryFromSupabase() {
    _session = _repository?.currentSession;
    _authSubscription = _repository?.watchAuthState().listen(
      (nextSession) {
        _session = nextSession;
        notifyListeners();
      },
      onError: (_) {
        // Keep current session snapshot if a background refresh fails offline.
      },
    );
  }

  bool get isConfigured => _repository != null;
  UserSession? get session => _session;
  bool get isAuthenticated => _session != null;
  bool get isLoading => _isLoading;
  AuthFailure? get failure => _failure;
  String? get errorMessage => _failure?.message;
  String? get pendingConfirmationEmail => _pendingConfirmationEmail;

  void clearError() {
    if (_failure == null) return;
    _failure = null;
    notifyListeners();
  }

  Future<bool> signIn({required String email, required String password}) async {
    final repo = _requireRepository();
    if (repo == null) return false;

    _setLoading(true);
    try {
      _session = await repo.signInWithEmail(email: email, password: password);
      _pendingConfirmationEmail = null;
      return true;
    } on AuthFailure catch (e) {
      _failure = e;
      if (e.code == AuthFailureCode.emailNotConfirmed) {
        _pendingConfirmationEmail = email.trim();
      }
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
    final repo = _requireRepository();
    if (repo == null) return null;

    _setLoading(true);
    try {
      final result = await repo.signUpWithEmail(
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
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> verifyEmailOtp({
    required String email,
    required String token,
  }) async {
    final repo = _requireRepository();
    if (repo == null) return false;

    _setLoading(true);
    try {
      _session = await repo.verifyEmailOtp(email: email, token: token);
      _pendingConfirmationEmail = null;
      return true;
    } on AuthFailure catch (e) {
      _failure = e;
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> resendConfirmation({required String email}) async {
    final repo = _requireRepository();
    if (repo == null) return false;

    _setLoading(true);
    try {
      await repo.resendSignUpConfirmation(email: email);
      return true;
    } on AuthFailure catch (e) {
      _failure = e;
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> resetPassword({required String email}) async {
    final repo = _requireRepository();
    if (repo == null) return false;

    _setLoading(true);
    try {
      await repo.resetPasswordForEmail(email: email);
      return true;
    } on AuthFailure catch (e) {
      _failure = e;
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> signOut() async {
    final repo = _requireRepository();
    if (repo == null) return;

    _setLoading(true);
    try {
      await repo.signOut();
      _session = null;
      _pendingConfirmationEmail = null;
    } on AuthFailure catch (e) {
      _failure = e;
    } finally {
      _setLoading(false);
    }
  }

  AuthRepository? _requireRepository() {
    if (_repository != null) return _repository;
    _failure = const AuthFailure(
      code: AuthFailureCode.notConfigured,
      message: 'Supabase is not configured. Run with SUPABASE_URL and SUPABASE_ANON_KEY.',
    );
    notifyListeners();
    return null;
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
