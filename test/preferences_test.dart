import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tajweed/core/services/preferences_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('corrupted stored values are clamped, never crash startup', () async {
    SharedPreferences.setMockInitialValues({
      'theme_mode': 99,
      'quran_font_size': 100.0,
      'memorization_daily_ayahs': 500,
      'memorization_review_minutes': 1,
      'wird_times_minutes': ['-5', '360', '99999', 'abc'],
      'wird_weekdays': ['0', '5', '9'],
    });
    final prefs = PreferencesService();
    await prefs.init();
    expect(prefs.themeMode.value, ThemeMode.values.last);
    expect(prefs.quranFontSize.value, 36);
    expect(prefs.dailyAyahs.value, 50);
    expect(prefs.reviewMinutes.value, 5);
    expect(prefs.wirdTimesMinutes.value, [360]);
    expect(prefs.wirdWeekdays.value, {5});
  });

  test('first launch defaults to light theme and 06:00/18:00 wird', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = PreferencesService();
    await prefs.init();
    expect(prefs.themeMode.value, ThemeMode.light);
    expect(prefs.wirdTimesMinutes.value, [360, 1080]);
    expect(prefs.wirdWeekdays.value, {1, 2, 3, 4, 5, 6, 7});
  });

  test('setters persist and clamp', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = PreferencesService();
    await prefs.init();
    await prefs.setFontSize(10);
    expect(prefs.quranFontSize.value, 16);
    await prefs.setWirdTimes([1080, 360, 360]);
    expect(prefs.wirdTimesMinutes.value, [360, 360, 1080]);
    await prefs.setDailyAyahs(0);
    expect(prefs.dailyAyahs.value, 1);
  });
}
