import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../quran_reader/data/surah_metadata.dart';
import '../data/reciters.dart';

/// One reciter's page: available surahs (the full 114 — availability
/// of actual audio is per-reciter and pending the rights check).
class ReciterScreen extends StatelessWidget {
  const ReciterScreen({super.key, required this.reciter});
  final Reciter reciter;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(reciter.nameAr)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.info_outline,
                color: AppColors.darkBlue,
              ),
              title: const Text('حالة التسجيلات'),
              subtitle: const Text(
                'لم يُتحقق من حقوق تسجيلات هذا القارئ بعد، ولم تُضمَّن أي ملفات صوتية. '
                'تظهر السور هنا للتنزيل بعد اكتمال التحقق في المرحلة 3.',
              ),
            ),
          ),
          ...kSurahs.map(
            (s) => ListTile(
              title: Text('سورة ${s.nameAr}'),
              subtitle: Text('${s.ayahCount} آية'),
              trailing: OutlinedButton.icon(
                icon: const Icon(Icons.download_outlined, size: 16),
                label: const Text('تنزيل'),
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'التنزيل غير متاح بعد: بانتظار التحقق من حقوق التسجيلات لهذا القارئ.',
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
