import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:couple_mt/core/theme/app_theme.dart';

/// Overridden in `main.dart` with the pre-initialized SharedPreferences instance.
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden');
});

class ThemeModeNotifier extends StateNotifier<AppThemeMode> {
  ThemeModeNotifier(this._prefs) : super(_loadInitialTheme(_prefs));

  static const _storageKey = 'app_theme_mode';
  final SharedPreferences _prefs;

  static AppThemeMode _loadInitialTheme(SharedPreferences prefs) {
    final saved = prefs.getString(_storageKey);
    return switch (saved) {
      'softPastel' => AppThemeMode.softPastel,
      _ => AppThemeMode.celestialDark,
    };
  }

  Future<void> setTheme(AppThemeMode mode) async {
    state = mode;
    await _prefs.setString(_storageKey, mode.name);
  }

  Future<void> toggleTheme() async {
    final next = state == AppThemeMode.celestialDark
        ? AppThemeMode.softPastel
        : AppThemeMode.celestialDark;
    await setTheme(next);
  }
}

final appThemeModeProvider =
    StateNotifierProvider<ThemeModeNotifier, AppThemeMode>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return ThemeModeNotifier(prefs);
});
