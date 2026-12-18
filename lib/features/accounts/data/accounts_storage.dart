import 'package:shared_preferences/shared_preferences.dart';

/// Durable string storage used by the accounts repository.
///
/// Keeping this boundary small lets a future backend or database replace the
/// local implementation without changing account screens or the controller.
abstract interface class AccountsStorage {
  /// Returns the persisted accounts payload, or null on first launch.
  Future<String?> readAccounts();

  /// Persists the complete accounts payload.
  Future<void> writeAccounts(String payload);
}

/// [AccountsStorage] backed by platform-local SharedPreferences.
final class SharedPreferencesAccountsStorage implements AccountsStorage {
  SharedPreferencesAccountsStorage({
    Future<SharedPreferences> Function()? preferencesLoader,
  }) : _preferencesLoader = preferencesLoader ?? SharedPreferences.getInstance;

  static const String accountsKey = 'budget_ai.accounts.v1';

  final Future<SharedPreferences> Function() _preferencesLoader;

  @override
  Future<String?> readAccounts() async {
    final preferences = await _preferencesLoader();
    return preferences.getString(accountsKey);
  }

  @override
  Future<void> writeAccounts(String payload) async {
    final preferences = await _preferencesLoader();
    final saved = await preferences.setString(accountsKey, payload);
    if (!saved) {
      throw StateError('Could not persist accounts locally.');
    }
  }
}

/// In-memory [AccountsStorage] for deterministic tests and previews.
final class InMemoryAccountsStorage implements AccountsStorage {
  InMemoryAccountsStorage([this._payload]);

  String? _payload;

  String? get payload => _payload;

  @override
  Future<String?> readAccounts() async => _payload;

  @override
  Future<void> writeAccounts(String payload) async {
    _payload = payload;
  }
}
