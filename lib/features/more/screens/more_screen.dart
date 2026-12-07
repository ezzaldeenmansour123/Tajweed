import 'package:flutter/material.dart';

import '../../../core/app_info.dart';
import '../../../core/theme/app_theme.dart';
import '../../assistant/screens/assistant_screen.dart';
import '../../downloads/screens/downloads_screen.dart';
import '../../memorization/screens/memorization_screen.dart';
import '../../settings/screens/settings_screen.dart';
import '../../tafsir/screens/tafsir_screen.dart';
import '../../tajweed/screens/tajweed_encyclopedia_screen.dart';
import '../../wird/screens/wird_screen.dart';
import 'favorites_screen.dart';

/// "More" hub: everything not on the bottom bar, one tap each.
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tiles = <({
      IconData icon,
      String title,
      String subtitle,
      Widget Function() open,
    })>[
      (
        icon: Icons.school_outlined,
        title: 'الحفظ والمراجعة',
        subtitle: 'خطة يومية وجدولة مراجعات',
        open: () => const MemorizationScreen(),
      ),
      (
        icon: Icons.auto_stories_outlined,
        title: 'التفسير',
        subtitle: 'الميسر دون إنترنت، والجلالين والقرطبي بالتنزيل',
        open: () => const TafsirScreen(),
      ),
      (
        icon: Icons.notifications_outlined,
        title: 'وردي والتذكيرات',
        subtitle: 'جدول التذكير وآية اليوم',
        open: () => const WirdScreen(),
      ),
      (
        icon: Icons.spellcheck_outlined,
        title: 'أحكام التجويد',
        subtitle: 'موسوعة تعليمية منظمة',
        open: () => const TajweedEncyclopediaScreen(),
      ),
      (
        icon: Icons.chat_bubble_outline,
        title: 'المساعد القرآني',
        subtitle: 'إجابات موثقة من النص المحلي فقط',
        open: () => const AssistantScreen(),
      ),
      (
        icon: Icons.download_outlined,
        title: 'مركز التنزيلات',
        subtitle: 'المصحف والتفاسير والتسجيلات والنماذج',
        open: () => const DownloadsScreen(),
      ),
      (
        icon: Icons.favorite_border_outlined,
        title: 'المفضلة',
        subtitle: 'علاماتك المرجعية',
        open: () => const FavoritesScreen(),
      ),
      (
        icon: Icons.settings_outlined,
        title: 'الإعدادات',
        subtitle: 'الخط والمظهر والصوت والبيانات',
        open: () => const SettingsScreen(),
      ),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('المزيد')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          ...tiles.map(
            (t) => Card(
              child: ListTile(
                leading: Icon(t.icon, color: AppColors.darkBlue),
                title: Text(t.title),
                subtitle: Text(t.subtitle),
                trailing: const Icon(Icons.arrow_back_ios_new, size: 16),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => t.open()),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'تجويد | TAJWEED — الإصدار $kAppVersion',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppColors.mutedGrey),
          ),
        ],
      ),
    );
  }
}
