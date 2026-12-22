import 'package:budget_ai/l10n/app_localizations.dart';

import '../domain/auth_failure.dart';

/// Maps typed [AuthFailureCode] values to localized user-facing messages.
/// Never surfaces raw backend/provider messages.
String localizeAuthFailure(AppLocalizations l10n, AuthFailureCode code) {
  return switch (code) {
    AuthFailureCode.invalidCredentials => l10n.authErrorInvalidCredentials,
    AuthFailureCode.emailAlreadyInUse => l10n.authErrorEmailAlreadyInUse,
    AuthFailureCode.emailNotConfirmed => l10n.authErrorEmailNotConfirmed,
    AuthFailureCode.weakPassword => l10n.authErrorWeakPassword,
    AuthFailureCode.invalidEmail => l10n.authErrorInvalidEmail,
    AuthFailureCode.invalidOtp => l10n.authErrorInvalidOtp,
    AuthFailureCode.rateLimited => l10n.authErrorRateLimited,
    AuthFailureCode.networkError => l10n.authErrorNetwork,
    AuthFailureCode.oauthCancelled => l10n.authErrorOauthCancelled,
    AuthFailureCode.providerError => l10n.authErrorProvider,
    AuthFailureCode.notConfigured => l10n.authErrorNotConfigured,
    AuthFailureCode.unknown => l10n.authErrorUnknown,
  };
}
