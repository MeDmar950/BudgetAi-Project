import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Active data source mode for BudgetAI's hybrid architecture.
enum DataSourceMode {
  /// Cloud-backed mode when Supabase URL and anon key are configured and ready.
  hybridCloud,

  /// Local-first fallback mode using in-memory / local storage without network.
  localOnly,
}

/// Non-privileged client configuration for Supabase initialization.
///
/// Values are supplied at build/run time via `--dart-define` or
/// `--dart-define-from-file=.env`. Privileged keys (e.g. `service_role`) must
/// never be placed in the Flutter client bundle.
abstract final class SupabaseConfig {
  static const String url = String.fromEnvironment('SUPABASE_URL');
  static const String publishableKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );
  static const String redirectUrl = String.fromEnvironment(
    'SUPABASE_REDIRECT_URL',
    defaultValue: 'io.budgetai.app://login-callback',
  );

  /// Redirect URL passed to OAuth calls.
  ///
  /// Web uses the app's own origin; native mobile uses the custom scheme deep
  /// link matching AndroidManifest.xml.
  static String get oauthRedirectUrl {
    if (kIsWeb) {
      return Uri.base.origin;
    }
    return redirectUrl;
  }

  /// Whether Google browser OAuth deep-linking is supported on this platform.
  ///
  /// Windows desktop hides/disables the button because custom-scheme callback
  /// registration is not practical for local desktop builds.
  static bool get isGoogleSignInSupported =>
      !(!kIsWeb && defaultTargetPlatform == TargetPlatform.windows);

  static bool _initialized = false;

  /// Whether non-empty Supabase URL and anon/publishable key were provided.
  static bool get isConfigured =>
      url.trim().isNotEmpty && publishableKey.trim().isNotEmpty;

  /// Whether [Supabase.initialize] has completed through [initializeIfConfigured].
  static bool get isInitialized => _initialized;

  /// Active data source mode resolved from initialization state.
  static DataSourceMode get activeMode =>
      _initialized ? DataSourceMode.hybridCloud : DataSourceMode.localOnly;

  /// Initializes Supabase if [isConfigured] is true.
  ///
  /// Gracefully returns `false` on missing configuration or initialization
  /// errors so the app falls back cleanly to local mode without crashing.
  static Future<bool> initializeIfConfigured() async {
    if (_initialized) return true;
    if (!isConfigured) return false;

    try {
      await Supabase.initialize(
        url: url.trim(),
        publishableKey: publishableKey.trim(),
      );
      _initialized = true;
      return true;
    } catch (_) {
      _initialized = false;
      return false;
    }
  }

  /// Marks initialization status for external callers or tests.
  static void markInitializedForTesting(bool value) {
    _initialized = value;
  }
}
