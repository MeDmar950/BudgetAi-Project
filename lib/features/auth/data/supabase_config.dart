import 'package:supabase_flutter/supabase_flutter.dart';

/// Non-privileged client configuration for Supabase initialization.
///
/// Values are supplied at build/run time via `--dart-define` or
/// `--dart-define-from-file=.env`. Privileged keys (e.g. service_role) must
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

  static bool _initialized = false;

  /// Whether non-empty Supabase URL and anon/publishable key were provided.
  static bool get isConfigured =>
      url.trim().isNotEmpty && publishableKey.trim().isNotEmpty;

  /// Whether [Supabase.initialize] has completed through [initializeIfConfigured].
  static bool get isInitialized => _initialized;

  /// Initializes Supabase if [isConfigured] is true.
  ///
  /// Safe to call multiple times; returns `true` when Supabase is ready.
  static Future<bool> initializeIfConfigured() async {
    if (_initialized) return true;
    if (!isConfigured) return false;

    await Supabase.initialize(
      url: url.trim(),
      publishableKey: publishableKey.trim(),
    );
    _initialized = true;
    return true;
  }

  /// Marks initialization status for external callers or tests.
  static void markInitializedForTesting(bool value) {
    _initialized = value;
  }
}
