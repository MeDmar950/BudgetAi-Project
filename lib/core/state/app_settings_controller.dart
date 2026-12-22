import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/supabase_config.dart';

/// Unified ChangeNotifier managing app-wide locale, theme mode, onboarding
/// completion state, and active hybrid data source mode with optional
/// [SharedPreferences] persistence.
final class AppSettingsController extends ChangeNotifier {
  static const String localeStorageKey = 'budgetai_locale';
  static const String themeModeStorageKey = 'budgetai_theme_mode';
  static const String onboardingCompletedStorageKey =
      'budgetai_onboarding_completed';

  final SharedPreferences? _prefs;
  Locale _locale;
  ThemeMode _themeMode;
  bool _onboardingCompleted;
  final DataSourceMode _dataSourceMode;

  AppSettingsController({
    this._prefs,
    Locale initialLocale = const Locale('ar'),
    ThemeMode initialThemeMode = ThemeMode.dark,
    bool initialOnboardingCompleted = false,
    this._dataSourceMode = DataSourceMode.localOnly,
  }) : _locale = initialLocale,
       _themeMode = initialThemeMode,
       _onboardingCompleted = initialOnboardingCompleted;

  Locale get locale => _locale;
  ThemeMode get themeMode => _themeMode;
  bool get onboardingCompleted => _onboardingCompleted;
  DataSourceMode get dataSourceMode => _dataSourceMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  bool get isArabic => _locale.languageCode == 'ar';

  /// Loads persisted settings from [SharedPreferences] if available.
  void loadFromStorage() {
    final prefs = _prefs;
    if (prefs == null) return;

    final savedLocale = prefs.getString(localeStorageKey);
    if (savedLocale == 'ar' || savedLocale == 'en') {
      _locale = Locale(savedLocale!);
    }

    final savedTheme = prefs.getString(themeModeStorageKey);
    if (savedTheme == 'dark') {
      _themeMode = ThemeMode.dark;
    } else if (savedTheme == 'light') {
      _themeMode = ThemeMode.light;
    }

    final savedOnboarding = prefs.getBool(onboardingCompletedStorageKey);
    if (savedOnboarding != null) {
      _onboardingCompleted = savedOnboarding;
    }

    notifyListeners();
  }

  /// Toggles between Arabic (`ar`) and English (`en`) and persists the choice.
  Future<void> toggleLocale() {
    final next = _locale.languageCode == 'ar'
        ? const Locale('en')
        : const Locale('ar');
    return setLocale(next);
  }

  /// Sets [next] locale and persists it if storage is attached.
  Future<void> setLocale(Locale next) async {
    if (_locale == next) return;
    _locale = next;
    notifyListeners();
    try {
      await _prefs?.setString(localeStorageKey, next.languageCode);
    } catch (_) {
      // Non-fatal persistence error; keep in-memory state responsive.
    }
  }

  /// Toggles between [ThemeMode.dark] and [ThemeMode.light] and persists it.
  Future<void> toggleTheme() {
    final next = _themeMode == ThemeMode.dark
        ? ThemeMode.light
        : ThemeMode.dark;
    return setThemeMode(next);
  }

  /// Sets [next] theme mode and persists it if storage is attached.
  Future<void> setThemeMode(ThemeMode next) async {
    if (_themeMode == next) return;
    _themeMode = next;
    notifyListeners();
    try {
      final value = next == ThemeMode.light ? 'light' : 'dark';
      await _prefs?.setString(themeModeStorageKey, value);
    } catch (_) {
      // Non-fatal persistence error; keep in-memory state responsive.
    }
  }

  /// Marks onboarding as completed and persists the flag.
  Future<void> markOnboardingCompleted() async {
    if (_onboardingCompleted) return;
    _onboardingCompleted = true;
    notifyListeners();
    try {
      await _prefs?.setBool(onboardingCompletedStorageKey, true);
    } catch (_) {
      // Non-fatal persistence error; keep in-memory state responsive.
    }
  }
}
