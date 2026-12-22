import 'app_routes.dart';

/// Pure route-guard evaluation logic protecting authenticated app routes.
abstract final class AuthRedirectGuard {
  /// Routes accessible without an active authenticated session.
  static const Set<String> publicRoutes = {
    AppRoutes.splash,
    AppRoutes.onboarding,
    AppRoutes.login,
    AppRoutes.register,
    AppRoutes.forgotPassword,
  };

  /// Returns `true` when [location]'s path is publicly accessible.
  static bool isPublicRoute(String location) {
    final path = Uri.parse(location).path;
    return publicRoutes.contains(path);
  }

  /// Evaluates whether navigation to [matchedLocation] should be redirected.
  ///
  /// - Unauthenticated users accessing protected routes are redirected to
  ///   [AppRoutes.login].
  /// - When [redirectAuthenticatedFromAuth] is enabled, authenticated users
  ///   visiting `/login` or `/register` are redirected to [AppRoutes.accounts].
  static String? evaluate({
    required bool isAuthenticated,
    required String matchedLocation,
    bool redirectAuthenticatedFromAuth = false,
  }) {
    final path = Uri.parse(matchedLocation).path;

    if (!isAuthenticated && !isPublicRoute(path)) {
      return AppRoutes.login;
    }

    if (redirectAuthenticatedFromAuth &&
        isAuthenticated &&
        (path == AppRoutes.onboarding ||
            path == AppRoutes.login ||
            path == AppRoutes.register)) {
      return AppRoutes.accounts;
    }

    return null;
  }
}
