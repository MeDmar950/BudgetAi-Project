import 'dart:async';

import '../domain/auth_failure.dart';
import '../domain/auth_repository.dart';

/// In-memory mock implementation of [AuthRepository] for tests and local
/// debug development when Supabase credentials are not supplied.
class MockAuthRepository implements AuthRepository {
  MockAuthRepository({UserSession? initialSession}) : _session = initialSession;

  /// Creates a mock repository pre-signed-in as a demo user (useful for tests
  /// covering authenticated app screens).
  factory MockAuthRepository.demo() =>
      MockAuthRepository(initialSession: defaultDemoSession);

  static final UserSession defaultDemoSession = UserSession(
    userId: 'mock-user-001',
    email: 'ahmed@budgetai.eg',
    displayName: 'أحمد محمد',
    lastSignInAt: DateTime(2026, 11, 29, 10, 0),
    emailConfirmed: true,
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
      emailConfirmed: true,
    );
    _controller.add(_session);
    return _session!;
  }

  /// Google Sign-In requires a live Supabase OAuth provider and is never faked
  /// in local fallback mode.
  @override
  Future<bool> signInWithGoogle() async {
    throw const AuthFailure(
      code: AuthFailureCode.notConfigured,
      message:
          'Google Sign-In requires Supabase configuration (SUPABASE_URL & SUPABASE_ANON_KEY).',
    );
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
    // Mock no-op: UI shows confirmation feedback.
  }

  @override
  Future<UserSession> updateDisplayName(String displayName) async {
    final current = _session ?? defaultDemoSession;
    _session = UserSession(
      userId: current.userId,
      email: current.email,
      displayName: displayName.trim(),
      lastSignInAt: current.lastSignInAt,
      emailConfirmed: current.emailConfirmed,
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
