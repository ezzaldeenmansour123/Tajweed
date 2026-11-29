import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// User preferences (font size, theme, default reciter, reminders).
/// Stored locally with shared_preferences; nothing leaves the device.
class PreferencesService {
  static const _fontSizeKey = 'quran_font_size';
  static const _themeKey = 'theme_mode';
  static const _reciterKey = 'default_reciter';
  static const _wirdEnabledKey = 'wird_enabled';

  late SharedPreferences _prefs;

  final ValueNotifier<double> quranFontSize = ValueNotifier(24);
  final ValueNotifier<ThemeMode> themeMode = ValueNotifier(ThemeMode.light);
  final ValueNotifier<String> defaultReciter = ValueNotifier('husary');
  final ValueNotifier<bool> wirdEnabled = ValueNotifier(true);

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    quranFontSize.value = _prefs.getDouble(_fontSizeKey) ?? 24;
    themeMode.value = ThemeMode.values[_prefs.getInt(_themeKey) ?? 0];
    defaultReciter.value = _prefs.getString(_reciterKey) ?? 'husary';
    wirdEnabled.value = _prefs.getBool(_wirdEnabledKey) ?? true;
  }

  Future<void> setFontSize(double size) async {
    quranFontSize.value = size.clamp(16, 36);
    await _prefs.setDouble(_fontSizeKey, quranFontSize.value);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode.value = mode;
    await _prefs.setInt(_themeKey, mode.index);
  }

  Future<void> setDefaultReciter(String id) async {
    defaultReciter.value = id;
    await _prefs.setString(_reciterKey, id);
  }

  Future<void> setWirdEnabled(bool enabled) async {
    wirdEnabled.value = enabled;
    await _prefs.setBool(_wirdEnabledKey, enabled);
  }
}
