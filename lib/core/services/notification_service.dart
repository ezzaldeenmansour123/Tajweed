import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../features/wird/data/wird_scheduler.dart';

/// Wird + memorization reminders, wired end-to-end (v0.2.4).
///
/// v0.2.3 shipped this service but never instantiated it, so no
/// reminder could ever fire. Now: main() initializes it, WirdScreen
/// requests permission and schedules real zoned notifications for the
/// next 14 days (rescheduled on every app launch and on any schedule
/// change, so the horizon never runs out), and the plugin's boot
/// receiver restores pending notifications after a reboot.
///
/// Scheduling uses inexact mode (no SCHEDULE_EXACT_ALARM): Android may
/// deliver within a few minutes of the set time under battery saving —
/// the UI says so honestly.
class NotificationService {
  static NotificationService? _instance;
  factory NotificationService() =>
      _instance ??= NotificationService._internal();
  NotificationService._internal();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const _wirdChannelId = 'wird';
  static const _wirdIdBase = 1000;
  static const _horizonDays = 14;

  /// Called with the notification payload (a route name) on tap.
  void Function(String? payload)? onTap;

  Future<void> init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    try {
      final localTz = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(localTz));
    } catch (_) {
      // Fall back to UTC rather than failing startup over a timezone.
    }
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _plugin.initialize(
      const InitializationSettings(android: android),
      onDidReceiveNotificationResponse: (r) => onTap?.call(r.payload),
    );
    _ready = true;
  }

  Future<bool> requestPermission() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    return await android?.requestNotificationsPermission() ?? false;
  }

  Future<bool> areNotificationsEnabled() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    return await android?.areNotificationsEnabled() ?? false;
  }

  /// Schedules the next [_horizonDays] days of wird reminders.
  /// [ayahFor] returns the (title, body) for a given date — the ayah of
  /// that day — so each notification carries its own day's ayah.
  Future<void> scheduleWird(
    WirdSchedule schedule, {
    required Future<({String title, String body})> Function(DateTime day)
        ayahFor,
  }) async {
    if (!_ready) return;
    await cancelWird();
    if (!schedule.enabled) return;
    final now = DateTime.now();
    var id = _wirdIdBase;
    for (var d = 0; d < _horizonDays; d++) {
      final day = DateTime(now.year, now.month, now.day).add(Duration(days: d));
      if (!schedule.weekdays.contains(day.weekday)) continue;
      final times = schedule.everyFiveHours
          ? const [0, 300, 600, 900, 1200]
          : schedule.timesMinutes;
      ({String title, String body})? content;
      for (final t in times) {
        final when = day.add(Duration(minutes: t));
        if (!when.isAfter(now)) continue;
        content ??= await ayahFor(day);
        await _plugin.zonedSchedule(
          id++,
          content.title,
          content.body,
          tz.TZDateTime.from(when, tz.local),
          const NotificationDetails(
            android: AndroidNotificationDetails(
              _wirdChannelId,
              'وردي اليومي',
              channelDescription: 'تذكيرات الورد اليومي وآية اليوم',
              importance: Importance.high,
              priority: Priority.high,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: '/wird',
        );
      }
    }
  }

  Future<void> cancelWird() async {
    if (!_ready) return;
    final pending = await _plugin.pendingNotificationRequests();
    for (final p in pending) {
      if (p.id >= _wirdIdBase && p.id < _wirdIdBase + 500) {
        await _plugin.cancel(p.id);
      }
    }
  }

  Future<void> showAyah(int id, String title, String body) async {
    if (!_ready) return;
    await _plugin.show(
      id,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          _wirdChannelId,
          'وردي اليومي',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      payload: '/wird',
    );
  }

  Future<void> cancelAll() => _plugin.cancelAll();
}
