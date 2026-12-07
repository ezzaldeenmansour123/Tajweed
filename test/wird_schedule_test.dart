import 'package:flutter_test/flutter_test.dart';
import 'package:tajweed/features/wird/data/wird_scheduler.dart';

void main() {
  group('WirdSchedule.nextReminder', () {
    test('returns today\'s later time', () {
      final s = WirdSchedule(
          timesMinutes: [360, 1080], weekdays: {1, 2, 3, 4, 5, 6, 7});
      // Monday 2026-12-07 05:00 -> 06:00 same day.
      final next = s.nextReminder(DateTime(2026, 12, 7, 5));
      expect(next, DateTime(2026, 12, 7, 6));
    });

    test('rolls to tomorrow after the last time', () {
      final s = WirdSchedule(
          timesMinutes: [360, 1080], weekdays: {1, 2, 3, 4, 5, 6, 7});
      final next = s.nextReminder(DateTime(2026, 12, 7, 19));
      expect(next, DateTime(2026, 12, 8, 6));
    });

    test('skips non-selected weekdays', () {
      // Only Fridays (weekday 5). 2026-12-07 is Monday -> Fri 2026-12-11.
      final s = WirdSchedule(timesMinutes: [360], weekdays: {5});
      final next = s.nextReminder(DateTime(2026, 12, 7, 5));
      expect(next, DateTime(2026, 12, 11, 6));
    });

    test('every five hours uses the 5h grid', () {
      final s = WirdSchedule(
          timesMinutes: [360],
          weekdays: {1, 2, 3, 4, 5, 6, 7},
          everyFiveHours: true);
      final next = s.nextReminder(DateTime(2026, 12, 7, 6, 30));
      expect(next, DateTime(2026, 12, 7, 10));
    });

    test('disabled schedule has no reminder', () {
      final s = WirdSchedule(
          timesMinutes: [360], weekdays: {1, 2, 3, 4, 5, 6, 7}, enabled: false);
      expect(s.nextReminder(DateTime(2026, 12, 7, 5)), isNull);
    });
  });
}
