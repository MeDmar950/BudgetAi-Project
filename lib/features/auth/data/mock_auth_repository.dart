import 'dart:async';

import '../domain/auth_repository.dart';

/// Phase 2 in-memory mock implementation of [AuthRepository].
///
/// Serves deterministic dummy user sessions in pure Dart with zero network or
/// database dependencies, keeping the UI decoupled and ready for Phase 3 APIs.
class MockAuthRepository implements AuthRepository {
  MockAuthRepository({UserSession? initialSession})
    : _session = initialSession ?? _defaultDemoSession;

  static final UserSession _defaultDemoSession = UserSession(
    userId: 'mock-user-001',
    email: 'ahmed@budgetai.eg',
    displayName: 'أحمد محمد',
    lastSignInAt: DateTime(2026, 11, 29, 10, 0),
  );

  final StreamController<UserSession?> _controller =
      StreamController<UserSession?>.broadcast();

  UserSession? _session;

  @override
  UserSession? get currentSession => _session;

  @override
  Stream<UserSession?> watchAuthState() => _controller.stream;

  @override
  Future<UserSession> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final derivedName = normalizedEmail.contains('@')
        ? normalizedEmail.split('@').first
        : 'BudgetAI User';

    _session = UserSession(
      userId: 'mock-user-${normalizedEmail.hashCode.abs()}',
      email: normalizedEmail,
      displayName: _session?.displayName ?? derivedName,
      lastSignInAt: DateTime.now(),
    );
    _controller.add(_session);
    return _session!;
  }

  @override
  Future<SignUpResult> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final effectiveName = (displayName ?? '').trim().isNotEmpty
        ? displayName!.trim()
        : (normalizedEmail.contains('@')
              ? normalizedEmail.split('@').first
              : 'BudgetAI User');
    _session = UserSession(
      userId: 'mock-user-${normalizedEmail.hashCode.abs()}',
      email: normalizedEmail,
      displayName: effectiveName,
      lastSignInAt: DateTime.now(),
      emailConfirmed: true,
    );
    _controller.add(_session);
    return SignUpResult(session: _session, requiresEmailConfirmation: false);
  }

  @override
  Future<UserSession> verifyEmailOtp({
    required String email,
    required String token,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    _session = UserSession(
      userId: 'mock-user-${normalizedEmail.hashCode.abs()}',
      email: normalizedEmail,
      displayName: _session?.displayName ?? 'BudgetAI User',
      lastSignInAt: DateTime.now(),
      emailConfirmed: true,
    );
    _controller.add(_session);
    return _session!;
  }

  @override
  Future<void> resendSignUpConfirmation({required String email}) async {
    // Mock no-op for local development.
  }

  @override
  Future<void> resetPasswordForEmail({required String email}) async {
    // Mock no-op: UI shows confirmation SnackBar.
  }

  UserSession updateDisplayName(String newName) {
    final current = _session ?? _defaultDemoSession;
    _session = UserSession(
      userId: current.userId,
      email: current.email,
      displayName: newName.trim(),
      lastSignInAt: current.lastSignInAt,
    );
    _controller.add(_session);
    return _session!;
  }

  @override
  Future<void> signOut() async {
    _session = null;
    _controller.add(null);
  }

  void dispose() {
    _controller.close();
  }
}
