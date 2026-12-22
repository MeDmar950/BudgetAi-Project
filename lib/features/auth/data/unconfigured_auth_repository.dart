import '../domain/auth_failure.dart';
import '../domain/auth_repository.dart';

/// Fail-closed [AuthRepository] used in release builds when Supabase
/// configuration is missing, ensuring release builds never fall back to mocks.
final class UnconfiguredAuthRepository implements AuthRepository {
  const UnconfiguredAuthRepository();

  static const AuthFailure _notConfigured = AuthFailure(
    code: AuthFailureCode.notConfigured,
    message: 'Authentication service is not configured.',
  );

  @override
  UserSession? get currentSession => null;

  @override
  Stream<UserSession?> watchAuthState() => const Stream<UserSession?>.empty();

  @override
  Future<UserSession> signInWithEmail({
    required String email,
    required String password,
  }) => Future<UserSession>.error(_notConfigured);

  @override
  Future<bool> signInWithGoogle() => Future<bool>.error(_notConfigured);

  @override
  Future<SignUpResult> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) => Future<SignUpResult>.error(_notConfigured);

  @override
  Future<UserSession> verifyEmailOtp({
    required String email,
    required String token,
  }) => Future<UserSession>.error(_notConfigured);

  @override
  Future<void> resendSignUpConfirmation({required String email}) =>
      Future<void>.error(_notConfigured);

  @override
  Future<void> resetPasswordForEmail({required String email}) =>
      Future<void>.error(_notConfigured);

  @override
  Future<UserSession> updateDisplayName(String displayName) =>
      Future<UserSession>.error(_notConfigured);

  @override
  Future<void> signOut() => Future<void>.error(_notConfigured);
}
