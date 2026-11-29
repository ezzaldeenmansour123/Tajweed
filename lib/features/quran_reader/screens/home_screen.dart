import 'package:flutter/material.dart';

import '../../../core/db/app_database.dart';
import '../../../core/services/preferences_service.dart';
import '../../../core/theme/app_theme.dart';
import '../data/surah_metadata.dart';

/// Home screen. The Smart Recitation card is deliberately the most
/// prominent element (owner requirement). Everything else is one tap
/// away; the home does NOT try to hold every feature.
class HomeScreen extends StatelessWidget {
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
            onPressed: () => Navigator.pushNamed(context, '/search'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          const Text(
            'السلام عليكم، واصل وردك اليوم بثبات',
            style: TextStyle(fontSize: 15, color: AppColors.mutedGrey),
          ),
          const SizedBox(height: AppSpacing.md),
          // 1) Last reading position (real data from the DB).
          FutureBuilder<Map<String, Object?>?>(
            future: db.readingPosition(),
            builder: (context, snap) {
              final pos = snap.data;
              final label = pos == null
                  ? 'ابدأ من الفاتحة'
                  : 'متابعة: سورة ${kSurahs[(pos['surah'] as int) - 1].nameAr} — آية ${pos['ayah']}';
              return Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.menu_book_outlined,
                    color: AppColors.darkBlue,
                  ),
                  title: const Text('متابعة آخر موضع قراءة'),
                  subtitle: Text(label),
                  trailing: const Icon(Icons.arrow_back_ios_new, size: 16),
                  onTap: () => onNavigate(1),
                ),
              );
            },
          ),
          // 2) Smart recitation — the most prominent card on the page.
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
                    'سمّع حفظك وسيقارن النظام تلاوتك بالنص، ويعرض الملاحظات المؤكدة فقط — وما لم يتأكد منه يبقى «يحتاج مراجعة بشرية».',
                    style: TextStyle(color: Colors.white70, height: 1.7),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.darkBlue,
                    ),
                    onPressed: () => onNavigate(2),
                    child: const Text('ابدأ التسميع'),
                  ),
                ],
              ),
            ),
          ),
          // 3) Wird of the day.
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.notifications_outlined,
                color: AppColors.darkBlue,
              ),
              title: const Text('وردي اليوم'),
              subtitle: const Text(
                'آية قصيرة وتذكير — فعّل التذكيرات من شاشة وردي',
              ),
              trailing: const Icon(Icons.arrow_back_ios_new, size: 16),
              onTap: () => Navigator.pushNamed(context, '/more'),
            ),
          ),
          // 4) Memorization progress.
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.school_outlined,
                color: AppColors.darkBlue,
              ),
              title: const Text('متابعة الحفظ والمراجعة'),
              subtitle: const Text('خطتك اليومية والمراجعات القادمة'),
              trailing: const Icon(Icons.arrow_back_ios_new, size: 16),
              onTap: () => Navigator.pushNamed(context, '/more'),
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
                onTap: () => onNavigate(1),
              ),
              _QuickTile(
                icon: Icons.library_books_outlined,
                label: 'المكتبة الصوتية',
                onTap: () => onNavigate(3),
              ),
              _QuickTile(
                icon: Icons.auto_stories_outlined,
                label: 'التفسير',
                onTap: () => Navigator.pushNamed(context, '/tafsir'),
              ),
              _QuickTile(
                icon: Icons.spellcheck_outlined,
                label: 'أحكام التجويد',
                onTap: () => Navigator.pushNamed(context, '/more'),
              ),
              _QuickTile(
                icon: Icons.chat_bubble_outline,
                label: 'المساعد القرآني',
                onTap: () => Navigator.pushNamed(context, '/more'),
              ),
              _QuickTile(
                icon: Icons.search_outlined,
                label: 'البحث القرآني',
                onTap: () => Navigator.pushNamed(context, '/search'),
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
  }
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
            Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
