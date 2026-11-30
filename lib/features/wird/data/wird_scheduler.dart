/// Wird (daily portion) reminder schedule — pure logic, no Android APIs.
/// Supports: several reminders per day, repeat every 5 hours, weekdays,
/// start/end dates. Actual firing uses flutter_local_notifications
/// (see NotificationService) and is subject to Android exact-alarm and
/// battery rules — the UI states this honestly.
class WirdSchedule {
  WirdSchedule({
    required this.timesMinutes, // minutes since midnight, e.g. 360 = 06:00
    required this.weekdays, // 1=Mon..7=Sun (DateTime.weekday)
    this.everyFiveHours = false,
    this.startDate,
    this.endDate,
    this.enabled = true,
  });
  final List<int> timesMinutes;
  final Set<int> weekdays;
  final bool everyFiveHours;
  final DateTime? startDate;
  final DateTime? endDate;
  final bool enabled;

  /// Next reminder at/after [from], or null when none (disabled, past
  /// end date, or no matching weekday in the next 7 days).
  DateTime? nextReminder(DateTime from) {
    if (!enabled) return null;
    if (endDate != null && from.isAfter(endDate!)) return null;
    for (var dayOffset = 0; dayOffset < 8; dayOffset++) {
      final day = DateTime(
        from.year,
        from.month,
        from.day,
      ).add(Duration(days: dayOffset));
      if (startDate != null &&
          day.isBefore(
            DateTime(startDate!.year, startDate!.month, startDate!.day),
          ))
        continue;
      if (endDate != null &&
          day.isAfter(DateTime(endDate!.year, endDate!.month, endDate!.day)))
        continue;
      if (!weekdays.contains(day.weekday)) continue;
      final times = everyFiveHours ? [0, 300, 600, 900, 1200] : timesMinutes;
      for (final t in times) {
        final candidate = day.add(Duration(minutes: t));
        if (!candidate.isBefore(from)) return candidate;
      }
    }
    return null;
  }
}
