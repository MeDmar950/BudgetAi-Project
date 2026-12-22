/// Authenticated user session representation.
final class UserSession {
  final String userId; // Authenticated user UID from auth provider
  final String email;
  final String? displayName;
  final DateTime? lastSignInAt;
  final bool emailConfirmed;

  const UserSession({
    required this.userId,
    required this.email,
    this.displayName,
    this.lastSignInAt,
    this.emailConfirmed = false,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserSession &&
          runtimeType == other.runtimeType &&
          userId == other.userId &&
          email == other.email &&
          displayName == other.displayName &&
          emailConfirmed == other.emailConfirmed;

  @override
  int get hashCode => Object.hash(userId, email, displayName, emailConfirmed);
}

/// Result of a sign-up request.
///
/// When email confirmation is enabled on the backend, [session] is null and
/// [requiresEmailConfirmation] is true until the user verifies their email/OTP.
final class SignUpResult {
  final UserSession? session;
  final bool requiresEmailConfirmation;

  const SignUpResult({this.session, required this.requiresEmailConfirmation});
}

/// Authentication and session contract.
abstract interface class AuthRepository {
  /// Stream of current authenticated session (null when unauthenticated).
  Stream<UserSession?> watchAuthState();

  /// Gets the currently authenticated user session or null.
  UserSession? get currentSession;

  /// Sign in with email and password.
  Future<UserSession> signInWithEmail({
    required String email,
    required String password,
  });

  /// Starts the browser-based Google OAuth (PKCE) sign-in flow.
  ///
  /// Returns `true` when the OAuth browser flow was launched (actual session
  /// completion arrives via [watchAuthState]), or `false` when the flow was
  /// cancelled/dismissed before launching.
  Future<bool> signInWithGoogle();

  /// Register a new user with email, password, and optional display name.
  Future<SignUpResult> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  });

  /// Verify an email sign-up OTP code.
  Future<UserSession> verifyEmailOtp({
    required String email,
    required String token,
  });

  /// Resend the sign-up confirmation email/OTP.
  Future<void> resendSignUpConfirmation({required String email});

  /// Send a password recovery email.
  Future<void> resetPasswordForEmail({required String email});

  /// Update the authenticated user's display name.
  Future<UserSession> updateDisplayName(String displayName);

  /// Sign out current session.
  Future<void> signOut();
}
