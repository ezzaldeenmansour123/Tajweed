import 'package:flutter/material.dart';

import '../../../core/db/app_database.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/services/preferences_service.dart';
import '../../../core/services/wird_reminder_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../audio_library/data/reciters.dart';
import '../../quran_reader/data/surah_metadata.dart';
import '../data/wird_scheduler.dart';

/// Wird & reminders: persisted schedule (times, weekdays, every-five-
/// hours), real notification permission flow, next-reminder label,
/// today's ayah with listen/mushaf/tafsir actions, and history.
/// Scheduling uses inexact Android alarms — the screen says honestly
/// that battery rules may delay a reminder by a few minutes.
class WirdScreen extends StatefulWidget {
  const WirdScreen({super.key});
  @override
  State<WirdScreen> createState() => _WirdScreenState();
}

class _WirdScreenState extends State<WirdScreen> {
  final _prefs = PreferencesService();
  final _db = AppDatabase();
  bool? _permission;
  Future<_WirdData>? _future;

  static const _weekdayNames = {
    1: 'الاثنين',
    2: 'الثلاثاء',
    3: 'الأربعاء',
    4: 'الخميس',
    5: 'الجمعة',
    6: 'السبت',
    7: 'الأحد',
  };

  @override
  void initState() {
    super.initState();
    _future = _load();
    _checkPermission();
  }

  Future<_WirdData> _load() async {
    final ayah = await _db.ayahOfDay(DateTime.now());
    if (ayah != null) {
      final history = await _db.wirdHistory(limit: 30);
      final today = DateTime.now();
      final already = history.any((h) {
        final shown = DateTime.fromMillisecondsSinceEpoch(h['shown_at'] as int);
        return h['surah'] == ayah['surah'] &&
            h['ayah'] == ayah['ayah'] &&
            shown.year == today.year &&
            shown.month == today.month &&
            shown.day == today.day;
      });
      if (!already) {
        await _db.recordWirdShown(ayah['surah'] as int, ayah['ayah'] as int);
      }
    }
    final history = await _db.wirdHistory(limit: 14);
    final items = <({int surah, int ayah, String text, int shownAt})>[];
    for (final h in history) {
      final text = await _db.ayahText(h['surah'] as int, h['ayah'] as int);
      items.add((
        surah: h['surah'] as int,
        ayah: h['ayah'] as int,
        text: text ?? '',
        shownAt: h['shown_at'] as int,
      ));
    }
    return _WirdData(ayahOfDay: ayah, history: items);
  }

  Future<void> _checkPermission() async {
    try {
      final ok = await NotificationService().areNotificationsEnabled();
      if (mounted) setState(() => _permission = ok);
    } catch (_) {
      if (mounted) setState(() => _permission = null);
    }
  }

