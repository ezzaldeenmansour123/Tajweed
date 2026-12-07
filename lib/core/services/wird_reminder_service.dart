import '../db/app_database.dart';
import '../../features/wird/data/wird_scheduler.dart';
import 'notification_service.dart';
import 'preferences_service.dart';

/// Single place that turns the saved wird preferences into scheduled
/// notifications (used by main, WirdScreen and Settings).
class WirdReminderService {
  static Future<void> reschedule() async {
    final prefs = PreferencesService();
    final db = AppDatabase();
    final notifications = NotificationService();
    try {
      await notifications.init();
    } catch (_) {
      return;
    }
    if (!prefs.wirdEnabled.value) {
      await notifications.cancelWird();
      return;
    }
    final schedule = WirdSchedule(
      timesMinutes: prefs.wirdTimesMinutes.value,
      weekdays: prefs.wirdWeekdays.value,
      everyFiveHours: prefs.wirdEveryFiveHours.value,
      enabled: true,
    );
    await notifications.scheduleWird(
      schedule,
      ayahFor: (day) async {
        final ayah = await db.ayahOfDay(day);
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
}
