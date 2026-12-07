import 'package:flutter/material.dart';

import '../../../core/db/app_database.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/preferences_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../quran_reader/data/surah_metadata.dart';
import '../data/memorization_plan.dart';

/// Memorization & spaced review: persisted plan (daily ayahs, review
/// minutes), real progress from user.db, and due reviews with
/// «أتقنتها / تعثرت» actions that reschedule using the Leitner
/// intervals [1, 3, 7, 14, 30]. Ayahs are marked memorized from the
/// mushaf (tap an ayah → تعليمها محفوظة).
class MemorizationScreen extends StatefulWidget {
  const MemorizationScreen({super.key});
  @override
  State<MemorizationScreen> createState() => _MemorizationScreenState();
}

class _MemorizationScreenState extends State<MemorizationScreen> {
  final _prefs = PreferencesService();
  final _db = AppDatabase();
  Future<_MemoData>? _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_MemoData> _load() async {
    final now = DateTime.now();
    final count = await _db.memorizedCount();
    final due = await _db.dueReviews(now.millisecondsSinceEpoch);
    final dueItems = <({int surah, int ayah, int box, String text})>[];
    for (final r in due) {
      final text = await _db.ayahText(r['surah'] as int, r['ayah'] as int);
      dueItems.add((
        surah: r['surah'] as int,
        ayah: r['ayah'] as int,
        box: (r['box'] as int?) ?? 0,
        text: text ?? '',
      ));
    }
    final weekAgo =
        now.subtract(const Duration(days: 7)).millisecondsSinceEpoch;
    final weekMemorized = (await _db.memorizedSince(weekAgo)).length;
    final weekSessions = await _db.recitationSessionsSince(weekAgo);
    return _MemoData(
      count: count,
      due: dueItems,
      weekMemorized: weekMemorized,
      weekSessions: weekSessions,
    );
  }

  void _refresh() => setState(() => _future = _load());

  Future<void> _review(
      ({int surah, int ayah, int box, String text}) item, bool success) async {
    final now = DateTime.now();
    final next = MemorizationPlan.nextReview(now, item.box, success);
    final newBox = success
        ? (item.box + 1).clamp(0, MemorizationPlan.intervalsDays.length - 1)
        : 0;
    await _db.setMemorized(
      item.surah,
      item.ayah,
      status: 'memorized',
      box: newBox,
      nextReviewMs: next.millisecondsSinceEpoch,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(success
            ? 'أحسنت — المراجعة التالية بعد ${MemorizationPlan.intervalsDays[item.box.clamp(0, MemorizationPlan.intervalsDays.length - 1)]} يوم'
            : 'لا بأس — ستعود هذه الآية للمراجعة غداً')));
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الحفظ والمراجعة')),
      body: FutureBuilder<_MemoData>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(
                child: Text('تعذّر تحميل بيانات الحفظ: ${snap.error}'));
          }
          final data = snap.data!;
          final percent =
              MemorizationPlan.progress(data.count, AppDatabase.expectedAyahs);
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'خطة الحفظ اليومية',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.darkBlue,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('مقدار الحفظ اليومي (آيات)'),
                          ValueListenableBuilder<int>(
                            valueListenable: _prefs.dailyAyahs,
                            builder: (context, daily, _) => Row(
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.remove_circle_outline),
                                  onPressed: () =>
                                      _prefs.setDailyAyahs(daily - 1),
                                ),
                                Text('$daily',
                                    style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w700)),
                                IconButton(
                                  icon: const Icon(Icons.add_circle_outline),
                                  onPressed: () =>
                                      _prefs.setDailyAyahs(daily + 1),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('وقت المراجعة (دقيقة)'),
                          ValueListenableBuilder<int>(
                            valueListenable: _prefs.reviewMinutes,
                            builder: (context, mins, _) => Row(
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.remove_circle_outline),
                                  onPressed: () =>
                                      _prefs.setReviewMinutes(mins - 5),
                                ),
                                Text('$mins',
                                    style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w700)),
                                IconButton(
                                  icon: const Icon(Icons.add_circle_outline),
                                  onPressed: () =>
                                      _prefs.setReviewMinutes(mins + 5),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'جدولة المراجعة: ${MemorizationPlan.intervalsDays.join(' ثم ')} يوماً بعد كل مراجعة ناجحة، وتعود إلى يوم واحد عند التعثر.',
                        style: const TextStyle(
                            color: AppColors.mutedGrey, height: 1.7),
                      ),
                    ],
                  ),
                ),
              ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('تقدمك',
                          style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: AppColors.darkBlue)),
                      const SizedBox(height: 8),
                      Text(
                          'حفظت ${data.count} آية من ${AppDatabase.expectedAyahs} (${percent.toStringAsFixed(1)}٪)'),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                          value: percent / 100, minHeight: 8),
                      const SizedBox(height: 8),
                      Text(
                        'هذا الأسبوع: ${data.weekMemorized} آية جديدة/مراجعة • ${data.weekSessions} جلسة تسميع',
                        style: const TextStyle(color: AppColors.mutedGrey),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text('مراجعات مستحقة اليوم (${data.due.length})',
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.darkBlue)),
              const SizedBox(height: 8),
              if (data.due.isEmpty)
                const Card(
                  child: ListTile(
                    leading: Icon(Icons.check_circle_outlined,
                        color: AppColors.darkBlue),
                    title: Text('لا توجد مراجعات مستحقة الآن'),
                    subtitle: Text(
                        'علّم آيات محفوظة من المصحف (اضغط على الآية) لتظهر هنا في موعد مراجعتها.'),
                  ),
                )
              else
                ...data.due.map((item) => Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'سورة ${kSurahs[item.surah - 1].nameAr} — آية ${item.ayah}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.darkBlue),
                            ),
                            const SizedBox(height: 6),
                            Text(item.text,
                                style: const TextStyle(
                                    fontFamily: 'Amiri',
                                    fontSize: 18,
                                    height: 1.9)),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              children: [
                                FilledButton(
                                  onPressed: () => _review(item, true),
                                  child: const Text('أتقنتها'),
                                ),
                                OutlinedButton(
                                  onPressed: () => _review(item, false),
                                  child: const Text('تعثرت'),
                                ),
                                OutlinedButton.icon(
                                  icon: const Icon(Icons.mic_outlined),
                                  label: const Text('سمّعها'),
                                  onPressed: () => Navigator.pushNamed(
                                    context,
                                    AppRouter.recitation,
                                    arguments: RecitationArgs(
                                        surah: item.surah,
                                        ayahFrom: item.ayah,
                                        ayahTo: item.ayah),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pushNamed(
                                    context,
                                    AppRouter.mushaf,
                                    arguments: MushafArgs(
                                        surah: item.surah, ayah: item.ayah),
                                  ),
                                  child: const Text('فتح في المصحف'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    )),
              Card(
                child: ListTile(
                  leading:
                      const Icon(Icons.mic_outlined, color: AppColors.darkBlue),
                  title: const Text('اختبار المحفوظ بالتسميع الذكي'),
                  subtitle: const Text('جلسة تسميع لأي نطاق تختاره'),
                  trailing: const Icon(Icons.arrow_back_ios_new, size: 16),
                  onTap: () =>
                      Navigator.pushNamed(context, AppRouter.recitation),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MemoData {
  const _MemoData({
    required this.count,
    required this.due,
    required this.weekMemorized,
    required this.weekSessions,
  });
  final int count;
  final List<({int surah, int ayah, int box, String text})> due;
  final int weekMemorized;
  final int weekSessions;
}