  Future<void> _requestPermission() async {
    try {
      final ok = await NotificationService().requestPermission();
      if (!mounted) return;
      setState(() => _permission = ok);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(ok
              ? 'تم تفعيل إشعارات التذكير'
              : 'لم يُفعَّل إذن الإشعارات — فعّله من إعدادات النظام لتظهر التذكيرات')));
      if (ok) await WirdReminderService.reschedule();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('تعذّر طلب الإذن: $e')));
      }
    }
  }

  Future<void> _applyChange() async {
    await WirdReminderService.reschedule();
    if (mounted) setState(() {});
  }

  String _fmtMinutes(int m) =>
      '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';

  String _nextLabel() {
    final schedule = WirdSchedule(
      timesMinutes: _prefs.wirdTimesMinutes.value,
      weekdays: _prefs.wirdWeekdays.value,
      everyFiveHours: _prefs.wirdEveryFiveHours.value,
      enabled: _prefs.wirdEnabled.value,
    );
    final next = schedule.nextReminder(DateTime.now());
    if (next == null) return 'لا يوجد تذكير قادم ضمن الجدول الحالي';
    return 'التذكير القادم: ${_weekdayNames[next.weekday]} ${next.day}/${next.month} الساعة ${_fmtMinutes(next.hour * 60 + next.minute)}';
  }

  Future<void> _editTime(int index) async {
    final times = List<int>.from(_prefs.wirdTimesMinutes.value);
    final current = times[index];
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
    );
    if (picked == null) return;
    times[index] = picked.hour * 60 + picked.minute;
    await _prefs.setWirdTimes(times);
    await _applyChange();
  }

  Future<void> _addTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 12, minute: 0),
    );
    if (picked == null) return;
    final times = List<int>.from(_prefs.wirdTimesMinutes.value)
      ..add(picked.hour * 60 + picked.minute);
    await _prefs.setWirdTimes(times);
    await _applyChange();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('وردي والتذكيرات')),
      body: FutureBuilder<_WirdData>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Text('تعذّر تحميل الورد: ${snap.error}'));
          }
          final data = snap.data!;
          final ayah = data.ayahOfDay;
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              if (ayah != null)
                Card(
                  color: AppColors.palePink,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      children: [
                        Text(
                          'آية اليوم — سورة ${kSurahs[(ayah['surah'] as int) - 1].nameAr} آية ${ayah['ayah']}',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.darkBlue),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          ayah['text'] as String,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontFamily: 'Amiri', fontSize: 21, height: 2.0),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          children: [
                            OutlinedButton.icon(
                              icon: const Icon(Icons.play_arrow_outlined),
                              label: const Text('استماع'),
                              onPressed: () => Navigator.pushNamed(
                                context,
                                AppRouter.player,
                                arguments: PlayerArgs(
                                  reciterId:
                                      listenReciter(_prefs.defaultReciter.value)
                                          .id,
                                  surah: ayah['surah'] as int,
                                  startAyah: ayah['ayah'] as int,
                                ),
                              ),
                            ),
                            OutlinedButton.icon(
                              icon: const Icon(Icons.menu_book_outlined),
                              label: const Text('المصحف'),
                              onPressed: () => Navigator.pushNamed(
                                context,
                                AppRouter.mushaf,
                                arguments: MushafArgs(
                                    surah: ayah['surah'] as int,
                                    ayah: ayah['ayah'] as int),
                              ),
                            ),
                            OutlinedButton.icon(
                              icon: const Icon(Icons.auto_stories_outlined),
                              label: const Text('التفسير'),
                              onPressed: () => Navigator.pushNamed(
                                context,
                                AppRouter.tafsir,
                                arguments: MushafArgs(
                                    surah: ayah['surah'] as int,
                                    ayah: ayah['ayah'] as int),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ValueListenableBuilder<bool>(
                valueListenable: _prefs.wirdEnabled,
                builder: (context, enabled, _) => SwitchListTile(
                  title: const Text('تفعيل تذكيرات الورد'),
                  subtitle: const Text('تُجدول التذكيرات محلياً على جهازك'),
                  value: enabled,
                  onChanged: (v) async {
                    await _prefs.setWirdEnabled(v);
                    if (v && _permission == false) await _requestPermission();
                    await _applyChange();
                  },
                ),
              ),
              Card(
                child: ListTile(
                  leading: Icon(
                    _permission == true
                        ? Icons.notifications_active_outlined
                        : Icons.notifications_off_outlined,
                    color: AppColors.darkBlue,
                  ),
                  title: Text(_permission == true
                      ? 'إشعارات التذكير مفعّلة'
                      : 'إشعارات التذكير غير مفعّلة'),
                  subtitle: const Text(
                      'قد تؤخر قيود بطارية أندرويد التذكير بضع دقائق عن موعده.'),
                  trailing: _permission == true
                      ? null
                      : FilledButton(
                          onPressed: _requestPermission,
                          child: const Text('تفعيل')),
                ),
              ),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.schedule_outlined,
                      color: AppColors.darkBlue),
                  title: Text(_nextLabel()),
                ),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: _prefs.wirdEveryFiveHours,
                builder: (context, every, _) => SwitchListTile(
                  title: const Text('التكرار كل خمس ساعات'),
                  subtitle: const Text('بدلاً من الأوقات المحددة'),
                  value: every,
                  onChanged: _prefs.wirdEnabled.value
                      ? (v) async {
                          await _prefs.setWirdEveryFiveHours(v);
                          await _applyChange();
                        }
                      : null,
                ),
              ),
              if (!_prefs.wirdEveryFiveHours.value) ...[
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('أوقات التذكير',
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.darkBlue)),
                ),
                ValueListenableBuilder<List<int>>(
                  valueListenable: _prefs.wirdTimesMinutes,
                  builder: (context, times, _) => Column(
                    children: [
                      for (var i = 0; i < times.length; i++)
                        Card(
                          child: ListTile(
                            leading: const Icon(Icons.alarm_outlined),
                            title: Text(_fmtMinutes(times[i])),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit_outlined),
                                  tooltip: 'تعديل',
                                  onPressed: () => _editTime(i),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline),
                                  tooltip: 'حذف',
                                  onPressed: times.length <= 1
                                      ? null
                                      : () async {
                                          final next = List<int>.from(times)
                                            ..removeAt(i);
                                          await _prefs.setWirdTimes(next);
                                          await _applyChange();
                                        },
                                ),
                              ],
                            ),
                          ),
                        ),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.add_outlined),
                        label: const Text('إضافة وقت'),
                        onPressed: _addTime,
                      ),
                    ],
                  ),
                ),
              ],
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('أيام التذكير',
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.darkBlue)),
              ),
              ValueListenableBuilder<Set<int>>(
                valueListenable: _prefs.wirdWeekdays,
                builder: (context, days, _) => Wrap(
                  spacing: 8,
                  children: [
                    for (var d = 1; d <= 7; d++)
                      FilterChip(
                        label: Text(_weekdayNames[d]!),
                        selected: days.contains(d),
                        onSelected: (selected) async {
                          final next = Set<int>.from(days);
                          if (selected) {
                            next.add(d);
                          } else {
                            next.remove(d);
                          }
                          if (next.isEmpty) return;
                          await _prefs.setWirdWeekdays(next);
                          await _applyChange();
                        },
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text('سجل آيات الورد',
                  style: TextStyle(
                      fontWeight: FontWeight.w700, color: AppColors.darkBlue)),
              const SizedBox(height: 8),
              if (data.history.isEmpty)
                const Text('لا يوجد سجل بعد',
                    style: TextStyle(color: AppColors.mutedGrey))
              else
                ...data.history.map((h) {
                  final date = DateTime.fromMillisecondsSinceEpoch(h.shownAt);
                  return Card(
                    child: ListTile(
                      title: Text(
                          'سورة ${kSurahs[h.surah - 1].nameAr} — آية ${h.ayah}'),
                      subtitle: Text(
                        '${date.day}/${date.month}/${date.year}\n${h.text}',
                        style: const TextStyle(height: 1.8),
                      ),
                      isThreeLine: true,
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRouter.mushaf,
                        arguments: MushafArgs(surah: h.surah, ayah: h.ayah),
                      ),
                    ),
                  );
                }),
            ],
          );
        },
      ),
    );
  }
}

class _WirdData {
  const _WirdData({required this.ayahOfDay, required this.history});
  final Map<String, Object?>? ayahOfDay;
  final List<({int surah, int ayah, String text, int shownAt})> history;
}
