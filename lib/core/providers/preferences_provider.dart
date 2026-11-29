import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:couple_mt/core/providers/theme_provider.dart';

enum DDayFormat { totalDays, yearMonthDay }

class UserPreferences {
  const UserPreferences({
    required this.fontScale,
    required this.chatWallpaperId,
    required this.dDayFormat,
    required this.muteChatAlerts,
    required this.muteNoteAlerts,
    required this.muteMoodAlerts,
  });

  final double fontScale;
  final String chatWallpaperId;
  final DDayFormat dDayFormat;
  final bool muteChatAlerts;
  final bool muteNoteAlerts;
  final bool muteMoodAlerts;

  UserPreferences copyWith({
    double? fontScale,
    String? chatWallpaperId,
    DDayFormat? dDayFormat,
    bool? muteChatAlerts,
    bool? muteNoteAlerts,
    bool? muteMoodAlerts,
  }) {
    return UserPreferences(
      fontScale: fontScale ?? this.fontScale,
      chatWallpaperId: chatWallpaperId ?? this.chatWallpaperId,
      dDayFormat: dDayFormat ?? this.dDayFormat,
      muteChatAlerts: muteChatAlerts ?? this.muteChatAlerts,
      muteNoteAlerts: muteNoteAlerts ?? this.muteNoteAlerts,
      muteMoodAlerts: muteMoodAlerts ?? this.muteMoodAlerts,
    );
  }
}

class UserPreferencesNotifier extends StateNotifier<UserPreferences> {
  UserPreferencesNotifier(this._prefs) : super(_load(_prefs));

  static const _fontScaleKey = 'pref_font_scale';
  static const _wallpaperKey = 'pref_chat_wallpaper';
  static const _dDayFormatKey = 'pref_dday_format';
  static const _muteChatKey = 'pref_mute_chat';
  static const _muteNotesKey = 'pref_mute_notes';
  static const _muteMoodKey = 'pref_mute_mood';

  final SharedPreferences _prefs;

  static UserPreferences _load(SharedPreferences prefs) {
    final formatStr = prefs.getString(_dDayFormatKey);
    return UserPreferences(
      fontScale: (prefs.getDouble(_fontScaleKey) ?? 1.0).clamp(0.85, 1.25),
      chatWallpaperId:
          prefs.getString(_wallpaperKey) ?? 'celestial_gradient',
      dDayFormat: formatStr == DDayFormat.yearMonthDay.name
          ? DDayFormat.yearMonthDay
          : DDayFormat.totalDays,
      muteChatAlerts: prefs.getBool(_muteChatKey) ?? false,
      muteNoteAlerts: prefs.getBool(_muteNotesKey) ?? false,
      muteMoodAlerts: prefs.getBool(_muteMoodKey) ?? false,
    );
  }

  Future<void> setFontScale(double scale) async {
    final clamped = scale.clamp(0.85, 1.25);
    state = state.copyWith(fontScale: clamped);
    await _prefs.setDouble(_fontScaleKey, clamped);
  }

  Future<void> setChatWallpaper(String wallpaperId) async {
    state = state.copyWith(chatWallpaperId: wallpaperId);
    await _prefs.setString(_wallpaperKey, wallpaperId);
  }

  Future<void> setDDayFormat(DDayFormat format) async {
    state = state.copyWith(dDayFormat: format);
    await _prefs.setString(_dDayFormatKey, format.name);
  }

  Future<void> setMuteChatAlerts(bool value) async {
    state = state.copyWith(muteChatAlerts: value);
    await _prefs.setBool(_muteChatKey, value);
  }

  Future<void> setMuteNoteAlerts(bool value) async {
    state = state.copyWith(muteNoteAlerts: value);
    await _prefs.setBool(_muteNotesKey, value);
  }

  Future<void> setMuteMoodAlerts(bool value) async {
    state = state.copyWith(muteMoodAlerts: value);
    await _prefs.setBool(_muteMoodKey, value);
  }
}

final userPreferencesProvider =
    StateNotifierProvider<UserPreferencesNotifier, UserPreferences>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return UserPreferencesNotifier(prefs);
});
