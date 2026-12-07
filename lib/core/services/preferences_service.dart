import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// User preferences (font size, theme, default reciter, wird schedule,
/// memorization plan). Stored locally with shared_preferences; nothing
/// leaves the device.
///
/// SINGLETON (v0.2.4 fix): v0.2.3's SettingsScreen created its own
/// PreferencesService instance, so theme/font changes there never
/// reached the app's instance and silently did nothing. Every
/// `PreferencesService()` now returns the one instance main() inited.
class PreferencesService {
  static PreferencesService? _instance;
  factory PreferencesService() => _instance ??= PreferencesService._internal();
  PreferencesService._internal();

  static const _fontSizeKey = 'quran_font_size';
  static const _themeKey = 'theme_mode';
  static const _reciterKey = 'default_reciter';
  static const _wirdEnabledKey = 'wird_enabled';
  static const _wirdTimesKey = 'wird_times_minutes';
  static const _wirdWeekdaysKey = 'wird_weekdays';
  static const _wirdEveryFiveKey = 'wird_every_five_hours';
  static const _dailyAyahsKey = 'memorization_daily_ayahs';
  static const _reviewMinutesKey = 'memorization_review_minutes';

  SharedPreferences? _prefs;

  final ValueNotifier<double> quranFontSize = ValueNotifier(24);
  final ValueNotifier<ThemeMode> themeMode = ValueNotifier(ThemeMode.light);
  final ValueNotifier<String> defaultReciter = ValueNotifier('husary');
  final ValueNotifier<bool> wirdEnabled = ValueNotifier(true);

  /// Wird reminder times as minutes since midnight (default 06:00, 18:00).
  final ValueNotifier<List<int>> wirdTimesMinutes = ValueNotifier([360, 1080]);

  /// Wird weekdays, DateTime.weekday values 1=Mon..7=Sun (default: all).
  final ValueNotifier<Set<int>> wirdWeekdays =
      ValueNotifier({1, 2, 3, 4, 5, 6, 7});
  final ValueNotifier<bool> wirdEveryFiveHours = ValueNotifier(false);

  final ValueNotifier<int> dailyAyahs = ValueNotifier(5);
  final ValueNotifier<int> reviewMinutes = ValueNotifier(15);

  bool get isReady => _prefs != null;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _prefs = prefs;
    quranFontSize.value = (prefs.getDouble(_fontSizeKey) ?? 24).clamp(16, 36);
    // Clamp the stored index: a corrupted value must never crash startup.
    // Default (first launch) is light, matching the notifier default.
    final themeIndex = prefs.getInt(_themeKey) ?? ThemeMode.light.index;
    themeMode.value =
        ThemeMode.values[themeIndex.clamp(0, ThemeMode.values.length - 1)];
    defaultReciter.value = prefs.getString(_reciterKey) ?? 'husary';
    wirdEnabled.value = prefs.getBool(_wirdEnabledKey) ?? true;
    final times = prefs.getStringList(_wirdTimesKey);
    final parsedTimes = (times ?? const <String>[])
        .map(int.tryParse)
        .whereType<int>()
        .where((t) => t >= 0 && t < 1440)
        .toList()
      ..sort();
    wirdTimesMinutes.value = parsedTimes.isEmpty ? [360, 1080] : parsedTimes;
    final days = prefs.getStringList(_wirdWeekdaysKey);
    final parsedDays = (days ?? const <String>[])
        .map(int.tryParse)
        .whereType<int>()
        .where((d) => d >= 1 && d <= 7)
        .toSet();
    wirdWeekdays.value =
        parsedDays.isEmpty ? {1, 2, 3, 4, 5, 6, 7} : parsedDays;
    wirdEveryFiveHours.value = prefs.getBool(_wirdEveryFiveKey) ?? false;
    dailyAyahs.value = (prefs.getInt(_dailyAyahsKey) ?? 5).clamp(1, 50);
    reviewMinutes.value = (prefs.getInt(_reviewMinutesKey) ?? 15).clamp(5, 120);
  }

  Future<void> setFontSize(double size) async {
    quranFontSize.value = size.clamp(16, 36);
    await _prefs?.setDouble(_fontSizeKey, quranFontSize.value);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode.value = mode;
    await _prefs?.setInt(_themeKey, mode.index);
  }

  Future<void> setDefaultReciter(String id) async {
    defaultReciter.value = id;
    await _prefs?.setString(_reciterKey, id);
  }

  Future<void> setWirdEnabled(bool enabled) async {
    wirdEnabled.value = enabled;
    await _prefs?.setBool(_wirdEnabledKey, enabled);
  }

  Future<void> setWirdTimes(List<int> times) async {
    final sorted = times.where((t) => t >= 0 && t < 1440).toList()..sort();
    if (sorted.isEmpty) return;
    wirdTimesMinutes.value = sorted;
    await _prefs?.setStringList(
      _wirdTimesKey,
      sorted.map((t) => '$t').toList(),
    );
  }

  Future<void> setWirdWeekdays(Set<int> days) async {
    final valid = days.where((d) => d >= 1 && d <= 7).toSet();
    if (valid.isEmpty) return;
    wirdWeekdays.value = valid;
    await _prefs?.setStringList(
      _wirdWeekdaysKey,
      valid.map((d) => '$d').toList(),
    );
  }

  Future<void> setWirdEveryFiveHours(bool value) async {
    wirdEveryFiveHours.value = value;
    await _prefs?.setBool(_wirdEveryFiveKey, value);
  }

  Future<void> setDailyAyahs(int value) async {
    dailyAyahs.value = value.clamp(1, 50);
    await _prefs?.setInt(_dailyAyahsKey, dailyAyahs.value);
  }

  Future<void> setReviewMinutes(int value) async {
    reviewMinutes.value = value.clamp(5, 120);
    await _prefs?.setInt(_reviewMinutesKey, reviewMinutes.value);
  }
}
