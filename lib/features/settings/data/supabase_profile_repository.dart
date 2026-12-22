import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/profile_repository.dart';

/// Maps between Supabase `public.profiles` rows and [UserProfile].
abstract final class ProfileMapper {
  static UserProfile fromRow(Map<String, dynamic> row) {
    final rawLocale = row['locale']?.toString();
    final localeCode = rawLocale == 'en' ? 'en' : 'ar';

    return UserProfile(
      id: row['id'].toString(),
      displayName: row['display_name']?.toString() ?? '',
      avatarUrl: row['avatar_url']?.toString(),
      localeCode: localeCode,
      themeMode: themeModeFromString(row['theme_mode']?.toString()),
      defaultCurrency: row['default_currency']?.toString() ?? 'EGP',
      notificationsEnabled: row['notifications_enabled'] != false,
    );
  }

  static ThemeMode themeModeFromString(String? value) => switch (value) {
    'light' => ThemeMode.light,
    'system' => ThemeMode.system,
    _ => ThemeMode.dark,
  };

  static String themeModeToString(ThemeMode mode) => switch (mode) {
    ThemeMode.light => 'light',
    ThemeMode.system => 'system',
    ThemeMode.dark => 'dark',
  };
}

/// Supabase-backed implementation of [ProfileRepository].
final class SupabaseProfileRepository implements ProfileRepository {
  SupabaseProfileRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<UserProfile?> getProfile({required String userId}) async {
    final row = await _client
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();
    if (row == null) return null;
    return ProfileMapper.fromRow(Map<String, dynamic>.from(row));
  }

  @override
  Future<UserProfile> updatePreferences({
    required String userId,
    String? displayName,
    String? localeCode,
    ThemeMode? themeMode,
    String? defaultCurrency,
    bool? notificationsEnabled,
  }) async {
    final payload = <String, dynamic>{};
    if (displayName != null) payload['display_name'] = displayName.trim();
    if (localeCode != null) {
      payload['locale'] = localeCode == 'en' ? 'en' : 'ar';
    }
    if (themeMode != null) {
      payload['theme_mode'] = ProfileMapper.themeModeToString(themeMode);
    }
    if (defaultCurrency != null) {
      payload['default_currency'] = defaultCurrency.trim().toUpperCase();
    }
    if (notificationsEnabled != null) {
      payload['notifications_enabled'] = notificationsEnabled;
    }

    final row = await _client
        .from('profiles')
        .update(payload)
        .eq('id', userId)
        .select()
        .single();
    return ProfileMapper.fromRow(Map<String, dynamic>.from(row));
  }
}

/// In-memory mock implementation of [ProfileRepository] for tests and debug.
final class MockProfileRepository implements ProfileRepository {
  MockProfileRepository({UserProfile? initialProfile})
    : _profile = initialProfile;

  UserProfile? _profile;

  @override
  Future<UserProfile?> getProfile({required String userId}) async => _profile;

  @override
  Future<UserProfile> updatePreferences({
    required String userId,
    String? displayName,
    String? localeCode,
    ThemeMode? themeMode,
    String? defaultCurrency,
    bool? notificationsEnabled,
  }) async {
    final current =
        _profile ?? UserProfile(id: userId, displayName: 'BudgetAI User');
    _profile = current.copyWith(
      displayName: displayName,
      localeCode: localeCode,
      themeMode: themeMode,
      defaultCurrency: defaultCurrency,
      notificationsEnabled: notificationsEnabled,
    );
    return _profile!;
  }
}
