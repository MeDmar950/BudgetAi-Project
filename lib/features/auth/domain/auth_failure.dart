/// Typed error codes for authentication operations.
enum AuthFailureCode {
  invalidCredentials,
  emailAlreadyInUse,
  emailNotConfirmed,
  weakPassword,
  invalidEmail,
  invalidOtp,
  rateLimited,
  networkError,
  oauthCancelled,
  providerError,
  notConfigured,
  unknown,
}

/// Domain exception representing an authentication failure without leaking
/// raw provider internals or sensitive payloads.
final class AuthFailure implements Exception {
  final AuthFailureCode code;
  final String message;

  const AuthFailure({required this.code, required this.message});

  @override
  String toString() => 'AuthFailure(${code.name}): $message';
}
