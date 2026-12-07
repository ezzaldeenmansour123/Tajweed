import 'package:flutter/material.dart';

import 'app.dart';
import 'core/db/app_database.dart';
import 'core/services/notification_service.dart';
import 'core/services/preferences_service.dart';
import 'features/wird/data/wird_scheduler.dart';

/// Entry point. The app is Arabic-first, RTL, offline-first.
/// No network call happens at startup: the Quran database is installed
/// from assets on first run and everything else is local. Network is
/// used only when the user explicitly streams/downloads audio or a
/// tafsir book.
///
/// Startup must NEVER hang silently: if the database fails to load,
/// runApp still runs and the app shows a real error screen with a retry
/// button (v0.2.0 hung forever on a blank screen when init threw before
/// runApp was reached).
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Recoverable UI for unexpected framework errors instead of a red
  // screen / silent dead tap (v0.2.4).
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
  };
  ErrorWidget.builder = (details) => Material(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'حدث خطأ غير متوقع.\n${details.exception}',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );

  final prefs = PreferencesService();
  AppDatabase? db;
  Object? initError;
  try {
    await prefs.init();
    final instance = AppDatabase();
    await instance.init();
    db = instance;
  } catch (e) {
    initError = e;
    db = null;
  }

  // Notifications: initialize + refresh the wird schedule horizon.
  // Guarded — a notification failure must never block startup.
  try {
    final notifications = NotificationService();
    await notifications.init();
    notifications.onTap = (payload) {
      if (payload != null && payload.isNotEmpty) {
        navigatorKey.currentState?.pushNamed(payload);
      }
    };
    if (db != null && prefs.wirdEnabled.value) {
      final schedule = WirdSchedule(
        timesMinutes: prefs.wirdTimesMinutes.value,
        weekdays: prefs.wirdWeekdays.value,
        everyFiveHours: prefs.wirdEveryFiveHours.value,
        enabled: true,
      );
      await notifications.scheduleWird(
        schedule,
        ayahFor: (day) async {
          final ayah = await db!.ayahOfDay(day);
          if (ayah == null) {
            return (title: 'وردك اليومي', body: 'افتح تجويد لقراءة وردك اليوم');
          }
          return (
            title: 'آية اليوم — سورة ${ayah['surah']} آية ${ayah['ayah']}',
            body: ayah['text'] as String,
          );
        },
      );
    }
  } catch (_) {
    // Reminders are best-effort at startup; the wird screen can retry.
  }

  runApp(TajweedApp(prefs: prefs, db: db, initError: initError));
}
