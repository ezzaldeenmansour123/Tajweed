import 'package:flutter/material.dart';

import '../../../core/db/app_database.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/preferences_service.dart';
import '../../../core/theme/app_theme.dart';
import '../data/surah_metadata.dart';

/// Home screen: continue reading, today's wird ayah, memorization
/// progress and quick access. All numbers come from the real local
/// databases; every tile opens its real destination (v0.2.4 fix —
/// v0.2.3 sent wird/memorization/tajweed/assistant tiles to '/more').
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.db,
    required this.prefs,
    required this.onNavigate,
  });
  final AppDatabase db;
  final PreferencesService prefs;
  final void Function(int index) onNavigate;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<_HomeData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_HomeData> _load() async {
    final db = widget.db;
    final pos = await db.readingPosition();
    final ayah = await db.ayahOfDay(DateTime.now());
    final memorized = await db.memorizedCount();
    final due = await db.dueReviews(DateTime.now().millisecondsSinceEpoch);
    final weekAgo =
        DateTime.now().subtract(const Duration(days: 7)).millisecondsSinceEpoch;
    final sessions = await db.recitationSessionsSince(weekAgo);
    return _HomeData(
      position: pos,
      ayahOfDay: ayah,
      memorizedCount: memorized,
      dueCount: due.length,
      sessionsThisWeek: sessions,
    );
  }

  void _refresh() => setState(() => _future = _load());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          children: [
            Text('تجويد', style: TextStyle(fontSize: 22)),
            Text(
              'TAJWEED — رفيقك لفهم القرآن وإتقانه',
              style: TextStyle(fontSize: 11, color: AppColors.mutedGrey),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search_outlined),
            tooltip: 'بحث قرآني',
            onPressed: () => Navigator.pushNamed(context, AppRouter.search),
          ),
        ],
      ),
      body: FutureBuilder<_HomeData>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('تعذّر تحميل بيانات الصفحة الرئيسية: ${snap.error}',
                        textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    ElevatedButton(
                        onPressed: _refresh,
                        child: const Text('إعادة المحاولة')),
                  ],
                ),
              ),
            );
          }
          final data = snap.data!;
          final pos = data.position;
          final posLabel = pos == null
              ? 'ابدأ من سورة الفاتحة'
              : 'سورة ${kSurahs[(pos['surah'] as int) - 1].nameAr} — آية ${pos['ayah']}';
          final ayah = data.ayahOfDay;
          return RefreshIndicator(
            onRefresh: () async => _refresh(),
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                const Text(
                  'السلام عليكم، واصل وردك اليوم بثبات',
                  style: TextStyle(fontSize: 15, color: AppColors.mutedGrey),
                ),
                const SizedBox(height: AppSpacing.md),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.menu_book_outlined,
                        color: AppColors.darkBlue),
                    title: const Text('متابعة آخر موضع قراءة'),
                    subtitle: Text(posLabel),
                    trailing: const Icon(Icons.arrow_back_ios_new, size: 16),
                    onTap: () {
                      if (pos == null) {
                        widget.onNavigate(1);
                      } else {
                        Navigator.pushNamed(
                          context,
                          AppRouter.mushaf,
                          arguments: MushafArgs(
                            surah: pos['surah'] as int,
                            ayah: pos['ayah'] as int,
                          ),
                        );
                      }
                    },
                  ),
                ),
                Card(
                  color: AppColors.darkBlue,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.mic_outlined, color: Colors.white),
                            SizedBox(width: 8),
                            Text(
                              'التسميع الذكي',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'سجّل تلاوتك واستمع إليها، وسيعرض التقرير جودة التسجيل وقواعد التجويد المتوقعة من النص — وما لا يمكن تقييمه بثقة يبقى «لم يُقيَّم» دون نتائج مخترعة.',
                          style: TextStyle(color: Colors.white70, height: 1.7),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppColors.darkBlue,
                          ),
                          onPressed: () => widget.onNavigate(2),
                          child: const Text('ابدأ التسميع'),
                        ),
                      ],
                    ),
                  ),
                ),
                if (ayah != null)
                  Card(
                    color: AppColors.palePink,
                    child: ListTile(
                      leading: const Icon(Icons.notifications_outlined,
                          color: AppColors.darkBlue),
                      title: Text(
                          'آية اليوم — سورة ${kSurahs[(ayah['surah'] as int) - 1].nameAr} آية ${ayah['ayah']}'),
                      subtitle: Text(
                        ayah['text'] as String,
                        style: const TextStyle(
                            fontFamily: 'Amiri', fontSize: 17, height: 1.9),
                      ),
                      trailing: const Icon(Icons.arrow_back_ios_new, size: 16),
                      onTap: () => Navigator.pushNamed(context, AppRouter.wird),
                    ),
                  ),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.school_outlined,
                        color: AppColors.darkBlue),
                    title: const Text('متابعة الحفظ والمراجعة'),
                    subtitle: Text(
                      data.memorizedCount == 0
                          ? 'لم تُعلّم أي آية محفوظة بعد — علّمها من المصحف بالضغط على الآية'
                          : 'حفظت ${data.memorizedCount} آية • ${data.dueCount} مراجعة مستحقة اليوم • ${data.sessionsThisWeek} جلسة تسميع هذا الأسبوع',
                    ),
                    trailing: const Icon(Icons.arrow_back_ios_new, size: 16),
                    onTap: () =>
                        Navigator.pushNamed(context, AppRouter.memorization),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                const Text(
                  'وصول سريع',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.darkBlue,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 2.4,
                  children: [
                    _QuickTile(
                      icon: Icons.menu_book_outlined,
                      label: 'المصحف',
                      onTap: () => widget.onNavigate(1),
                    ),
                    _QuickTile(
                      icon: Icons.library_books_outlined,
                      label: 'المكتبة الصوتية',
                      onTap: () => widget.onNavigate(3),
                    ),
                    _QuickTile(
                      icon: Icons.auto_stories_outlined,
                      label: 'التفسير',
                      onTap: () =>
                          Navigator.pushNamed(context, AppRouter.tafsir),
                    ),
                    _QuickTile(
                      icon: Icons.spellcheck_outlined,
                      label: 'أحكام التجويد',
                      onTap: () =>
                          Navigator.pushNamed(context, AppRouter.tajweed),
                    ),
                    _QuickTile(
                      icon: Icons.notifications_outlined,
                      label: 'وردي اليوم',
                      onTap: () => Navigator.pushNamed(context, AppRouter.wird),
                    ),
                    _QuickTile(
                      icon: Icons.school_outlined,
                      label: 'الحفظ والمراجعة',
                      onTap: () =>
                          Navigator.pushNamed(context, AppRouter.memorization),
                    ),
                    _QuickTile(
                      icon: Icons.chat_bubble_outline,
                      label: 'المساعد القرآني',
                      onTap: () =>
                          Navigator.pushNamed(context, AppRouter.assistant),
                    ),
                    _QuickTile(
                      icon: Icons.search_outlined,
                      label: 'البحث القرآني',
                      onTap: () =>
                          Navigator.pushNamed(context, AppRouter.search),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                const Text(
                  'تجويد مساعد للتعلم والمراجعة، وليس بديلاً عن الشيخ المتقن، ولا يمنح إجازة قرآنية.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: AppColors.mutedGrey),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _HomeData {
  const _HomeData({
    required this.position,
    required this.ayahOfDay,
    required this.memorizedCount,
    required this.dueCount,
    required this.sessionsThisWeek,
  });
  final Map<String, Object?>? position;
  final Map<String, Object?>? ayahOfDay;
  final int memorizedCount;
  final int dueCount;
  final int sessionsThisWeek;
}

class _QuickTile extends StatelessWidget {
  const _QuickTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        onTap: onTap,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: AppColors.darkBlue),
            const SizedBox(width: 8),
            Flexible(
              child: Text(label,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                  overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      ),
    );
  }
}
