import 'package:flutter/material.dart';

/// User profile preferences mirrored from `public.profiles`.
final class UserProfile {
  const UserProfile({
    required this.id,
    required this.displayName,
    this.avatarUrl,
    this.localeCode = 'ar',
    this.themeMode = ThemeMode.dark,
    this.defaultCurrency = 'EGP',
    this.notificationsEnabled = true,
  });

  final String id;
  final String displayName;
  final String? avatarUrl;
  final String localeCode; // 'ar' or 'en'
  final ThemeMode themeMode;
  final String defaultCurrency;
  final bool notificationsEnabled;

  Locale get locale => Locale(localeCode == 'en' ? 'en' : 'ar');

  UserProfile copyWith({
    String? displayName,
    String? avatarUrl,
    String? localeCode,
    ThemeMode? themeMode,
    String? defaultCurrency,
    bool? notificationsEnabled,
  }) => UserProfile(
    id: id,
    displayName: displayName ?? this.displayName,
    avatarUrl: avatarUrl ?? this.avatarUrl,
    localeCode: localeCode ?? this.localeCode,
    themeMode: themeMode ?? this.themeMode,
    defaultCurrency: defaultCurrency ?? this.defaultCurrency,
    notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
  );
}

/// Contract for reading and updating the signed-in user's profile settings.
abstract interface class ProfileRepository {
  Future<UserProfile?> getProfile({required String userId});

  Future<UserProfile> updatePreferences({
    required String userId,
    String? displayName,
    String? localeCode,
    ThemeMode? themeMode,
    String? defaultCurrency,
    bool? notificationsEnabled,
  });
}
